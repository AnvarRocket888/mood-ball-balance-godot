#!/usr/bin/env bash
# Экспорт Godot-проекта в Xcode-проект для iOS.
#
# Предпосылки:
#   build/templates/templates/ios.zip  — export-шаблон (скачивает scripts/setup_templates.sh)
#   ios/plugins/*                      — собранные плагины, только для gray (scripts/sync_plugins.sh)
#
# Использование:
#   ./scripts/export_ios.sh            # debug-шаблон (обычно для симулятора)
#   ./scripts/export_ios.sh release    # release-шаблон
#   BUILD_FLAVOR=white ./scripts/export_ios.sh release
#
# BUILD_FLAVOR:
#   gray  — main.tscn + core + все SDK (по умолчанию);
#   white — сцена из build_config.json, без core и SDK.
#
# Результат: build/xcode/ (Xcode-проект). Gray патчится ios/scripts/patch_xcode.sh,
# white сразу готов к сборке (scripts/build_ios.sh).

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
TEMPLATE="$ROOT/build/templates/templates/ios.zip"
OUT="$ROOT/build/xcode"
PRESET_FILE="$ROOT/export_presets.cfg"
PROJECT_FILE="$ROOT/project.godot"
BUILD_CONFIG="$ROOT/build_config.json"

MODE="${1:-debug}"
FLAVOR="${BUILD_FLAVOR:-gray}"

case "$FLAVOR" in
  gray) PRESET="iOS" ;;
  white) PRESET="iOS White" ;;
  *)
    echo "Неизвестный BUILD_FLAVOR: $FLAVOR (ожидается gray или white)"
    exit 1
    ;;
esac

if [[ ! -f "$TEMPLATE" ]]; then
  echo "Нет export-шаблона: $TEMPLATE"
  echo "Запустите ./scripts/setup_templates.sh"
  exit 1
fi

white_main_scene() {
  python3 - "$BUILD_CONFIG" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as config:
    scene = json.load(config).get("white_main_scene", "")

if not scene:
    raise SystemExit("build_config.json: white_main_scene is empty")

print(scene)
PY
}

patch_project_for_white() {
  local scene="$1"
  python3 - "$PROJECT_FILE" "$scene" <<'PY'
import re
import sys

path, scene = sys.argv[1], sys.argv[2]

with open(path, encoding="utf-8") as project:
    text = project.read()

text, replacements = re.subn(
    r'^run/main_scene=".*"$',
    f'run/main_scene="{scene}"',
    text,
    count=1,
    flags=re.MULTILINE,
)
if replacements != 1:
    raise SystemExit("project.godot: run/main_scene not found")

# White-сборка запускает игру напрямую, без core: фиксируем портрет.
text, replacements = re.subn(
    r'^window/handheld/orientation=.*$',
    'window/handheld/orientation=1',
    text,
    count=1,
    flags=re.MULTILINE,
)
if replacements != 1:
    raise SystemExit("project.godot: window/handheld/orientation not found")

text, _ = re.subn(r'^HatchCore=.*\n?', '', text, count=1, flags=re.MULTILINE)
text = re.sub(r'(?ms)^\[autoload\]\n\s*(?=^\[|\Z)', '', text, count=1)

with open(path, "w", encoding="utf-8") as project:
    project.write(text)
PY
}

WHITE_MAIN_SCENE=""
if [[ "$FLAVOR" == "white" ]]; then
  if [[ ! -f "$BUILD_CONFIG" ]]; then
    echo "Нет конфига сборки: $BUILD_CONFIG"
    exit 1
  fi
  WHITE_MAIN_SCENE="$(white_main_scene)"

  if [[ "$WHITE_MAIN_SCENE" != res://* ]]; then
    echo "build_config.json: white_main_scene должен начинаться с res://"
    exit 1
  fi
  if [[ ! -f "$ROOT/${WHITE_MAIN_SCENE#res://}" ]]; then
    echo "Белой главной сцены нет: $WHITE_MAIN_SCENE"
    exit 1
  fi
fi

# Бэкапим export_presets.cfg и project.godot: оба меняются на время сборки.
BACKUP_DIR="$(mktemp -d)"
cp "$PRESET_FILE" "$BACKUP_DIR/export_presets.cfg"
cp "$PROJECT_FILE" "$BACKUP_DIR/project.godot"
restore_files() {
  cp "$BACKUP_DIR/export_presets.cfg" "$PRESET_FILE"
  cp "$BACKUP_DIR/project.godot" "$PROJECT_FILE"
  rm -rf "$BACKUP_DIR"
}
trap restore_files EXIT

if [[ "$FLAVOR" == "white" ]]; then
  patch_project_for_white "$WHITE_MAIN_SCENE"
  echo "── Белая сборка: $WHITE_MAIN_SCENE, без core и SDK ──"
else
  echo "── Серая сборка: main.tscn + core + SDK ──"
fi

"$GODOT" --headless --path "$ROOT" --import >/dev/null 2>&1 || true

# Подставляем путь к шаблону (и, при наличии, значения из окружения CI) в
# export_presets.cfg. Файл восстанавливается после экспорта.
if [[ "$MODE" == "release" ]]; then
  sed -i '' "s|custom_template/release=\".*\"|custom_template/release=\"$TEMPLATE\"|" "$PRESET_FILE"
else
  sed -i '' "s|custom_template/debug=\".*\"|custom_template/debug=\"$TEMPLATE\"|" "$PRESET_FILE"
fi

# Значения проекта из окружения (CI): bundle id, App Store team id, версия.
if [[ -n "${IOS_BUNDLE_ID:-}" ]]; then
  sed -i '' "s|application/bundle_identifier=\".*\"|application/bundle_identifier=\"$IOS_BUNDLE_ID\"|" "$PRESET_FILE"
fi
if [[ -n "${APPLE_TEAM_ID:-}" ]]; then
  sed -i '' "s|application/app_store_team_id=\".*\"|application/app_store_team_id=\"$APPLE_TEAM_ID\"|" "$PRESET_FILE"
fi
if [[ -n "${APP_VERSION:-}" ]]; then
  sed -i '' "s|application/version=\".*\"|application/version=\"$APP_VERSION\"|" "$PRESET_FILE"
  sed -i '' "s|application/short_version=\".*\"|application/short_version=\"$APP_VERSION\"|" "$PRESET_FILE"
fi

mkdir -p "$OUT"
# Чистим только сгенерированные Xcode-проекты прошлого экспорта.
rm -rf "$OUT"/*.xcodeproj "$OUT"/*.xcworkspace "$OUT"/Godot

echo "── Экспорт iOS ($MODE, $FLAVOR) ──"
"$GODOT" --headless --path "$ROOT" --export-"$MODE" "$PRESET" "$OUT/Godot.ipa" 2>&1 | grep -vE "^$" || true

if ! ls "$OUT"/*.xcodeproj >/dev/null 2>&1; then
  echo "Экспорт не создал Xcode-проект. Смотрите вывод выше."
  exit 1
fi

echo "Готово. Xcode-проект: $(ls -d "$OUT"/*.xcodeproj | head -1)"
