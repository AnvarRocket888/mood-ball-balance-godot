extends RefCounted
class_name CoreVersion

## Версия кора. Меняется при каждом изменении поведения кора; в проектах игры
## сверяйте эту метку, чтобы не путать копии. История — core/CORE_VERSION.md.

const VERSION := "1.4"
const PLATFORM := "ios"

const CHANGELOG := {
	"1.4": "Переключатель WEBVIEW_USER_AGENT_APP_INFO для appid/appname в User-Agent WebView: по умолчанию выключен (стандартный UA WKWebView), при включении добавляет appid и appname из APP_STORE_ID/APP_NAME.",
	"1.3": "Экран «Нет интернета» без кнопки Retry: повторный запрос к серверу не делается, после появления сети нужен перезапуск приложения. Синк push_token только при смене токена: отправленный токен хранится в storage, бесконечная досылка убрана.",
	"1.2": "Стандартный User-Agent WebView без appid/appname; запуск без Godot-логотипа на launch screen; спиннер на loading; вёрстка push/no-internet экранов; досылка push_token с ожиданием af_id/FCM до подтверждения сервером; APNs production и ранняя регистрация APNs; свежий config URL после permission-экрана.",
	"1.1": "Автоповорот экранов кора и WebView по сенсору даже при системном автоповороте, фиксированная ориентация игры; метка версии в логе и README.",
	"1.0": "Базовый iOS-кор: AppsFlyer, APNs/FCM, push, WebView, config-режим.",
}


static func label() -> String:
	return "HatchCore " + VERSION + " (" + PLATFORM + ")"
