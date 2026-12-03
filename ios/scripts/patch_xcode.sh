#!/usr/bin/env bash
# Патч экспортированного Xcode-проекта: SPM-пакеты (AppsFlyer, Firebase),
# Info.plist, entitlements, GoogleService-Info.plist.
#
# Гем Xcodeproj ставится локально в build/gems (внутри проекта, в git не хранится).
# Используется системный ruby (/usr/bin/ruby) — в нём есть nkf и нет проблем
# сборки нативных расширений от rbenv.
#
# Использование: ./ios/scripts/patch_xcode.sh [путь-к-Godot.xcodeproj]

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
GEM_HOME_DIR="$ROOT/build/gems"
PROJECT="${1:-$ROOT/build/xcode/Godot.xcodeproj}"
RUBY="/usr/bin/ruby"
GEM="/usr/bin/gem"
# 1.28+ тянет nkf с нативной сборкой, которая не собирается системным Ruby 2.6.
XCODEPROJ_VERSION="1.27.0"

if [[ ! -d "$PROJECT" ]]; then
  echo "Xcode-проект не найден: $PROJECT (сначала запустите scripts/export_ios.sh)"
  exit 1
fi

# ruby/setup-ruby в CI выставляет RUBYOPT=-rbundler/setup; для системного Ruby
# это ломает загрузку xcodeproj из build/gems.
CLEAN_ENV=(env -u RUBYOPT -u BUNDLE_GEMFILE -u BUNDLE_PATH -u BUNDLE_APP_CONFIG)

if ! "${CLEAN_ENV[@]}" GEM_HOME="$GEM_HOME_DIR" GEM_PATH="$GEM_HOME_DIR" "$RUBY" -e "require 'xcodeproj'" 2>/dev/null; then
  echo "── Установка гема xcodeproj в build/gems (один раз) ──"
  mkdir -p "$GEM_HOME_DIR"
  "${CLEAN_ENV[@]}" "$GEM" install --no-user-install --install-dir "$GEM_HOME_DIR" --bindir "$GEM_HOME_DIR/bin" \
    --no-document xcodeproj -v "$XCODEPROJ_VERSION" >/dev/null
fi

cd "$ROOT"
"${CLEAN_ENV[@]}" GEM_HOME="$GEM_HOME_DIR" GEM_PATH="$GEM_HOME_DIR" \
  "$RUBY" "$ROOT/ios/scripts/patch_xcode.rb" "$PROJECT" "Godot" "$ROOT/ios/config/GoogleService-Info.plist"
