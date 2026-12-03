#!/usr/bin/env bash
# Скачивание export-шаблона iOS (один раз, ~1.3 ГБ) в build/templates.
# Шаблон нужен для экспорта Xcode-проекта (scripts/export_ios.sh).

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="$ROOT/build/templates"
VERSION="4.7.1-stable"
URL="https://github.com/godotengine/godot/releases/download/$VERSION/Godot_v${VERSION}_export_templates.tpz"

if [[ -f "$DEST/templates/ios.zip" ]]; then
  echo "Шаблон уже на месте: $DEST/templates/ios.zip"
  exit 0
fi

mkdir -p "$DEST"
cd "$DEST"

echo "── Скачивание export-шаблонов Godot $VERSION (~1.3 ГБ, извлекаем только ios.zip) ──"
curl -sL --fail "$URL" -o templates.tpz
tar -xf templates.tpz templates/ios.zip templates/version.txt
rm -f templates.tpz
echo "Готово: $DEST/templates/ios.zip"
