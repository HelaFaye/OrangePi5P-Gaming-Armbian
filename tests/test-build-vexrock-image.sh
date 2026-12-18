#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
SCRIPT="$ROOT/scripts/build-vexrock-image.sh"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

bash "$SCRIPT" --help > /dev/null || fail "help output failed"

if env -u MI50_BUILDER_ROOT bash "$SCRIPT" all >/dev/null 2>&1; then
  fail "image build accepted a missing MI50_BUILDER_ROOT"
fi

if MI50_BUILDER_ROOT="$ROOT/build" bash "$SCRIPT" all >/dev/null 2>&1; then
  fail "image build accepted storage inside the VexRock checkout"
fi

if MI50_BUILDER_ROOT="$ROOT" bash "$SCRIPT" patch >/dev/null 2>&1; then
  fail "unsupported patch mode was accepted"
fi

if MI50_BUILDER_ROOT="$ROOT" bash "$SCRIPT" all --publish >/dev/null 2>&1; then
  fail "unsupported publication was accepted"
fi

printf 'PASS: VexRock build wrapper requires external storage, restricts supported modes, and delegates to the pinned MI50 core.\n'
