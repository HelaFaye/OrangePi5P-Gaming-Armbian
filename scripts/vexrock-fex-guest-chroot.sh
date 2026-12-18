#!/usr/bin/env bash
# Enter the writable x86-64 guest using FEX's supported chroot workflow.
set -euo pipefail

fail() {
  printf '[vexrock-fex-chroot] ERROR: %s\n' "$*" >&2
  exit 1
}
log() {
  printf '[vexrock-fex-chroot] %s\n' "$*"
}
usage() {
  cat <<'USAGE'
Usage:
  vexrock-fex-guest-chroot [--check]
  vexrock-fex-guest-chroot --command 'apt-get update && apt-get install -y wine64'

Run as the gaming user, not root. The command validates the writable FEX
guest and invokes the official guest chroot.py workflow. It will request
sudo to mount proc/sys/dev and enter the guest as root. A bare invocation
opens an interactive guest shell; --command runs a guest Bash command and
returns its exit status.

--check  Validate the FEX archive, writable guest, and required host tools
         without mounting or entering the guest.

FEXBash is not used for package installation. The official chroot.py workflow
injects FEX/FEXServer into the guest, mounts required host paths, enters the
x86-64 userspace, and restores mounts after the command exits.
USAGE
}

MODE=interactive
COMMAND_TEXT=
while (($#)); do
  case "$1" in
    --check)
      [[ "$MODE" == interactive ]] || fail "choose only one mode."
      MODE=check
      shift
      ;;
    --command)
      [[ "$MODE" == interactive && $# -ge 2 ]] || fail "--command requires one quoted command string and cannot be combined with --check."
      MODE=command
      COMMAND_TEXT=$2
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      usage
      fail "unknown argument: $1"
      ;;
  esac
done

[[ "$(id -u)" -ne 0 ]] || fail "run as the gaming user, not root."
[[ -z "${STEAM_COMPAT_DATA_PATH:-}" && -z "${STEAM_COMPAT_SHADER_PATH:-}" ]] \
  || fail "run from the normal desktop session, outside a Steam compatibility environment."

SETUP=${VEXROCK_FEX_SETUP:-vexrock-setup-fex-rootfs}
PYTHON=${VEXROCK_PYTHON:-python3}
command -v "$SETUP" >/dev/null 2>&1 || fail "vexrock-setup-fex-rootfs is missing."
command -v "$PYTHON" >/dev/null 2>&1 || fail "python3 is missing on the ARM64 host."

GUEST_ROOT=$("$SETUP" --path) || fail "could not determine this user's FEX guest directory."
[[ -n "$GUEST_ROOT" && -d "$GUEST_ROOT" ]] || fail "writable FEX guest directory is missing: $GUEST_ROOT"
[[ -s "$GUEST_ROOT/chroot.py" && -x "$GUEST_ROOT/usr/bin/python3" ]] \
  || fail "guest is missing the official chroot.py or x86-64 Python 3."

# Verify the compressed source archive and extracted guest before any mounts.
"$SETUP" --check || fail "FEX RootFS integrity or guest validation failed."

REQUIRED_HOST_TOOLS=(
  sudo
  mount
  umount
  mountpoint
  chroot
  patchelf
  readelf
  ldd
  FEX
  FEXServer
)
for tool in "${REQUIRED_HOST_TOOLS[@]}"; do
  command -v "$tool" >/dev/null 2>&1 || fail "required ARM64 host tool is missing: $tool"
done

# Refuse to inherit stale mounts from an interrupted previous chroot session.
for relative in proc sys dev dev/pts tmp; do
  if mountpoint -q "$GUEST_ROOT/$relative"; then
    fail "guest path is already a mount point: $GUEST_ROOT/$relative. Inspect and clean the previous chroot before retrying."
  fi
done

if [[ "$MODE" == check ]]; then
  log "PASS: writable x86-64 guest and all official chroot.py host dependencies are present."
  exit 0
fi

# Cache sudo authorization before the official script begins mounting. This
# avoids a partially prepared guest because an authentication prompt failed.
sudo -v || fail "sudo authorization failed; no guest mounts were started."

if [[ "$MODE" == interactive ]]; then
  log "Entering the x86-64 guest as root. Type 'exit' to restore the guest mounts."
  "$PYTHON" "$GUEST_ROOT/chroot.py" chroot /bin/bash -i
  log "Returned from the guest chroot."
  exit 0
fi

[[ -n "$COMMAND_TEXT" ]] || fail "the guest command string is empty."
status_id="${BASHPID}-${RANDOM}-${RANDOM}"
status_relative="/var/tmp/.vexrock-chroot-${status_id}.status"
status_in_guest="$GUEST_ROOT$([ -d "$GUEST_ROOT/chroot" ] && printf '/chroot' || printf '')$status_relative"

# chroot.py intentionally cleans /var/tmp back into its chroot backup on exit.
# Write the guest command status there so this wrapper can report apt failures
# even though upstream chroot.py currently returns success after a child exits.
payload="$COMMAND_TEXT
guest_rc=\$?
printf '%s\\n' \"\$guest_rc\" > '$status_relative'
exit 0"

log "Running guest command as root inside the x86-64 userspace."
"$PYTHON" "$GUEST_ROOT/chroot.py" chroot /bin/bash -lc "$payload"

# On a normal chroot.py cleanup, BackupBreak moves /var/tmp under chroot/.
status_in_backup="$GUEST_ROOT/chroot"
status_in_backup="$GUEST_ROOT/chroot$([[ -d "$GUEST_ROOT/chroot/var" ]] && printf '/var/tmp' || printf '/var/tmp')"
if [[ ! -f "$status_in_backup/${status_relative##*/}" ]]; then
  # Some failure paths can exit before BackupBreak moves the temporary file.
  status_in_backup="$GUEST_ROOT/var/tmp"
fi
status_file="$status_in_backup/${status_relative##*/}"
[[ -f "$status_file" ]] || fail "chroot.py did not leave a guest command status file. Check mount state before retrying; do not start another chroot blindly."

guest_status=$(cat "$status_file")
rm -f -- "$status_file"
[[ "$guest_status" =~ ^[0-9]{1,3}$ ]] || fail "guest command returned an invalid status value: $guest_status"
if (( guest_status != 0 )); then
  fail "guest command failed with exit status $guest_status."
fi
log "PASS: guest command completed successfully and chroot.py returned control."
