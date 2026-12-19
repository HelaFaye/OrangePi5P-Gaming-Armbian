#!/usr/bin/env bash
set -euo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
source "$root/userpatches/config/armbian-build.lock"
export USERPATCHES_PATH="$root/userpatches"
source "$USERPATCHES_PATH/config-orange-pi-gaming.conf"
[[ "$BOARD/$BRANCH/$RELEASE" == orangepi5-plus/vendor/resolute ]]
[[ "$BUILD_DESKTOP/$DESKTOP_ENVIRONMENT/$DESKTOP_TIER" == yes/kde-plasma/minimal ]]
source "$USERPATCHES_PATH/config/sources/families/rk35xx.conf"
[[ "$KERNELBRANCH" == "commit:$ARMBIAN_KERNEL_COMMIT" ]]
[[ "$BOOTBRANCH" == "commit:$ARMBIAN_UBOOT_COMMIT" ]]
if bash "$root/scripts/build-image.sh" >/dev/null 2>&1; then
  printf 'ERROR: build wrapper accepted missing arguments.\n' >&2
  exit 1
fi
printf 'PASS: pinned Armbian profile and source override tests.\n'
