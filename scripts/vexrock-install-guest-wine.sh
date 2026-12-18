#!/usr/bin/env bash
# Install pinned x86-64 Wine into this user's writable FEX Ubuntu guest.
set -euo pipefail

fail() {
  printf '[vexrock-wine] ERROR: %s\n' "$*" >&2
  exit 1
}
log() {
  printf '[vexrock-wine] %s\n' "$*"
}

[[ "$(id -u)" -ne 0 ]] || fail "run as the gaming user, not root."
[[ -z "${STEAM_COMPAT_DATA_PATH:-}" && -z "${STEAM_COMPAT_SHADER_PATH:-}" ]] \
  || fail "run from the normal desktop session, outside a Steam compatibility environment."

CHROOT=${VEXROCK_FEX_CHROOT:-vexrock-fex-guest-chroot}
command -v "$CHROOT" >/dev/null 2>&1 || fail "vexrock-fex-guest-chroot is missing."
"$CHROOT" --check || fail "the writable x86-64 FEX guest is not ready."

# Ubuntu Noble's official amd64 Wine standard-suite and 64-bit loader version.
# This is a baseline Wine runtime for the FEX x86-64 guest, not Proton and not
# the ARM64EC/WoW64 DLL package installed on the host.
WINE_VERSION="9.0~repack-4build3"
GUEST_COMMAND=$(cat <<'GUEST'
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
WINE_VERSION='9.0~repack-4build3'
apt-get update
apt-get install -y --no-install-recommends \
  "wine=$WINE_VERSION" \
  "wine64=$WINE_VERSION" \
  "wine64-preloader=$WINE_VERSION"

wine_binary=$(dpkg-query -L wine64 | awk '$0 == "/usr/lib/wine/wine64" {print; exit}')
[[ -n "$wine_binary" && -x "$wine_binary" ]] || {
  echo "wine64 package installed but /usr/lib/wine/wine64 is missing" >&2
  exit 1
}
wine_command=$(command -v wine-stable || true)
[[ -n "$wine_command" && -x "$wine_command" ]] || {
  echo "Wine standard suite is missing wine-stable" >&2
  exit 1
}
wineboot_binary=$(command -v wineboot-stable || true)
[[ -n "$wineboot_binary" && -x "$wineboot_binary" ]] || {
  echo "Wine standard suite is missing wineboot-stable" >&2
  exit 1
}
wine_output=$("$wine_command" --version 2>&1) || {
  echo "the packaged Wine command wrapper failed to start" >&2
  exit 1
}
wine_version=$(grep -Eo 'wine-9\.[0-9]+' <<< "$wine_output" | tail -n 1)
[[ -n "$wine_version" ]] || {
  echo "unexpected Wine version output: $wine_output" >&2
  exit 1
}
printf 'WINE_COMMAND=%s\n' "$wine_command"
printf 'WINEBOOT_BINARY=%s\n' "$wineboot_binary"
printf 'WINE_GUEST_VERSION=%s\n' "$wine_version"
GUEST
)

log "Installing Ubuntu Noble amd64 Wine standard suite and wine64 loader $WINE_VERSION inside the guest."
"$CHROOT" --command "$GUEST_COMMAND"
log "PASS: the guest package command completed and its wine64 loader reported a version."
log "This does not install Proton, VKD3D-Proton, Steam, or qualify any Windows application."
