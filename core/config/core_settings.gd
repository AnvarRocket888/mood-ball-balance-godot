extends RefCounted
class_name CoreSettings

## Все настройки, которые меняются при переносе кора в конкретную игру.
## Это единственный файл, который правится под проект (плюс plist/секреты в ios/).

# ── Идентификаторы проекта ────────────────────────────────────────────────────

## Bundle ID приложения. Должен совпадать с GoogleService-Info.plist и проектом в сторе.
## Заполняется `make setup` из project_config.yaml.
const BUNDLE_ID := "com.temp.mood-ball-balance-godot"

## Числовой App Store ID (только цифры, без "id").
## Заполняется `make setup` из project_config.yaml.
const APP_STORE_ID := ""

## Название приложения для User-Agent WebView (appname/...).
## Должно совпадать с названием в сторе; пробелы станут «_».
## Заполняется `make setup` из project_config.yaml.
const APP_NAME := "mood_ball_balance_godot"

## Суффикс User-Agent с обязательными appid/appname для встроенного WebView.
func webview_user_agent() -> String:
	return CoreUserAgent.build(APP_STORE_ID, APP_NAME)

## AppsFlyer dev key (dashboard.appsflyer.com → App Settings).
const APPSFLYER_DEV_KEY := "YOUR_APPSFLYER_DEV_KEY"

# ── Сервер конфига ────────────────────────────────────────────────────────────

## Базовый URL сервера без завершающего слэша. Эндпоинты: /config.php, /interaction.php.
const ENDPOINT_URL := "https://your-server.com"

## Таймаут запроса к config.php, секунды (ТЗ: обычно 8–15).
const CONFIG_REQUEST_TIMEOUT := 10.0

## Таймаут ожидания conversion data AppsFlyer, секунды (ТЗ: обычно 5–12).
const APPSFLYER_CONVERSION_TIMEOUT := 10.0

## Сколько ждём позднюю Non-organic атрибуцию, если сервер уже вернул web-URL.
## Без этого на первом запуске мелькает фантик перед WebView.
const FIRST_LAUNCH_ATTRIBUTION_GRACE_SECONDS := 5.0

## Таймаут HEAD-проверки сети при старте, секунды.
const NETWORK_CHECK_TIMEOUT := 5.0

## Сколько ждём FCM-токен перед config-запросом, секунды.
const FCM_TOKEN_WAIT_SECONDS := 6.0

## Сколько секунд даём доставке cold-start push-тапа после старта.
const PUSH_ARRIVAL_GRACE_SECONDS := 0.5

# ── Пуш-разрешение ────────────────────────────────────────────────────────────

## Кулдаун повторного показа кастомного экрана после отказа, дни (ТЗ: 3).
const PUSH_PROMPT_COOLDOWN_DAYS := 3

# ── UI: фоны экранов (картинки) ───────────────────────────────────────────────
#
# Картинки кладутся в core/assets/, фон — 2000×2000 (квадрат), на любом экране
# масштабируется по принципу «cover»: заполняет экран целиком, лишнее обрезается
# (и вертикально, и горизонтально). Пустая строка — остаётся цветной фон-градиент.
#
# Пути можно указывать и на файлы вне core/assets (любой res:// путь).

## Логотип на экране загрузки (пусто — иконка проекта icon.svg).
const IMAGE_LOGO := ""

## Фон экрана загрузки.
const IMAGE_BACKGROUND_LOADING := ""

## Фон экрана запроса уведомлений (обычно одна картинка со всеми артами и логотипом).
const IMAGE_BACKGROUND_PUSH := ""

## Фон экрана «Нет интернета».
const IMAGE_BACKGROUND_NO_INTERNET := ""

# ── UI: общие цвета ───────────────────────────────────────────────────────────

const COLOR_BG := Color("#14200F")
const COLOR_BG_SECONDARY := Color("#0B1408")
const COLOR_TEXT_PRIMARY := Color("#F5F1E8")
const COLOR_TEXT_SECONDARY := Color("#C9C2AE")
const COLOR_TEXT_MUTED := Color("#8F8A7B")
const COLOR_TEXT_DARK := Color("#1E1A10")
const COLOR_GOLD := Color("#E8B84B")
const COLOR_DANGER := Color("#E86A5A")

# ── UI: кнопка основного действия (например «Yes, I Want Bonuses!») ──────────
#
# Стиль строится из цветов ниже: заливка + рамка + скругление + тень.
# Если нужна готовая картинка кнопки (градиент/декор) — положите 9-patch PNG
# в core/assets/ и укажите путь в BUTTON_PRIMARY_TEXTURE (2000×2000 не нужен;
# для 9-patch достаточно, например, 300×120 с одинаковыми краями ~30 px).

const BUTTON_PRIMARY_BG := Color("#5FC0F5")
const BUTTON_PRIMARY_BG_HOVER := Color("#6FCBF8")
const BUTTON_PRIMARY_BG_PRESSED := Color("#3FA9E4")
const BUTTON_PRIMARY_BORDER := Color("#F0A93A")
const BUTTON_PRIMARY_BORDER_WIDTH := 3
const BUTTON_PRIMARY_RADIUS := 14
const BUTTON_PRIMARY_TEXT := Color("#FFFFFF")
const BUTTON_PRIMARY_TEXTURE := ""

# ── UI: кнопка «Skip» (второстепенная) ───────────────────────────────────────

const BUTTON_SKIP_BG := Color(0.16, 0.19, 0.28, 0.82)
const BUTTON_SKIP_BG_HOVER := Color(0.20, 0.24, 0.34, 0.90)
const BUTTON_SKIP_BG_PRESSED := Color(0.12, 0.15, 0.23, 0.95)
const BUTTON_SKIP_TEXT := Color("#E9EDF5")
const BUTTON_SKIP_RADIUS := 28
const BUTTON_SKIP_TEXTURE := ""

# ── UI: панель экрана «Нет интернета» ────────────────────────────────────────
#
# Панель строится из цветов (тёмная заливка + золотая рамка + скругление).
# Если нужна готовая картинка панели — 9-patch PNG в core/assets/ и путь
# в NO_INTERNET_PANEL_TEXTURE.

const NO_INTERNET_PANEL_BG := Color("#2E3B66")
const NO_INTERNET_PANEL_BORDER := Color("#F2B84B")
const NO_INTERNET_PANEL_BORDER_WIDTH := 3
const NO_INTERNET_PANEL_RADIUS := 8
const NO_INTERNET_PANEL_TEXT := Color("#F7C948")
const NO_INTERNET_PANEL_TEXTURE := ""

# ── UI: тексты экранов ────────────────────────────────────────────────────────

const TEXT_LOADING := "Loading..."
const TEXT_NO_INTERNET_MESSAGE := "PLEASE, CHECK YOUR INTERNET CONNECTION AND RESTART"
const TEXT_NO_INTERNET_RETRY := "RETRY"

const TEXT_PUSH_TITLE := "ALLOW NOTIFICATIONS ABOUT BONUSES AND PROMOS"
const TEXT_PUSH_SUBTITLE := "Stay tuned with best offers from our casino"
const TEXT_PUSH_ALLOW := "YES, I WANT BONUSES!"
const TEXT_PUSH_SKIP := "SKIP"

# ── ссылки политики и помощи (открываются во встроенном WebView) ─────────────

const URL_PRIVACY_POLICY := "https://your-server.com/privacy"
const URL_HELP := "https://your-server.com/help"

# ── Игра ──────────────────────────────────────────────────────────────────────

## Сцена игры, которая показывается в режиме «игра» (в этом репозитории — фантик).
## При переносе кора укажите сцену вашей игры.
const GAME_SCENE := "res://game/scenes/fake_game.tscn"
