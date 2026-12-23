#!/usr/bin/env bash
# Owner: AI 3. Runs the G-001 pure-logic tests with the standalone Luau CLI (NOT Roblox Studio).
# Usage: bash tests/gameplay/run.sh   (needs `luau` on PATH, or LUAU=/path/to/luau)
set -eu
cd "$(dirname "$0")/../.."
out=$(mktemp --suffix=.luau)
trap 'rm -f "$out"' EXIT
echo "SOURCES = {}" > "$out"
while IFS= read -r f; do
  { echo "SOURCES['$f'] = [=====["; cat "$f"; echo "]=====]"; } >> "$out"
done < <(find src/shared src/server -name '*.luau' ! -name '*.server.luau' ! -name '*.client.luau' | sort)
cat tests/gameplay/harness.luau >> "$out"
for spec in G001 G002; do { echo "do"; cat "tests/gameplay/$spec.spec.luau"; echo; echo "end"; } >> "$out"; done
echo "finish()" >> "$out"
"${LUAU:-luau}" "$out"
