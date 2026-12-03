#!/usr/bin/env bash
# Дымовой тест scripts/setup_project.sh: раскладка project_config.yaml
# в файлы проекта, идемпотентность, обязательные поля, иконка.
#
# Использование: ./scripts/test_setup.sh

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

# ── Фикстура: только файлы, которые трогает setup_project.sh ────────────────

mkdir -p "$TMP/scripts" "$TMP/core/config"
cp "$ROOT/project.godot" "$ROOT/export_presets.cfg" "$ROOT/appstore_config.yml" \
   "$ROOT/build_config.json" "$ROOT/icon.svg" "$TMP/"
cp "$ROOT/core/config/core_settings.gd" "$TMP/core/config/"
cp "$ROOT/scripts/setup_project.sh" "$TMP/scripts/"
chmod +x "$TMP/scripts/setup_project.sh"

cat > "$TMP/project_config.yaml" <<'YAML'
app_name: "Test Game"
bundle_id: "com.test.game"
team_id: "ABCDE12345"
app_store_id: "1234567890"
appsflyer_dev_key: "af-key"
endpoint_url: "https://test.example.com/?a=1&b=2"
app_version: "2.3"
build_number: "42"
icon_path: "icon.svg"
white_main_scene: "res://game/scenes/fake_game.tscn"
game_scene: "res://game/scenes/game.tscn"
YAML

cd "$TMP"
git init -q
git add -A
git -c user.email=test@example.com -c user.name=test commit -qm "init"

# ── Первый прогон ───────────────────────────────────────────────────────────

NO_IMPORT=1 ./scripts/setup_project.sh

grep -q 'config/name="Test Game"' project.godot \
  || fail "config/name не обновлён"

count() { grep -c -- "$1" "$2" || true; }

[[ "$(count 'application/bundle_identifier="com.test.game"' export_presets.cfg)" == 2 ]] \
  || fail "bundle id не обновлён в обоих пресетах"
[[ "$(count 'application/app_store_team_id="ABCDE12345"' export_presets.cfg)" == 2 ]] \
  || fail "team id не обновлён в обоих пресетах"
[[ "$(count 'application/short_version="2.3"' export_presets.cfg)" == 2 ]] \
  || fail "short_version не обновлён"
[[ "$(count 'application/version="42"' export_presets.cfg)" == 2 ]] \
  || fail "version не обновлён"
grep -q 'plugins/HatchAppsFlyer=true' export_presets.cfg \
  || fail "серый пресет потерял плагины"
grep -q 'plugins/HatchAppsFlyer=false' export_presets.cfg \
  || fail "белый пресет потерял отключение плагинов"

for line in \
  'BUNDLE_ID := "com.test.game"' \
  'APP_NAME := "Test Game"' \
  'APP_STORE_ID := "1234567890"' \
  'APPSFLYER_DEV_KEY := "af-key"' \
  'ENDPOINT_URL := "https://test.example.com/?a=1&b=2"' \
  'GAME_SCENE := "res://game/scenes/game.tscn"'; do
  grep -q "$line" core/config/core_settings.gd || fail "core_settings: нет $line"
done

python3 -c "import json; assert json.load(open('build_config.json'))['white_main_scene'] == 'res://game/scenes/fake_game.tscn'" \
  || fail "build_config.json не обновлён"
grep -q 'app_name: "Test Game"' appstore_config.yml \
  || fail "app_name в appstore_config.yml не обновлён"

# ── Идемпотентность: второй прогон не меняет ни байта ──────────────────────

git add -A
git -c user.email=test@example.com -c user.name=test commit -qm "after setup"
NO_IMPORT=1 ./scripts/setup_project.sh
[[ -z "$(git status --porcelain)" ]] || fail "повторный setup изменил файлы"
echo "идемпотентность ок"

# ── Экранирование sed: & в имени и URL ─────────────────────────────────────

sed -i '' 's/^app_name: .*/app_name: "Tom \& Jerry"/' project_config.yaml
NO_IMPORT=1 ./scripts/setup_project.sh >/dev/null
grep -q 'config/name="Tom & Jerry"' project.godot \
  || fail "& в имени сломал project.godot"
grep -q 'APP_NAME := "Tom & Jerry"' core/config/core_settings.gd \
  || fail "& в имени сломал core_settings.gd"
grep -q 'app_name: "Tom & Jerry"' appstore_config.yml \
  || fail "& в имени сломал appstore_config.yml"
git checkout -- .

# ── Обязательные поля ──────────────────────────────────────────────────────

sed -i '' 's/^app_name: .*/app_name: ""/' project_config.yaml
out="$(NO_IMPORT=1 ./scripts/setup_project.sh 2>&1)" \
  && fail "setup прошёл с пустым app_name"
[[ "$out" == *app_name* ]] || fail "ошибка не упоминает app_name"
git checkout -- .
[[ -z "$(git status --porcelain)" ]] || fail "упавший setup изменил файлы"

sed -i '' 's/^bundle_id: .*/bundle_id: "___"/' project_config.yaml
out="$(NO_IMPORT=1 ./scripts/setup_project.sh 2>&1)" \
  && fail "setup прошёл с bundle_id = ___"
[[ "$out" == *bundle_id* ]] || fail "ошибка не упоминает bundle_id"
git checkout -- .
[[ -z "$(git status --porcelain)" ]] || fail "упавший setup изменил файлы"

# ── Иконка: PNG 1×1 → icon.png 1024×1024 ────────────────────────────────────

python3 - "$TMP/icon_test.png" <<'PY'
import base64, sys

png = base64.b64decode(
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFAAH/q842iQAAAABJRU5ErkJggg=="
)
with open(sys.argv[1], "wb") as file:
    file.write(png)
PY
sed -i '' 's|^icon_path: .*|icon_path: "icon_test.png"|' project_config.yaml
NO_IMPORT=1 ./scripts/setup_project.sh
[[ -f icon.png ]] || fail "icon.png не создан"
grep -q 'config/icon="res://icon.png"' project.godot \
  || fail "config/icon не переключён на icon.png"

# Повторный setup с той же иконкой не должен заново запускать импорт Godot.
if [[ -x "${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}" ]]; then
  ./scripts/setup_project.sh >/dev/null
  [[ ! -d .godot ]] || fail "повторный setup снова запустил импорт Godot"
fi

echo "setup: all checks passed"
