#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
SCRIPT="$ROOT/scripts/vexrock-openera-cli-smoke.sh"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

TMP=$(mktemp -d)
trap 'rm -rf -- "$TMP"' EXIT
mkdir -p "$TMP/bin"

cat > "$TMP/bin/FEXBash" <<'FEX'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$VEXROCK_OPENERA_SMOKE_LOG"
printf '%s' "${2:-}" > "$VEXROCK_OPENERA_SMOKE_COMMAND"
printf '%s\n' "${VEXROCK_OPENERA_SMOKE_OUTPUT:-FEX_GUEST_ARCH=x86_64
WINE_GUEST_VERSION=wine-9.0
OPENERA_CLI_HELP=passed}"
exit "${VEXROCK_OPENERA_SMOKE_EXIT:-0}"
FEX
chmod 0755 "$TMP/bin/FEXBash"

export VEXROCK_OPENERA_SMOKE_LOG="$TMP/smoke.log"
export VEXROCK_OPENERA_SMOKE_COMMAND="$TMP/guest-command.sh"
export VEXROCK_FEXBASH="$TMP/bin/FEXBash"
export PATH="$TMP/bin:$PATH"

bash "$SCRIPT" > "$TMP/out"
grep -Fqx 'FEX_GUEST_ARCH=x86_64' "$TMP/out" || fail "guest architecture marker was not accepted"
grep -Eq '^WINE_GUEST_VERSION=wine-9\.' "$TMP/out" || fail "Wine version marker was not accepted"
grep -Fqx 'OPENERA_CLI_HELP=passed' "$TMP/out" || fail "OpenEra CLI help marker was not accepted"
grep -Fq 'wine-stable' "$VEXROCK_OPENERA_SMOKE_COMMAND" || fail "packaged Wine command wrapper is not used"
grep -Fq "dpkg-query -L libwine:amd64" "$VEXROCK_OPENERA_SMOKE_COMMAND" || fail "amd64 Wine builtin package paths are not discovered"
grep -Fq "dpkg-query -L libwine:i386" "$VEXROCK_OPENERA_SMOKE_COMMAND" || fail "i386 Wine builtin package paths are not discovered"
grep -Fq 'export WINEDLLPATH="$wine64_dll_root:$wine32_dll_root${WINEDLLPATH:+:$WINEDLLPATH}"' "$VEXROCK_OPENERA_SMOKE_COMMAND" || fail "Wine Unix builtin search path must use package roots"
grep -Fq 'export WINEDLLDIR0="$wine64_dll_root"' "$VEXROCK_OPENERA_SMOKE_COMMAND" || fail "Wine PE builtin amd64 search root is missing"
grep -Fq 'export WINEDLLDIR1="$wine32_dll_root"' "$VEXROCK_OPENERA_SMOKE_COMMAND" || fail "Wine PE builtin i386 search root is missing"
grep -Fq 'WINEDLLPATH=' "$VEXROCK_OPENERA_SMOKE_COMMAND" || fail "Wine Unix builtin search path is not configured"
grep -Fq 'WINE_BUILTIN_DLL_DIRS=' "$VEXROCK_OPENERA_SMOKE_COMMAND" || fail "Wine PE builtin search roots are not reported"
grep -Fq 'x86_64-windows/kernel32.dll' "$VEXROCK_OPENERA_SMOKE_COMMAND" || fail "amd64 Wine kernel32 is not validated"
grep -Fq 'i386-windows/kernel32.dll' "$VEXROCK_OPENERA_SMOKE_COMMAND" || fail "i386 Wine kernel32 is not validated"
grep -Fq 'wineboot-stable' "$VEXROCK_OPENERA_SMOKE_COMMAND" || fail "fresh prefix is not initialized"
grep -Fq 'wineserver-stable' "$VEXROCK_OPENERA_SMOKE_COMMAND" || fail "packaged Wine server wrapper is not used"
grep -Fq 'WINEARCH=win64' "$VEXROCK_OPENERA_SMOKE_COMMAND" || fail "64-bit prefix is not forced"
grep -Fq -- '--init' "$VEXROCK_OPENERA_SMOKE_COMMAND" || fail "Wine prefix initialization is missing"
grep -Fq './openera.exe --help' "$VEXROCK_OPENERA_SMOKE_COMMAND" || fail "OpenEra CLI help invocation is missing"
grep -Fq "grep -Eo 'wine-9" "$VEXROCK_OPENERA_SMOKE_COMMAND" || fail "CLI smoke does not parse Wine version"
sh -n "$VEXROCK_OPENERA_SMOKE_COMMAND" || fail "guest CLI command is not valid POSIX shell"
if grep -Fq '<<<' "$VEXROCK_OPENERA_SMOKE_COMMAND"; then fail "guest command uses Bash-only here-string syntax"; fi

if VEXROCK_OPENERA_SMOKE_OUTPUT='FEX_GUEST_ARCH=aarch64
WINE_GUEST_VERSION=wine-9.0
OPENERA_CLI_HELP=passed' bash "$SCRIPT" >/dev/null 2>&1; then
  fail "non-x86-64 guest output was accepted"
fi
if VEXROCK_OPENERA_SMOKE_OUTPUT='FEX_GUEST_ARCH=x86_64
WINE_GUEST_VERSION=wine-10.0
OPENERA_CLI_HELP=passed' bash "$SCRIPT" >/dev/null 2>&1; then
  fail "unexpected Wine major version was accepted"
fi
if VEXROCK_OPENERA_SMOKE_OUTPUT='FEX_GUEST_ARCH=x86_64
WINE_GUEST_VERSION=wine-9.0
OPENERA_CLI_HELP=missing' bash "$SCRIPT" >/dev/null 2>&1; then
  fail "missing OpenEra CLI help was accepted"
fi
if VEXROCK_OPENERA_SMOKE_EXIT=1 bash "$SCRIPT" >/dev/null 2>&1; then
  fail "FEX/Wine CLI launch failure was accepted"
fi

printf 'PASS: OpenEra CLI smoke requires initialized 64-bit Wine and the expected help output.\n'
printf 'PASS: wrong architecture, Wine major, missing CLI output, and FEX launch errors fail closed.\n'
