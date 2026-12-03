# Порт Mood Ball Balance с Flutter на Godot — план работ

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Перенести все 13 экранов Flutter-приложения в `game/` Godot-проекта, сохранить данные и медиа существующих пользователей и выпустить iOS-обновление под тем же bundle id.

**Architecture:** Кор (`core/`) остаётся оболочкой. Игра живёт в `game/`: `GameApp` владеет `MoodStore` и `MediaService`, у каждой из 4 вкладок свой стек экранов. Данные — один атомарно записываемый `user://mood_data.json`; записи сериализуются Flutter-ключами. Данные Flutter читаются нативным плагином из `NSUserDefaults` и импортируются один раз до показа первого экрана.

**Tech Stack:** Godot 4.7.1, GDScript, iOS, ObjC++-плагины Godot (`.gdip`), Firebase/AppsFlyer из кора, fastlane/TestFlight.

**Spec:** `docs/superpowers/specs/2026-12-03-flutter-to-godot-port-design.md`

## Global Constraints

- Godot 4.7.1; рендер `mobile`; viewport 1080×1920, stretch `canvas_items`, aspect `expand`.
- Ориентация — портрет (`window/handheld/orientation=1`).
- Bundle id `com.jbrady26.moodballbalance`; App Store ID `6808678787`; версия релиза `1.1.0 (2)`.
- Приложение офлайн: сеть только у кора (config/WebView/аналитика).
- Идентификаторы эмоций, тегов, квестов, товаров, созвездий и ключи хранения — дословно как во Flutter. Никаких переименований.
- Записи в JSON используют Flutter-ключи `photoPath`, `voiceNotePath`, `timestamp`, `emotion`, `intensity`, `note`, `tags`, `id`.
- Ключ квеста: `'<dayStart ISO с .000>:<questId>'`, например `2026-12-03T00:00:00.000:check_in`.
- Бэкап — ровно Flutter-схема v1.
- Новые зависимости не добавляются; только stdlib Godot и существующие нативные фреймворки iOS.
- Кор общается с игрой только через `HatchCore`; игра не вызывает `Engine.get_singleton` напрямую.
- Все тесты: `./scripts/run_tests.sh`. Симулятор iOS не работает; проверка UI и нативных функций — на устройстве/в CI.
- Комментарии в новом GDScript — по-русски, как в `core/`.

## Review Focus

1. Обновление с Flutter-сборки с записями, покупками и медиа: ничего не теряется, не дублируется, фото/голос открываются.
2. Битый или частичный legacy-JSON / бэкап: приложение не падает и не затирает данные молча.
3. Границы дня, понедельник, полночь, 12/24-часовой формат: streak, квесты, волна и группировка совпадают с Flutter.
4. Отказ в правах камеры/микрофона, прерывание записи звонком, уход в фон: нет зависшего состояния и потери уже сохранённого.
5. Длинная заметка с эмодзи, клавиатура и safe area: текст сохраняется целиком, layout не ломается.

---

## Task 1: Headless test harness

**Files:**
- Create: `other data/.gdignore`
- Create: `other data/tests/test_runner.gd`
- Create: `other data/tests/test_smoke.gd`
- Modify: `scripts/run_tests.sh` — копировать тесты вместе с `fixtures/`

**Interfaces:**
- Produces: `test_runner.gd` — `SceneTree`, методы `eq(actual, expected, label)`, `ok(cond, label)`, `nearly(a, b, eps, label)`; доступен `root`.
- Produces: контракт теста — `extends RefCounted`, `func run(t) -> void`.

- [ ] **Step 1: Создать `.gdignore` и раннер**

`other data/.gdignore` — пустой файл, чтобы Godot не импортировал тесты в `res://`.
Раннер обходит `res://tests/test_*.gd`, создаёт каждый скрипт, вызывает `run(self)`, печатает `N passed, M failed` и делает `quit(1)` при `failures > 0`.

- [ ] **Step 2: Исправить копирование тестов**

В `scripts/run_tests.sh` заменить копирование только `*.gd` на копирование всего дерева:

```bash
cp -R "$TESTS_SRC"/. "$TESTS_DST"/
```

Иначе `res://tests/fixtures/*.json` не попадут в прогон.

- [ ] **Step 2: Написать smoke-тест**

```gdscript
extends RefCounted

func run(t) -> void:
	t.eq(1 + 1, 2, "arithmetic")
	t.ok("Mood".length() == 4, "string length")
```

- [ ] **Step 3: Запустить**

Run: `./scripts/run_tests.sh`
Expected: `2 passed, 0 failed`, exit 0.

- [ ] **Step 4: Commit**

```bash
git add "other data/.gdignore" "other data/tests"
git commit -m "test: add headless GDScript test harness"
```

---

## Task 2: Date/time utilities and strings

**Files:**
- Create: `game/model/date_utils.gd`
- Create: `game/model/strings.gd`
- Test: `other data/tests/test_date_utils.gd`

**Interfaces:**
- Produces: `class_name DateUtils`
  - `parse_iso(iso: String) -> Dictionary` → `{year, month, day, hour, minute, second}`
  - `to_iso(d: Dictionary) -> String` → `YYYY-MM-DDTHH:MM:SS`
  - `to_iso_ms(d: Dictionary) -> String` → `YYYY-MM-DDTHH:MM:SS.000`
  - `epoch(d: Dictionary) -> int`
  - `day_start(d: Dictionary) -> Dictionary`
  - `day_key(d: Dictionary) -> String` → `YYYY-MM-DD`
  - `add_days(d: Dictionary, n: int) -> Dictionary`
  - `start_of_week(d: Dictionary) -> Dictionary` (понедельник)
  - `weekday_index(d: Dictionary) -> int` (понедельник = 0)
  - `is_same_day(iso_a: String, iso_b: String) -> bool`
  - `period(d: Dictionary) -> String` → `morning|afternoon|evening|night`
  - `friendly_day(iso: String, now: Dictionary) -> String`
  - `friendly_time(d: Dictionary) -> String` (12-часовой)
  - `short_date(d: Dictionary) -> String`
- Produces: `class_name AppStrings` — константы из `lib/utils/strings.dart`.

- [ ] **Step 1: Написать падающие тесты**

```gdscript
func run(t) -> void:
	var d := DateUtils.parse_iso("2026-12-03T00:00:00.000")
	t.eq(DateUtils.to_iso(d), "2026-12-03T00:00:00", "iso")
	t.eq(DateUtils.to_iso_ms(DateUtils.day_start(d)), "2026-12-03T00:00:00.000", "quest day")
	t.eq(DateUtils.weekday_index(DateUtils.parse_iso("2026-11-30T10:00:00")), 0, "monday")
	t.eq(DateUtils.start_of_week(DateUtils.parse_iso("2026-12-03T10:00:00")).day, 30, "week start")
	t.eq(DateUtils.period(DateUtils.parse_iso("2026-12-03T04:59:00")), "night", "night")
	t.eq(DateUtils.period(DateUtils.parse_iso("2026-12-03T05:00:00")), "morning", "morning")
	t.eq(DateUtils.period(DateUtils.parse_iso("2026-12-03T12:00:00")), "afternoon", "afternoon")
	t.eq(DateUtils.period(DateUtils.parse_iso("2026-12-03T17:00:00")), "evening", "evening")
	t.eq(DateUtils.period(DateUtils.parse_iso("2026-12-03T22:00:00")), "night", "late night")
	t.eq(DateUtils.friendly_time(DateUtils.parse_iso("2026-12-03T21:05:00")), "9:05 PM", "12h")
	t.eq(DateUtils.add_days(DateUtils.parse_iso("2026-12-31T10:00:00"), 1).month, 1, "year rollover")
```

- [ ] **Step 2: Запустить, убедиться, что падает**

Run: `./scripts/run_tests.sh`
Expected: FAIL — `DateUtils` не найден.

- [ ] **Step 3: Реализовать `DateUtils`**

Парсить ISO вручную: отрезать `T`, отбросить `.000` и `Z`, разделить на `-`, `:`. `epoch()` — `Time.get_unix_time_from_datetime_dict()`. Не переводить в UTC: все вычисления — по локальным настенным значениям. `friendly_day` — `Today`, `Yesterday`, иначе имя дня недели.

- [ ] **Step 4: Перенести `AppStrings`**

Все константы из `lib/utils/strings.dart` 1:1; имена — `SCREAMING_SNAKE_CASE`. Плюс шаблоны: `CHECK_INS_TODAY`, `STREAK_DAYS`, `QUEST_PROGRESS`.

- [ ] **Step 5: Запустить**

Run: `./scripts/run_tests.sh`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add game/model/date_utils.gd game/model/strings.gd "other data/tests/test_date_utils.gd"
git commit -m "feat: add date utilities and app strings"
```

---

## Task 3: Mood model

**Files:**
- Create: `game/model/emotion.gd`
- Create: `game/model/mood_entry.gd`
- Create: `game/model/mood_tag.gd`
- Test: `other data/tests/test_mood_model.gd`

**Interfaces:**
- Produces: `class_name Emotion`
  - `all() -> Array[String]`
  - `from_angle(deg: float) -> String`
  - `rest_angle(name: String) -> float`
  - `axis(name: String) -> int`
  - `is_positive(name: String) -> bool`
  - `label(name: String) -> String`
  - `color(name: String) -> Color`
  - `ball_asset(name: String) -> String`
- Produces: `class_name MoodEntry`
  - поля `id`, `emotion`, `intensity`, `timestamp`, `note`, `tags`, `photo_path`, `voice_note_path`
  - `static create(emotion: String, intensity: float, now: Dictionary = {}) -> MoodEntry`
  - `to_dict() -> Dictionary`, `static from_dict(d: Dictionary) -> MoodEntry`
  - `signed_value() -> float`, `intensity_bucket() -> String`
  - `copy_with(changes: Dictionary) -> MoodEntry`
- Produces: `class_name MoodTags` — `all()`, `label(name)`, `icon_code(name)`.

- [ ] **Step 1: Написать падающие тесты**

```gdscript
func run(t) -> void:
	t.eq(Emotion.from_angle(0.0), "joy", "zero")
	t.eq(Emotion.from_angle(-22.5), "fear", "left band 1")
	t.eq(Emotion.from_angle(22.5), "interest", "right band 1")
	t.eq(Emotion.from_angle(90.0), "gratitude", "max")
	t.nearly(Emotion.rest_angle("sadness"), -11.25, 0.01, "rest angle")
	var e := MoodEntry.create("sadness", 0.7, DateUtils.parse_iso("2026-12-03T10:00:00"))
	t.nearly(e.signed_value(), -0.7, 0.001, "signed")
	t.eq(e.intensity_bucket(), "strong", "bucket strong")
	var back := MoodEntry.from_dict(e.to_dict())
	t.eq(back.emotion, "sadness", "roundtrip emotion")
	t.eq(back.timestamp, "2026-12-03T10:00:00", "roundtrip timestamp")
	e.note = "Привет 🌙"
	t.eq(MoodEntry.from_dict(e.to_dict()).note, "Привет 🌙", "unicode note")
	t.eq(MoodEntry.from_dict({"id":"x","emotion":"joy","intensity":0.339,"timestamp":"2026-12-03T10:00:00","note":null,"tags":[],"photoPath":null,"voiceNotePath":null}).intensity_bucket(), "mild", "nulls")
```

- [ ] **Step 2: Запустить, убедиться, что падает**

Run: `./scripts/run_tests.sh`
Expected: FAIL — `Emotion` не найден.

- [ ] **Step 3: Реализовать модели**

Диапазоны: 22.5° на полосу, 0..90, `abs(angle)`; `axis = floor(abs/22.5).clamp(0,3)`; знак — `angle >= 0`. `rest_angle = ±(22.5*axis + 11.25)`. Пороги bucket: `<0.34` mild, `<0.67` moderate, иначе strong. `to_dict()` пишет `photoPath`/`voiceNotePath` как `null`, если путь пустой; `note` — `null`, если пустая.

- [ ] **Step 4: Запустить**

Run: `./scripts/run_tests.sh`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add game/model/emotion.gd game/model/mood_entry.gd game/model/mood_tag.gd "other data/tests/test_mood_model.gd"
git commit -m "feat: port mood models"
```

---

## Task 4: Catalogs and cosmetics

**Files:**
- Create: `game/model/quest_catalog.gd`
- Create: `game/model/shop_catalog.gd`
- Create: `game/model/constellation_catalog.gd`
- Create: `game/model/cosmetics.gd`
- Test: `other data/tests/test_catalogs.gd`

**Interfaces:**
- Produces: `class_name QuestCatalog` — `DEFINITIONS: Array[Dictionary]`, `by_id(id) -> Dictionary`.
- Produces: `class_name ShopCatalog` — `ITEMS`, `CATEGORIES`, `by_id(id)`, `items_for(category)`, `default_id(category)`.
- Produces: `class_name ConstellationCatalog` — `ITEMS`, `by_id(id)`.
- Produces: `class_name Cosmetics` — `aura_tint(id)`, `string_color(id)`, `backdrop_asset(id)`, `landscape_palette(id)`.

- [ ] **Step 1: Написать падающие тесты**

```gdscript
func run(t) -> void:
	t.eq(QuestCatalog.DEFINITIONS.size(), 4, "4 quests")
	t.eq(QuestCatalog.by_id("check_in").reward, 5, "check_in reward")
	t.eq(ShopCatalog.ITEMS.size(), 12, "12 shop items")
	t.eq(ShopCatalog.by_id("aura_aurora").price, 120, "aura price")
	t.eq(ShopCatalog.default_id("ballAura"), "aura_classic", "default aura")
	t.eq(ConstellationCatalog.ITEMS.size(), 12, "12 constellations")
	t.eq(ConstellationCatalog.by_id("northbound").price, 400, "northbound price")
	t.eq(Cosmetics.aura_tint("aura_classic"), null, "classic tint")
	t.eq(Cosmetics.landscape_palette("landscape_classic").size(), 3, "palette")
```

- [ ] **Step 2: Запустить, убедиться, что падает**

Run: `./scripts/run_tests.sh`
Expected: FAIL.

- [ ] **Step 3: Перенести данные 1:1**

Источники: `lib/models/quest.dart`, `shop_item.dart`, `constellation.dart`, `lib/utils/cosmetics.dart`, `lib/theme/app_colors.dart`. Категории — `ballAura`, `backdrop`, `stringGlow`, `landscapePalette`. ID, цены, seed, reward — дословно.

- [ ] **Step 4: Запустить**

Run: `./scripts/run_tests.sh`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add game/model/quest_catalog.gd game/model/shop_catalog.gd game/model/constellation_catalog.gd game/model/cosmetics.gd "other data/tests/test_catalogs.gd"
git commit -m "feat: port quest, shop, constellation catalogs"
```

---

## Task 5: Storage and MoodStore

**Files:**
- Create: `game/services/storage.gd`
- Create: `game/services/mood_store.gd`
- Test: `other data/tests/test_mood_store.gd`

**Interfaces:**
- Produces: `class_name Storage`
  - `load_file(path: String) -> Dictionary`
  - `save_file(path: String, data: Dictionary) -> bool` (tmp + rename)
  - `quarantine(path: String) -> void`
- Produces: `class_name MoodStore extends Node`
  - сигналы `entries_changed`, `wallet_changed`, `shop_changed`, `quests_changed`, `atlas_changed`, `settings_changed`
  - поля `entries: Array`, `stardust_balance: int`, `stardust_total_earned: int`, `shop_unlocked: Array[String]`, `shop_selected: Dictionary`, `quests_claimed: Array[String]`, `atlas_unlocked: Array[String]`, `sound_enabled: bool`, `haptics_enabled: bool`, `data_path: String`, `memory_only: bool`
  - `load()`, `save()`, `reset()`
  - `add_entry(e: MoodEntry)`, `update_entry(e: MoodEntry)`, `delete_entry(id: String)`
  - `entries_for_day(iso: String) -> Array`
  - `add_stardust(amount: int) -> int`, `spend_stardust(amount: int) -> int` (−1 при нехватке)
  - `unlock_item(id: String) -> bool`, `select_item(id: String) -> void`
  - `claim_quest(key: String) -> bool`
  - `unlock_constellation(id: String) -> bool`

- [ ] **Step 1: Написать падающие тесты**

```gdscript
func run(t) -> void:
	var s := MoodStore.new()
	s.memory_only = true
	s.reset()
	t.eq(s.stardust_balance, 0, "empty balance")
	var e := MoodEntry.create("joy", 0.5, DateUtils.parse_iso("2026-12-03T10:00:00"))
	s.add_entry(e)
	t.eq(s.entries.size(), 1, "added")
	e.note = "changed"
	s.update_entry(e)
	t.eq(s.entries[0].note, "changed", "updated")
	t.eq(s.add_stardust(50), 50, "add")
	t.eq(s.spend_stardust(20), 30, "spend")
	t.eq(s.spend_stardust(99), -1, "insufficient")
	t.eq(s.stardust_balance, 30, "balance kept")
	t.eq(s.add_stardust(200), 230, "top up")
	t.ok(s.unlock_item("aura_aurora"), "unlock")
	t.eq(s.stardust_balance, 110, "unlock spent")
	t.eq(s.shop_selected["ballAura"], "aura_aurora", "auto select")
	t.ok(not s.claim_quest("k"), "new claim")
	t.ok(not s.claim_quest("k"), "idempotent claim")
	s.delete_entry(e.id)
	t.eq(s.entries.size(), 0, "deleted")
```

Плюс тест сохранения: `data_path = "user://test_store.json"`, `memory_only=false`, save/load, проверить, что `.tmp` не остался; записать битый JSON — `load()` не падает, файл ушёл в `.corrupt.json`.

- [ ] **Step 2: Запустить, убедиться, что падает**

Run: `./scripts/run_tests.sh`
Expected: FAIL.

- [ ] **Step 3: Реализовать `Storage` и `MoodStore`**

`Storage.save_file`: открыть `path.tmp`, записать `JSON.stringify(data, "\t")`, закрыть, `DirAccess.rename_absolute(tmp, path)`. `load_file`: нет файла → `{}`; битый JSON → `quarantine()` и `{}`. `MoodStore.save()` — после каждой мутации, если `memory_only=false`. `unlock_item` списывает цену через `spend_stardust`, при успехе добавляет в набор и выбирает. `reset()` очищает поля и удаляет файл.

- [ ] **Step 4: Запустить**

Run: `./scripts/run_tests.sh`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add game/services/storage.gd game/services/mood_store.gd "other data/tests/test_mood_store.gd"
git commit -m "feat: add atomic storage and mood store"
```

---

## Task 6: Streak, quests, achievements, insights

**Files:**
- Create: `game/services/streak.gd`
- Create: `game/services/quest_service.gd`
- Create: `game/services/achievements.gd`
- Create: `game/services/insights.gd`
- Test: `other data/tests/test_services.gd`

**Interfaces:**
- Produces: `class_name Streak` — `compute(entries: Array, now: Dictionary) -> Dictionary` → `{current: int, longest: int}`.
- Produces: `class_name QuestService`
  - `key_for(day: Dictionary, id: String) -> String`
  - `progress(id: String, entries: Array) -> int`
  - `is_complete(id: String, entries: Array) -> bool`
- Produces: `class_name Achievements` — `evaluate(entries: Array, total_earned: int) -> Array[Dictionary]` (`{id,title,description,icon,unlocked}`).
- Produces: `class_name Insights` — `generate(entries: Array, now: Dictionary) -> Array[Dictionary]` (`{text, emotion}`).

- [ ] **Step 1: Написать падающие тесты**

```gdscript
func run(t) -> void:
	var day := DateUtils.parse_iso("2026-12-03T10:00:00")
	var e1 := MoodEntry.create("joy", 0.5, day)
	var e2 := MoodEntry.create("joy", 0.5, DateUtils.add_days(day, 1))
	t.eq(QuestService.key_for(day, "check_in"), "2026-12-03T00:00:00.000:check_in", "quest key")
	t.eq(QuestService.progress("check_in", [e1]), 1, "quest progress")
	t.eq(QuestService.progress("three_checkins", [e1, e1, e1]), 3, "3 checkins")
	t.ok(QuestService.is_complete("three_checkins", [e1, e1, e1]), "3 checkins complete")
	var s := Streak.compute([e1, e2], DateUtils.add_days(day, 1))
	t.eq(s.current, 2, "streak current")
	t.eq(s.longest, 2, "streak longest")
	var empty := Streak.compute([], day)
	t.eq(empty.current, 0, "empty streak")
```

Плюс: 8 условий достижений (первая запись, все эмоции, 7/30 дней, 100 записей, 500 earned, 10 ночных, 10 утренних), 4 правила инсайтов, окно «сегодня/вчера» для streak, сохранение claim-ключей.

- [ ] **Step 2: Запустить, убедиться, что падает**

Run: `./scripts/run_tests.sh`
Expected: FAIL.

- [ ] **Step 3: Реализовать сервисы**

Streak: уникальные дни, текущая серия считается от сегодня; если сегодня пусто — от вчера. Achievements: 8 проверок из `lib/services/achievement_service.dart`. Insights: 4 правила из `lib/services/insight_service.dart`.

- [ ] **Step 4: Запустить**

Run: `./scripts/run_tests.sh`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add game/services/streak.gd game/services/quest_service.gd game/services/achievements.gd game/services/insights.gd "other data/tests/test_services.gd"
git commit -m "feat: port streak, quests, achievements, insights"
```

---

## Task 7: Backup and demo data

**Files:**
- Create: `game/services/backup_service.gd`
- Create: `game/services/demo_data_service.gd`
- Test: `other data/tests/test_backup.gd`
- Test fixture: `other data/tests/fixtures/flutter_backup.json`

**Interfaces:**
- Produces: `class_name BackupService`
  - `export_text(store: MoodStore) -> String`
  - `parse(text: String) -> Dictionary` → `{ok: bool, error: String, data: Dictionary}`
  - `apply(store: MoodStore, data: Dictionary) -> void`
  - `clear(store: MoodStore) -> void`
- Produces: `class_name DemoDataService` — `seed(store: MoodStore, now: Dictionary = {}) -> void`.

- [ ] **Step 1: Положить фикстуру**

`flutter_backup.json` — реальный экспорт Flutter-сборки: минимум 3 записи (одна с `photoPath`/`voiceNotePath`), балансы, `unlockedItems`, все 4 `selectedItems`.

- [ ] **Step 2: Написать падающие тесты**

```gdscript
func run(t) -> void:
	var s := MoodStore.new(); s.memory_only = true; s.reset()
	var text := BackupService.export_text(s)
	var d: Dictionary = JSON.parse_string(text)
	t.eq(d.version, 1, "version")
	t.ok(d.has("entries") and d.has("selectedItems"), "schema")
	var bad := BackupService.parse("{oops")
	t.ok(not bad.ok, "rejects bad json")
	var good := BackupService.parse(FileAccess.get_file_as_string("res://tests/fixtures/flutter_backup.json"))
	t.ok(good.ok, "accepts flutter backup")
	BackupService.apply(s, good.data)
	t.eq(s.entries.size(), 3, "imported entries")
	s.reset()
	DemoDataService.seed(s)
	t.eq(s.stardust_balance, 340, "demo balance")
	t.eq(s.entries.size() >= 42, true, "demo history")
```

- [ ] **Step 3: Запустить, убедиться, что падает**

Run: `./scripts/run_tests.sh`
Expected: FAIL.

- [ ] **Step 4: Реализовать**

`export_text` строит Flutter-схему v1. `parse` возвращает `{ok:false,error}` при не-JSON или отсутствии `entries`. `apply` заменяет entries, оба баланса, shop unlocked/selected. `clear` обнуляет только данные приложения, не настройки. `DemoDataService` — детерминированный `RandomNumberGenerator` seed 7, 42 дня, гарантия всех эмоций, 10 ночных и 10 утренних, 340 Stardust, 4 предмета, 5 созвездий, 3 квеста.

- [ ] **Step 5: Запустить**

Run: `./scripts/run_tests.sh`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add game/services/backup_service.gd game/services/demo_data_service.gd "other data/tests/test_backup.gd" "other data/tests/fixtures"
git commit -m "feat: add backup and demo data services"
```

---

## Task 8: Theme, icons, UI primitives

**Files:**
- Create: `game/theme/app_colors.gd`
- Create: `game/theme/app_text_styles.gd`
- Create: `game/theme/icons.gd`
- Create: `game/theme/app_theme.gd`
- Create: `game/config/ui_scale.gd`
- Create: `game/assets/fonts/CupertinoIcons.ttf`
- Create: `game/assets/images/emotions/` (10 PNG из Flutter)
- Create: `game/assets/images/backgrounds/` (2 PNG)
- Create: `game/assets/images/branding/` (2 PNG)
- Create: `game/assets/sounds/` (3 WAV)
- Create: `game/scenes/components/app_button.tscn` + `game/scripts/components/app_button.gd`
- Create: `game/scenes/components/tag_chip.tscn` + script
- Create: `game/scenes/components/nav_tile.tscn` + script
- Create: `game/scenes/components/screen_bar.tscn` + script
- Create: `game/scenes/components/tab_bar.tscn` + script
- Create: `game/scenes/components/app_dialog.tscn` + script
- Create: `game/scenes/components/icon_label.tscn` + script
- Test: `other data/tests/test_ui_primitives.gd`

**Interfaces:**
- Produces: `class_name AppColors` — константы из `lib/theme/app_colors.dart`.
- Produces: `class_name AppTextStyles` — `SIZE_LARGE_TITLE=94`, `SIZE_TITLE=61`, `SIZE_HEADLINE=47`, `SIZE_BODY=44`, `SIZE_SECONDARY=42`, `SIZE_CAPTION=36`, `SIZE_BUTTON=47`, веса и цвета.
- Produces: `class_name Icons` — `text(code: int) -> String`, `code(name: String) -> int`, 49 констант.
- Produces: `class_name AppTheme` — `build() -> Theme`.
- Produces: `class_name UiScale` — `const SCALE := 2.769`, `static func px(pt: float) -> float`.
- Produces: `AppButton` — `setup(label: String, variant: String = "primary")`, сигнал `pressed`.
- Produces: `TagChip` — `setup(tag: String, selected: bool)`, сигнал `toggled(tag, selected)`.
- Produces: `NavTile` — `setup(icon_code: int, label: String, caption: String = "")`, сигнал `pressed`.
- Produces: `ScreenBar` — `setup(title: String, trailing: Control = null)`, сигнал `back_pressed`.
- Produces: `AppTabBar` — `setup(items: Array)`, сигнал `tab_selected(index)`.
- Produces: `AppDialog` — `confirm(title, message, confirm_text, on_confirm: Callable, destructive := false)`.

- [ ] **Step 1: Скопировать шрифт иконок и ассеты**

```bash
mkdir -p game/assets/fonts game/assets/images/{emotions,backgrounds,branding} game/assets/sounds
cp ~/.pub-cache/hosted/pub.dev/cupertino_icons-1.0.8/assets/CupertinoIcons.ttf game/assets/fonts/
cp "../mood_ball_balance/assets/images/emotions/"*.png game/assets/images/emotions/
cp "../mood_ball_balance/assets/images/backgrounds/"*.png game/assets/images/backgrounds/
cp "../mood_ball_balance/assets/images/branding/"*.png game/assets/images/branding/
cp "../mood_ball_balance/assets/sounds/"*.wav game/assets/sounds/
```

- [ ] **Step 2: Перенести коды иконок**

Из Flutter SDK `packages/flutter/lib/src/cupertino/icons.dart` взять codepoint для 49 имён, найденных командой:
`grep -rho "CupertinoIcons\.[a-zA-Z0-9_]*" lib | sort -u`.
Имена в `Icons` — `SNAKE_CASE` (`CHECKMARK_CIRCLE_FILL` и т.д.).

- [ ] **Step 3: Написать smoke-тесты**

```gdscript
func run(t) -> void:
	var theme := AppTheme.build()
	t.ok(theme.default_font_size >= 40, "scaled font")
	t.eq(AppColors.PRIMARY.to_html(false), "c41f8c", "primary")
	t.ok(Icons.text(Icons.SPARKLES).length() == 1, "icon glyph")
	t.ok(UiScale.px(16) > 44.0, "ui scale")
	var chip := load("res://game/scenes/components/tag_chip.tscn").instantiate()
	t.ok(chip.has_signal("toggled"), "chip signal")
	chip.free()
```

- [ ] **Step 4: Запустить, убедиться, что падает**

Run: `./scripts/run_tests.sh`
Expected: FAIL.

- [ ] **Step 5: Собрать тему и компоненты**

`AppTheme`: `SystemFont` с `font_names = [".SF UI Text", "SF Pro Text", "Helvetica Neue"]`, цвета, размеры, `StyleBoxFlat` для primary/secondary кнопок, карточек, полей. Компоненты собираются из `PanelContainer`/`HBoxContainer`/`Label`; кнопки — `BaseButton` с `_draw` или StyleBox. Иконки — `Label` с `CupertinoIcons.ttf` и `String.chr()`.

- [ ] **Step 6: Запустить**

Run: `./scripts/run_tests.sh`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add game/theme game/config game/assets/fonts game/scenes/components game/scripts/components "other data/tests/test_ui_primitives.gd"
git commit -m "feat: add theme, icons, and UI primitives"
```

---

## Task 9: Game root, tabs, and navigation

**Files:**
- Create: `game/scenes/app.tscn`
- Create: `game/scripts/app.gd`
- Create: `game/scripts/tab_view.gd`
- Create: `game/scenes/tabs/now.tscn` (placeholder)
- Create: `game/scenes/tabs/wave.tscn` (placeholder)
- Create: `game/scenes/tabs/retrospective.tscn` (placeholder)
- Create: `game/scenes/tabs/cosmos.tscn` (placeholder)
- Modify: `core/config/core_settings.gd` — `GAME_SCENE`
- Modify: `project.godot` — orientation, main scene unchanged
- Test: `other data/tests/test_navigation.gd`

**Interfaces:**
- Produces: `class_name GameApp extends Control`
  - `store: MoodStore`
  - `tabs: Array[TabView]`
  - `tab_count() -> int`
  - `push(tab: int, scene: PackedScene, params: Dictionary = {}) -> Control`
  - `pop(tab: int) -> void`
  - `toast(text: String) -> void`
  - `confirm(title: String, message: String, confirm_text: String, on_confirm: Callable, destructive := false) -> void`
  - `clipboard_set(text: String) -> void`, `clipboard_get() -> String`
  - `safe_area() -> Dictionary`
- Produces: `class_name TabView extends Control` — `setup(app: GameApp, base: PackedScene)`, `push(scene, params)`, `pop()`, `pop_to_root()`, `is_root()`, сигнал `stack_changed`.

- [ ] **Step 1: Написать падающий тест**

```gdscript
func run(t) -> void:
	var app = load("res://game/scenes/app.tscn").instantiate()
	t.root.add_child(app)
	t.ok(app.has_method("push"), "app push")
	t.eq(app.tab_count(), 4, "four tabs")
	var before := app.tabs[0].stack_size()
	app.push(0, load("res://game/scenes/tabs/wave.tscn"))
	t.eq(app.tabs[0].stack_size(), before + 1, "pushed tab 0")
	t.eq(app.tabs[1].stack_size(), 1, "tab 1 untouched")
	app.pop(0)
	t.eq(app.tabs[0].stack_size(), before, "popped")
	app.queue_free()
```

- [ ] **Step 2: Запустить, убедиться, что падает**

Run: `./scripts/run_tests.sh`
Expected: FAIL.

- [ ] **Step 3: Реализовать `GameApp` и `TabView`**

`app.tscn`: `GameApp` (Control, full rect) → `Background` (ColorRect) → `TabHost` (Control) → `TabBar` → `Overlay` (CanvasLayer для toast/dialog). `_ready`: создать `MoodStore`, загрузить store, создать 4 `TabView` с базовыми сценами, показать вкладку 0. `TabView`: держит `base` и `stack: Array[Control]`; новый экран — full rect, `setup(app, params)`, slide-in tween 300 мс; `pop` — slide-out и `queue_free`. Свайп от левого края 24 px. Safe area — `DisplayServer.get_display_safe_area()`, при нулях — fallback из `HatchCore`, если плагин есть.

- [ ] **Step 4: Подключить игру**

`core/config/core_settings.gd`: `GAME_SCENE := "res://game/scenes/app.tscn"`. `project.godot`: `window/handheld/orientation=1`.

- [ ] **Step 5: Запустить**

Run: `./scripts/run_tests.sh`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add game/scenes/app.tscn game/scripts/app.gd game/scripts/tab_view.gd game/scenes/tabs core/config/core_settings.gd project.godot "other data/tests/test_navigation.gd"
git commit -m "feat: add game root, tab views, and navigation"
```

---

## Task 10: Now tab and pendulum

**Files:**
- Create: `game/scripts/pendulum_model.gd`
- Create: `game/scenes/components/pendulum.tscn` + `game/scripts/components/pendulum.gd`
- Create: `game/scenes/tabs/now.tscn` + `game/scripts/tabs/now.gd`
- Create: `game/scenes/components/stardust_badge.tscn` + script
- Create: `game/services/feedback_service.gd`
- Modify: `game/scripts/app.gd` — добавить `feedback`
- Test: `other data/tests/test_pendulum.gd`

**Interfaces:**
- Produces: `class_name PendulumModel`
  - `angle_deg(center: Vector2, point: Vector2) -> float`
  - `fraction(center: Vector2, point: Vector2, radius: float) -> float`
  - `is_commit(fraction: float) -> bool` (порог 0.12)
  - `emotion_for(angle: float) -> String`
- Produces: `Pendulum` — сигнал `committed(emotion: String, intensity: float)`, `aura_tint: Variant`, `string_color: Variant`; `reset()`.
- Produces: `NowTab` — `setup(app, params: Dictionary = {})`, использует store и `Pendulum`.
- Produces: `class_name FeedbackService extends Node` — `logged()`, `reward()`, `unlock()`, `select()`, `warn()`; звук и вибрация гейтятся настройками store.
- Produces: `GameApp.feedback: FeedbackService`.

- [ ] **Step 1: Написать падающие тесты**

```gdscript
func run(t) -> void:
	var c := Vector2(540, 1200)
	t.nearly(PendulumModel.angle_deg(c, c + Vector2(0, -100)), 0.0, 0.01, "up")
	t.nearly(PendulumModel.angle_deg(c, c + Vector2(100, 0)), 90.0, 0.01, "right")
	t.nearly(PendulumModel.angle_deg(c, c + Vector2(-100, 0)), -90.0, 0.01, "left")
	t.nearly(PendulumModel.fraction(c, c + Vector2(0, -50), 200.0), 0.25, 0.001, "fraction")
	t.ok(not PendulumModel.is_commit(0.11), "below")
	t.ok(PendulumModel.is_commit(0.12), "at threshold")
	t.eq(PendulumModel.emotion_for(-80.0), "sadness", "sadness")
```

- [ ] **Step 2: Запустить, убедиться, что падает**

Run: `./scripts/run_tests.sh`
Expected: FAIL.

- [ ] **Step 3: Реализовать модель и виджет**

Физика: spring `mass=1`, `stiffness=170` в покое / `240` при drag, `damping=11` / `26`. Drag: `atan2`, радиус clamp 0..1, порог коммита 0.12. На коммите — `Emotion.from_angle`, вспышка, возврат пружиной. `_draw`: дуга 90°, крепление, градиентная нить от pivota к шару, точки истории (последние записи дня, размытые). Шар — `TextureRect` с `ball_asset`, диаметр `78 + 26*fraction`, `modulate` от aura tint. Косметика из `Cosmetics`. В `NowTab`: заголовок, подзаголовок, счётчик «No check-ins yet today / N check-ins today», бейдж Stardust.

- [ ] **Step 4: Записать настроение**

`NowTab` на `committed`: создать `MoodEntry`, `store.add_entry`, `feedback.logged()`, показать drop (Task 11; до него — toast). `store.entries_changed` обновляет счётчик.

`FeedbackService`: три `AudioStreamPlayer` для `log_confirm.wav`, `stardust_land.wav`, `unlock_chime.wav`; `Input.vibrate_handheld()` или `HatchCore.call_native("HatchPlatform", "haptic", [type])`, если плагин есть. Звук и вибрация проверяют `store.sound_enabled` / `store.haptics_enabled`.

- [ ] **Step 5: Запустить**

Run: `./scripts/run_tests.sh`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add game/scripts/pendulum_model.gd game/scenes/components/pendulum.tscn game/scripts/components/pendulum.gd game/scenes/tabs/now.tscn game/scripts/tabs/now.gd game/scenes/components/stardust_badge.tscn game/scripts/components/stardust_badge.gd "other data/tests/test_pendulum.gd"
git commit -m "feat: add pendulum capture screen"
```

---

## Task 11: Stardust drop overlay

**Files:**
- Create: `game/scripts/drop_model.gd`
- Create: `game/scenes/screens/drop.tscn` + `game/scripts/screens/drop.gd`
- Create: `game/scenes/components/reward_card.tscn` + script
- Modify: `game/scripts/tabs/now.gd`
- Test: `other data/tests/test_drop.gd`

**Interfaces:**
- Produces: `class_name DropModel`
  - `const REWARDS := [15, 8, 4, 2, 1, 2, 4, 8, 15]`
  - `static func path(rng: RandomNumberGenerator, rows: int = 8) -> Array[int]`
  - `static func bin_for(path: Array[int]) -> int`
  - `static func reward_for(bin_index: int) -> int`
- Produces: `DropOverlay` — `setup(app, entry: MoodEntry, check_in_number: int, balance_before: int)`, сигнал `finished(stardust: int, tags: Array[String])`.

- [ ] **Step 1: Написать падающие тесты**

```gdscript
func run(t) -> void:
	t.eq(DropModel.REWARDS.size(), 9, "9 bins")
	t.eq(DropModel.reward_for(0), 15, "left edge")
	t.eq(DropModel.reward_for(4), 1, "center")
	t.eq(DropModel.reward_for(8), 15, "right edge")
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	var p := DropModel.path(rng)
	t.eq(p.size(), 8, "8 rows")
	t.ok(DropModel.bin_for(p) >= 0 and DropModel.bin_for(p) <= 8, "bin range")
	t.eq(DropModel.bin_for([0,0,0,0,0,0,0,0]), 0, "all left")
	t.eq(DropModel.bin_for([1,1,1,1,1,1,1,1]), 8, "all right")
```

- [ ] **Step 2: Запустить, убедиться, что падает**

Run: `./scripts/run_tests.sh`
Expected: FAIL.

- [ ] **Step 3: Реализовать модель**

`path` — 8 случайных шагов влево/вправо (1 = вправо), `bin = count(right)`. Корзины: 0..8, награды из константы.

- [ ] **Step 4: Реализовать экран**

Фазы `revealing → dropping → landed`. Reveal 500 мс, задержка 120 мс, 8 шагов по 220 мс, skip 180 мс, карточка 320 мс. `_draw`: сетка звёздных пегов, ореолы, разделители, подписи наград. Шар — текстура эмоции, squash при шаге. Meta-chips: эмоция, интенсивность, угол, номер чек-ина, баланс, день/время. После `landed` — `feedback.reward()`, карточка с наградой и 8 тегами; Continue возвращает `finished(stardust, tags)`; Skip сразу к карточке. `NowTab` по `finished`: `store.add_stardust`, `store.update_entry(copy_with tags)`, скрыть оверлей.

- [ ] **Step 5: Запустить**

Run: `./scripts/run_tests.sh`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add game/scripts/drop_model.gd game/scenes/screens/drop.tscn game/scripts/screens/drop.gd game/scenes/components/reward_card.tscn game/scripts/components/reward_card.gd game/scripts/tabs/now.gd "other data/tests/test_drop.gd"
git commit -m "feat: add stardust drop mini-game"
```

---

## Task 12: Wave, history, entry detail

**Files:**
- Create: `game/scripts/wave_model.gd`
- Create: `game/scenes/components/wave_chart.tscn` + `game/scripts/components/wave_chart.gd`
- Create: `game/scenes/tabs/wave.tscn` + `game/scripts/tabs/wave.gd`
- Create: `game/scenes/components/insight_card.tscn` + script
- Create: `game/scenes/screens/history.tscn` + `game/scripts/screens/history.gd`
- Create: `game/scenes/screens/entry_detail.tscn` + `game/scripts/screens/entry_detail.gd`
- Create: `game/scenes/components/entry_row.tscn` + script
- Test: `other data/tests/test_wave_history.gd`

**Interfaces:**
- Produces: `class_name WaveModel`
  - `points(entries: Array, day: Dictionary) -> Array[Dictionary]` (`{x, y, color, entry}`)
  - `daily_averages(entries: Array, week_start: Dictionary) -> Array` (7 элементов, `null` или float)
  - `group_by_day(entries: Array) -> Array[Dictionary]` (`{day, entries}`)
- Produces: `WaveChart` — `set_points(points: Array, labels: Array)`.
- Produces: `WaveTab`, `HistoryScreen` — `setup(app, params)`, `EntryDetailScreen` — `setup(app, {entry: MoodEntry})`, сигнал `saved(entry)`, `deleted(id)`.

- [ ] **Step 1: Написать падающие тесты**

```gdscript
func run(t) -> void:
	var day := DateUtils.parse_iso("2026-12-03T00:00:00")
	var a := MoodEntry.create("joy", 0.5, DateUtils.parse_iso("2026-12-03T06:00:00"))
	var b := MoodEntry.create("sadness", 1.0, DateUtils.parse_iso("2026-12-03T18:00:00"))
	var pts := WaveModel.points([a, b], day)
	t.eq(pts.size(), 2, "two points")
	t.nearly(pts[0].x, 6.0 / 24.0, 0.001, "x axis")
	t.nearly(pts[1].y, -1.0, 0.001, "signed y")
	var groups := WaveModel.group_by_day([a, b])
	t.eq(groups.size(), 1, "one day")
	t.eq(groups[0].entries.size(), 2, "two entries")
	var week := WaveModel.daily_averages([a, b], DateUtils.start_of_week(day))
	t.nearly(week[3], -0.25, 0.001, "thursday avg")
	t.eq(week[0], null, "monday empty")
```

- [ ] **Step 2: Запустить, убедиться, что падает**

Run: `./scripts/run_tests.sh`
Expected: FAIL.

- [ ] **Step 3: Реализовать Wave**

`WaveChart._draw`: dashed midline, Catmull-Rom кривая, градиентная заливка под ней, точки цветом эмоции, подписи 12AM/6AM/12PM/6PM/12AM. Карточка, инсайты, ссылки History/Stats, пустое состояние.

- [ ] **Step 4: Реализовать History и Entry Detail**

History: фильтр по 8 эмоциям (горизонтальные круги), группы по дням, строки с точкой/лейблом/интенсивностью/заметкой/временем, пустые состояния. Открывает detail в стеке вкладки. Detail: шар 84 px, заголовок, заметка (`TextEdit`), теги, сохранение, удаление с подтверждением; медиа-секции — заглушки до Task 16. Изменения возвращаются сигналом и обновляют store. Длинная заметка/эмодзи сохраняется целиком.

- [ ] **Step 5: Запустить**

Run: `./scripts/run_tests.sh`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add game/scripts/wave_model.gd game/scenes/components/wave_chart.tscn game/scripts/components/wave_chart.gd game/scenes/tabs/wave.tscn game/scripts/tabs/wave.gd game/scenes/components/insight_card.tscn game/scripts/components/insight_card.gd game/scenes/screens/history.tscn game/scripts/screens/history.gd game/scenes/screens/entry_detail.tscn game/scripts/screens/entry_detail.gd game/scenes/components/entry_row.tscn game/scripts/components/entry_row.gd "other data/tests/test_wave_history.gd"
git commit -m "feat: add wave, history, and entry detail screens"
```

---

## Task 13: Retrospective and stats

**Files:**
- Create: `game/scenes/components/landscape_view.tscn` + `game/scripts/components/landscape_view.gd`
- Create: `game/scenes/tabs/retrospective.tscn` + `game/scripts/tabs/retrospective.gd`
- Create: `game/scenes/screens/stats.tscn` + `game/scripts/screens/stats.gd`
- Test: `other data/tests/test_retro_stats.gd`

**Interfaces:**
- Produces: `class_name RetroModel`
  - `week_entries(entries: Array, now: Dictionary) -> Array`
  - `distinct_days(entries: Array) -> int`
  - `dip_and_peak(entries: Array) -> Dictionary` (`{dip, peak}` или пустые)
- Produces: `class_name StatsModel`
  - `emotion_counts(entries: Array) -> Dictionary`
  - `average_intensity(entries: Array) -> float`
  - `active_days(entries: Array) -> int`
  - `busiest_period(entries: Array) -> String`
  - `top_tags(entries: Array, limit: int) -> Array[Dictionary]`

- [ ] **Step 1: Написать падающие тесты**

```gdscript
func run(t) -> void:
	var now := DateUtils.parse_iso("2026-12-03T12:00:00")
	var e := MoodEntry.create("joy", 0.5, DateUtils.parse_iso("2026-12-01T12:00:00"))
	t.eq(RetroModel.distinct_days([e]), 1, "distinct")
	t.ok(not RetroModel.week_entries([e], now).is_empty(), "same week")
	t.eq(StatsModel.emotion_counts([e]).get("joy", 0), 1, "counts")
	t.nearly(StatsModel.average_intensity([e]), 0.5, 0.001, "avg")
	t.eq(StatsModel.active_days([e]), 1, "active days")
	t.eq(StatsModel.top_tags([e], 5).size(), 0, "no tags")
```

Плюс: лок при <3 днях, dip < −0.1 и peak > 0.1, неделя понедельник→воскресенье, busiest period.

- [ ] **Step 2: Запустить, убедиться, что падает**

Run: `./scripts/run_tests.sh`
Expected: FAIL.

- [ ] **Step 3: Реализовать Retrospective**

Лок при <3 разных днях текущей недели. Волна недели, карточки dip/lift с полем заметки и кнопкой Save, `LandscapeView` (квадратичный Безье, градиент, гребень) с выбранной палитрой. Сохранение заметки — через `store.update_entry`.

- [ ] **Step 4: Реализовать Stats**

4 плитки (всего, активные дни, средняя интенсивность, busiest period), полосы эмоций, топ-5 тегов, пустое состояние. Открывается из Wave.

- [ ] **Step 5: Запустить**

Run: `./scripts/run_tests.sh`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add game/scenes/components/landscape_view.tscn game/scripts/components/landscape_view.gd game/scenes/tabs/retrospective.tscn game/scripts/tabs/retrospective.gd game/scenes/screens/stats.tscn game/scripts/screens/stats.gd "other data/tests/test_retro_stats.gd"
git commit -m "feat: add retrospective and stats screens"
```

---

## Task 14: Cosmos, quests, shop, atlas, settings

**Files:**
- Create: `game/scenes/tabs/cosmos.tscn` + `game/scripts/tabs/cosmos.gd`
- Create: `game/scenes/screens/quests.tscn` + `game/scripts/screens/quests.gd`
- Create: `game/scenes/components/achievement_tile.tscn` + script
- Create: `game/scenes/components/shop_item_tile.tscn` + script
- Create: `game/scenes/screens/atlas.tscn` + `game/scripts/screens/atlas.gd`
- Create: `game/scenes/components/constellation_art.tscn` + script
- Create: `game/scenes/components/constellation_heatmap.tscn` + script
- Create: `game/scripts/star_path.gd`
- Create: `game/scenes/screens/settings.tscn` + `game/scripts/screens/settings.gd`
- Test: `other data/tests/test_cosmos.gd`

**Interfaces:**
- Produces: `class_name StarPath` — `build(center: Vector2, radius: float, points: int = 4) -> PackedVector2Array`.
- Produces: `CosmosTab`, `QuestsScreen`, `AtlasScreen`, `SettingsScreen` — `setup(app, params)`.
- Produces: `GameApp.clipboard_set/text` используется настройками.

- [ ] **Step 1: Написать падающие тесты**

```gdscript
func run(t) -> void:
	var s := MoodStore.new(); s.memory_only = true; s.reset()
	s.add_stardust(200)
	t.ok(s.unlock_item("aura_aurora"), "afford")
	t.eq(s.stardust_balance, 80, "spent")
	t.ok(not s.unlock_item("backdrop_horizon"), "cannot afford")
	var p := StarPath.build(Vector2.ZERO, 10.0)
	t.eq(p.size(), 8, "4-point star")
	t.eq(s.claim_quest(QuestService.key_for(DateUtils.parse_iso("2026-12-03T10:00:00"), "check_in")), true, "claim")
```

Плюс: покупка созвездия, недостаток средств, прогресс квестов, переключение звука/вибрации, очистка данных.

- [ ] **Step 2: Запустить, убедиться, что падает**

Run: `./scripts/run_tests.sh`
Expected: FAIL.

- [ ] **Step 3: Реализовать Cosmos**

Streak-карточка, heatmap последних дней (`StarPath` + цвет по средней эмоции), сетка достижений, превью квестов, магазин по 4 категориям, ссылки Atlas/Settings. Покупка: owned → select, locked+affordable → unlock+select, иначе disabled.

- [ ] **Step 4: Реализовать Quests, Atlas, Settings**

Quests: 4 карточки, прогресс, Claim один раз в день. Atlas: сетка 12, locked показывает `???` и цену, owned — имя/flavor; `ConstellationArt` seeded 6–8 точек. Settings: тумблеры звука/вибрации, экспорт в буфер + диалог, импорт из буфера с подтверждением и ошибкой, очистка с подтверждением.

- [ ] **Step 5: Запустить**

Run: `./scripts/run_tests.sh`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add game/scenes/tabs/cosmos.tscn game/scripts/tabs/cosmos.gd game/scenes/screens/quests.tscn game/scripts/screens/quests.gd game/scenes/components/achievement_tile.tscn game/scripts/components/achievement_tile.gd game/scenes/components/shop_item_tile.tscn game/scripts/components/shop_item_tile.gd game/scenes/screens/atlas.tscn game/scripts/screens/atlas.gd game/scenes/components/constellation_art.tscn game/scripts/components/constellation_art.gd game/scenes/components/constellation_heatmap.tscn game/scripts/components/constellation_heatmap.gd game/scripts/star_path.gd game/scenes/screens/settings.tscn game/scripts/screens/settings.gd "other data/tests/test_cosmos.gd"
git commit -m "feat: add cosmos, quests, shop, atlas, settings"
```

---

## Task 15: Core config, brand, and platform plugin

**Files:**
- Modify: `core/config/core_settings.gd`
- Modify: `core/hatch_core.gd`
- Modify: `core/core_signals.gd`
- Create: `ios/plugins_src/hatch_platform/hatch_platform.gdip`
- Create: `ios/plugins_src/hatch_platform/hatch_platform.mm`
- Modify: `export_presets.cfg`
- Modify: `ios/scripts/patch_xcode.rb`
- Modify: `.gitignore` (GoogleService-Info.plist)
- Create: `ios/config/GoogleService-Info.plist` (из Flutter-проекта)
- Test: `other data/tests/test_platform_bridge.gd`

**Interfaces:**
- Produces: `HatchCore.call_native(plugin: String, method: String, args: Array = []) -> Variant`.
- Produces: `HatchCore.signals.native_event(plugin: String, data: Dictionary)`.
- Produces: `HatchPlatform` (native singleton) — `read_flutter_prefs() -> String`, `documents_dir() -> String`, `safe_area_insets() -> String`, `set_clipboard(String)`, `get_clipboard() -> String`, `haptic(String)`, `open_app_settings()`.

- [ ] **Step 1: Заполнить бренд и идентификаторы**

`CoreSettings`: `BUNDLE_ID="com.jbrady26.moodballbalance"`, `APP_STORE_ID="6808678787"`, `APP_NAME="Mood Ball Balance"`, `APPSFLYER_DEV_KEY="5Y9wdfJfs4dug3ogdte4v8"`, `ENDPOINT_URL="https://mood-ball-balance.com"`. Цвета: фон `#23003C`/`#3C43CA`, кнопка `#FFB301`, skip `#7DF9F9F9`. Тексты push — как во Flutter. Пути к фонам/логотипам — на `res://game/assets/images/...`.

- [ ] **Step 2: Скопировать Firebase plist**

```bash
cp "../mood_ball_balance/ios/Runner/GoogleService-Info.plist" ios/config/
```

Убрать `ios/config/GoogleService-Info.plist` из `.gitignore` или добавить шаг инъекции в CI.

- [ ] **Step 3: Написать падающий тест моста**

```gdscript
func run(t) -> void:
	var core = load("res://core/hatch_core.gd").new()
	t.ok(core.has_method("call_native"), "call_native exists")
	t.eq(core.call_native("NoSuchPlugin", "x", []), null, "missing plugin is null")
	core.free()
```

- [ ] **Step 4: Реализовать `hatch_platform` и мост**

Плагин по образцу `hatch_webview`: `GDCLASS`, `_bind_methods`, `HATCH_REGISTER_SINGLETON`, `run_on_main`, pull-events не нужен. `read_flutter_prefs` собирает `NSUserDefaults` ключи с префиксом `flutter.` в JSON; массивы/числа/строки сохраняют тип. `safe_area_insets` — `UIApplication.sharedApplication.keyWindow.safeAreaInsets`, JSON. `haptic` — `UIImpactFeedbackGenerator`/`UISelectionFeedbackGenerator`. `hatch_core.gd`: `call_native` через `NativeBridge`; если мост не инициализирован — вернуть `null`, не падать. `_poll_native_events` добавляет `HatchMedia`/`HatchPlatform`, парсит JSON и испускает `native_event`.

- [ ] **Step 5: Собрать плагин**

```bash
./ios/scripts/build_plugins.sh
./scripts/sync_plugins.sh
```

`sync_plugins.sh` перекладывает все плагины и падает, если хотя бы у одного нет
собранного xcframework. Поэтому собираем весь набор, а не только новый.
Expected: `ios/plugins/hatch_platform/hatch_platform.debug.xcframework` и `.release.xcframework` существуют.

- [ ] **Step 6: ATS и права**

`patch_xcode.rb`: добавить `NSAppTransportSecurity` с 4 ключами как во Flutter. `NSCamera/Microphone/PhotoLibrary` уже есть. Проверить `export_presets.cfg`: `plugins/HatchPlatform=true` в gray.

- [ ] **Step 7: Запустить тесты**

Run: `./scripts/run_tests.sh`
Expected: PASS.

- [ ] **Step 8: Commit**

```bash
git add core ios/plugins_src/hatch_platform export_presets.cfg ios/scripts/patch_xcode.rb .gitignore game/assets "other data/tests/test_platform_bridge.gd"
git commit -m "feat: wire core brand and platform plugin"
```

---

## Task 16: Media plugin and media UI

**Files:**
- Create: `ios/plugins_src/hatch_media/hatch_media.gdip`
- Create: `ios/plugins_src/hatch_media/hatch_media.mm`
- Create: `game/services/media_service.gd`
- Modify: `game/scenes/app.tscn`
- Modify: `game/scripts/app.gd` — создать `MediaService` и подключить `native_event`
- Modify: `game/scenes/screens/entry_detail.tscn`
- Modify: `game/scripts/screens/entry_detail.gd`
- Modify: `export_presets.cfg`
- Test: `other data/tests/test_media_service.gd`

**Interfaces:**
- Produces: `class_name MediaService extends Node`
  - сигналы `photo_ready(entry_id, path)`, `photo_failed(entry_id, reason)`, `recording_ready(entry_id, path)`, `recording_failed(reason)`, `audio_finished()`
  - `pick_photo(entry_id: String, from_camera: bool)`, `start_recording(entry_id)`, `stop_recording()`, `play_voice(path)`, `stop_voice()`, `delete_file(path)`, `is_recording()`, `is_playing()`
  - `on_native_event(plugin: String, data: Dictionary) -> void`
  - `native_call: Callable` — инъекция для тестов (по умолчанию `HatchCore.call_native`).

- [ ] **Step 1: Написать падающие тесты**

```gdscript
func run(t) -> void:
	var m := MediaService.new()
	var calls: Array = []
	m.native_call = func(plugin, method, args): calls.append([plugin, method, args]); return ""
	m.pick_photo("e1", true)
	t.eq(calls[0][1], "pick_photo", "calls pick")
	m.start_recording("e1")
	t.ok(m.is_recording(), "recording state")
	m.on_native_event("HatchMedia", {"type": "recording_stopped", "path": "user://moments/e1_voice.m4a"})
	t.ok(not m.is_recording(), "stopped")
	m.on_native_event("HatchMedia", {"type": "permission_denied", "kind": "microphone"})
	t.ok(true, "denial does not crash")
	m.free()
```

- [ ] **Step 2: Запустить, убедиться, что падает**

Run: `./scripts/run_tests.sh`
Expected: FAIL.

- [ ] **Step 3: Реализовать `hatch_media`**

`.gdip` с `system=["AVFoundation.framework","PhotosUI.framework"]`. Методы: `pick_photo(entry_id, from_camera)`, `start_recording(entry_id)`, `stop_recording()`, `play_audio(path)`, `stop_audio()`, `is_playing()`, `take_events()`. Галерея — `PHPickerViewController`; камера — `UIImagePickerController`; изображение нормализуется по EXIF, ресайз до 1600 px, JPEG 0.85, пишется в `Documents/moments/<entry_id>_photo.jpg` (= `user://moments/`). Запись — `AVAudioRecorder` m4a/AAC mono в `user://moments/<entry_id>_voice.m4a`. Воспроизведение — `AVAudioPlayer` (Godot не декодирует m4a). `AVAudioSession` category `playAndRecord`/`playback`, обработка прерываний. События: `photo_picked`, `recording_stopped`, `audio_finished`, `permission_denied`.

- [ ] **Step 4: Подключить UI**

`GameApp._ready`: создать `media = MediaService.new()`, добавить в дерево, подключить `HatchCore.signals.native_event` к `media.on_native_event`. Entry Detail: кнопка «Add photo» → нижний лист (Camera / Library / Remove); фото 160 px через `Image.load_from_file` + `ImageTexture`; placeholder при отсутствии. Голос: круглая кнопка Record/Stop, Play/Stop, Re-record, trash; при отказе в правах — диалог с «Open Settings» (`open_app_settings`). При сохранении — `copy_with` новых путей; при удалении — `MediaService.delete_file`.

- [ ] **Step 5: Собрать и запустить тесты**

```bash
./ios/scripts/build_plugins.sh
./scripts/sync_plugins.sh
./scripts/run_tests.sh
```

Expected: frameworks на месте, тесты PASS.

- [ ] **Step 6: Commit**

```bash
git add ios/plugins_src/hatch_media export_presets.cfg game/services/media_service.gd game/scenes/screens/entry_detail.tscn game/scripts/screens/entry_detail.gd "other data/tests/test_media_service.gd"
git commit -m "feat: add photo and voice note support"
```

---

## Task 17: Legacy migration from Flutter

**Files:**
- Create: `game/services/legacy_migration.gd`
- Create: `other data/tests/fixtures/flutter_prefs.json`
- Modify: `game/scripts/app.gd`
- Test: `other data/tests/test_legacy_migration.gd`

**Interfaces:**
- Produces: `class_name LegacyMigration`
  - `static func migrate(raw_prefs: Dictionary, store: MoodStore) -> Dictionary` → `{migrated: int, skipped: int, errors: Array[String]}`
  - `static func rewrite_media_path(path: String) -> String`
  - `static func is_done(store: MoodStore) -> bool`
  - `static func mark_done(store: MoodStore) -> void`

- [ ] **Step 1: Снять реальную фикстуру**

На устройстве/симуляторе запустить Flutter-сборку, создать 2–3 записи, фото и голос, покупку, квест. Выгрузить `NSUserDefaults` (Xcode → Devices → Download Container → plist) и сохранить как `flutter_prefs.json` с ключами `flutter.mood_entries`, `flutter.stardust_balance`, `flutter.shop_unlocked_items`, `flutter.shop_selected_ballAura`, `flutter.quests_claimed`, `flutter.atlas_unlocked`, `flutter.settings_sound_enabled`, `flutter.settings_haptics_enabled`.

- [ ] **Step 2: Написать падающие тесты**

```gdscript
func run(t) -> void:
	var s := MoodStore.new(); s.memory_only = true; s.reset()
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/flutter_prefs.json"))
	var r := LegacyMigration.migrate(raw, s)
	t.eq(r.errors.size(), 0, "no errors")
	t.eq(s.entries.size(), 3, "entries migrated")
	t.eq(s.stardust_balance, 340, "balance")
	t.eq(s.shop_selected["ballAura"], "aura_aurora", "selected")
	t.ok(s.quests_claimed.has("2026-12-03T00:00:00.000:check_in"), "quest key exact")
	t.eq(LegacyMigration.rewrite_media_path("/var/mobile/.../moments/e1_photo.jpg"), "user://moments/e1_photo.jpg", "path rewrite")
	t.eq(LegacyMigration.rewrite_media_path(""), "", "empty path")
	t.ok(not LegacyMigration.is_done(s), "not done yet")
	LegacyMigration.mark_done(s)
	t.ok(LegacyMigration.is_done(s), "done")
```

Плюс: битый `mood_entries` → `errors` непустой, store не затёрт, сырой дамп сохранён; повторный запуск ничего не дублирует; слияние при уже существующих Godot-записях (union, wallet max).

- [ ] **Step 3: Запустить, убедиться, что падает**

Run: `./scripts/run_tests.sh`
Expected: FAIL.

- [ ] **Step 4: Реализовать миграцию**

Маппинг ключей с префиксом `flutter.`. `mood_entries` — JSON-строка → массив. Пути медиа — только basename → `user://moments/`; файл проверяется, отсутствующий → пусто. Слияние по `id`, union наборов, wallet `max`, настройки Godot приоритетнее. Ошибки парсинга — в `errors`, сырой дамп в `user://legacy_flutter_backup.json`. Маркер `legacy_migration_done` в store.

- [ ] **Step 5: Подключить в `GameApp._ready`**

Сначала `store.load()`, затем, до создания экранов: если маркера нет, `HatchCore.call_native("HatchPlatform", "read_flutter_prefs", [])`; при пустом результате — не ставить маркер; иначе `migrate`, `save`. При отсутствии нативного плагина — пропустить. Порядок важен: миграция сливается с уже загруженным Godot-состоянием.

- [ ] **Step 6: Запустить**

Run: `./scripts/run_tests.sh`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add game/services/legacy_migration.gd game/scripts/app.gd "other data/tests/fixtures/flutter_prefs.json" "other data/tests/test_legacy_migration.gd"
git commit -m "feat: migrate user data from Flutter"
```

---

## Task 18: Release hardening and device acceptance

**Files:**
- Modify: `project_config.yaml`
- Modify: `export_presets.cfg` — версия `1.1.0`, build `2`, иконки
- Modify: `build_config.json`
- Modify: `appstore_config.yml`
- Create: `game/config/demo_mode.gd`
- Create: `docs/QA-flutter-to-godot.md`
- Test: shell-проверки

**Interfaces:**
- Produces: `DemoMode.ENABLED` — `const bool`, по умолчанию `false`; при `true` `GameApp` вызывает `DemoDataService.seed` до первого экрана.

- [ ] **Step 1: Версия, иконка, splash**

`project_config.yaml`: `app_name`, `bundle_id`, `app_store_id`, `appsflyer_dev_key`, `endpoint_url`, `game_scene="res://game/scenes/app.tscn"`, `app_version="1.1.0"`, `build_number="2"`. `export_presets.cfg`: иконки из `Icon.png`, `boot_splash/show_image=false`, цвет фона `#23003C`, `plugins/HatchPlatform=true`, `plugins/HatchMedia=true`. Запустить `make setup`, проверить diff.

- [ ] **Step 2: Demo mode**

`game/config/demo_mode.gd`: `const ENABLED := false`. В `GameApp._ready`: если `ENABLED`, `DemoDataService.seed(store)`. Никогда не включать в релизной сборке; документировать в комментарии.

- [ ] **Step 3: Прогнать полный набор**

```bash
./scripts/run_tests.sh
./ios/scripts/build_plugins.sh
./scripts/sync_plugins.sh
./scripts/export_ios.sh debug
./ios/scripts/patch_xcode.sh
xcodebuild -project build/xcode/Godot.xcodeproj -scheme Godot \
  -configuration Debug -destination 'generic/platform=iOS' \
  -derivedDataPath build/dd CODE_SIGNING_ALLOWED=NO build
```

Expected: тесты PASS, все плагины собраны, Xcode-сборка успешна. Проверить в `build/xcode/Godot/Godot-Info.plist`: 4 ATS-ключа, права камеры/микрофона/фото, `NSUserDefaults` не требуется. Проверить, что `ios/config/GoogleService-Info.plist` попал в bundle (или CI-шаг его подставляет).

- [ ] **Step 4: Device acceptance**

Установить на устройство через TestFlight/Xcode и пройти чек-лист из спеки, раздел 11. Обязательно:

- миграция: Flutter-сборка с данными → Godot-сборка, сверить записи, баланс, покупки, квесты, атлас, фото и голос;
- камера/галерея/микрофон: разрешение, отказ, прерывание звонком, уход в фон;
- длинная заметка с эмодзи, клавиатура, safe area;
- все 4 вкладки, все экраны, покупки, квесты, бэкап туда-обратно;
- 60 fps, холодный старт, память;
- пуш-разрешение и config-режим (game/web).

- [ ] **Step 5: Записать результаты**

`docs/QA-flutter-to-godot.md`: дата, устройство, iOS, сборка, пункты чек-листа, найденные дефекты, статус. Дефекты — в план следующими задачами, не молча.

- [ ] **Step 6: Commit**

```bash
git add project_config.yaml export_presets.cfg build_config.json appstore_config.yml game/config/demo_mode.gd docs/QA-flutter-to-godot.md
git commit -m "chore: prepare 1.1.0 release build"
```

---

## Self-review notes

- Spec coverage: архитектура (Task 9), данные (3–7), миграция (17), экраны (10–14), графика (10–14), плагины (15–16), бренд/кор (15), тесты и приёмка (1, 18), риски закрыты решениями в задачах.
- Типы: `MoodEntry.timestamp` — строка ISO; `MoodStore` возвращает `int` из `spend_stardust` (−1 при нехватке); `GameApp.push(tab, scene, params)`; `MediaService.native_call` — `Callable`.
- Review Focus покрыт: (1) Task 17, (2) Task 7 + 17, (3) Task 2 + 13, (4) Task 16, (5) Task 3 + 12.
- Границы: нативные плагины проверяются сборкой и устройством, не headless; это зафиксировано в Task 18.
