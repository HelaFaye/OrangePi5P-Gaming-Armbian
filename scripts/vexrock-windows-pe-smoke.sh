#!/usr/bin/env bash
# Verify Wine loads and executes its built-in x86-64 Windows cmd.exe PE.
set -euo pipefail

fail() {
  printf '[vexrock-pe-smoke] ERROR: %s\n' "$*" >&2
  exit 1
}
log() {
  printf '[vexrock-pe-smoke] %s\n' "$*"
}

[[ "$(id -u)" -ne 0 ]] || fail "run as the gaming user, not root."
[[ -z "${STEAM_COMPAT_DATA_PATH:-}" && -z "${STEAM_COMPAT_SHADER_PATH:-}" ]] \
  || fail "run from the normal desktop session, outside a Steam compatibility environment."

SETUP=${VEXROCK_FEX_SETUP:-vexrock-setup-fex-rootfs}
FEXBASH=${VEXROCK_FEXBASH:-FEXBash}
command -v "$SETUP" >/dev/null 2>&1 || fail "the per-user FEX RootFS setup command is missing."
command -v "$FEXBASH" >/dev/null 2>&1 || fail "FEXBash is missing."
"$SETUP" --check || fail "the user's FEX archive/guest failed its integrity check."

GUEST_COMMAND=$(cat <<'GUEST'
set -eu
guest_arch=$(uname -m)
[ "$guest_arch" = x86_64 ] || {
  echo "unexpected guest architecture: $guest_arch" >&2
  exit 51
}
wine_binary=$(dpkg-query -L wine64 | awk '$0 == "/usr/lib/wine/wine64" {print; exit}')
[ -n "$wine_binary" ] && [ -x "$wine_binary" ] || {
  echo "the pinned wine64 loader is not installed in the guest" >&2
  exit 52
}
wine_version=$("$wine_binary" --version 2>&1)
case "$wine_version" in
  wine-9.*) ;;
  *) echo "unexpected Wine version output: $wine_version" >&2; exit 53 ;;
esac

wineboot_binary=$(command -v wineboot-stable || true)
[ -n "$wineboot_binary" ] && [ -x "$wineboot_binary" ] || {
  echo "the pinned Wine standard suite did not install wineboot-stable" >&2
  exit 56
}

wine_prefix=$(mktemp -d /tmp/vexrock-wine-pe.XXXXXX)
cleanup() {
  "$wine_binary" wineserver -k >/dev/null 2>&1 || true
  rm -rf -- "$wine_prefix"
}
trap cleanup EXIT

# wine64 --version does not initialise a prefix. Invoke the Ubuntu Wine
# standard-suite wineboot wrapper explicitly before asking the PE loader to
# start cmd.exe; otherwise an empty prefix can fail to provide kernel32.dll.
WINEPREFIX="$wine_prefix" WINEDEBUG=-all "$wineboot_binary" --init

# Wine's built-in cmd.exe is a Windows PE shipped by Wine; invoking "ver"
# exercises its x86-64 Windows loader without a user-supplied executable.
cmd_output=$(WINEPREFIX="$wine_prefix" WINEDEBUG=-all "$wine_binary" cmd /c ver 2>&1) || {
  printf '%s\n' "$cmd_output" >&2
  exit 54
}
case "$cmd_output" in
  *Microsoft Windows*) ;;
  *) echo "Wine cmd.exe did not return a Windows version banner: $cmd_output" >&2; exit 55 ;;
esac

printf 'FEX_GUEST_ARCH=%s\n' "$guest_arch"
printf 'WINE_GUEST_VERSION=%s\n' "$wine_version"
printf 'WINDOWS_PE_BANNER=%s\n' "$cmd_output"
GUEST
)

log "Executing Wine's built-in x86-64 Windows cmd.exe under FEX."
output=$("$FEXBASH" -c "$GUEST_COMMAND" 2>&1) || fail "Wine could not execute its built-in Windows PE: $output"
printf '%s\n' "$output"
grep -Fqx 'FEX_GUEST_ARCH=x86_64' <<< "$output" || fail "FEX guest did not report x86_64."
grep -Eq '^WINE_GUEST_VERSION=wine-9\.' <<< "$output" || fail "Wine 9.x version marker is missing."
grep -Eq '^WINDOWS_PE_BANNER=.*Microsoft Windows' <<< "$output" || fail "Windows PE version banner is missing."
log "PASS: Wine executed its built-in Windows cmd.exe PE under FEX."
log "This does not test Direct3D 12, VKD3D-Proton, game launch, or GTA VI."
