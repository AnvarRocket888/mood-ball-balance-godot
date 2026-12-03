#!/usr/bin/env bash
# Запуск headless-тестов GDScript.
# Тесты лежат в "other data/tests" (вне res:// по .gdignore), поэтому
# копируются во временный res://tests на время прогона.
#
# Использование:
#   ./scripts/run_tests.sh            # берёт Godot из PATH или из /Applications
#   GODOT=/path/to/Godot ./scripts/run_tests.sh

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

GODOT="${GODOT:-}"
if [[ -z "$GODOT" ]]; then
  if command -v godot >/dev/null 2>&1; then
    GODOT="$(command -v godot)"
  elif [[ -x "/Applications/Godot.app/Contents/MacOS/Godot" ]]; then
    GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
  else
    echo "Godot не найден. Задайте GODOT=/path/to/Godot"; exit 1
  fi
fi

TESTS_SRC="$ROOT/other data/tests"
TESTS_DST="$ROOT/tests"

cleanup() { rm -rf "$TESTS_DST"; }
trap cleanup EXIT

rm -rf "$TESTS_DST"
mkdir -p "$TESTS_DST"
cp "$TESTS_SRC"/*.gd "$TESTS_DST/"

"$GODOT" --headless --path "$ROOT" --import >/dev/null 2>&1 || true
"$GODOT" --headless --path "$ROOT" --script res://tests/test_runner.gd
