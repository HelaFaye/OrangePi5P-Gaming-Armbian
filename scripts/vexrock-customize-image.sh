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
  squashfs-tools
  vulkan-tools
  vulkan-validationlayers
  xwayland
)
log "Installing Resolute ARM64 gaming diagnostics and user-space prerequisites."
DEBIAN_FRONTEND=noninteractive "$APT_GET" install -y --no-install-recommends "${packages[@]}"

# The live FEX PPA Resolute/binary-arm64 index was inspected on 2026-12-17.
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
VEXROCK_FEX_ROOTFS=per-user-setup-required-writable-ubuntu-24.04-x86-64
VEXROCK_WINE_PROTON=not-installed
VEXROCK_VKD3D_PROTON=not-installed
VEXROCK_GAME_PAYLOAD=local-user-provisioning-only
POLICY

cat > "$ROOTFS/usr/local/bin/vexrock-setup-fex-rootfs" <<'SETUP'
#!/usr/bin/env bash
# Provision a pinned, writable x86-64 FEX guest for the invoking user.
set -euo pipefail
umask 077

fail() {
  printf '[vexrock-fex] ERROR: %s\n' "$*" >&2
  exit 1
}
log() {
  printf '[vexrock-fex] %s\n' "$*"
}

MODE=setup
case "${1:-}" in
  "") ;;
  --check) MODE=check ;;
  --status) MODE=status ;;
  -h|--help)
    cat <<'USAGE'
Usage: vexrock-setup-fex-rootfs [--check|--status]

Run as the gaming user, not root. This downloads the catalogued Ubuntu 24.04
x86-64 SquashFS guest, verifies the official FEX XXH3-64 hash, extracts it
into a writable per-user RootFS directory, and selects that directory in
this user's FEX Config.json without discarding other settings.

--check  Recompute the archive hash and verify the extracted guest/config.
--status Check only that the extracted guest exists and is selected (fast).
USAGE
    exit 0
    ;;
  *) fail "unknown argument: $1" ;;
esac

[[ "$(id -u)" -ne 0 ]] || fail "run this command as the gaming user; do not use sudo."
[[ -n "${HOME:-}" && -d "$HOME" ]] || fail "HOME is unset or does not exist."
[[ -w "$HOME" ]] || fail "the invoking user cannot write to HOME=$HOME."
[[ -z "${STEAM_COMPAT_DATA_PATH:-}" && -z "${STEAM_COMPAT_SHADER_PATH:-}" ]] \
  || fail "run this setup command from the normal desktop session, outside a Steam compatibility environment."

FETCHER=${VEXROCK_FEX_HASHER:-FEXRootFSFetcher}
CURL=${VEXROCK_CURL:-curl}
PYTHON=${VEXROCK_PYTHON:-python3}
UNSQUASHFS=${VEXROCK_UNSQUASHFS:-unsquashfs}
command -v "$FETCHER" >/dev/null 2>&1 || fail "FEXRootFSFetcher is missing; install the VexRock FEX host package first."
command -v "$PYTHON" >/dev/null 2>&1 || fail "python3 is required to update the per-user FEX configuration."

# Match FEX's ordinary non-Steam data/config directory precedence.
if [[ -d "$HOME/.fex-emu" ]]; then
  FEX_DATA_DIR="$HOME/.fex-emu"
elif [[ -n "${FEX_APP_DATA_LOCATION:-}" ]]; then
  FEX_DATA_DIR=$FEX_APP_DATA_LOCATION
else
  XDG_DATA_HOME=${XDG_DATA_HOME:-"$HOME/.local/share"}
  [[ "$XDG_DATA_HOME" == /* ]] || fail "XDG_DATA_HOME must be an absolute path."
  FEX_DATA_DIR="$XDG_DATA_HOME/fex-emu"
fi

if [[ -n "${FEX_APP_CONFIG_LOCATION:-}" ]]; then
  [[ "$FEX_APP_CONFIG_LOCATION" == /* ]] || fail "relative FEX_APP_CONFIG_LOCATION is unsupported by this setup command."
  FEX_CONFIG_DIR=$FEX_APP_CONFIG_LOCATION
elif [[ -d "$HOME/.fex-emu" ]]; then
  FEX_CONFIG_DIR="$HOME/.fex-emu"
else
  XDG_CONFIG_HOME=${XDG_CONFIG_HOME:-"$HOME/.config"}
  [[ "$XDG_CONFIG_HOME" == /* ]] || fail "XDG_CONFIG_HOME must be an absolute path."
  FEX_CONFIG_DIR="$XDG_CONFIG_HOME/fex-emu"
fi

ROOTFS_DIR="$FEX_DATA_DIR/RootFS"
ROOTFS_NAME="Ubuntu_24_04"
ROOTFS_GUEST_DIR="$ROOTFS_DIR/$ROOTFS_NAME"
ROOTFS_ARCHIVE_NAME="Ubuntu_24_04.sqsh"
ROOTFS_ARCHIVE="$ROOTFS_DIR/$ROOTFS_ARCHIVE_NAME"
ROOTFS_URL="https://rootfs.fex-emu.gg/Ubuntu_24_04/2026-08-11/Ubuntu_24_04.sqsh"
# Official FEX RootFS_links.json XXH3-64 hash for Ubuntu_24_04.sqsh.
EXPECTED_HASH="3517e0e5ea25a473"
CONFIG_FILE="$FEX_CONFIG_DIR/Config.json"

actual_hash() {
  local file=$1 output actual
  output=$("$FETCHER" "$file" 2>&1) || fail "FEXRootFSFetcher could not hash $file: $output"
  actual=$(printf '%s\n' "$output" | sed -nE 's/^.* has hash: ([[:xdigit:]]+)$/\1/p' | tail -n 1)
  [[ "$actual" =~ ^[[:xdigit:]]+$ ]] || fail "could not parse FEXRootFSFetcher hash output: $output"
  "$PYTHON" - "$actual" "$EXPECTED_HASH" <<'PY'
import sys
actual, expected = (int(value, 16) for value in sys.argv[1:3])
raise SystemExit(0 if actual == expected else 1)
PY
}

guest_valid() {
  local guest=$1
  [[ -d "$guest" && ! -L "$guest" ]] || return 1
  [[ -x "$guest/bin/bash" && -s "$guest/etc/os-release" ]] || return 1
  grep -Eq '^ID="?ubuntu"?$' "$guest/etc/os-release" || return 1
  grep -Eq '^VERSION_ID="?24\.04"?$' "$guest/etc/os-release" || return 1
}

config_matches() {
  "$PYTHON" - "$CONFIG_FILE" "$ROOTFS_NAME" <<'PY'
import json
import sys
path, expected = sys.argv[1:3]
try:
    with open(path, "r", encoding="utf-8") as handle:
        data = json.load(handle)
except (OSError, json.JSONDecodeError):
    raise SystemExit(1)
raise SystemExit(0 if isinstance(data, dict)
                 and isinstance(data.get("Config"), dict)
                 and data["Config"].get("RootFS") == expected else 1)
PY
}

write_config() {
  "$PYTHON" - "$CONFIG_FILE" "$ROOTFS_NAME" <<'PY'
import json
import os
import stat
import sys
import tempfile

path, rootfs_name = sys.argv[1:3]
directory = os.path.dirname(path)
os.makedirs(directory, mode=0o700, exist_ok=True)
document = {}
old_mode = 0o600
if os.path.exists(path):
    old_mode = stat.S_IMODE(os.stat(path).st_mode)
    try:
        with open(path, "r", encoding="utf-8") as handle:
            document = json.load(handle)
    except json.JSONDecodeError as error:
        raise SystemExit(f"refusing to overwrite malformed FEX config {path}: {error}")
    if not isinstance(document, dict):
        raise SystemExit(f"refusing to overwrite non-object FEX config {path}")
config = document.setdefault("Config", {})
if not isinstance(config, dict):
    raise SystemExit(f"refusing to overwrite malformed Config object in {path}")
config["RootFS"] = rootfs_name
fd, temporary = tempfile.mkstemp(prefix=".Config.json.", dir=directory)
try:
    with os.fdopen(fd, "w", encoding="utf-8") as handle:
        json.dump(document, handle, indent=2, sort_keys=True)
        handle.write("\n")
    os.chmod(temporary, old_mode)
    os.replace(temporary, path)
except Exception:
    try:
        os.unlink(temporary)
    except FileNotFoundError:
        pass
    raise
PY
}

mkdir -p -- "$ROOTFS_DIR"
[[ -d "$ROOTFS_DIR" && ! -L "$ROOTFS_DIR" && -O "$ROOTFS_DIR" ]] \
  || fail "FEX RootFS directory must be a real directory owned by this user: $ROOTFS_DIR"

# Keep the compressed archive so future --check runs can revalidate its hash.
if [[ -e "$ROOTFS_ARCHIVE" || -L "$ROOTFS_ARCHIVE" ]]; then
  [[ -f "$ROOTFS_ARCHIVE" && ! -L "$ROOTFS_ARCHIVE" ]] || fail "existing RootFS archive path is not a regular file: $ROOTFS_ARCHIVE"
  if [[ "$MODE" != status ]]; then
    actual_hash "$ROOTFS_ARCHIVE" || fail "existing RootFS archive does not match the pinned FEX catalog hash. It was left untouched: $ROOTFS_ARCHIVE"
  fi
else
  [[ "$MODE" != check && "$MODE" != status ]] || fail "RootFS archive is not installed for this user: $ROOTFS_ARCHIVE"
  command -v "$CURL" >/dev/null 2>&1 || fail "curl is required to download the guest RootFS."
  download_tmp=$(mktemp "$ROOTFS_DIR/.Ubuntu_24_04.sqsh.part.XXXXXX")
  cleanup_download() { rm -f -- "$download_tmp"; }
  trap cleanup_download EXIT
  log "Downloading the official Ubuntu 24.04 x86-64 FEX RootFS."
  "$CURL" --fail --location --show-error --retry 3 --retry-delay 2 \
    --connect-timeout 30 --output "$download_tmp" "$ROOTFS_URL"
  actual_hash "$download_tmp" || fail "downloaded RootFS failed the pinned FEX XXH3-64 hash check; it was not installed."
  chmod 0644 "$download_tmp"
  mv -- "$download_tmp" "$ROOTFS_ARCHIVE"
  trap - EXIT
  log "Downloaded and hash-verified $ROOTFS_ARCHIVE."
fi

# A compressed .sqsh is read-only. Extract it so the guest can later receive
# x86-64 Wine/Proton packages using apt inside the guest.
if [[ -e "$ROOTFS_GUEST_DIR" || -L "$ROOTFS_GUEST_DIR" ]]; then
  guest_valid "$ROOTFS_GUEST_DIR" || fail "existing guest directory is not a valid Ubuntu 24.04 rootfs; it was left untouched: $ROOTFS_GUEST_DIR"
else
  [[ "$MODE" == setup ]] || fail "extracted guest directory is missing: $ROOTFS_GUEST_DIR"
  command -v "$UNSQUASHFS" >/dev/null 2>&1 || fail "unsquashfs is required; install squashfs-tools first."
  extract_tmp=$(mktemp -d "$ROOTFS_DIR/.Ubuntu_24_04.extract.XXXXXX")
  cleanup_extract() { rm -rf -- "$extract_tmp"; }
  trap cleanup_extract EXIT
  log "Extracting the verified SquashFS into a writable per-user guest directory."
  "$UNSQUASHFS" -f -d "$extract_tmp" "$ROOTFS_ARCHIVE"
  guest_valid "$extract_tmp" || fail "extracted filesystem does not look like Ubuntu 24.04; staging directory will be removed."
  mv -- "$extract_tmp" "$ROOTFS_GUEST_DIR"
  trap - EXIT
  log "Installed writable guest RootFS at $ROOTFS_GUEST_DIR."
fi

if [[ "$MODE" == status ]]; then
  config_matches || fail "FEX Config.json does not select $ROOTFS_NAME for this user."
  log "PASS: writable $ROOTFS_NAME guest is present and selected; run --check for full archive hash verification."
  exit 0
fi

if [[ "$MODE" == check ]]; then
  config_matches || fail "FEX Config.json does not select $ROOTFS_NAME for this user."
  log "PASS: archive hash-verified and writable $ROOTFS_NAME guest/config are present."
  exit 0
fi

write_config
config_matches || fail "failed to select writable guest $ROOTFS_NAME in $CONFIG_FILE"
log "PASS: archive hash-verified and writable $ROOTFS_NAME guest is selected in $CONFIG_FILE."
log "FEX guest data: $FEX_DATA_DIR"
log "Use this directory for installing x86-64 guest packages; host packages remain on ARM64."
SETUP
chmod 0755 "$ROOTFS/usr/local/bin/vexrock-setup-fex-rootfs"

cat > "$ROOTFS/usr/local/bin/vexrock-fex-smoke" <<'SMOKE'
#!/usr/bin/env bash
# Run a tiny x86-64 guest command through FEXBash. Run as the gaming user.
set -euo pipefail

fail() {
  printf '[vexrock-fex-smoke] ERROR: %s\n' "$*" >&2
  exit 1
}

[[ "$(id -u)" -ne 0 ]] || fail "run as the gaming user, not root."
[[ -z "${STEAM_COMPAT_DATA_PATH:-}" && -z "${STEAM_COMPAT_SHADER_PATH:-}" ]] \
  || fail "run outside a Steam compatibility environment."

SETUP=${VEXROCK_FEX_SETUP:-vexrock-setup-fex-rootfs}
FEXBASH=${VEXROCK_FEXBASH:-FEXBash}
command -v "$SETUP" >/dev/null 2>&1 || fail "VexRock FEX RootFS setup command is missing."
command -v "$FEXBASH" >/dev/null 2>&1 || fail "FEXBash is missing; install the pinned FEX host package."
"$SETUP" --check || fail "the per-user writable FEX guest is not ready or failed integrity verification."

output=$("$FEXBASH" -c 'test -x /bin/bash && test "$(uname -m)" = x86_64 && printf "FEX_GUEST_ARCH=%s\n" "$(uname -m)")' 2>&1) \
  || fail "FEXBash could not execute the x86-64 guest shell: $output"
printf '%s\n' "$output"
grep -Fqx 'FEX_GUEST_ARCH=x86_64' <<< "$output" \
  || fail "the guest did not report x86_64; this is not a successful translation test."
printf '[vexrock-fex-smoke] PASS: FEX executed a command in the x86-64 guest.\n'
SMOKE
chmod 0755 "$ROOTFS/usr/local/bin/vexrock-fex-smoke"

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
for tool in FEX FEXBash FEXLoader FEXRootFSFetcher vexrock-setup-fex-rootfs wine wine64 gamemoderun vulkaninfo; do
  if command -v "$tool" >/dev/null 2>&1; then
    printf '  PRESENT  %s\n' "$tool"
  else
    printf '  MISSING  %s\n' "$tool"
  fi
done

printf '\nFEX guest RootFS status:\n'
if command -v vexrock-setup-fex-rootfs >/dev/null 2>&1 && vexrock-setup-fex-rootfs --status; then
  printf '  READY  per-user Ubuntu 24.04 x86-64 guest\n'
else
  printf '  ACTION  run vexrock-setup-fex-rootfs as the gaming user\n'
fi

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
log "Installed the pinned FEX ARM64 host runtime and per-user RootFS provisioning command; Windows Wine/Proton and VKD3D-Proton remain pending separate qualification."
