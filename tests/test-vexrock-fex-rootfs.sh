#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
SCRIPT="$ROOT/scripts/vexrock-setup-fex-rootfs.sh"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

TMP=$(mktemp -d)
trap 'rm -rf -- "$TMP"' EXIT
mkdir -p "$TMP/bin" "$TMP/home" "$TMP/config/fex-emu" "$TMP/data"
cat > "$TMP/bin/FEXRootFSFetcher" <<'HASH'
#!/usr/bin/env bash
file=${1:?missing file}
if grep -qx 'vexrock-rootfs-test-fixture' "$file"; then
  printf '%s has hash: 3517e0e5ea25a473\n' "$file"
else
  printf '%s has hash: deadbeefdeadbeef\n' "$file"
fi
HASH
cat > "$TMP/bin/curl" <<'CURL'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$VEXROCK_CURL_LOG"
output=
while (($#)); do
  if [[ "$1" == --output ]]; then
    output=$2
    shift 2
  else
    shift
  fi
done
[[ -n "$output" ]] || exit 64
printf '%s\n' 'vexrock-rootfs-test-fixture' > "$output"
CURL
cat > "$TMP/bin/squashfuse" <<'FUSE'
#!/usr/bin/env bash
exit 0
FUSE
chmod 0755 "$TMP/bin/FEXRootFSFetcher" "$TMP/bin/curl" "$TMP/bin/squashfuse"

export HOME="$TMP/home"
export XDG_CONFIG_HOME="$TMP/config"
export XDG_DATA_HOME="$TMP/data"
export VEXROCK_CURL_LOG="$TMP/curl.log"
export VEXROCK_FEX_HASHER="$TMP/bin/FEXRootFSFetcher"
export VEXROCK_CURL="$TMP/bin/curl"
export PATH="$TMP/bin:$PATH"

cat > "$XDG_CONFIG_HOME/fex-emu/Config.json" <<'JSON'
{
  "Config": {
    "OtherOption": "preserve-me"
  },
  "ThunksDB": {
    "example": 1
  }
}
JSON

bash "$SCRIPT"
bash "$SCRIPT" --status
ROOTFS_FILE="$XDG_DATA_HOME/fex-emu/RootFS/Ubuntu_24_04.sqsh"
CONFIG_FILE="$XDG_CONFIG_HOME/fex-emu/Config.json"
[[ -s "$ROOTFS_FILE" ]] || fail "RootFS image was not installed"
grep -qx 'vexrock-rootfs-test-fixture' "$ROOTFS_FILE" || fail "downloaded fixture content differs"
grep -Fq 'https://rootfs.fex-emu.gg/Ubuntu_24_04/2026-08-11/Ubuntu_24_04.sqsh' "$VEXROCK_CURL_LOG" \
  || fail "expected pinned official RootFS URL was not requested"
python3 - "$CONFIG_FILE" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as handle:
    data = json.load(handle)
assert data["Config"]["RootFS"] == "Ubuntu_24_04.sqsh"
assert data["Config"]["OtherOption"] == "preserve-me"
assert data["ThunksDB"]["example"] == 1
PY

curl_count=$(wc -l < "$VEXROCK_CURL_LOG")
bash "$SCRIPT" --check
[[ "$(wc -l < "$VEXROCK_CURL_LOG")" -eq "$curl_count" ]] || fail "--check unexpectedly downloaded the RootFS"

# An existing valid archive must be reused without an interactive fetcher menu.
bash "$SCRIPT"
[[ "$(wc -l < "$VEXROCK_CURL_LOG")" -eq "$curl_count" ]] || fail "idempotent setup downloaded the RootFS again"

# FEX_APP_CONFIG_LOCATION has priority over the legacy ~/.fex-emu directory.
mkdir -p "$TMP/override-config"
export FEX_APP_CONFIG_LOCATION="$TMP/override-config"
bash "$SCRIPT"
python3 - "$FEX_APP_CONFIG_LOCATION/Config.json" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as handle:
    data = json.load(handle)
assert data["Config"]["RootFS"] == "Ubuntu_24_04.sqsh"
PY
unset FEX_APP_CONFIG_LOCATION

if FEX_APP_CONFIG_LOCATION=relative-config bash "$SCRIPT" --check >/dev/null 2>&1; then
  fail "relative FEX_APP_CONFIG_LOCATION was accepted"
fi
if STEAM_COMPAT_DATA_PATH="$TMP/steam" bash "$SCRIPT" --check >/dev/null 2>&1; then
  fail "Steam compatibility environment was accepted"
fi

# A mismatched existing archive is never silently replaced.
printf '%s\n' 'corrupt-fixture' > "$ROOTFS_FILE"
# --status is deliberately a fast file/config check; --check recomputes XXH3.
bash "$SCRIPT" --status
if bash "$SCRIPT" --check >/dev/null 2>&1; then
  fail "check mode accepted a mismatched existing RootFS"
fi
if bash "$SCRIPT" >/dev/null 2>&1; then
  fail "setup silently replaced a mismatched existing RootFS"
fi
grep -qx 'corrupt-fixture' "$ROOTFS_FILE" || fail "mismatched user file was unexpectedly overwritten"

# A malformed FEX config must be refused rather than replaced.
rm -f "$ROOTFS_FILE"
printf '%s\n' '{broken-json' > "$CONFIG_FILE"
if bash "$SCRIPT" >/dev/null 2>&1; then
  fail "setup accepted malformed existing FEX configuration"
fi
grep -Fq '{broken-json' "$CONFIG_FILE" || fail "malformed existing config was overwritten"

printf 'PASS: per-user FEX RootFS provisioning, hash check, XDG paths, and config preservation.\n'
printf 'PASS: reruns are idempotent and corrupt archives/configs fail closed.\n'
