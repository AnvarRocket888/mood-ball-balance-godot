# descriptions/

Локальные описания для страницы App Store (одно на локаль):

- `gr/<locale>.txt` — группа gr по ТЗ
- `wh/<locale>.txt` — группа wh по ТЗ

Имя файла — точный код Apple (`en-US`, `ru`, `de-DE`, `zh-Hant`, ...).
Содержимое — текст описания. Из этих файлов workflow `upload_metadata.yml`
собирает `fastlane/metadata/<locale>/description.txt`; общие поля
(название, subtitle, keywords, URL) берутся из `appstore_config.yml`.
