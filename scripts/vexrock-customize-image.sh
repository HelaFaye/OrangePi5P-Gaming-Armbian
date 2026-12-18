#!/usr/bin/env bash
# VexRock downstream user-space layer. mi50-arm owns the kernel/driver/ROCm base.
set -euo pipefail

RELEASE=${1:-}
LINUXFAMILY=${2:-}
BOARD=${3:-}
BUILD_DESKTOP=${4:-}
ROOTFS=${VEXROCK_ROOTFS:-/}
APT_GET=${VEXROCK_APT_GET:-apt-get}
DPKG=${VEXROCK_DPKG:-dpkg}

fail() {
  printf '[vexrock] ERROR: %s\n' "$*" >&2
  exit 1
}

log() {
  printf '[vexrock] %s\n' "$*"
}

if [[ -z ${VEXROCK_ROOTFS:-} && "$EUID" -ne 0 ]]; then
  fail "must run as root inside the Armbian target-rootfs chroot"
fi
[[ -d "$ROOTFS" ]] || fail "target rootfs does not exist: $ROOTFS"
[[ "$RELEASE" == "resolute" ]] || fail "this VexRock profile targets Ubuntu Resolute (got: $RELEASE)"
[[ "$BOARD" == "orangepi5-plus" ]] || fail "unexpected board argument: $BOARD"
[[ "$BUILD_DESKTOP" == "yes" ]] || fail "VexRock gaming profile requires BUILD_DESKTOP=yes"

target_arch=$("$DPKG" --print-architecture) || fail "could not query target dpkg architecture"
[[ "$target_arch" == "arm64" ]] || fail "target rootfs must be arm64 (got: $target_arch)"

# Install only Ubuntu packages with published Resolute ARM64 builds.
# The shared mi50-arm customizer has already installed the kernel/AMDGPU/KFD
# and ROCm foundation before this downstream hook runs.
packages=(
  gamemode
  mesa-vulkan-drivers
  vulkan-tools
  vulkan-validationlayers
  xwayland
)
log "Installing Resolute ARM64 gaming diagnostics and user-space prerequisites."
DEBIAN_FRONTEND=noninteractive "$APT_GET" install -y --no-install-recommends "${packages[@]}"

# The live FEX PPA Resolute/binary-arm64 index was inspected on 2026-12-18.
# Pin the conservative ARMv8.0 host build: it is compatible with the RK3588
# Cortex-A76 baseline and avoids assuming optional ARMv8.2 feature flags.
# Deliberately omit binfmt packages here because they conflict with
# qemu-user-static on some systems; VIctory can be launched explicitly via FEX.
FEX_VERSION="2612.1-1~r"
log "Adding the official FEX PPA and installing the exact indexed ARM64 build $FEX_VERSION."
DEBIAN_FRONTEND=noninteractive "$APT_GET" install -y --no-install-recommends software-properties-common
add-apt-repository -y ppa:fex-emu/fex
DEBIAN_FRONTEND=noninteractive "$APT_GET" update
DEBIAN_FRONTEND=noninteractive "$APT_GET" install -y --no-install-recommends \
  "fex-emu-armv8.0=$FEX_VERSION" \
  "fex-emu-wine=$FEX_VERSION"

install -d -m 0755 "$ROOTFS/etc/vexrock" "$ROOTFS/usr/local/bin"
cat > "$ROOTFS/etc/vexrock/runtime-policy.conf" <<'POLICY'
# VexRock downstream gaming-runtime policy.
VEXROCK_PROFILE=gaming-desktop
VEXROCK_HOST_ARCH=arm64
VEXROCK_HOST_RELEASE=resolute
VEXROCK_VULKAN_DIAGNOSTICS=installed
VEXROCK_GAMEMODE=installed
VEXROCK_FEX=installed-pinned-armv8.0-2612.1-1~r
VEXROCK_FEX_ROOTFS=not-installed-pending-pinned-x86-64-guest
VEXROCK_WINE_PROTON=not-installed
VEXROCK_VKD3D_PROTON=not-installed
VEXROCK_GAME_PAYLOAD=local-user-provisioning-only
POLICY

cat > "$ROOTFS/usr/local/bin/vexrock-runtime-check" <<'CHECK'
#!/usr/bin/env bash
set -u

printf '%s\n' 'VexRock runtime capability report'
printf 'Host: '
. /etc/os-release
printf '%s (%s)\n' "${PRETTY_NAME:-unknown}" "${VERSION_CODENAME:-unknown}"
printf 'Architecture: '
dpkg --print-architecture
printf '\nRuntime policy:\n'
if [ -r /etc/vexrock/runtime-policy.conf ]; then
  # shellcheck source=/dev/null
  . /etc/vexrock/runtime-policy.conf
  printf '  FEX host: %s\n' "${VEXROCK_FEX:-unknown}"
  printf '  x86-64 guest RootFS: %s\n' "${VEXROCK_FEX_ROOTFS:-unknown}"
else
  printf '  MISSING  /etc/vexrock/runtime-policy.conf\n'
fi

printf '\nTool availability:\n'
for tool in FEX FEXBash FEXLoader wine wine64 gamemoderun vulkaninfo; do
  if command -v "$tool" >/dev/null 2>&1; then
    printf '  PRESENT  %s\n' "$tool"
  else
    printf '  MISSING  %s\n' "$tool"
  fi
done

printf '\nVulkan device/driver summary:\n'
if command -v vulkaninfo >/dev/null 2>&1; then
  vulkaninfo --summary
  result=$?
  if [ "$result" -ne 0 ]; then
    printf 'ERROR: Vulkan enumeration failed with exit code %s\n' "$result" >&2
    exit "$result"
  fi
else
  printf 'ERROR: vulkaninfo is not installed\n' >&2
  exit 1
fi

printf '\nThis report does not validate mesh shaders, VKD3D-Proton feature limits, KFD/HIP execution, or game compatibility.\n'
CHECK
chmod 0755 "$ROOTFS/usr/local/bin/vexrock-runtime-check"

log "Installed VexRock diagnostic layer for release=$RELEASE family=$LINUXFAMILY board=$BOARD desktop=$BUILD_DESKTOP."
log "Installed the pinned FEX ARM64 host runtime; the x86-64 guest RootFS, Wine/Proton and VKD3D-Proton remain pending separate qualification."
