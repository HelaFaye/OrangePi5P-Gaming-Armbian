#!/usr/bin/env bash
# Validate the upstream Armbian Orange Pi 5 Plus board metadata.
# This checks build-framework metadata only; it does not build or qualify hardware.

set -euo pipefail

usage() {
  printf 'Usage: %s <orangepi5-plus.conf>\n' "$0" >&2
}

if (($# != 1)); then
  usage
  exit 2
fi

config_file="$1"
if [[ ! -f "$config_file" ]]; then
  printf 'ERROR: board configuration not found: %s\n' "$config_file" >&2
  exit 2
fi

read_assignment() {
  local key="$1"
  sed -nE "s/^${key}=\"([^\"]*)\"[[:space:]]*(#.*)?$/\1/p" "$config_file" | head -n 1
}

board_name="$(read_assignment BOARD_NAME)"
board_family="$(read_assignment BOARDFAMILY)"
kernel_target="$(read_assignment KERNEL_TARGET)"
fdt_file="$(read_assignment BOOT_FDT_FILE)"

failures=0
check_value() {
  local key="$1"
  local actual="$2"
  local expected="$3"

  if [[ "$actual" != "$expected" ]]; then
    printf 'FAIL: %s expected [%s], found [%s]\n' "$key" "$expected" "${actual:-<missing>}" >&2
    failures=$((failures + 1))
  else
    printf 'PASS: %s=%s\n' "$key" "$actual"
  fi
}

check_value BOARD_NAME "$board_name" "Orange Pi 5+"
check_value BOARDFAMILY "$board_family" "rockchip-rk3588"
check_value BOOT_FDT_FILE "$fdt_file" "rockchip/rk3588-orangepi-5-plus.dtb"

if [[ ",$kernel_target," == *,vendor,* ]]; then
  printf 'PASS: KERNEL_TARGET includes vendor (%s)\n' "$kernel_target"
else
  printf 'FAIL: KERNEL_TARGET must include vendor; found [%s]\n' "${kernel_target:-<missing>}" >&2
  failures=$((failures + 1))
fi

if ((failures > 0)); then
  printf 'Armbian board metadata validation failed (%s issue(s)).\n' "$failures" >&2
  exit 1
fi

printf 'Armbian Orange Pi 5 Plus board metadata is compatible with the current project target.\n'
