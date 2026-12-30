#!/usr/bin/env bash
# Render every example with a compiled `gg` binary and compare it with the
# same example rendered from source, as SVG and as PNG.
#
#   bash scripts/test-binary.sh ./gg
#
# The binary is compiled ahead of time (experimental in Bun), so "it starts"
# is not enough: SVG must be byte-identical and PNG pixel-identical to the
# output of `bun run src/cli/gg.ts`. Also covers a TypeScript config file,
# which the binary has to load from disk.
set -euo pipefail
cd "$(dirname "$0")/.."
BIN=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
WORK=$(mktemp -d "${TMPDIR:-/tmp}/gg-binary.XXXXXX")
trap 'rm -rf "$WORK"' EXIT

echo "== version"
"$BIN" --version

echo "== examples"
COUNT=0
FAILED=0
for f in examples/*/*.gg; do
  name=$(echo "${f#examples/}" | tr '/' '_')
  # These two fetch icons from external sites, so they are not reproducible.
  case "$f" in examples/icon-raster/* | examples/team-photos/*) continue ;; esac
  for ext in svg png; do
    "$BIN" "$f" -o "$WORK/bin-$name.$ext" 2> "$WORK/bin.log" || { echo "FAIL (binary) $f $ext"; cat "$WORK/bin.log"; FAILED=1; continue; }
    bun run src/cli/gg.ts "$f" -o "$WORK/src-$name.$ext" 2> "$WORK/src.log" || { echo "FAIL (source) $f $ext"; cat "$WORK/src.log"; FAILED=1; continue; }
    COUNT=$((COUNT + 1))
  done
done
bun scripts/compare-renders.ts "$WORK" || FAILED=1
echo "  $COUNT renders"
[ "$COUNT" -ge 80 ] || { echo "too few renders"; FAILED=1; }

echo "== gridgram.config.ts"
mkdir "$WORK/config"
cp examples/basic-01-hello/diagram.gg "$WORK/config/"
echo 'const config: { cellSize: number } = { cellSize: 200 }; export default config' > "$WORK/config/gridgram.config.ts"
(cd "$WORK/config" && "$BIN" diagram.gg -o with.svg && mv gridgram.config.ts off.ts && "$BIN" diagram.gg -o without.svg)
if cmp -s "$WORK/config/with.svg" "$WORK/config/without.svg"; then echo "FAIL: the config file had no effect"; FAILED=1; fi

[ "$FAILED" = 0 ] && echo "OK"
exit "$FAILED"
