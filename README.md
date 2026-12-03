# Godot Core

Кор для iOS-игр на Godot 4.7: атрибуция AppsFlyer, пуши Firebase, config-режим
(web / game), собственный WebView поверх игры и экраны, которые требуют стор и ТЗ.
Сам геймплей здесь — заглушка «фантик»; при переносе кора в проект игры он заменяется.

Эталон поведения — Flutter-кор (`FlutterCore/USING CORE`) и Unity iOS-кор
(`Unity Core/EasyLaunch-Patch`); расхождения с ТЗ зафиксированы в
[`other data/roadmap.html`](other%20data/roadmap.html) (разделы 3–4).

## Структура

| Путь | Что там |
|---|---|
| `core/` | GDScript-ядро: конфиг, хранилище, config-клиент, координатор запуска, пуши, мосты, экраны |
| `game/` | Фантик (тестовый канвас). При переносе заменяется реальной игрой |
| `ios/plugins_src/` | Исходники нативных плагинов (ObjC++): WebView, Push, AppsFlyer, FCM |
| `ios/scripts/` | Сборка плагинов, патч Xcode-проекта (SPM/plist/entitlements/NSE) |
| `ios/extension/` | Notification Service Extension (картинки в пушах) |
| `scripts/` | Локальные скрипты: тесты, экспорт, шаблоны, синк плагинов |
| `fastlane/` | Lanes: сертификаты/профили (match), TestFlight, метаданные, скриншоты |
| `descriptions/`, `Screenshots/`, `appstore_config.yml` | ASO-материалы для App Store |
| `other data/` | Роадмап, тесты, инструменты. В Godot не импортируется (`.gdignore`) |
| `.github/workflows/` | CI: тесты, сборка, релиз в TestFlight, метаданные, скриншоты, сертификаты |

## Новый проект из шаблона

Этот репозиторий — шаблон. Новый проект создаётся одной командой:

```bash
make new_project NAME="My Game" BUNDLE_ID=com.studio.mygame
```

Скрипт копирует шаблон в `~/Desktop/Work/iOS Project/My Game` (без `.git`, `.godot`,
`build`, `docs`, `other data`), заполняет `project_config.yaml`, делает первый
коммит, создаёт приватные репозитории `my-game` и `my-game-secrets` (имя репо —
slug проекта), заводит Actions-секреты и открывает Godot.

- GitHub-токен читается из `$GITHUB_TOKEN`, `~/.config/godot-template/token`
  или `gh auth token`; в репозиторий он не пишется.
- Остальные значения (`app_store_id`, `appsflyer_dev_key`, `endpoint_url`,
  `team_id`, `game_scene`) правятся в `project_config.yaml` и применяются
  командой `make setup`.
- Ручные шаги после создания: `ios/config/GoogleService-Info.plist`, ключи
  `APPSTORE_*`, `APPLE_TEAM_ID`, `APPLE_CONNECT_EMAIL`, ASO-файлы.

Подробный порядок — в **[SETUP.md](SETUP.md)**. Чтобы создавать проекты через
GitHub Templates, включите в настройках репозитория **Template repository**.

## Быстрый старт (локально)

```bash
./scripts/run_tests.sh              # headless-тесты логики ядра (без iOS)
./scripts/setup_templates.sh        # один раз: export-шаблон iOS (~1.3 ГБ)
./ios/scripts/build_plugins.sh      # сборка нативных плагинов (debug+release)
./scripts/sync_plugins.sh           # раскладка плагинов в res://ios/plugins
./scripts/export_ios.sh debug       # Xcode-проект в build/xcode
./ios/scripts/patch_xcode.sh        # SPM Firebase/AppsFlyer, plist, entitlements, NSE
xcodebuild -project build/xcode/Godot.xcodeproj -scheme Godot \
  -configuration Debug -destination 'generic/platform=iOS' \
  -derivedDataPath build/dd CODE_SIGNING_ALLOWED=NO build
```

## Перенос в проект игры

- **[SETUP.md](SETUP.md)** — пошаговый туториал: какие файлы копировать, что
  настраивать, локальная проверка, секреты GitHub и запуск воркфлоу по порядку
  (браузерная версия — **[SETUP.html](other%20data/SETUP.html)**).
- **[PORTING.md](PORTING.md)** — краткий флоу (игра → кор → CI → App Store).

Коротко:

1. Игра живёт в `game/` и общается с кором только через автолоад `HatchCore`.
2. В проект игры копируются папки кора (`core/`, `ios/`, `scripts/`, `fastlane/`,
   `.github/workflows/`, `export_presets.cfg`, `Gemfile`, ASO-файлы) + автолоад
   в `project.godot`.
3. Настройка — в `core/config/core_settings.gd`, `export_presets.cfg`,
   `ios/config/GoogleService-Info.plist`, `appstore_config.yml`; секреты — в GitHub.
4. CI: `ios_setup` → `generate_certs` → `build_and_upload` (TestFlight) →
   `upload_metadata` / `upload_screenshots`.

## Контракт ядро ↔ нативные плагины

События забираются опросом раз в 250 мс (`take_events()` возвращает JSON-массив):

- `HatchAppsFlyer`: `start`, `get_appsflyer_uid`; события `conversion` / `deeplink`
- `HatchPush`: `request_permission`, `open_settings`, `register_for_remote_notifications`,
  `show_local_notification`; события `tap` (url, message_id, seq), `permission`, `apns`
- `HatchFCM`: `get_fcm_token`, `get_firebase_project_id`, `is_ready`; событие `token`
- `HatchWebView`: `open`, `close`, `load_url`, `is_open`, `set_user_agent`; событие `closed`

Почему pull-модель: нативные сигналы Godot не экспортируются в iOS-шаблонах,
а bound-методы доступны (`Engine.get_singleton(...)`).

## Config-запрос

`POST {endpoint}/config.php` — payload из conversion/UDL данных AppsFlyer + полей
приложения (см. `core/services/payload_builder.gd`); ответ: `ok`, `url`, `expires`.
Открытие пуша репортится в `PUT {endpoint}/interaction.php` (message_id + af_id).

## Тесты

```bash
./scripts/run_tests.sh
```

Покрыто: payload (приоритет conversion над deeplink), решения координатора
(web/game/кэш/retry), кулдаун пуш-экрана 3 дня, seq-логика тапов, хранилище.

## Ограничения окружения (эта машина)

Официальный iOS-шаблон Godot 4.7.1 для симулятора — x86_64, а рантаймы симулятора
на Apple Silicon — arm64, поэтому прогон в симуляторе с официальными шаблонами
невозможен. Рантайм-проверка — на устройстве (с подписью) или в CI с собранным из
исходников Godot. Подробности и план — в роадмапе.
