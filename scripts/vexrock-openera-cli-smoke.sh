#!/usr/bin/env bash
# Launch only OpenEra's CLI help under the x86-64 FEX guest and a fresh Wine prefix.
set -euo pipefail

fail() {
  printf '[vexrock-openera-smoke] ERROR: %s\n' "$*" >&2
  exit 1
}
log() {
  printf '[vexrock-openera-smoke] %s\n' "$*"
}

FEXBASH=${VEXROCK_FEXBASH:-FEXBash}
command -v "$FEXBASH" >/dev/null 2>&1 || fail "FEXBash is missing."

GUEST_COMMAND=$(cat <<'GUEST'
set -eu
guest_arch=$(uname -m)
[ "$guest_arch" = x86_64 ] || {
  echo "unexpected guest architecture: $guest_arch" >&2
  exit 61
}

cd /tmp/vexrock-openera
[ -f ./openera.exe ] || {
  echo "OpenEra CLI executable is missing from the staged guest directory" >&2
  exit 62
}

wine_command=$(command -v wine-stable || true)
[ -n "$wine_command" ] && [ -x "$wine_command" ] || {
  echo "the packaged Wine command wrapper (wine-stable) is missing" >&2
  exit 63
}
wineboot_command=$(command -v wineboot-stable || true)
[ -n "$wineboot_command" ] && [ -x "$wineboot_command" ] || {
  echo "the packaged Wine prefix initializer (wineboot-stable) is missing" >&2
  exit 64
}
wine_server=$(command -v wineserver-stable || true)
[ -n "$wine_server" ] && [ -x "$wine_server" ] || {
  echo "the packaged Wine server wrapper (wineserver-stable) is missing" >&2
  exit 65
}

wine_output=$("$wine_command" --version 2>&1) || {
  echo "wine-stable could not report its version" >&2
  exit 66
}
wine_version=$(printf '%s\\n' "$wine_output" | grep -Eo 'wine-9\\.[0-9]+' | tail -n 1)
[ -n "$wine_version" ] || {
  echo "unexpected Wine version output: $wine_output" >&2
  exit 67
}

wine_prefix=$(mktemp -d /tmp/vexrock-openera-wine.XXXXXX)
preserve_prefix=0
cleanup() {
  status=$?
  "$wine_server" -k >/dev/null 2>&1 || true
  if [ "$preserve_prefix" -eq 1 ] || [ "$status" -ne 0 ]; then
    printf 'WINE_PREFIX_PRESERVED=%s\\n' "$wine_prefix" >&2
  else
    rm -rf -- "$wine_prefix"
  fi
  return "$status"
}
trap cleanup EXIT

export WINEPREFIX="$wine_prefix"
export WINEARCH=win64
export WINEDEBUG=-all
"$wineboot_command" --init > "$wine_prefix/wineboot.log" 2>&1 || {
  preserve_prefix=1
  echo "Wine could not initialize the fresh 64-bit prefix" >&2
  tail -n 80 "$wine_prefix/wineboot.log" >&2 || true
  exit 68
}

output=$("$wine_command" ./openera.exe --help 2>&1) || {
  printf '%s\n' "$output" >&2
  exit 69
}
printf '%s\\n' "$output" | grep -Fq 'Usage:' || {
  echo "OpenEra CLI help banner is missing" >&2
  printf '%s\n' "$output" >&2
  exit 70
}
printf '%s\\n' "$output" | grep -Fq 'openera run <title folder>' || {
  echo "OpenEra run usage line is missing" >&2
  printf '%s\n' "$output" >&2
  exit 71
}

printf 'FEX_GUEST_ARCH=%s\n' "$guest_arch"
printf 'WINE_GUEST_VERSION=%s\n' "$wine_version"
printf 'OPENERA_CLI_HELP=passed\n'
GUEST
)

log "Launching only openera.exe --help through wine-stable inside FEX."
output=$("$FEXBASH" -c "$GUEST_COMMAND" 2>&1) || fail "OpenEra CLI did not start under FEX + Wine: $output"
printf '%s\n' "$output"
grep -Fqx 'FEX_GUEST_ARCH=x86_64' <<< "$output" || fail "FEX guest did not report x86_64."
grep -Eq '^WINE_GUEST_VERSION=wine-9\.' <<< "$output" || fail "Wine 9.x version marker is missing."
grep -Fqx 'OPENERA_CLI_HELP=passed' <<< "$output" || fail "OpenEra CLI help smoke marker is missing."
log "PASS: OpenEra CLI help ran under the x86-64 FEX guest using a fresh initialized Wine prefix."
log "This does not launch a game title or validate GameCore, Direct3D 12, VKD3D-Proton, or GTA VI."
