#!/usr/bin/env bash
# Owner: AI 1. Syntax-checks every .luau file in src/ and tests/. Needs `luau-compile` on PATH.
# Get it from https://github.com/luau-lang/luau/releases (luau-ubuntu / luau-macos / luau-windows zip).
# Syntax only: full type-checking needs Roblox type definitions and would give false errors.
set -u
if ! command -v luau-compile >/dev/null 2>&1; then
  echo "luau-compile not found on PATH (see header of this script)"; exit 2
fi
fail=0
while IFS= read -r f; do
  if ! out=$(luau-compile --text "$f" 2>&1 >/dev/null); then
    echo "SYNTAX ERROR in $f"; echo "$out" | head -5; fail=1
  fi
done < <(find src tests -name '*.luau')
if [ "$fail" -eq 0 ]; then echo "Luau syntax OK"; fi
exit "$fail"
