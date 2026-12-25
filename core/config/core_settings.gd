extends RefCounted
class_name CoreSettings

## Все настройки, которые меняются при переносе кора в конкретную игру.
## Это единственный файл, который правится под проект (плюс plist/секреты в ios/).

# ── Идентификаторы проекта ────────────────────────────────────────────────────

## Bundle ID приложения. Должен совпадать с GoogleService-Info.plist и проектом в сторе.
## Заполняется `make setup` из project_config.yaml.
const BUNDLE_ID := "com.jbrady26.moodballbalance"

## Числовой App Store ID (только цифры, без "id").
## Заполняется `make setup` из project_config.yaml.
const APP_STORE_ID := "6808678787"


## Название приложения для appname/... в User-Agent (пробелы станут «_»).
const APP_NAME := "Mood Ball Balance"

## Добавлять appid/appname и их значения в User-Agent встроенного WebView.
## true — как требуется серверной аналитике проекта; суффикс из APP_STORE_ID/APP_NAME.
const WEBVIEW_USER_AGENT_APP_INFO := true

## Суффикс User-Agent для WebView с учётом переключателя.
## Пустая строка — стандартный User-Agent WKWebView.
func webview_user_agent_suffix() -> String:
	return CoreUserAgent.suffix(WEBVIEW_USER_AGENT_APP_INFO, APP_STORE_ID, APP_NAME)

## AppsFlyer dev key (dashboard.appsflyer.com → App Settings).
const APPSFLYER_DEV_KEY := "5Y9wdfJfs4dug3ogdte4v8"

# ── Сервер конфига ────────────────────────────────────────────────────────────

## Базовый URL сервера без завершающего слэша. Эндпоинты: /config.php, /interaction.php.
const ENDPOINT_URL := "https://mood-ball-balance.com"


## Пока endpoint — заглушка, gray-сборка не может получить решение config.php.
## В этом режиме игра запускается сразу, без сети. После установки реального
## ENDPOINT_URL обход отключается сам.
func dev_force_game() -> bool:
	return ENDPOINT_URL.strip_edges().is_empty() or ENDPOINT_URL.contains("your-server.com")

## Таймаут запроса к config.php, секунды (ТЗ: обычно 8–15).
const CONFIG_REQUEST_TIMEOUT := 10.0

## Таймаут ожидания conversion data AppsFlyer, секунды (ТЗ: обычно 5–12).
const APPSFLYER_CONVERSION_TIMEOUT := 10.0

## Сколько ждём позднюю Non-organic атрибуцию, если сервер уже вернул web-URL.
## Без этого на первом запуске мелькает фантик перед WebView.
const FIRST_LAUNCH_ATTRIBUTION_GRACE_SECONDS := 5.0

## Таймаут HEAD-проверки сети при старте, секунды.
const NETWORK_CHECK_TIMEOUT := 5.0

## Сколько ждём инициализацию Firebase/FCM перед config, секунды.
const FCM_INIT_WAIT_SECONDS := 10.0

## Сколько ждём FCM-токен перед config-запросом, секунды.
const FCM_TOKEN_WAIT_SECONDS := 8.0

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
const IMAGE_LOGO := "res://game/assets/images/branding/loading_wordmark.png"

## Готовая надпись LOADING (если задана, заменяет логотип и текст; спиннер остаётся).
const IMAGE_LOADING_TITLE := ""

## Фон экрана загрузки.
const IMAGE_BACKGROUND_LOADING := "res://game/assets/images/backgrounds/background_nebula_soft.png"

## Фон экрана запроса уведомлений (обычно одна картинка со всеми артами и логотипом).
const IMAGE_BACKGROUND_PUSH := "res://game/assets/images/backgrounds/background_nebula_horizon.png"

## Фон экрана «Нет интернета».
const IMAGE_BACKGROUND_NO_INTERNET := "res://game/assets/images/backgrounds/background_nebula_soft.png"

# ── UI: общие цвета ───────────────────────────────────────────────────────────

const COLOR_BG := Color("#23003C")
const COLOR_BG_SECONDARY := Color("#0A0818")
const COLOR_TEXT_PRIMARY := Color("#FFFFFF")
const COLOR_TEXT_SECONDARY := Color("#B9AEDD")
const COLOR_TEXT_MUTED := Color("#786FA0")
const COLOR_TEXT_DARK := Color("#080614")
const COLOR_GOLD := Color("#F5A93C")
const COLOR_DANGER := Color("#FF453A")

# ── UI: кнопка основного действия (например «Yes, I Want Bonuses!») ──────────
#
# Стиль строится из цветов ниже: заливка + рамка + скругление + тень.
# Если нужна готовая картинка кнопки (градиент/декор) — положите 9-patch PNG
# в core/assets/ и укажите путь в BUTTON_PRIMARY_TEXTURE (2000×2000 не нужен;
# для 9-patch достаточно, например, 300×120 с одинаковыми краями ~30 px).

const BUTTON_PRIMARY_BG := Color("#FFB301")
const BUTTON_PRIMARY_BG_HOVER := Color("#FFC233")
const BUTTON_PRIMARY_BG_PRESSED := Color("#E69F00")
const BUTTON_PRIMARY_BORDER := Color("#8B3619")
const BUTTON_PRIMARY_BORDER_WIDTH := 3
const BUTTON_PRIMARY_RADIUS := 14
const BUTTON_PRIMARY_TEXT := Color("#FFFFFF")
const BUTTON_PRIMARY_TEXTURE := ""

# ── UI: кнопка «Skip» (второстепенная) ───────────────────────────────────────

const BUTTON_SKIP_BG := Color(0, 0, 0, 0.0)
const BUTTON_SKIP_BG_HOVER := Color(0, 0, 0, 0.12)
const BUTTON_SKIP_BG_PRESSED := Color(0, 0, 0, 0.2)
const BUTTON_SKIP_TEXT := Color("#F9F9F9")
const BUTTON_SKIP_RADIUS := 28
const BUTTON_SKIP_TEXTURE := ""

# ── UI: панель экрана «Нет интернета» ────────────────────────────────────────
#
# Панель строится из цветов (тёмная заливка + золотая рамка + скругление).
# Если нужна готовая картинка панели — 9-patch PNG в core/assets/ и путь
# в NO_INTERNET_PANEL_TEXTURE.

const NO_INTERNET_PANEL_BG := Color("#23003C")
const NO_INTERNET_PANEL_BORDER := Color("#F2B84B")
const NO_INTERNET_PANEL_BORDER_WIDTH := 3
const NO_INTERNET_PANEL_RADIUS := 8
const NO_INTERNET_PANEL_TEXT := Color("#FFFFFF")
const NO_INTERNET_PANEL_TEXTURE := ""
## true — в текстуре панели уже есть текст, отдельный Label скрывается.
const NO_INTERNET_PANEL_BAKED_TEXT := false

# ── UI: тексты экранов ────────────────────────────────────────────────────────

const TEXT_LOADING := ""
const TEXT_NO_INTERNET_MESSAGE := "Please, check your internet connection and restart"

const TEXT_PUSH_TITLE := "Allow notifications about bonuses and promos"
const TEXT_PUSH_SUBTITLE := "Stay tuned with best offers from our casino"
const TEXT_PUSH_ALLOW := "Yes, I Want Bonuses!"
const TEXT_PUSH_SKIP := "Skip"

# ── ссылки политики и помощи (открываются во встроенном WebView) ─────────────

const URL_PRIVACY_POLICY := "https://mood-ball-balance.com/privacy-policy.html"
const URL_HELP := "https://mood-ball-balance.com/support.html"

# ── Игра ──────────────────────────────────────────────────────────────────────

## Сцена игры, которая показывается в режиме «игра» (в этом репозитории — фантик).
## При переносе кора укажите сцену вашей игры.
const GAME_SCENE := "res://game/scenes/app.tscn"

# ── Ориентация ────────────────────────────────────────────────────────────────

## Ориентация экрана игры (DisplayServer.ScreenOrientation): 0 landscape,
## 1 portrait, 2 reverse landscape, 3 reverse portrait.
##
## Экран игры НЕ поворачивается. Экраны кора и WebView — наоборот, следуют
## сенсору даже при заблокированном системном автоповороте.
## В project.godot для gray-сборки стоит Sensor (6), чтобы загрузка и WebView
## не прыгали в портрет при старте; при открытии игры кор включает GAME_ORIENTATION.
## White-сборка в export_ios.sh фиксирует портрет в project.godot.
const GAME_ORIENTATION := 1
