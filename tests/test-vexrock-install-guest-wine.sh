#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
SCRIPT="$ROOT/scripts/vexrock-install-guest-wine.sh"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

TMP=$(mktemp -d)
trap 'rm -rf -- "$TMP"' EXIT
mkdir -p "$TMP/bin"
cat > "$TMP/bin/vexrock-fex-guest-chroot" <<'CHROOT'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$VEXROCK_WINE_CHROOT_LOG"
if [[ "${1:-}" == --command ]]; then
  printf '%s\n' "$2" > "$VEXROCK_WINE_GUEST_COMMAND"
fi
exit "${VEXROCK_WINE_CHROOT_EXIT:-0}"
CHROOT
chmod 0755 "$TMP/bin/vexrock-fex-guest-chroot"

export VEXROCK_WINE_CHROOT_LOG="$TMP/chroot.log"
export VEXROCK_WINE_GUEST_COMMAND="$TMP/guest-command.sh"
export VEXROCK_FEX_CHROOT="$TMP/bin/vexrock-fex-guest-chroot"
export PATH="$TMP/bin:$PATH"

bash "$SCRIPT"
grep -Fqx -- '--check' "$VEXROCK_WINE_CHROOT_LOG" || fail "guest readiness check was not performed"
grep -Fq -- '--command ' "$VEXROCK_WINE_CHROOT_LOG" || fail "Wine install command was not delegated"
grep -Fq "WINE_VERSION='9.0~repack-4build3'" "$VEXROCK_WINE_GUEST_COMMAND" || fail "exact Wine package version was not pinned"
grep -Fq 'wine64=9.0~repack-4build3' "$VEXROCK_WINE_GUEST_COMMAND" || fail "wine64 package install missing"
grep -Fq 'wine64-preloader=9.0~repack-4build3' "$VEXROCK_WINE_GUEST_COMMAND" || fail "matching preloader package install missing"
grep -Fq 'dpkg-query -L wine64' "$VEXROCK_WINE_GUEST_COMMAND" || fail "Wine binary path was not verified from package contents"
grep -Fq 'wine64" --version' "$VEXROCK_WINE_GUEST_COMMAND" || fail "Wine loader version check missing"

if VEXROCK_WINE_CHROOT_EXIT=31 bash "$SCRIPT" >/dev/null 2>&1; then
  fail "guest package install failure was reported as success"
fi
if STEAM_COMPAT_DATA_PATH="$TMP/steam" bash "$SCRIPT" >/dev/null 2>&1; then
  fail "Steam compatibility environment was accepted"
fi

printf 'PASS: pinned x86-64 Wine guest installer delegates through the official FEX chroot wrapper.\n'
printf 'PASS: package failures and Steam compatibility contexts fail closed.\n'
