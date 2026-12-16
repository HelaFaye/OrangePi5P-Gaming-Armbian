#!/usr/bin/env bash
# Read-only diagnostic collector for Orange Pi 5 Plus + PCIe accelerator bring-up.
# Output may contain hardware identifiers and kernel logs; keep it private until reviewed.

umask 077

stamp="$(date -u +%Y%m%dT%H%M%SZ)"
out_dir="${1:-/tmp/opi5-mi50-report-${stamp}}"

if ! mkdir -p -- "$out_dir"; then
  printf 'ERROR: cannot create output directory: %s\n' "$out_dir" >&2
  exit 1
fi

run_capture() {
  local name="$1"
  shift
  {
    printf '$'
    printf ' %q' "$@"
    printf '\n\n'
    if command -v "$1" >/dev/null 2>&1; then
      "$@"
      status=$?
      printf '\n[exit status: %s]\n' "$status"
    else
      printf '[not installed]\n'
    fi
  } >"$out_dir/$name.txt" 2>&1
}

{
  printf 'Collected UTC: %s\n' "$stamp"
  printf 'Host: %s\n' "$(hostname 2>/dev/null || printf unknown)"
  printf 'Kernel: %s\n' "$(uname -a 2>/dev/null || printf unavailable)"
  printf 'Output directory: %s\n' "$out_dir"
  printf '\nThis collector is read-only. Review files before sharing.\n'
} >"$out_dir/00-summary.txt"

run_capture 01-os-release cat /etc/os-release
run_capture 02-cmdline cat /proc/cmdline
run_capture 03-pci lspci -Dnnvv
run_capture 04-pci-tree lspci -Dtv
run_capture 05-modules lsmod
run_capture 06-dmesg dmesg -T
run_capture 07-kernel-journal journalctl -k -b --no-pager
run_capture 08-kernel-config sh -c 'if [ -r /proc/config.gz ]; then zcat /proc/config.gz; elif [ -r "/boot/config-$(uname -r)" ]; then cat "/boot/config-$(uname -r)"; else echo "kernel config unavailable"; fi'

{
  printf 'PCI sysfs device inventory\n'
  printf '==========================\n'
  shopt -s nullglob
  devices=(/sys/bus/pci/devices/*)
  if (("${#devices[@]}" == 0)); then
    printf 'No PCI devices exposed in sysfs.\n'
  fi
  for dev in "${devices[@]}"; do
    printf '\n[%s]\n' "${dev##*/}"
    for attr in vendor device subsystem_vendor subsystem_device class revision       resource current_link_speed current_link_width max_link_speed max_link_width       numa_node; do
      if [[ -r "$dev/$attr" ]]; then
        printf '%s=' "$attr"
        tr '\n' ' ' <"$dev/$attr"
        printf '\n'
      fi
    done
    if [[ -L "$dev/driver" ]]; then
      printf 'driver=%s\n' "$(basename "$(readlink -f "$dev/driver")")"
    else
      printf 'driver=[unbound]\n'
    fi
  done
} >"$out_dir/09-pci-sysfs.txt" 2>&1

{
  printf 'Device-tree identity\n'
  printf '=====================\n'
  for prop in model compatible; do
    file="/proc/device-tree/$prop"
    if [[ -r "$file" ]]; then
      printf '%s=' "$prop"
      tr '\000' ',' <"$file"
      printf '\n'
    else
      printf '%s=[unavailable]\n' "$prop"
    fi
  done
} >"$out_dir/10-device-tree.txt" 2>&1

printf 'Diagnostic report written to: %s\n' "$out_dir"
printf 'Review and redact the report before sharing it. No firmware or system settings were changed.\n'
