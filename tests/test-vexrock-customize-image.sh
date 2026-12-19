#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
HOOK="$ROOT/scripts/vexrock-customize-image.sh"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

TMP=$(mktemp -d)
trap 'rm -rf -- "$TMP"' EXIT
mkdir -p "$TMP/bin" "$TMP/rootfs"
cat > "$TMP/bin/dpkg" <<'DPKG'
#!/usr/bin/env bash
[[ "${1:-}" == --print-architecture ]] || exit 64
printf '%s\n' "${VEXROCK_TEST_ARCH:-arm64}"
DPKG
cat > "$TMP/bin/apt-get" <<'APT'
#!/usr/bin/env bash
printf 'apt-get %s\n' "$*" >> "$VEXROCK_APT_LOG"
APT
cat > "$TMP/bin/add-apt-repository" <<'PPA'
#!/usr/bin/env bash
printf 'add-apt-repository %s\n' "$*" >> "$VEXROCK_APT_LOG"
PPA
chmod 0755 "$TMP/bin/dpkg" "$TMP/bin/apt-get" "$TMP/bin/add-apt-repository"
export VEXROCK_ROOTFS="$TMP/rootfs"
export VEXROCK_APT_LOG="$TMP/apt.log"
export VEXROCK_DPKG="$TMP/bin/dpkg"
export VEXROCK_APT_GET="$TMP/bin/apt-get"
export PATH="$TMP/bin:$PATH"

bash "$HOOK" resolute rockchip-rk3588 orangepi5-plus yes
grep -Fq 'install -y --no-install-recommends binutils gamemode mesa-vulkan-drivers patchelf squashfs-tools sudo util-linux vulkan-tools vulkan-validationlayers xwayland' "$VEXROCK_APT_LOG" \
  || fail "expected Resolute ARM64 gaming diagnostics package set was not requested"
[[ -s "$TMP/rootfs/etc/vexrock/runtime-policy.conf" ]] || fail "VexRock runtime policy was not installed"
grep -Fq 'VEXROCK_FEX=installed-pinned-armv8.0-2612.1-1~r' "$TMP/rootfs/etc/vexrock/runtime-policy.conf" \
  || fail "the exact FEX ARM64 build was not recorded"
grep -Fq 'VEXROCK_FEX_WINE_MODULES=installed-2612.1-1~r' "$TMP/rootfs/etc/vexrock/runtime-policy.conf" \
  || fail "the pinned FEX ARM64EC/WoW64 modules were not recorded"
grep -Fq 'VEXROCK_ARM64EC_WINE=not-installed-experimental' "$TMP/rootfs/etc/vexrock/runtime-policy.conf" \
  || fail "the unqualified ARM64EC Wine build was misreported as installed"
grep -Fq 'VEXROCK_FEX_ROOTFS=per-user-setup-required-writable-ubuntu-24.04-x86-64' "$TMP/rootfs/etc/vexrock/runtime-policy.conf" \
  || fail "the missing x86-64 guest RootFS was not recorded"
grep -Fq 'add-apt-repository -y ppa:fex-emu/fex' "$VEXROCK_APT_LOG" \
  || fail "the official FEX PPA was not configured"
grep -Fq 'apt-get install -y --no-install-recommends fex-emu-armv8.0=2612.1-1~r fex-emu-wine=2612.1-1~r' "$VEXROCK_APT_LOG" \
  || fail "the exact FEX package versions were not requested"
[[ -x "$TMP/rootfs/usr/local/bin/vexrock-runtime-check" ]] || fail "runtime check utility was not installed"
grep -Fq 'vulkaninfo --summary' "$TMP/rootfs/usr/local/bin/vexrock-runtime-check" \
  || fail "runtime check does not probe Vulkan"
grep -Fq 'for tool in FEX FEXBash FEXLoader' "$TMP/rootfs/usr/local/bin/vexrock-runtime-check" \
  || fail "runtime check does not report FEX commands"
grep -Fq 'x86-64 guest RootFS' "$TMP/rootfs/usr/local/bin/vexrock-runtime-check" \
  || fail "runtime check does not report the guest RootFS state"
[[ -x "$TMP/rootfs/usr/local/bin/vexrock-setup-fex-rootfs" ]] \
  || fail "per-user FEX RootFS setup command was not installed"
cmp -s "$ROOT/scripts/vexrock-setup-fex-rootfs.sh" "$TMP/rootfs/usr/local/bin/vexrock-setup-fex-rootfs" \
  || fail "installed per-user FEX RootFS command differs from its tracked source"
grep -Fq 'vexrock-setup-fex-rootfs --status' "$TMP/rootfs/usr/local/bin/vexrock-runtime-check" \
  || fail "runtime checker does not report per-user guest provisioning status"
[[ -x "$TMP/rootfs/usr/local/bin/vexrock-fex-smoke" ]] \
  || fail "FEX guest smoke command was not installed"
cmp -s "$ROOT/scripts/vexrock-fex-smoke.sh" "$TMP/rootfs/usr/local/bin/vexrock-fex-smoke" \
  || fail "installed FEX guest smoke command differs from its tracked source"
[[ -x "$TMP/rootfs/usr/local/bin/vexrock-fex-guest-chroot" ]] \
  || fail "FEX guest chroot command was not installed"
cmp -s "$ROOT/scripts/vexrock-fex-guest-chroot.sh" "$TMP/rootfs/usr/local/bin/vexrock-fex-guest-chroot" \
  || fail "installed FEX guest chroot command differs from its tracked source"
[[ -x "$TMP/rootfs/usr/local/bin/vexrock-install-guest-wine" ]] \
  || fail "pinned guest Wine installer was not installed"
cmp -s "$ROOT/scripts/vexrock-install-guest-wine.sh" "$TMP/rootfs/usr/local/bin/vexrock-install-guest-wine" \
  || fail "installed guest Wine installer differs from its tracked source"
[[ -x "$TMP/rootfs/usr/local/bin/vexrock-wine-smoke" ]] \
  || fail "FEX guest Wine smoke command was not installed"
cmp -s "$ROOT/scripts/vexrock-wine-smoke.sh" "$TMP/rootfs/usr/local/bin/vexrock-wine-smoke" \
  || fail "installed Wine smoke command differs from its tracked source"
[[ -x "$TMP/rootfs/usr/local/bin/vexrock-windows-pe-smoke" ]] \
  || fail "Windows PE smoke command was not installed"
cmp -s "$ROOT/scripts/vexrock-windows-pe-smoke.sh" "$TMP/rootfs/usr/local/bin/vexrock-windows-pe-smoke" \
  || fail "installed Windows PE smoke command differs from its tracked source"
grep -Fq 'vexrock-fex-guest-chroot --status' "$TMP/rootfs/usr/local/bin/vexrock-runtime-check" \
  || fail "runtime checker does not report package-management chroot readiness"

: > "$TMP/apt.log"
if bash "$HOOK" noble rockchip-rk3588 orangepi5-plus yes >/dev/null 2>&1; then
  fail "unsupported Ubuntu release was accepted"
fi
[[ ! -s "$TMP/apt.log" ]] || fail "package installation started before release validation"

if bash "$HOOK" resolute rockchip-rk3588 orangepi5p yes >/dev/null 2>&1; then
  fail "wrong board was accepted"
fi

if bash "$HOOK" resolute rockchip-rk3588 orangepi5-plus no >/dev/null 2>&1; then
  fail "non-desktop profile was accepted"
fi

export VEXROCK_TEST_ARCH=amd64
if bash "$HOOK" resolute rockchip-rk3588 orangepi5-plus yes >/dev/null 2>&1; then
  fail "non-ARM64 target rootfs was accepted"
fi

printf 'PASS: VexRock customizer is target-guarded, installs the pinned Ubuntu package set, and exposes a read-only Vulkan runtime check.\n'
printf 'PASS: FEX host packages are pinned to the verified Resolute ARM64 PPA version; per-user x86-64 guest provisioning is separately tested; Windows Wine/Proton and VKD3D-Proton remain unqualified.\n'
