# ios

Нативная iOS-часть кора: исходники собственных плагинов (AppsFlyer, WebView, Push/Firebase-мост),
скрипты сборки плагинов, патчер Xcode-проекта и fastlane.

## Структура

- `plugins_src/` — исходники нативных плагинов (Objective-C/Objective-C++, Swift) в формате Godot iOS plugin (`.gdip` + xcframework).
- `scripts/` — сборка плагинов (`build_plugins.sh`), патч экспортированного Xcode-проекта (SPM-пакеты Firebase/AppsFlyer, Info.plist, entitlements).
- `fastlane/` — сборка и дистрибуция (TestFlight/App Store), по образцу CI/CD эталонов.

## Плагины

| Плагин     | Тип                      | Назначение |
|------------|--------------------------|------------|
| HatchCore  | поддержка (не плагин)    | общие утилиты для остальных плагинов |
| HatchAppsFlyer | Godot iOS plugin     | AppsFlyerLib: init, conversion data (GCD), UDL/deeplink, AF UID |
| HatchWebView | Godot iOS plugin       | полноэкранный WKWebView поверх игры |
| HatchPush  | Godot iOS plugin         | UNUserNotificationCenter, очередь тапов, APNs-токен |
| HatchFCM   | Godot iOS plugin (мост)  | Firebase Messaging: FCM-токен, входящие сообщения, project_id |

GodotFirebase (addon) используется для базовой интеграции Firebase; FCM реализован отдельным
мостом, т.к. в GodotFirebase нет модуля messaging (см. roadmap, раздел «Расхождения»).
