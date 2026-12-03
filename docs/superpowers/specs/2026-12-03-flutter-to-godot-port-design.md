# Порт Mood Ball Balance с Flutter на Godot — дизайн

Дата: 2026-12-03
Статус: на утверждении

## 1. Цель

Перенести существующее iOS-приложение Mood Ball Balance с Flutter на Godot 4.7
и выпустить обновление в App Store под тем же bundle id, без потери данных
пользователей.

Приложение — офлайн-дневник настроения: маятник, волна дня, еженедельный обзор,
космос с достижениями, квесты, магазин косметики, атлас созвездий, настройки,
бэкап. Flutter-версия: 9 141 строка Dart, 13 экранов, 6 кастомных painters,
26 ассетов (13 МБ).

## 2. Рамки

### Входит

- Порт всего пользовательского приложения в `game/` Godot-проекта.
- Сохранение текущего визуального языка и поведения экранов.
- Перенос данных из Flutter-версии при первом запуске Godot-сборки.
- Фото и голосовые заметки: камера, галерея, запись, воспроизведение.
- Интеграция с существующим кором: splash, пуш-разрешение, нет интернета,
  WebView, Firebase, AppsFlyer, config-режим.
- Тесты логики и приёмка на устройстве.

### Не входит

- Новые функции и редизайн.
- Android, iPad-специфика, локализации кроме английской.
- Облачная синхронизация, аккаунты.
- Медиа внутри JSON-бэкапа.
- Изменение серверного контракта config/interaction.
- Перенос SDK-состояния Flutter-кора (`isFirstStart`, `Organic`,
  `conversionData`, `runtimeStorage`). Godot-кор ведёт своё состояние сам.

## 3. Выбранный подход

Полный порт на GDScript. Flutter-репозиторий остаётся эталоном: запускается
рядом на устройстве/симуляторе для сверки экранов и поведения.

Почему не другие варианты:

- **Flutter внутри Godot** невозможен: в Godot нет Dart VM/Flutter runtime,
  `godot_flutter` работает в обратную сторону, транспайлера нет.
- **Flutter web в WKWebView** ломает Firebase push, AppsFlyer, камеру,
  микрофон, локальные уведомления; данные уходят в IndexedDB; риск отказа
  App Store по правилу 4.2.
- **Гибрид Flutter + Godot** оставляет два рантайма и не использует кор.

## 4. Архитектура

### 4.1. Место в проекте

```
main.tscn / main.gd            — кор, не меняется
core/                          — кор, точечные правки (см. 4.5)
game/
  scenes/app.tscn              — корневая сцена игры (GameRoot)
  scenes/tabs/                 — now, wave, retrospective, cosmos
  scenes/screens/              — drop, history, entry_detail, stats,
                                 settings, atlas, quests
  scenes/components/           — pendulum, wave_chart, landscape_view,
                                 heatmap, constellation_art, tag_chip,
                                 nav_tile, achievement_tile, shop_item_tile,
                                 insight_card, app_button, dialogs, tab_bar
  scripts/                     — GameRoot, навигация, экраны, компоненты
  model/                       — MoodEntry, каталоги, date utils
  services/                    — MoodStore, Backup, Insights, Streak,
                                 Achievements, Quests, Shop, Rewards,
                                 LegacyMigration, MediaService, Feedback
  theme/                       — Theme, цвета, стили текста, шрифты, иконки
  assets/                      — картинки, звуки, шрифт иконок
  config/                      — demo_mode.gd, ui_scale.gd
```

`CoreSettings.GAME_SCENE` указывает на `res://game/scenes/app.tscn`.
Белый флейвор не используется: приложению нужен кор и миграция.

### 4.2. Владение состоянием

`GameRoot` — единственный владелец состояния, аналог `MainScreen` во Flutter.

- `GameRoot` создаёт дочерний узел `MoodStore` (не автолоад) и `MediaService`.
- `MoodStore` хранит entries, stardust, shop, quests, atlas, настройки.
- Экраны получают ссылку на `GameRoot` через `setup(app, params)` и читают
  состояние только из `app.store`, меняют — только методами store.
- Store испускает сигналы: `entries_changed`, `wallet_changed`,
  `cosmetics_changed`, `quests_changed`, `atlas_changed`, `settings_changed`.
- Сохранение — после каждой мутации, атомарно: tmp-файл + rename, как в
  `core/storage/core_storage.gd`.

Autoload не добавляется: при web-режиме кор освобождает игру, и глобальный
стор остался бы висеть.

### 4.3. Навигация

- 4 вкладки создаются один раз и живут постоянно (как `CupertinoTabScaffold`),
  переключение — `visible`, без пересоздания. Сохраняются скроллы и состояние
  маятника.
- У каждой вкладки свой стек экранов, как у `CupertinoTabView`. Пушнутые
  экраны (`history`, `entry_detail`, `stats`, `settings`, `atlas`, `quests`)
  открываются поверх контента своей вкладки, нижняя панель остаётся видимой.
  При переключении вкладки её стек сохраняется.
- Переход — сдвиг справа налево, 300 мс; назад — обратный сдвиг. Свайп от
  левого края закрывает экран (как `CupertinoPageRoute`).
- `Drop` — не маршрут, а оверлей внутри вкладки Now с кроссфейдом 380 мс.
- Клавиатура: экраны с вводом поднимают контент над клавиатурой
  (`DisplayServer.virtual_keyboard_get_height()` + safe area).

### 4.4. UI-масштаб и тема

- Viewport 1080×1920, stretch `canvas_items`, aspect `expand` (как у кора).
- Ориентация — портрет (`window/handheld/orientation=1`). Flutter запирает
  контент в портрет; splash/push/error в Godot тоже станут портретными. Это
  принятое отклонение.
- Safe area: `DisplayServer.get_display_safe_area()` переводится в отступы
  `GameRoot`; нижняя панель и верхние бары учитывают вырез. Fallback —
  `hatch_platform.safe_area_insets()` (вырез в пикселях экрана).
- Шрифт — `SystemFont` с цепочкой `.SF UI Text`, `SF Pro Text`,
  `Helvetica Neue`; fallback — встроенный. Если на устройстве системный шрифт
  не подхватится, бандлим Inter (решение по результату device-теста).
- Размеры текста — из `AppTextStyles`, умноженные на 1080/390 ≈ 2.77:
  largeTitle 94, title 61, headline 47, body 44, secondary 42, caption 36,
  button 47. Тени текста — `FontVariation`/`Label` с outline или отдельный
  `Shadow`-ресурс; сохраняем мягкую тень `#99000000`.
- Статус-бар — светлый текст. Задаётся в `patch_xcode.rb`
  (`UIStatusBarStyle=UIStatusBarStyleLightContent`,
  `UIViewControllerBasedStatusBarAppearance=false`).
- Цвета — 1:1 из `lib/theme/app_colors.dart`.
- Иконки — `CupertinoIcons.ttf` из пакета `cupertino_icons 1.0.8` (та же
  версия, что во Flutter). Копируем шрифт и таблицу кодпоинтов для 49
  используемых иконок. Компонент `IconLabel` рисует глиф нужным цветом и
  размером.
- Компоненты темы: `Theme`-ресурс + скрипты `app_button.gd`, `nav_tile.gd`,
  `tag_chip.gd`, `screen_bar.gd`. Кнопки и карточки собираются из
  `StyleBoxFlat`, где Flutter использовал декор.

### 4.5. Правки кора

Кор не переписывается. Точечно:

1. `core/config/core_settings.gd`: bundle id, App Store ID, имя, AppsFlyer key,
   endpoint, тексты и цвета core-экранов, пути к фоновым картинкам и логотипу,
   `GAME_SCENE`.
2. `core/hatch_core.gd`: добавить тонкий `call_native(plugin, method, args)` и
   сигнал `native_event(plugin, event)`; включить `HatchMedia` и `HatchPlatform`
   в список опрашиваемых плагинов. Игровая логика не ходит в синглтоны напрямую.
3. `export_presets.cfg`: включить `plugins/HatchMedia=true` и
   `plugins/HatchPlatform=true` в gray-пресете.
4. `ios/scripts/patch_xcode.rb`: добавить `NSPhotoLibraryAddUsageDescription`
   только если понадобится сохранение в галерею (сейчас не нужно).

## 5. Данные

### 5.1. Модели

Порт 1:1, имена и идентификаторы совпадают с Flutter, иначе миграция и бэкап
сломаются.

- `MoodEntry`: `id`, `emotion` (строка), `intensity` 0..1, `timestamp`,
  `note`, `tags` (строки), `photoPath`, `voiceNotePath`.
  `signed_value`, `intensity_bucket`, `copy_with`.
  Внутренние переменные GDScript — snake_case, JSON-ключи — ровно как во
  Flutter (`photoPath`, `voiceNotePath`). Конвертация только в
  `to_dict`/`from_dict`, поэтому бэкап и миграция не требуют отдельного
  маппинга.
- `Emotion`: 8 значений, `axis_index`, `is_positive`, label/color/asset,
  `rest_angle_degrees`, `from_angle_degrees` (22.5° на полосу, 0..90).
- `MoodIntensity`: mild/moderate/strong, пороги 0.34 и 0.67.
- `MoodTag`: work/sleep/family/friends/health/exercise/money/weather.
- `QuestDefinition`: 4 квеста, награды 5/10/8/8.
- `Constellation`: 12 записей, цены 40..400, seed.
- `ShopItem`/`ShopCategory`: 12 предметов, цены 0..150.
- `Achievement`: 8 достижений, вычисляются на лету.
- `Insight`: текст + опциональная эмоция.

Время: новые записи пишем в локальном ISO-формате как Dart
(`YYYY-MM-DDTHH:MM:SS`), парсер принимает и `.000`. Группировка по дням —
локальное время, как в Flutter.

### 5.2. Хранилище

Один файл `user://mood_data.json`:

```json
{
  "version": 1,
  "entries": [ ... ],
  "stardust_balance": 0,
  "stardust_total_earned": 0,
  "shop_unlocked": ["aura_aurora"],
  "shop_selected": {"ballAura": "aura_classic"},
  "quests_claimed": ["2026-12-03T00:00:00.000:check_in"],
  "atlas_unlocked": ["quiet_anchor"],
  "settings": {"sound": true, "haptics": true}
}
```

Запись атомарная. При повреждении файла — лог, `user://mood_data.corrupt.json`,
старт с пустым состоянием.

Бэкап наружу — ровно Flutter-схема v1, чтобы JSON можно было переносить в обе
стороны:

```json
{"version":1,"entries":[...],"stardustBalance":0,"stardustTotalEarned":0,
 "unlockedItems":[...],"selectedItems":{"ballAura":"aura_classic"}}
```

Экспорт — в буфер обмена, импорт — из буфера, как в Flutter. Буфер обмена
делаем через `hatch_platform` (`UIPasteboard`), чтобы не зависеть от
поддержки `DisplayServer` на iOS.

### 5.3. Миграция с Flutter

Запускается один раз в `GameRoot._ready()`, до загрузки первого экрана.
Маркер — `legacy_migration_done` в `user://mood_data.json`.

1. `HatchPlatform.read_flutter_prefs()` читает `NSUserDefaults` и возвращает
   JSON всех ключей с префиксом `flutter.` (shared_preferences на iOS хранит
   их с этим префиксом; проверить дампом на устройстве).
2. Маппинг ключей:
   - `mood_entries` (JSON-строка) → `entries`;
   - `stardust_balance`, `stardust_total_earned` → числа;
   - `shop_unlocked_items`, `shop_selected_<category>` → shop;
   - `quests_claimed`, `atlas_unlocked` → наборы;
   - `settings_sound_enabled`, `settings_haptics_enabled` → настройки.
3. Формат ключей квестов сохраняется дословно:
   `'<dayStart.toIso8601String()>:<questId>'`, то есть
   `2026-12-03T00:00:00.000:check_in`. Иначе квесты можно забрать повторно.
4. Медиа: на iOS `user://` — это `Documents`
   (`OS_AppleEmbedded::get_user_data_dir()`), то есть тот же каталог, куда
   Flutter писал `moments/`. Поэтому копирование — самокопирование и может
   испортить файлы. Миграция только переписывает абсолютные пути
   `.../moments/<file>` на `user://moments/<basename>`; файл не копируется.
   На всякий случай сверить `HatchPlatform.documents_dir()` с
   `OS.get_user_data_dir()`: если каталоги разошлись, скопировать один раз.
   Отсутствующий файл → путь `null`, UI показывает placeholder. Новые
   `hatch_media` пишут сразу в `user://moments/`.
5. Маркер ставится только после успешного импорта. Если маркера нет, но в
   Godot уже есть данные (миграция когда-то пропустилась), — слияние, а не
   замена: записи объединяются по `id` (при конфликте побеждает Godot-версия),
   наборы shop/quests/atlas — union, кошелёк — `max`, настройки — Godot.
   Это аварийный путь; в норме данных ещё нет.
6. Ключи Flutter не удаляются — страховка от отката.
7. Если нативный плагин недоступен (например, запуск без кора) — миграция
   пропускается без маркера; приложение работает с тем, что уже есть, и
   повторит попытку на следующем запуске.
8. Если JSON не парсится — сырые данные сохраняются в
   `user://legacy_flutter_backup.json`, маркер ставится, приложение стартует
   пустым; ошибка логируется.

После миграции Flutter-приложение и Godot-приложение не делят состояние:
дальше источник истины — `mood_data.json`. Это осознанно: App Store не даёт
откатиться на старую версию.

## 6. Экраны

Все тексты — из `lib/utils/strings.dart`, переносятся константами.

| Flutter | Godot | Содержимое |
|---|---|---|
| `main_screen` | `GameRoot` + `TabBar` | 4 вкладки, загрузка, роутинг, диалоги |
| `pendulum_screen` | `tabs/now` | бейдж Stardust, подзаголовок, маятник, счётчик чек-инов, кроссфейд в drop |
| `stardust_drop_screen` | `screens/drop` (оверлей) | доска 8 рядов, 9 корзин, награда, 8 тегов, Continue/Skip |
| `wave_screen` | `tabs/wave` | карточка волны дня, инсайты, ссылки History/Stats, пустое состояние |
| `retrospective_screen` | `tabs/retrospective` | лок при <3 днях, волна недели, dip/lift + заметки, ландшафт |
| `cosmos_screen` | `tabs/cosmos` | streak, heatmap, достижения, квесты, магазин, ссылки Atlas/Settings |
| `history_screen` | `screens/history` | фильтр по эмоциям, группы по дням, переход в детали |
| `entry_detail_screen` | `screens/entry_detail` | заметка, теги, фото, голос, удаление |
| `stats_screen` | `screens/stats` | 4 плитки, полосы эмоций, топ-5 тегов |
| `settings_screen` | `screens/settings` | звук/вибро, экспорт/импорт/очистка |
| `atlas_screen` | `screens/atlas` | сетка 12 созвездий, покупка |
| `quests_screen` | `screens/quests` | 4 карточки, прогресс, Claim |

### Кастомная графика

| Flutter painter | Godot |
|---|---|
| `_PendulumPainter` | `Control._draw`: дуга, крепление, градиентная нить, точка pivota, размытые точки истории |
| `_BoardPainter` | `Control._draw`: звёздные пеги, ореолы, разделители корзин, подписи |
| `_WaveChartPainter` | `Control._draw`: dashed midline, Catmull-Rom кривая, градиентная заливка, точки, оси |
| `_LandscapePainter` | `Control._draw`: квадратичный Безье, градиентная заливка, гребень |
| `_StarPainter` | `Control._draw` + `star_path.gd`: 4-луч, свечение, заливка/контур |
| `_ConstellationPainter` | `Control._draw`: seeded 6–8 точек, линии, ореолы |

Анимации:

- Маятник: `_process` со spring-физикой (масса 1, stiffness 170/240, damping
  11/26), drag через `atan2`, порог коммита 0.12, радиус шара 78+26×fraction.
  На отпускании — фиксация эмоции по углу, вспышка, возврат пружиной.
- Drop: `Tween`-цепочка 8 шагов random walk, 220 мс на шаг, reveal 500 мс,
  skip 180 мс, squash масштаба, карточка награды 320 мс.
- Кроссфейд Now → Drop: 380 мс.
- Переходы экранов: 300 мс.
- Тег-чипы: 150 мс.
- Партиклы — `CPUParticles2D` с малыми лимитами; на mobile-рендере держим
  60 fps на целевом устройстве.

Обратная связь:

- Звуки — `AudioStreamPlayer` с WAV из `assets/sounds/`.
- Вибрация — `hatch_platform.haptic(type)` с `UIImpactFeedbackGenerator` /
  `UISelectionFeedbackGenerator`: medium, light, selection. Точки — как во
  Flutter `FeedbackService`.
- Настройки звука/вибрации гейтят оба канала.

## 7. Нативные плагины

### `hatch_platform`

- `read_flutter_prefs() -> String` — дамп `NSUserDefaults` с префиксом
  `flutter.`.
- `documents_dir() -> String`.
- `safe_area_insets() -> Dictionary` — вырез в пикселях экрана (fallback,
  если `DisplayServer.get_display_safe_area()` пуст).
- `set_clipboard(String)`, `get_clipboard() -> String`.
- `haptic(String)` — `medium` / `light` / `selection`.
- `open_app_settings()`.

### `hatch_media`

- `pick_photo(entry_id, source)` — `source` 0 = галерея (`PHPickerViewController`),
  1 = камера (`UIImagePickerController`). Ресайз до 1600 px, JPEG 0.85,
  нормализация EXIF, запись в `Documents/moments/<entry_id>_photo.jpg`.
- `start_recording(entry_id)` — `AVAudioRecorder`, m4a/AAC, моно.
- `stop_recording() -> String`.
- `play_audio(path)`, `stop_audio()`, `is_playing() -> bool`.
- `has_microphone_permission() -> bool`.
- События через pull-контракт: `photo_picked`, `recording_stopped`,
  `audio_finished`, `permission_denied`. Кор прокидывает их сигналом
  `native_event`.

Почему нативно, а не средствами движка:

- Godot не открывает камеру/галерею на iOS.
- Godot не декодирует m4a/AAC. Существующие голосовые заметки — m4a, поэтому
  воспроизведение идёт через `AVAudioPlayer`. Новые записи тоже m4a, чтобы
  совпадали с Flutter-файлами.
- `AVAudioSession` нужен для корректной работы с прерываниями и микрофоном.

Права: `NSCameraUsageDescription`, `NSMicrophoneUsageDescription`,
`NSPhotoLibraryUsageDescription` уже добавляет `patch_xcode.rb` для gray.
Системные фреймворки: `AVFoundation`, `PhotosUI`.

Порядок добавления плагина:

```bash
./ios/scripts/build_plugins.sh hatch_platform hatch_media
./scripts/sync_plugins.sh
```

## 8. Кор и бренд

Заполнить реальными значениями:

- bundle id: `com.jbrady26.moodballbalance`
- App Store ID: `6808678787`
- имя: `Mood Ball Balance`
- AppsFlyer dev key: `5Y9wdfJfs4dug3ogdte4v8`
- endpoint: `https://mood-ball-balance.com`
- версия Godot-сборки: `1.1.0 (2)` — выше текущей `1.0.0+1`

Скопировать `GoogleService-Info.plist` из Flutter-проекта в
`ios/config/`. Проверить, что Firebase-проект тот же.

CI-важно: файл сейчас в `.gitignore`. Если его не добавить в репозиторий
(или не инжектить шагом workflow из секрета), `patch_xcode.rb` молча
соберёт сборку без FCM. Закоммитить plist принудительно или добавить шаг
`GOOGLE_SERVICE_INFO` в `build_and_upload.yml`.

ATS: Flutter `Info.plist` разрешает
`NSAllowsArbitraryLoads`, `NSAllowsArbitraryLoadsForMedia`,
`NSAllowsArbitraryLoadsInWebContent`, `NSAllowsLocalNetworking`. Godot-кор
этих ключей не добавляет. Для паритета WebView и медиа добавить тот же
словарь `NSAppTransportSecurity` в `patch_xcode.rb` (или в iOS-пресет).
Это повторяет уже принятый App Store риск; сужать до HTTPS-only можно
отдельной задачей после релиза.

Core-экраны:

- Фоны: `background_nebula_soft.png` (loading, error),
  `background_nebula_horizon.png` (push).
- Логотип: `loading_wordmark.png` на loading; `logo_wordmark.png` на push.
- Цвета: фиолетовый градиент `#3C43CA → #23003C`, кнопка `#FFB301`,
  текст белый, skip `#7DF9F9F9`.
- Тексты: как во Flutter (bonuses/promos, casino).
- Картинки лежат в `game/assets/`; `CoreSettings` ссылается на них, дубликатов
  нет.

Проверить совместимость config-контракта: payload Godot
(`core/services/payload_builder.gd`) против Flutter
(`lib/core/services/sdk_initializer.dart`) и ответ сервера. Если поля
разойдутся — правится payload builder, а не сервер.

ASO-материалы (`appstore_config.yml`, `descriptions/`, `Screenshots/`) взять
из Flutter-репозитория, если они новее текущих в Godot.

Иконка и запуск: `Icon.png` из Flutter-репозитория (1024×1024) прогоняется через
настройки иконок iOS-пресета. Godot boot splash отключается (чёрный кадр),
дальше показывается core-экран загрузки с брендовым логотипом. Нативный
LaunchScreen приводится к фону `#23003C`, чтобы не было белой вспышки.

## 9. Ассеты

- 10 PNG шаров → `game/assets/images/emotions/`.
- 2 фона → `game/assets/images/backgrounds/`.
- 2 логотипа → `game/assets/images/branding/`.
- 6 UI-картинок → `game/assets/images/ui/` (используются только как референс,
  UI собирается стилями).
- 3 WAV → `game/assets/sounds/`.
- `CupertinoIcons.ttf` → `game/assets/fonts/`.
- Настройки импорта: mobile, ETC2/ASTC, без мипмапов для UI, фильтр linear.
- Неиспользуемые иллюстрации не переносим.

## 10. Этапы

| Этап | Работа | Оценка |
|---|---|---|
| 0. Подготовка | bundle id, Firebase plist, AppsFlyer, endpoint, core-бренд, ASO, импорт ассетов, orientation, версия | 1–2 дня |
| 1. Фундамент | модели, каталоги, date utils, MoodStore, storage, backup, demo data, unit-тесты | 3–4 дня |
| 2. Оболочка | GameRoot, тема, шрифты, иконки, TabBar, навигация, safe area, диалоги, тосты | 3–4 дня |
| 3. Now | маятник, физика, отрисовка, drop-мини-игра, теги, звук/вибрация | 5–7 дней |
| 4. Чтение | wave + insights, history, entry detail (без медиа), retrospective + landscape | 5–7 дней |
| 5. Мета | cosmos, stats, quests, shop, atlas, settings, backup через буфер | 5–7 дней |
| 6. Медиа | `hatch_platform`, `hatch_media`, UI фото/голоса, права, миграция медиа | 4–6 дней |
| 7. Приёмка | миграция на устройстве, TestFlight, скриншоты, полировка | 3–5 дней |

Итого 4–6 недель одного разработчика. Этапы 4 и 5 можно вести параллельно
после этапа 2.

## 11. Тестирование и приёмка

### Автотесты

`other data/tests/` сейчас отсутствует — создать заново вместе с
`test_runner.gd` (раннер уже ждёт этот путь).

Покрыть:

- парсинг/сериализацию `MoodEntry`, эмоций, тегов;
- `signed_value`, `intensity_bucket`, `from_angle_degrees`,
  `rest_angle_degrees`;
- streak: пусто, разрыв, сегодня/вчера;
- quests: `keyFor`, прогресс, claimed;
- rewards: add/spend, недостаток средств;
- achievements: все 8 условий;
- insights: все 4 правила;
- backup: экспорт → импорт, Flutter-JSON → состояние;
- storage: атомарная запись, повреждённый файл;
- миграция: фикстура `flutter.`-ключей → ожидаемое состояние, включая
  переписывание путей медиа;
- каталоги: ID и цены совпадают с Flutter.

Фикстуры — реальный JSON, снятый с Flutter-сборки, а не придуманный.

### Ручная приёмка на устройстве

Симулятор не подходит: официальный iOS-шаблон Godot 4.7.1 — x86_64, рантаймы
симулятора на Apple Silicon — arm64. Проверка только на устройстве или в CI.

Чек-лист:

1. Первый запуск без данных: splash → push-экран → Now.
2. Ввод настроения: drag, эмоция по углу, интенсивность, drop, награда, теги.
3. Кириллица/эмодзи в заметке, клавиатура, перенос строк, автосохранение.
4. Фото из камеры и галереи, поворот EXIF, удаление; отказ в правах.
5. Запись голоса, стоп, воспроизведение, перезапись, удаление; отказ в микрофоне.
6. История: фильтр, детали, изменение заметки, удаление.
7. Retrospective: лок при <3 днях, заметки dip/lift, ландшафт.
8. Квесты: прогресс и Claim один раз в день.
9. Магазин: покупка, выбор, нехватка Stardust, косметика на маятнике/фоне.
10. Атлас: покупка, отрисовка, баланс.
11. Настройки: звук/вибрация, экспорт в буфер, импорт, очистка.
12. Бэкап: экспорт из Flutter → импорт в Godot и наоборот.
13. **Миграция:** установить текущую Flutter-сборку, создать данные (записи,
    Stardust, покупки, квесты, атлас, фото, голос), обновить на Godot-сборку
    через TestFlight, сверить всё до последней записи и файла.
14. Пуш-разрешение и config-режим: ответ сервера game/web, WebView, возврат.
15. Смена языка/региона, 24-часовой формат, полночь, смена дня.
16. Сверка скриншотов с Flutter: главные экраны, отступы, шрифты, цвета.
17. 60 fps на целевом устройстве, память, холодный старт.

### Критерии готовности

- Все 13 экранов и drop работают без регрессий.
- Данные Flutter-пользователя перенесены полностью; медиа открывается.
- Ни одна операция не ходит в сеть, кроме кора.
- `./scripts/run_tests.sh` зелёный.
- TestFlight-сборка проходит, приложение не падает на первом запуске.
- Бэкап совместим в обе стороны.

## 12. Риски

| Риск | Решение |
|---|---|
| m4a не декодируется Godot | нативное воспроизведение в `hatch_media` |
| Префикс `flutter.` в NSUserDefaults | проверить дампом на устройстве до написания маппинга |
| Абсолютные пути медиа в старых записях | копировать по basename в `user://moments/` |
| Нет симулятора | тесты на устройстве/CI, ранняя сборка в TestFlight |
| Расхождение config-контракта | сравнить payload и ответ до релиза |
| Визуальные отличия шрифта/лейаута | SystemFont, сверка скриншотов, запас на Inter |
| Текстовый ввод на iOS | проверить entry detail на этапе 4, не в конце |
| Потеря данных при миграции | ключи Flutter не удалять, сырой дамп в файл, тест на реальной сборке |
| Права камеры/микрофона | gray-патч уже добавляет ключи; проверить на устройстве |
| Скрытые баги кор-флоу | кор не переписывается, только `call_native` и сигнал |

## 13. Решения, оставленные разработчику

- Точная сетка отступов и размеров внутри экранов — по Flutter-эталону.
- Разбиение компонентов на сцены — по мере надобности, без преждевременной
  абстракции.
- Формат хранения шрифтов/иконок — как описано, с fallback.
- Порядок параллельной работы над этапами 4–5.

## 14. Открытые вопросы

Нет. Все продуктовые решения приняты: полный порт, миграция обязательна, фото
и голос сохраняются.
