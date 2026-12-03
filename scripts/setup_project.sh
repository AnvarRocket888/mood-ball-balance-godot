#!/usr/bin/env bash
# Заполняет проект значениями из project_config.yaml.
#
# Использование:
#   ./scripts/setup_project.sh                 # все шаги
#   ./scripts/setup_project.sh --only icon     # один шаг
#   NO_IMPORT=1 ./scripts/setup_project.sh     # без godot --import (тесты)
#
# Шаги: name, bundle, version, icon, core, white, store.
# Отдельный шаг нужен, когда меняется одно значение: `make setup-icon`.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

CONFIG="${CONFIG:-project_config.yaml}"
PROJECT_FILE="project.godot"
PRESETS_FILE="export_presets.cfg"
CORE_FILE="core/config/core_settings.gd"
BUILD_FILE="build_config.json"
STORE_FILE="appstore_config.yml"

GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
NC='\033[0m'

fail() {
  echo -e "${RED}❌ $*${NC}" >&2
  exit 1
}

info() { echo -e "${YELLOW}$*${NC}"; }
ok() { echo -e "${GREEN}   ✓ $*${NC}"; }

# Значение ключа из YAML без кавычек (плоский файл, вложенности нет).
read_config() {
  local key="$1"
  [[ -f "$CONFIG" ]] || fail "нет файла конфигурации: $CONFIG"
  grep "^$key:" "$CONFIG" | head -1 \
    | sed "s/^$key:[[:space:]]*//" \
    | sed 's/^"//' \
    | sed 's/"$//'
}

# Значение для правой части sed-выражения: &, \, | — литералами.
sed_escape() {
  printf '%s' "$1" | sed 's/[\\&|]/\\&/g'
}

# Обязательное поле: пусто и "___" — ошибка.
require_value() {
  local key="$1"
  local value
  value="$(read_config "$key")"
  [[ -n "$value" && "$value" != "___" ]] \
    || fail "$key не заполнен в $CONFIG"
  printf '%s' "$value"
}

# ── Шаги ────────────────────────────────────────────────────────────────────

set_name() {
  local name
  name="$(require_value app_name)"
  sed -i '' "s|^config/name=.*|config/name=\"$(sed_escape "$name")\"|" "$PROJECT_FILE"
  ok "config/name = $name"
}

set_bundle() {
  local bundle team
  bundle="$(require_value bundle_id)"
  [[ "$bundle" =~ ^[A-Za-z0-9.-]+$ ]] \
    || fail "bundle_id может содержать только A-Z a-z 0-9 . - (сейчас: $bundle)"
  sed -i '' "s|^application/bundle_identifier=.*|application/bundle_identifier=\"$(sed_escape "$bundle")\"|" "$PRESETS_FILE"
  team="$(read_config team_id)"
  if [[ -n "$team" ]]; then
    sed -i '' "s|^application/app_store_team_id=.*|application/app_store_team_id=\"$(sed_escape "$team")\"|" "$PRESETS_FILE"
  fi
  ok "bundle id = $bundle${team:+ (team $team)}"
}

set_version() {
  local version build
  version="$(read_config app_version)"
  build="$(read_config build_number)"
  [[ -n "$version" ]] && \
    sed -i '' "s|^application/short_version=.*|application/short_version=\"$(sed_escape "$version")\"|" "$PRESETS_FILE"
  [[ -n "$build" ]] && \
    sed -i '' "s|^application/version=.*|application/version=\"$(sed_escape "$build")\"|" "$PRESETS_FILE"
  ok "версия = ${version:-—} (${build:-—})"
}

set_icon() {
  local icon dest
  local changed=0
  icon="$(read_config icon_path)"
  if [[ -z "$icon" ]]; then
    info "   ⚠  icon_path не указан, иконка не меняется"
    return 0
  fi
  [[ -f "$icon" ]] || fail "файл иконки не найден: $icon"

  case "$icon" in
    *.svg | *.SVG)
      dest="icon.svg"
      if [[ "$(cd "$(dirname "$icon")" && pwd)/$(basename "$icon")" != "$ROOT/icon.svg" ]]; then
        cp "$icon" "$dest"
        changed=1
      fi
      ;;
    *)
      dest="icon.png"
      command -v sips >/dev/null 2>&1 || fail "sips не найден (нужен macOS)"
      local tmp_png="icon.png.new"
      sips -z 1024 1024 "$icon" --out "$tmp_png" >/dev/null 2>&1 \
        || fail "sips не смог обработать $icon"
      if [[ -f "$dest" ]] && cmp -s "$tmp_png" "$dest"; then
        rm -f "$tmp_png"
      else
        mv "$tmp_png" "$dest"
        changed=1
      fi
      ;;
  esac

  sed -i '' "s|^config/icon=.*|config/icon=\"res://$dest\"|" "$PROJECT_FILE"
  [[ "$changed" == "1" ]] && ICON_CHANGED=1
  ok "иконка = res://$dest"
}

# const KEY := "value" в core_settings.gd; пустое необязательное поле пропускается.
set_core_const() {
  local key="$1" value="$2"
  [[ -z "$value" ]] && return 0
  sed -i '' "s|^const $key := \".*\"|const $key := \"$(sed_escape "$value")\"|" "$CORE_FILE"
}

set_core() {
  local name bundle
  name="$(require_value app_name)"
  bundle="$(require_value bundle_id)"
  set_core_const BUNDLE_ID "$bundle"
  set_core_const APP_NAME "$name"
  set_core_const APP_STORE_ID "$(read_config app_store_id)"
  set_core_const APPSFLYER_DEV_KEY "$(read_config appsflyer_dev_key)"
  set_core_const ENDPOINT_URL "$(read_config endpoint_url)"
  set_core_const GAME_SCENE "$(read_config game_scene)"
  ok "core_settings.gd заполнен"
}

set_white() {
  local scene
  scene="$(read_config white_main_scene)"
  if [[ -z "$scene" ]]; then
    info "   ⚠  white_main_scene не указан, build_config.json не меняется"
    return 0
  fi
  [[ "$scene" == res://* ]] || fail "white_main_scene должен начинаться с res://"
  python3 - "$BUILD_FILE" "$scene" <<'PY'
import json
import sys

path, scene = sys.argv[1], sys.argv[2]
with open(path, encoding="utf-8") as file:
    config = json.load(file)
config["white_main_scene"] = scene
with open(path, "w", encoding="utf-8") as file:
    json.dump(config, file, indent=2, ensure_ascii=False)
    file.write("\n")
PY
  ok "белая сцена = $scene"
}

set_store() {
  local name
  name="$(require_value app_name)"
  sed -i '' "s|^app_name: .*|app_name: \"$(sed_escape "$name")\"|" "$STORE_FILE"
  ok "app_name в appstore_config.yml = $name"
}

# Импорт нужен, чтобы .import новой иконки попал в тот же коммит.
import_project() {
  [[ "${ICON_CHANGED:-0}" == "1" ]] || return 0
  [[ "${NO_IMPORT:-0}" == "1" ]] && return 0
  local godot="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
  [[ -x "$godot" ]] || { info "   ⚠  Godot не найден, импорт пропущен"; return 0; }
  "$godot" --headless --path "$ROOT" --import >/dev/null 2>&1 || true
}

# ── Запуск ──────────────────────────────────────────────────────────────────

ONLY="all"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --only)
      [[ $# -ge 2 ]] || fail "--only требует имя шага"
      ONLY="$2"
      shift 2
      ;;
    *)
      fail "неизвестный аргумент: $1"
      ;;
  esac
done

case "$ONLY" in
  all | name | bundle | version | icon | core | white | store) ;;
  *) fail "неизвестный шаг: $ONLY" ;;
esac

run_step() { [[ "$ONLY" == "all" || "$ONLY" == "$1" ]]; }

# Полный прогон сначала проверяет обязательные поля: упавший setup не должен
# оставлять наполовину переписанные файлы.
if [[ "$ONLY" == "all" ]]; then
  require_value app_name >/dev/null
  require_value bundle_id >/dev/null
fi

info "── Настройка проекта из $CONFIG ──"
run_step name && set_name
run_step bundle && set_bundle
run_step version && set_version
run_step icon && set_icon
run_step core && set_core
run_step white && set_white
run_step store && set_store
import_project
ok "готово"
