#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
validator="$repo_root/scripts/validate-armbian-board-config.sh"
tmp_dir="$(mktemp -d)"
trap 'rm -rf -- "$tmp_dir"' EXIT

valid_config="$tmp_dir/orangepi5-plus.conf"
cat >"$valid_config" <<'EOF'
BOARD_NAME="Orange Pi 5+"
BOARD_VENDOR="xunlong"
BOARDFAMILY="rockchip-rk3588"
KERNEL_TARGET="current,edge,vendor"
BOOT_FDT_FILE="rockchip/rk3588-orangepi-5-plus.dtb"
EOF

bash "$validator" "$valid_config"

invalid_config="$tmp_dir/invalid.conf"
sed 's/rockchip-rk3588/other-family/' "$valid_config" >"$invalid_config"
if bash "$validator" "$invalid_config" >/dev/null 2>&1; then
  printf 'ERROR: validator accepted an incorrect board family.\n' >&2
  exit 1
fi

sed 's/current,edge,vendor/current,edge/' "$valid_config" >"$invalid_config"
if bash "$validator" "$invalid_config" >/dev/null 2>&1; then
  printf 'ERROR: validator accepted a board config without the vendor kernel target.\n' >&2
  exit 1
fi

if bash "$validator" "$tmp_dir/missing.conf" >/dev/null 2>&1; then
  printf 'ERROR: validator accepted a missing board config.\n' >&2
  exit 1
fi

printf 'PASS: Armbian board metadata validator tests.\n'
