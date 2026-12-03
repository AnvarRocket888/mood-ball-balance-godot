#!/usr/bin/env bash
# Дымовой тест new_project.sh в режиме --dry-run: локальные шаги выполняются,
# сетевые — только печатаются.
#
# Использование: ./scripts/test_new_project.sh

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

export WORK_DIR="$TMP/work"
export GITHUB_TOKEN="tok-$RANDOM$RANDOM"
export TEMPLATE_DIR="$ROOT"

out="$("$ROOT/new_project.sh" "Test Game" --dry-run 2>&1)" \
  || fail "dry-run завершился ошибкой: $out"

PROJECT="$WORK_DIR/Test Game"
[[ -d "$PROJECT" ]] || fail "папка проекта не создана"

grep -q 'config/name="Test Game"' "$PROJECT/project.godot" \
  || fail "config/name не заполнен"
grep -q '^bundle_id: "com.temp.test-game"' "$PROJECT/project_config.yaml" \
  || fail "bundle_id не сгенерирован из имени"
grep -q '^app_name: "Test Game"' "$PROJECT/project_config.yaml" \
  || fail "app_name не записан в конфиг"
python3 -c "import json,sys; json.load(open(sys.argv[1]))" "$PROJECT/build_config.json" \
  || fail "build_config.json невалиден"

[[ ! -d "$PROJECT/.godot" ]] || fail "скопирован .godot"
[[ ! -d "$PROJECT/docs" ]] || fail "скопирован docs"
[[ ! -d "$PROJECT/other data" ]] || fail "скопирован other data"
[[ ! -f "$PROJECT/.DS_Store" ]] || fail "скопирован .DS_Store"
[[ "$(git -C "$PROJECT" rev-list --count HEAD)" == "1" ]] \
  || fail "история шаблона попала в проект"

# Кириллица: латинские части остаются, остальное — разделители.
MIXED_DIR="$TMP/mixed"
WORK_DIR="$MIXED_DIR" "$ROOT/new_project.sh" "Мой Game 2" --dry-run >/dev/null 2>&1 \
  || fail "смешанное имя не создалось"
grep -q '^bundle_id: "com.temp.game-2"' "$MIXED_DIR/Мой Game 2/project_config.yaml" \
  || fail "bundle id из смешанного имени неверен"

# Полностью кириллическое имя без BUNDLE_ID — явная ошибка, а не пустой slug.
if WORK_DIR="$TMP/cyr" "$ROOT/new_project.sh" "Моя Игра" --dry-run >/dev/null 2>&1; then
  fail "полностью кириллическое имя принято без BUNDLE_ID"
fi

# Токен не должен оказаться ни в выводе, ни в файлах проекта.
[[ "$out" != *"$GITHUB_TOKEN"* ]] || fail "токен в выводе dry-run"
if grep -rqF "$GITHUB_TOKEN" "$PROJECT"; then
  fail "токен попал в файлы проекта"
fi

# Повторный запуск в существующую папку — отказ.
if "$ROOT/new_project.sh" "Test Game" --dry-run >/dev/null 2>&1; then
  fail "повторный запуск не упал"
fi

echo "new_project: all checks passed"
