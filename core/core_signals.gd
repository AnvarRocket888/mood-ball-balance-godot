extends RefCounted
class_name CoreSignals

## Центральная точка сигналов ядра. Экраны и сервисы подписываются здесь, чтобы
## не хардкодить пути между модулями.

## Координатор запуска принял решение: открыть web-режим по указанному URL.
signal open_web(url: String)

## URL обновился после поздней conversion data (первый config ушёл без неё).
signal config_refreshed(url: String)

## Координатор запуска принял решение: открыть игру (фантик).
signal open_game

## Показывать экран «Нет интернета» (режим не сохранён, ждём Retry).
signal no_internet

## Пользователь нажал Retry на экране «Нет интернета».
signal internet_retry_requested

## Показывать кастомный экран запроса пуш-разрешения.
signal show_push_request

## Нативный WebView закрыт пользователем (крестик/свайп).
signal webview_closed

## Тап по пуш-уведомлению с URL.
signal push_tap_url(url: String, message_id: String, seq: int)

## FCM-токен получен или обновлён.
signal fcm_token(token: String)

## Событие игрового нативного плагина (HatchPlatform/HatchMedia).
signal native_event(plugin: String, data: Dictionary)
