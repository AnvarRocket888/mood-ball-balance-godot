# SETUP.md — пошаговая настройка кора в новом проекте

> Браузерная версия этой инструкции — **[SETUP.html](other%20data/SETUP.html)** (та же
> информация с навигацией и оформлением). При расхождении верен этот файл.

Инструкция для разработчика, который добавляет кор в проект игры и доводит его
до автоматической сборки в TestFlight. Все шаги идут по порядку: файлы → Godot →
настройки → Firebase/AppsFlyer → локальная проверка → GitHub → воркфлоу.

> Кор рассчитан на **Godot 4.7+** (нативные плагины собраны под 4.7.1) и **iOS 15+**.

---

## Быстрый путь: новый проект из шаблона

Если репозиторий используется как шаблон, шаги 1–7 ниже делает скрипт:

```bash
make new_project NAME="My Game" BUNDLE_ID=com.studio.mygame
```

Что происходит:

1. шаблон копируется в `~/Desktop/Work/iOS Project/My Game` без `.git`, `.godot`, `build`,
   `docs`, `other data`;
2. в `project_config.yaml` пишутся `app_name` и `bundle_id`, затем выполняется
   `make setup` — значения раскладываются в `project.godot`,
   `export_presets.cfg`, `core/config/core_settings.gd`, `build_config.json`,
   `appstore_config.yml`;
3. создаётся первый коммит и приватные GitHub-репозитории `my-game` и
   `my-game-secrets` (имя репозитория — slug проекта);
4. в Actions заводятся секреты `GH_PAT`, `MATCH_REPOSITORY`, `MATCH_PASSWORD`,
   `IOS_BUNDLE_ID` и, если заданы, `APPLE_TEAM_ID`, `APPLE_CONNECT_EMAIL`;
5. Godot открывает проект.

Токен GitHub: `$GITHUB_TOKEN` → `~/.config/godot-template/token` (chmod 600) →
`gh auth token`. В репозиторий токен не попадает.

После создания вручную:

| Что | Где |
|---|---|
| App Store ID, AppsFlyer Dev Key, endpoint, team id, сцена игры | `project_config.yaml`, затем `make setup` |
| Firebase | `ios/config/GoogleService-Info.plist` |
| Ключ App Store Connect | секреты `APPSTORE_ISSUER_ID`, `APPSTORE_KEY_ID`, `APPSTORE_P8` |
| Команда и аккаунт Apple | секреты `APPLE_TEAM_ID`, `APPLE_CONNECT_EMAIL` |
| Метаданные и скриншоты | `appstore_config.yml`, `descriptions/`, `Screenshots/` |

Порядок воркфлоу тот же, что в разделе 10. Без скрипта шаги 1–7 выполняются
руками, как описано ниже.

---

## 0. Что подготовить заранее

Запросите у менеджера (без этих данных дальше идти нельзя):

| Данные | Зачем |
|---|---|
| Bundle ID (`com.company.game`) | идентификатор приложения |
| Apple ID приложения (числовой, из App Store Connect) | `store_id` в config-запросе |
| AppsFlyer Dev Key | инициализация атрибуции |
| URL config-эндпоинта (HTTPS) | серверная логика запуска |
| `GoogleService-Info.plist` | Firebase Cloud Messaging |
| Название приложения для стора | метаданные App Store |

Аккаунты, к которым нужен доступ:

- **App Store Connect** — с ролью Admin/App Manager (для API-ключа, TestFlight, метаданных);
- **Apple Developer** — созданные Bundle ID: `com.company.game` и
  `com.company.game.NotificationServiceExtension` (для пуша с картинками);
- **GitHub** — репозиторий игры с правами на Actions и Secrets;
- **AppsFlyer** — аккаунт с созданным приложением (для пуша также нужен APNs-ключ
  в Firebase — это делает менеджер/тот, у кого доступ).

⚠️ **Firebase-проект не менять без согласования с менеджером — это сломает пуши.**

---

## 1. Какие файлы кора копировать в проект игры

Скопируйте в корень проекта игры (заменяя/сливая существующие):

```
core/                            # GDScript-ядро (обязательно)
ios/                             # нативные плагины, скрипты сборки, патч Xcode (обязательно)
main.gd, main.tscn               # корневая сцена кора (обязательно)
scripts/                         # тесты/экспорт/шаблоны (обязательно)
fastlane/                        # lanes: сертификаты, TestFlight, мета, скриншоты (обязательно)
Gemfile                          # зависимости fastlane (обязательно)
export_presets.cfg               # iOS presets: gray (с плагинами) и white (обязательно)
build_config.json                # сцена white-сборки (нужно для white)
.github/workflows/               # CI (обязательно)
appstore_config.yml              # общие метаданные App Store
descriptions/                    # локализованные описания
Screenshots/                     # исходники скриншотов
PORTING.md, SETUP.md, README.md  # документация (по желанию)
other data/                      # роадмап и тесты (по желанию; в экспорт не попадает)
```

Что **не** копировать (генерируется/своё):

- `ios/plugins/` — собирается `build_plugins.sh`;
- `build/` — рабочий каталог сборки;
- `ios/config/GoogleService-Info.plist` — это **ваш** файл из Firebase (шаг 5);
- `game/` — вместо фантика у вас своя игра (см. шаг 3).

Также слейте в свои файлы (не перезаписывайте свои правила целиком):

- `.gitignore` — строки для игнора артефактов (`build/`, `ios/plugins/`, `*.xcframework/`,
  `ios/config/GoogleService-Info.plist`, `.godot/`);
- `.gitattributes`, `.editorconfig` — по желанию.

### Если игра уже лежит в этом корне, а кор добавляется сверху

Рекомендуемая раскладка после слияния:

```
project.godot
main.tscn                      # сцена кора (корневая)
game/                          # ваши сцены/скрипты/ассеты игры
core/, ios/, scripts/, ...     # кор
```

Все файлы игры держите внутри `game/` — тогда кор можно обновлять (заменить папки
кора), не трогая игру.

---

## 2. Настройка `project.godot`

В своём `project.godot` добавьте/проверьте (остальное не трогайте):

```ini
[application]
run/main_scene="res://main.tscn"        ; корневая сцена кора

[autoload]
HatchCore="*res://core/hatch_core.gd"   ; автолоад ядра

[rendering]
renderer/rendering_method="mobile"
textures/vram_compression/import_etc2_astc=true   ; требование iOS-экспорта Godot

[display]
window/size/viewport_width=1080          ; по вкусу вашей игры
window/size/viewport_height=1920
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"
window/handheld/orientation=1            ; желаемая ориентация игры
```

Без `import_etc2_astc=true` iOS-экспорт Godot завершится ошибкой конфигурации.

---

## 3. Сцена игры и связь игры с кором

1. Откройте `core/config/core_settings.gd` и укажите путь к сцене игры:

   ```gdscript
   const GAME_SCENE := "res://game/scenes/main_game.tscn"  # ваша сцена
   ```

2. Кор сам показывает: загрузочный экран → (при необходимости) «Нет интернета» →
   экран пуш-разрешения → WebView **или** вашу сцену. Игре ничего показывать не надо.

3. Игра общается с кором только через автолоад:

   ```gdscript
   HatchCore.open_policy()             # политика во встроенном WebView
   HatchCore.open_help()               # помощь
   HatchCore.open_in_webview(url)      # любая ссылка
   HatchCore.close_webview()
   ```

   Полный список сигналов (если нужно реагировать в игре) — `core/core_signals.gd`.

> **White-сборка.** Путь к главной сцене без кора задаётся не в `core_settings.gd`,
> а в `build_config.json` в корне проекта:
>
> ```json
> { "white_main_scene": "res://game/scenes/fake_game.tscn" }
> ```
>
> В workflow выберите `build_type: white` — Godot возьмёт эту сцену, исключит
> `core/*` и не будет подключать SDK.

---

## 4. Заполнить `core/config/core_settings.gd`

Это единственный файл, обязательный к правке под проект:

| Поле | Что вписать |
|---|---|
| `BUNDLE_ID` | bundle id приложения (`com.company.game`) |
| `APP_STORE_ID` | числовой App Store ID, только цифры (без `id`) |
| `APP_NAME` | название приложения для User-Agent WebView (`appname/...`); пробелы заменятся на `_` |
| `APPSFLYER_DEV_KEY` | Dev Key из AppsFlyer → App Settings |
| `ENDPOINT_URL` | базовый HTTPS-URL сервера (без слэша); эндпоинты `/config.php`, `/interaction.php` добавляются кором |
| `URL_PRIVACY_POLICY`, `URL_HELP` | ссылки политики и помощи (обязательны для модерации) |
| `GAME_SCENE` | путь к сцене игры (шаг 3) |
| `IMAGE_*` | фоны экранов и логотип (см. ниже) |
| `BUTTON_*`, `NO_INTERNET_PANEL_*` | оформление кнопок и панели «нет интернета» |
| `TEXT_*`, `COLOR_*` | тексты и цвета экранов кора (по желанию) |
| таймауты | оставьте значения по умолчанию, если менеджер не просил иное |

### Оформление экранов: фоны, картинки, кнопки

Все картинки кладутся в `core/assets/` (или в любое место проекта — путь указывается
в `core_settings.gd`), подробный гайд — в `core/assets/README.md`.

**Фоны** (всегда квадрат **2000×2000**, масштабируются «cover» — заполняют экран
целиком в любой ориентации, лишнее обрезается, без полей и растяжения):

| Константа | Экран |
|---|---|
| `IMAGE_BACKGROUND_LOADING` | загрузка |
| `IMAGE_BACKGROUND_PUSH` | запрос уведомлений (обычно одна картинка со всем артом и логотипом) |
| `IMAGE_BACKGROUND_NO_INTERNET` | «Нет интернета» |
| `IMAGE_LOGO` | логотип на загрузке (пусто — иконка проекта `icon.svg`) |

```gdscript
# пример: положили core/assets/background_push.png
const IMAGE_BACKGROUND_PUSH := "res://core/assets/background_push.png"
```

Важное держите в центре квадрата — при повороте края обрезаются.
Пустая строка = запасной однотонный фон (`COLOR_BG`).

**Кнопки.** По умолчанию рисуются кодом из цветов в `core_settings.gd`:
`BUTTON_PRIMARY_*` (заливка/hover/pressed, цвет и толщина рамки, скругление, цвет
текста) и `BUTTON_SKIP_*`. Если нужен готовый арт — положите **9-patch PNG** и
укажите `BUTTON_PRIMARY_TEXTURE` / `BUTTON_SKIP_TEXTURE` (например 300×120,
одинаковые края ~30 px).

**Панель «нет интернета».** `NO_INTERNET_PANEL_*` — цвета заливки/рамки и цвет
текста; либо `NO_INTERNET_PANEL_TEXTURE` — 9-patch картинка панели.

Тексты и окончательные размеры/позиции элементов уже настроены под референсы
(портрет: всё снизу по центру; ландшафт: текст слева, кнопки справа) и
пересчитываются под любой экран.

---

## 5. Firebase (пуши)

1. Положите файл `GoogleService-Info.plist` (из Firebase-консоли проекта игры)
   в `ios/config/GoogleService-Info.plist`.

   > Файл в git не хранится (исключён `.gitignore`) — на каждой машине/CI он должен
   > быть на месте. Для CI файл можно передать секретом (см. шаг 10, опция).

2. Проверьте, что в `GoogleService-Info.plist`:
   - `BUNDLE_ID` совпадает с bundle id приложения;
   - APNs-ключ (`.p8`) уже загружен в Firebase → Cloud Messaging — если нет,
     передайте ключ менеджеру (это часть настройки Firebase-проекта).

3. Если файла нет — кор не падает: FCM просто отключается, а в config-запрос
   не попадут `push_token` и `firebase_project_id` (см. ТЗ, раздел Firebase).

---

## 6. Настроить `export_presets.cfg`

В секции `[preset.0.options]`:

```ini
application/bundle_identifier="com.company.game"
application/app_store_team_id="XXXXXXXXXX"     ; Team ID из Apple Developer (членство)
application/short_version="1.0"                ; версия для App Store
application/version="1.0"                      ; билд (в CI перезаписывается run_number)
```

Плагины `plugins/HatchAppsFlyer`, `plugins/HatchFCM`, `plugins/HatchPush`,
`plugins/HatchWebView` — уже `true`, не выключайте.
`application/export_project_only=true` — так экспорт не требует подписи на этапе
экспорта (подпись добавляется позже в пайплайне).

Иконку и заставку настройте в редакторе Godot (Export → iOS → Icons/Storyboard)
по требованиям ТЗ (иконка без полей, заставка с индикатором).

---

## 7. ASO-материалы (страница App Store)

- `appstore_config.yml` — общие поля для всех локалей: `app_name`, `subtitle`,
  `keywords`, `support_url`, `marketing_url`, `privacy_url`;
- `descriptions/gr/<locale>.txt` и `descriptions/wh/<locale>.txt` — описания
  (имя файла — код Apple: `en-US`, `ru`, `de-DE`, ...);
- `Screenshots/gr/<device>/NN.png` и `Screenshots/wh/<device>/NN.png` —
  скриншоты (`iphone` 1242×2688, `ipad` 2048×2732; иной размер — ресайзнется сам).

Группы gr/wh — разметка ASO по ТЗ (серый/белый фон). Положите файлы в те группы,
которые выдал менеджер.

---

## 8. Локальная проверка перед CI

Выполняйте из корня проекта:

```bash
# 1. Тесты логики ядра (без iOS) — ожидаем "60 passed, 0 failed"
./scripts/run_tests.sh

# 2. Один раз: скачать export-шаблон iOS (~1.3 ГБ)
./scripts/setup_templates.sh

# 3. Собрать нативные плагины (первый раз скачает заголовки Godot ~47 МБ)
./ios/scripts/build_plugins.sh

# 4. Разложить плагины в res://ios/plugins
./scripts/sync_plugins.sh

# 5. Экспорт Xcode-проекта (debug — быстрее)
./scripts/export_ios.sh debug

# 6. Патч Xcode: SPM Firebase/AppsFlyer, plist, entitlements, NSE
./ios/scripts/patch_xcode.sh

# 7. Сборка без подписи — ожидаем "BUILD SUCCEEDED"
xcodebuild -project build/xcode/Godot.xcodeproj -scheme Godot \
  -configuration Debug -destination 'generic/platform=iOS' \
  -derivedDataPath build/dd \
  CODE_SIGNING_ALLOWED=NO CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO build
```

Для white-сборки шаги 3, 4 и 6 не нужны: `BUILD_FLAVOR=white ./scripts/export_ios.sh release`
берёт сцену из `build_config.json`, исключает `core/*` и не подключает SDK.

Ожидаемая цепочка в логах экспорта: плагины подключены (`dummy.cpp` с `hatch_*_init`),
в `build/xcode/Godot/dylibs/ios/plugins/` лежат xcframework'и.

### Проверка на устройстве (вручную)

1. Откройте `build/xcode/Godot.xcodeproj` в Xcode.
2. В настройках таргета **Godot** выберите свою Team (Signing & Capabilities).
   Для NSE-таргета — то же самое (бандл `...NotificationServiceExtension`).
3. Подключите устройство и запустите.
4. В консоли (Xcode → Devices/Console или прямо в логе) найдите строку ядра:

   ```
   [Core][core] native plugins: HatchAppsFlyer, HatchFCM, HatchPush, HatchWebView
   ```

   Если там `none` — плагины не собраны или не включены в preset (повторите шаги 3–5).
5. Проверьте сценарии ТЗ: первый запуск, офлайн + Retry, экран пушей, WebView,
   политика/помощь из настроек фантика.

> Симулятор: официальные шаблоны Godot 4.7.1 содержат x86_64-only библиотеку
> симулятора, а симуляторы на Apple Silicon — arm64, поэтому прогон в симуляторе
> с официальными шаблонами невозможен. Проверяйте на устройстве.

---

## 9. Подготовка GitHub-репозитория

1. Запушьте проект игры (вместе с кором) в GitHub.
2. Репозиторий должен быть приватным/организационным — там будут лежать секреты.

### Секреты (Settings → Secrets and variables → Actions → New repository secret)

| Секрет | Где взять |
|---|---|
| `APPSTORE_ISSUER_ID` | App Store Connect → Users and Access → Integrations → App Store Connect API → Issuer ID |
| `APPSTORE_KEY_ID` | там же, при создании ключа |
| `APPSTORE_P8` | содержимое скачанного `.p8` (скачивается один раз!) |
| `GH_PAT` | GitHub → Settings → Developer settings → Personal access tokens (scopes: repo, admin:repo_hook, admin:org) — только для шага «Один раз» |
| `MATCH_REPOSITORY` | приватный репозиторий сертификатов, формат `org/repo` (создайте пустой заранее) |
| `MATCH_PASSWORD` | придумайте сами — пароль шифрования репозитория сертификатов |
| `IOS_BUNDLE_ID` | `com.company.game` |
| `APPLE_TEAM_ID` | Apple Developer → Membership → Team ID |
| `APPLE_CONNECT_EMAIL` | Apple ID (он же для портала разработчика) |
| `APP_VERSION` | (опционально) версия для меты/сборки, напр. `1.0` |

`MATCH_DEPLOY_KEY` вручную добавлять **не нужно** — его создаст и положит в секреты
воркфлоу «iOS One-Time Setup» (шаг 10.1).

---

## 10. Первый запуск воркфлоу (по порядку)

Заходите в Actions и запускайте воркфлоу строго по порядку. После каждого —
что должно получиться:

### 10.1 `iOS One-Time Setup` → Run workflow

- Что делает: генерирует ed25519 deploy-ключ, добавляет публичную часть в
  `MATCH_REPOSITORY` (репозиторий должен уже существовать) и кладёт приватную
  в секрет `MATCH_DEPLOY_KEY`.
- Ожидаемо: job зелёный; в секретах появился `MATCH_DEPLOY_KEY`; в match-репозитории
  появился deploy key `MATCH_DEPLOY_KEY for <owner>/<repo>`.
- Если ранее запускали свой `fastlane.yml`, созданный старым плагином, — можно удалить
  (у нас свои воркфлоу).

### 10.2 `Generate iOS Certs` → Run workflow

- Что делает: создаёт сертификат подписи (**Apple Distribution**, один на команду)
  и provisioning profiles для обоих bundle id (app + NSE), складывает в
  репозиторий сертификатов.
- **Имена профилей** (задаются в `fastlane/Fastfile` параметром `profile_name`,
  без дефолтного префикса «match AppStore»):
  - приложение: `<IOS_BUNDLE_ID>` (например `com.company.game`);
  - расширение: `<IOS_BUNDLE_ID>.NotificationServiceExtension`.
- Требует: `MATCH_PASSWORD` (задан на шаге 9), `IOS_BUNDLE_ID`, App Store ключи.
- Ожидаемо: зелёный job, в репозитории сертификатов появились `certs/` и `profiles/`.

> Если профили уже создавались раньше с дефолтными именами (`match AppStore …`),
> удалите их в Apple Developer → Certificates, Identifiers & Profiles → Profiles,
> чтобы не оставались дубликаты. Новые создадутся с именами выше.

### 10.3 `Build & Upload iOS (TestFlight)` → Run workflow

- `build_type: gray` — нативные плагины → экспорт Godot (`main.tscn` + core) →
  патч Xcode → подпись через match → IPA → TestFlight.
- `build_type: white` — экспорт Godot (сцена из `build_config.json`, без core) →
  подпись через match → IPA → TestFlight. Плагины и патч Xcode пропускаются.
- Номер сборки — `github.run_number`, версия — из `APP_VERSION` или preset.
- Ожидаемо: зелёный job; через несколько минут билд появится в TestFlight
  (обработка Apple — до 15–30 минут).
- Если упало «no profiles found» → пересоздайте профили локально:
  `bundle exec fastlane ios sync_certificates_for_build`.

### 10.4 `📝 Upload App Store Metadata` → Run workflow

- Что делает: собирает описания из `descriptions/gr|wh` + `appstore_config.yml`
  и заливает на страницу приложения (без бинарника).
- Укажите `app_version` (например `1.0`).
- Ожидаемо: в App Store Connect появились описания/ключи/URL.
  Для новых приложений допускается известный warning «No data» — мета уже загружена.

### 10.5 `📸 Upload App Store Screenshots` → Run workflow

- Что делает: ресайзит скриншоты из `Screenshots/` и заливает их.
- Параметры: `app_version`, `locale_set` (`en-US only` / `all locales`).
- Ожидаемо: скриншоты появились на странице версии в App Store Connect.

### Дальше

`Build & Upload` запускается вручную (Run workflow) — новая сборка в TestFlight.
Остальные воркфлоу тоже ручные. Подробнее про назначение — `PORTING.md`, раздел 3.

---

## 11. Чек-лист приёмки

- [ ] Файлы кора скопированы, `project.godot` настроен (автолоад + etc2_astc)
- [ ] `GAME_SCENE` указывает на сцену игры
- [ ] `core_settings.gd` заполнен (bundle, App Store ID, dev key, endpoint, ссылки)
- [ ] `GoogleService-Info.plist` на месте (`ios/config/`)
- [ ] `export_presets.cfg`: bundle id, team id, версии
- [ ] `./scripts/run_tests.sh` — 60 passed
- [ ] Локальная сборка без подписи — BUILD SUCCEEDED
- [ ] На устройстве: `native plugins: ...` без `none`; сценарии ТЗ пройдены
- [ ] Секреты добавлены (таблица шага 9)
- [ ] `ios_setup` → `generate_certs` → `build_and_upload` — зелёные
- [ ] Мета и скриншоты загружены
- [ ] Пройден чеклист приёмки из ТЗ (пуши, диплинки, офлайн, редиректы, клавиатура)

---

## 12. Частые проблемы

| Симптом | Причина и решение |
|---|---|
| В логе `native plugins: none` | Плагины не собраны/не синхронизированы/не включены в preset: шаги 8.3–8.5, проверьте `plugins/Hatch*=true` |
| `[HatchFCM] GoogleService-Info.plist not found` | Не положили файл в `ios/config/` (шаг 5) — FCM выключен, остальное работает |
| Экспорт падает: «Cannot export… ETC2/ASTC» | Нет `textures/vram_compression/import_etc2_astc=true` в `project.godot` |
| Экспорт падает: «No Account for Team» | В preset стоит плейсхолдер `XXXXXXXXXX` — подставьте team id (или задайте секрет `APPLE_TEAM_ID` в CI) |
| `Native plugins: HatchWebView` есть, но WebView не открывается | Вызовите через `HatchCore.open_in_webview(url)` (не `OS.shell_open`) |
| Пуш не приходит | Firebase-проект/APNs-ключ/`aps-environment` — проверьте с менеджером; секреты и `GoogleService-Info.plist` должны совпадать с проектом |
| В CI «no profiles found» | Профили истекли/не созданы под новый bundle id — пересоздайте: `bundle exec fastlane ios sync_certificates_for_build` |
| Симулятор: приложение не устанавливается | Ожидаемо: официальный шаблон Godot 4.7.1 для симулятора x86_64-only (см. примечание шага 8) |
