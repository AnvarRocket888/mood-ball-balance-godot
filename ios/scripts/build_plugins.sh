#!/usr/bin/env bash
# Сборка собственных iOS-плагинов кора.
#
# Плагины пишутся как официальные godot-ios-plugins: C++/ObjC++ против заголовков
# движка, регистрация через ClassDB + Engine::add_singleton.
#
# ВАЖНО: Godot собирает шаблоны в двух конфигурациях, и они ABI-несовместимы
# (например ClassDB::bind_methodfi имеет разные сигнатуры при DEBUG_ENABLED).
# Поэтому плагин собирается в двух вариантах и упаковывается по multi-target
# конвенции: <plugin>.debug.xcframework + <plugin>.release.xcframework.
#
# Первый запуск скачает исходники заголовков Godot 4.7.1 (~47 МБ) в build/godot_headers
# и сгенерирует отсутствующие .gen.h. Всё это в gitignore и в игру не попадает.
#
# Использование:
#   ./ios/scripts/build_plugins.sh                 # все плагины
#   ./ios/scripts/build_plugins.sh hatch_ping      # конкретный плагин

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$ROOT/ios/plugins_src"
BUILD="$ROOT/build/plugins"
HEADERS="$ROOT/build/godot_headers"
GODOT_VERSION="4.7.1-stable"
GODOT_TARBALL="$ROOT/build/.cache/godot-$GODOT_VERSION.tar.xz"

# ── Подготовка заголовков движка ──────────────────────────────────────────────

prepare_headers() {
  if [[ -f "$HEADERS/core/object/object.h" && -f "$HEADERS/core/extension/gdextension_interface.gen.h" ]]; then
    return
  fi
  echo "── Подготовка заголовков Godot $GODOT_VERSION ──"
  mkdir -p "$HEADERS" "$(dirname "$GODOT_TARBALL")"

  if [[ ! -f "$GODOT_TARBALL" ]]; then
    echo "   скачиваю исходники (один раз)…"
    curl -sL --fail "https://github.com/godotengine/godot/releases/download/$GODOT_VERSION/godot-$GODOT_VERSION.tar.xz" \
      -o "$GODOT_TARBALL"
  fi

  echo "   распаковка core/servers/thirdparty/drivers…"
  rm -rf "$HEADERS"
  mkdir -p "$HEADERS"
  xz -dc "$GODOT_TARBALL" | tar -xf - -C "$HEADERS" --strip-components=1 \
    "godot-$GODOT_VERSION/core" \
    "godot-$GODOT_VERSION/servers" \
    "godot-$GODOT_VERSION/thirdparty" \
    "godot-$GODOT_VERSION/drivers/apple_embedded" \
    "godot-$GODOT_VERSION/drivers/apple" \
    "godot-$GODOT_VERSION/platform/ios" 2>/dev/null

  echo "   генерация .gen.h…"
  python3 "$ROOT/ios/scripts/gen_interface_header.py" \
    "$HEADERS/core/extension/gdextension_interface.json" \
    "$HEADERS/core/extension/gdextension_interface.gen.h"

  printf '#pragma once\n' > "$HEADERS/core/disabled_classes.gen.h"
  echo "   заголовки готовы"
}

prepare_headers

# ── Параметры сборки ──────────────────────────────────────────────────────────

COMMON_FLAGS=(
  -std=gnu++17
  -fmodules -fcxx-modules -fobjc-arc
  -fno-exceptions -fno-rtti
  -fvisibility=hidden
  -DNS_BLOCK_ASSERTIONS=1
  -DIOS_ENABLED -DUNIX_ENABLED -DCOREAUDIO_ENABLED -DNEED_LONG_INT
  -DPTRCALL_ENABLED
  -Wno-ambiguous-macro -Werror=return-type
  -I "$HEADERS"
  -I "$HEADERS/drivers/apple_embedded"
  -I "$HEADERS/platform/ios"
  -I "$SRC"
)

# Флаги вариантов. Синхронизировано с тем, как собираются сами шаблоны Godot:
# template_debug собирается с DEBUG_ENABLED, template_release — без.
VARIANT_FLAGS_DEBUG=(-O2 -DNDEBUG -DDEBUG_ENABLED)
VARIANT_FLAGS_RELEASE=(-O2 -DNDEBUG)

PLUGINS=("$@")
if [[ ${#PLUGINS[@]} -eq 0 ]]; then
  PLUGINS=()
  for dir in "$SRC"/*/; do
    [[ -d "$dir" ]] || continue
    name="$(basename "$dir")"
    # Папки без .gdip — поддержка (shared), не плагины.
    [[ -f "$dir$name.gdip" ]] || continue
    PLUGINS+=("$name")
  done
fi

if [[ ${#PLUGINS[@]} -eq 0 ]]; then
  echo "Не найдено ни одного плагина в $SRC"; exit 1
fi

# Сборка одной архитектуры: печатает путь к статической библиотеке.
build_arch() {
  local plugin="$1" sdk="$2" arch="$3" target="$4" outdir="$5"
  local variant_flags=("${@:6}")
  local plugin_src="$SRC/$plugin"
  local sdk_path
  sdk_path="$(xcrun --sdk "$sdk" --show-sdk-path)"

  mkdir -p "$outdir"
  local objects=()
  local sources=()
  # Исходники плагина + общие (shared) в каждую библиотеку.
  while IFS= read -r -d '' file; do
    sources+=("$file")
  done < <(find "$plugin_src" "$SRC/shared" -maxdepth 1 \( -name "*.cpp" -o -name "*.mm" -o -name "*.m" \) -print0)

  if [[ ${#sources[@]} -eq 0 ]]; then
    echo "Нет исходников в $plugin_src" >&2; exit 1
  fi

  for source in "${sources[@]}"; do
    local obj="$outdir/$(basename "${source%.*}").o"
    clang++ "${COMMON_FLAGS[@]}" "${variant_flags[@]}" \
      -arch "$arch" -isysroot "$sdk_path" -target "$target" \
      -c "$source" -o "$obj"
    objects+=("$obj")
  done

  local lib="$outdir/lib$plugin.a"
  rm -f "$lib"
  libtool -static -o "$lib" "${objects[@]}" >/dev/null
  echo "$lib"
}

# Сборка варианта (debug/release): device arm64 + simulator (arm64+x86_64 fat).
build_variant() {
  local plugin="$1" variant="$2"
  shift 2
  local variant_flags=("$@")

  local tags="$BUILD/$plugin/$variant"
  echo "   [$variant] device arm64"
  local device_lib
  device_lib="$(build_arch "$plugin" iphoneos arm64 "arm64-apple-ios15.0" "$tags/device-arm64" "${variant_flags[@]}")"

  echo "   [$variant] simulator arm64"
  local sim_arm64_lib
  sim_arm64_lib="$(build_arch "$plugin" iphonesimulator arm64 "arm64-apple-ios15.0-simulator" "$tags/sim-arm64" "${variant_flags[@]}")"

  echo "   [$variant] simulator x86_64"
  local sim_x86_lib
  sim_x86_lib="$(build_arch "$plugin" iphonesimulator x86_64 "x86_64-apple-ios15.0-simulator" "$tags/sim-x86_64" "${variant_flags[@]}")"

  local sim_lib="$tags/lib$plugin-simulator.a"
  rm -f "$sim_lib"
  lipo -create "$sim_arm64_lib" "$sim_x86_lib" -output "$sim_lib"

  local xcframework="$SRC/$plugin/$plugin.$variant.xcframework"
  rm -rf "$xcframework"
  xcodebuild -create-xcframework \
    -library "$device_lib" \
    -library "$sim_lib" \
    -output "$xcframework" >/dev/null
  echo "   → $plugin.$variant.xcframework"
}

for plugin in "${PLUGINS[@]}"; do
  echo "── Сборка плагина: $plugin ──"
  build_variant "$plugin" debug "${VARIANT_FLAGS_DEBUG[@]}"
  build_variant "$plugin" release "${VARIANT_FLAGS_RELEASE[@]}"
done

echo "Готово."
