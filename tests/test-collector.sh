#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
collector="$repo_root/scripts/collect-hardware-report.sh"
tmp_dir="$(mktemp -d)"
trap 'rm -rf -- "$tmp_dir"' EXIT

report_dir="$tmp_dir/report"
bash "$collector" "$report_dir" >"$tmp_dir/collector.stdout"

expected_files=(
  00-summary.txt
  01-os-release.txt
  02-cmdline.txt
  03-pci.txt
  04-pci-tree.txt
  05-modules.txt
  06-dmesg.txt
  07-kernel-journal.txt
  08-kernel-config.txt
  09-pci-sysfs.txt
  10-device-tree.txt
)

for file in "${expected_files[@]}"; do
  if [[ ! -s "$report_dir/$file" ]]; then
    printf 'ERROR: expected report file missing or empty: %s\n' "$file" >&2
    exit 1
  fi
done

if [[ "$(find "$report_dir" -maxdepth 1 -type f | wc -l)" -ne "${#expected_files[@]}" ]]; then
  printf 'ERROR: report contains an unexpected number of files.\n' >&2
  exit 1
fi

dir_mode="$(stat -c '%a' "$report_dir")"
if [[ "$dir_mode" != "700" ]]; then
  printf 'ERROR: report directory permissions should be 700; found %s.\n' "$dir_mode" >&2
  exit 1
fi

file_mode="$(stat -c '%a' "$report_dir/00-summary.txt")"
if [[ "$file_mode" != "600" ]]; then
  printf 'ERROR: report file permissions should be 600; found %s.\n' "$file_mode" >&2
  exit 1
fi

if ! grep -q 'PCI sysfs device inventory' "$report_dir/09-pci-sysfs.txt"; then
  printf 'ERROR: PCI sysfs inventory heading missing.\n' >&2
  exit 1
fi

if ! grep -q 'Device-tree identity' "$report_dir/10-device-tree.txt"; then
  printf 'ERROR: device-tree identity heading missing.\n' >&2
  exit 1
fi

printf 'PASS: hardware report collector smoke test.\n'
