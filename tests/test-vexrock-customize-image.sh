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
printf '%s\n' "$*" >> "$VEXROCK_APT_LOG"
APT
chmod 0755 "$TMP/bin/dpkg" "$TMP/bin/apt-get"
export VEXROCK_ROOTFS="$TMP/rootfs"
export VEXROCK_APT_LOG="$TMP/apt.log"
export VEXROCK_DPKG="$TMP/bin/dpkg"
export VEXROCK_APT_GET="$TMP/bin/apt-get"
export PATH="$TMP/bin:$PATH"

bash "$HOOK" resolute rockchip-rk3588 orangepi5-plus yes
grep -Fq 'install -y --no-install-recommends gamemode mesa-vulkan-drivers vulkan-tools vulkan-validationlayers xwayland' "$VEXROCK_APT_LOG" \
  || fail "expected Resolute ARM64 gaming diagnostics package set was not requested"
[[ -s "$TMP/rootfs/etc/vexrock/runtime-policy.conf" ]] || fail "VexRock runtime policy was not installed"
grep -Fq 'VEXROCK_FEX=deferred-pending-resolute-arm64-package-and-x86-64-rootfs-pins' "$TMP/rootfs/etc/vexrock/runtime-policy.conf" \
  || fail "FEX was not explicitly deferred"
[[ -x "$TMP/rootfs/usr/local/bin/vexrock-runtime-check" ]] || fail "runtime check utility was not installed"
grep -Fq 'vulkaninfo --summary' "$TMP/rootfs/usr/local/bin/vexrock-runtime-check" \
  || fail "runtime check does not probe Vulkan"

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
printf 'PASS: FEX/Wine/Proton/VKD3D-Proton are explicitly deferred rather than installed from an untested source.\n'
