# PORTING.md — флоу: игра → кор → App Store

Документ отвечает на вопросы: какие папки переносить из кора в проект игры,
где что настраивать и какие воркфлоу запускать.

> Пошаговая инструкция «под ключ» (с командами, шагами и секретами) —
> в **[SETUP.md](SETUP.md)** или **[SETUP.html](other%20data/SETUP.html)** (браузерная версия).
> Этот файл — краткая карта флоу.

---

## 1. Флоу разработки

### Этап 1. Разработка игры

Игра пишется как обычный Godot-проект. Рекомендуемая дисциплина:

- **все файлы игры** (сцены, скрипты, ассеты) держать в одной папке `game/`
  (в этом репозитории там сейчас фантик — заглушка);
- игру не связывать с кором напрямую: единственная точка общения — автолоад
  `HatchCore` (`HatchCore.open_policy()`, `HatchCore.open_help()`,
  `HatchCore.open_in_webview(url)`, `HatchCore.close_webview()` и сигналы
  из `core/core_signals.gd`). Тогда кор можно обновлять, не трогая игру.

### Этап 2. Подключение кора к игре

Когда игра готова — в проект игры добавляются папки кора (ниже). Папка `game/`
при этом остаётся игрой: кор её не трогает, игра не трогает папки кора.

### Этап 3. Настройка под проект (единственные места правок)

Заполняются значения под конкретную игру:

| Что | Где |
|---|---|
| AppsFlyer dev key, App Store ID, bundle id, endpoint, тексты, ссылки политики/помощи | `core/config/core_settings.gd` |
| Bundle id / App Store Team ID / версия | `export_presets.cfg` (или env `IOS_BUNDLE_ID`, `APPLE_TEAM_ID`, `APP_VERSION` в CI) |
| Firebase-проект | `ios/config/GoogleService-Info.plist` (не менять проект Firebase без согласования — сломает пуши) |
| Метаданные App Store | `appstore_config.yml` + `descriptions/gr|wh/<locale>.txt` |
| Скриншоты App Store | `Screenshots/gr|wh/<device>/NN.png` |
| Иконки/заставка | `icon.svg`, presets в `export_presets.cfg` |

### Этап 4. CI (GitHub Secrets)

Один раз настраиваются секреты репозитория игры:

| Секрет | Назначение |
|---|---|
| `APPSTORE_ISSUER_ID`, `APPSTORE_KEY_ID`, `APPSTORE_P8` | App Store Connect API ключ (сертификаты, профили, TestFlight, ASO) |
| `GH_PAT` | только для первичной настройки (`ios_setup.yml`) |
| `MATCH_REPOSITORY`, `MATCH_DEPLOY_KEY`, `MATCH_PASSWORD` | приватный репозиторий сертификатов/профилей (fastlane match) |
| `IOS_BUNDLE_ID` | bundle id приложения |
| `APPLE_TEAM_ID`, `APPLE_CONNECT_EMAIL` | команда и аккаунт |
| `APP_VERSION` | версия для App Store (опционально) |

---

## 2. Какие папки/файлы переносить из кора в проект игры

```
core/                     — GDScript-ядро (вся логика запуска/пуша/WebView)
ios/                      — нативные плагины, скрипты сборки, патч Xcode, config, extension
scripts/                  — тесты, экспорт, шаблоны, синк плагинов
fastlane/                 — lanes: сертификаты, TestFlight, мета, скриншоты
.github/workflows/        — CI (можно выбрать нужные файлы)
export_presets.cfg        — iOS presets: gray и white (обязательно)
build_config.json         — путь к сцене white-сборки (нужно для white)
Gemfile                   — fastlane-зависимости
appstore_config.yml       — общие метаданные App Store
descriptions/             — локализованные описания
Screenshots/              — исходники скриншотов
```

Плюс в `project.godot` проекта игры:

1. Автолоад `HatchCore="*res://core/hatch_core.gd"`;
2. `rendering/textures/vram_compression/import_etc2_astc=true` (требование iOS-экспорта);
3. рендер `mobile`, нужная ориентация.

Папки `other data/` (роадмап/тесты) переносить не обязательно, но удобно:
она исключена `.gdignore` и не попадёт в экспорт.

---

## 3. Воркфлоу (что, когда и в каком порядке)

| Воркфлоу | Когда запускать | Что делает |
|---|---|---|
| `ios_setup.yml` | **один раз** при подключении CI | генерирует ed25519 deploy-ключ для существующего match-репозитория (lane `init_ci`) |
| `generate_certs.yml` | после setup (или смена аккаунта) | создаёт сертификаты подписи (`sync_certificates`) |
| `build_and_upload.yml` | вручную | `gray`: плагины → экспорт → патч → подпись → IPA → **TestFlight**; `white`: экспорт без core/SDK → подпись → IPA → **TestFlight** |
| `upload_metadata.yml` | вручную | загрузка описаний/названия/ключей на страницу App Store |
| `upload_screenshots.yml` | вручную | ресайз и загрузка скриншотов |

Порядок первого запуска в новом репозитории:
`ios_setup` → `generate_certs` → `build_and_upload` (первая сборка в TestFlight) →
`upload_metadata` → `upload_screenshots`.

---

## 4. Локальная сборка (без CI)

```bash
./scripts/run_tests.sh                     # логика ядра
./ios/scripts/build_plugins.sh             # нативные плагины (debug+release)
./scripts/sync_plugins.sh
./scripts/export_ios.sh release            # Xcode-проект (env: IOS_BUNDLE_ID/APPLE_TEAM_ID)
./ios/scripts/patch_xcode.sh               # SPM Firebase/AppsFlyer, plist, NSE

# white-сборка: сцена из build_config.json, без core/SDK (patch_xcode не нужен):
BUILD_FLAVOR=white ./scripts/export_ios.sh release

# без подписи:
xcodebuild -project build/xcode/Godot.xcodeproj -scheme Godot \
  -configuration Release -destination 'generic/platform=iOS' \
  -derivedDataPath build/dd CODE_SIGNING_ALLOWED=NO build

# с подписью и TestFlight (нужны секреты/сертификаты локально):
bundle exec fastlane ios beta
```
