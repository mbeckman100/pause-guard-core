#!/usr/bin/env bash
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
OUT="${1:-"$ROOT/build"}"
SOLC="${SOLC:-solc}"

mkdir -p "$OUT"

"$SOLC" \
  --bin \
  --abi \
  --optimize \
  --output-dir "$OUT" \
  "$ROOT/PauseGuard.sol"

printf 'compiled PauseGuard.sol into %s\n' "$OUT"
