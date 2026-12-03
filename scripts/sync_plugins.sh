#!/usr/bin/env bash
# Синхронизация собранных нативных плагинов в res://ios/plugins (вход для экспорта).
#
# Что делает: для каждой папки ios/plugins_src/<name>/ с файлом <name>.gdip
# копирует .gdip и все <name>*.xcframework (multi-target: debug/release) в ios/plugins/<name>/.
# Эти артефакты — результат build_plugins.sh, в git не хранятся.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SRC="$ROOT/ios/plugins_src"
DST="$ROOT/ios/plugins"

rm -rf "$DST"
mkdir -p "$DST"

found=0
for dir in "$SRC"/*/; do
  [[ -d "$dir" ]] || continue
  name="$(basename "$dir")"
  gdip="$dir$name.gdip"
  [[ -f "$gdip" ]] || continue

  shopt -s nullglob
  frameworks=("$dir"*.xcframework)
  shopt -u nullglob

  if [[ ${#frameworks[@]} -eq 0 ]]; then
    echo "Нет собранных .xcframework для $name — запустите ./ios/scripts/build_plugins.sh $name"
    exit 1
  fi

  mkdir -p "$DST/$name"
  cp "$gdip" "$DST/$name/"
  for framework in "${frameworks[@]}"; do
    cp -R "$framework" "$DST/$name/"
  done
  echo "→ ios/plugins/$name (${#frameworks[@]} framework)"
  found=$((found + 1))
done

if [[ $found -eq 0 ]]; then
  echo "Плагинов не найдено."
fi
