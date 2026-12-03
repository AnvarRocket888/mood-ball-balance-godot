# ─────────────────────────────────────────────────────────────────────────────
# AppstoreLanes.rb — универсальные ASO-lanes для App Store Connect.
# Портировано из Flutter-кора (эталон). Используется как есть любым проектом.
#
# Что делает этот файл:
#   upload_metadata    — загружает описания, subtitle, keywords, URL-ы
#   upload_screenshots — загружает скриншоты (без метаданных и бинарника)
#
# Необходимые переменные окружения (GitHub Secrets):
#   APPSTORE_KEY_ID     — Key ID из App Store Connect API
#   APPSTORE_ISSUER_ID  — Issuer ID из App Store Connect API
#   APPSTORE_P8         — содержимое .p8 файла ключа (весь текст)
#   IOS_BUNDLE_ID       — bundle identifier приложения (com.example.app)
#   APP_VERSION         — версия на странице App Store (например 1.0)
#
# Структура файлов (собирается workflow):
#   fastlane/metadata/<locale>/description.txt  — из descriptions/gr|wh
#   fastlane/screenshots/<locale>/iphone_NN.png — из Screenshots/gr|wh/iphone
#   fastlane/screenshots/<locale>/ipad_NN.png   — из Screenshots/gr|wh/ipad
# ─────────────────────────────────────────────────────────────────────────────

platform :ios do
  desc "Upload metadata only (descriptions, subtitle, keywords, URLs) — no binary, no screenshots"
  lane :upload_metadata do
    api_key = app_store_connect_api_key(
      key_id:      ENV["APPSTORE_KEY_ID"],
      issuer_id:   ENV["APPSTORE_ISSUER_ID"],
      key_content: ENV["APPSTORE_P8"]
    )
    begin
      upload_to_app_store(
        api_key:            api_key,
        app_identifier:     ENV["IOS_BUNDLE_ID"],
        app_version:        ENV["APP_VERSION"],
        skip_binary_upload: true,
        skip_screenshots:   true,
        metadata_path:      "./fastlane/metadata",
        submit_for_review:  false,
        automatic_release:  false,
        force:              true,
        run_precheck_before_submit:           false,
        ignore_language_directory_validation: true
      )
    rescue RuntimeError => e
      raise e unless e.message.to_s.include?("No data")
      UI.important("")
      UI.important("⚠️  Известный баг fastlane: 'No data' из fetch_app_store_review_detail.")
      UI.important("   Бывает у новых приложений без записи review detail в App Store Connect.")
      UI.important("   Текстовые метаданные при этом уже загружены — проверьте в App Store Connect.")
      UI.important("")
    end
  end

  desc "Upload screenshots only — no binary, no metadata"
  lane :upload_screenshots do
    api_key = app_store_connect_api_key(
      key_id:      ENV["APPSTORE_KEY_ID"],
      issuer_id:   ENV["APPSTORE_ISSUER_ID"],
      key_content: ENV["APPSTORE_P8"]
    )

    ss_path = "./fastlane/screenshots"

    attempt     = 0
    max_retries = 3

    begin
      attempt += 1
      upload_to_app_store(
        api_key:               api_key,
        app_identifier:        ENV["IOS_BUNDLE_ID"],
        app_version:           ENV["APP_VERSION"],
        skip_binary_upload:    true,
        skip_metadata:         true,
        skip_screenshots:      false,
        screenshots_path:      ss_path,
        overwrite_screenshots: true,
        submit_for_review:     false,
        force:                 true,
        run_precheck_before_submit:           false,
        ignore_language_directory_validation: true
      )
    rescue => e
      # App Store Connect периодически отвечает 500 — повторяем с паузой.
      if attempt <= max_retries
        wait = 30 * attempt
        UI.important("Ошибка App Store Connect (#{e.message.lines.first&.strip}). Повтор через #{wait}с... (#{attempt}/#{max_retries})")
        sleep(wait)
        retry
      end
      raise e
    end
  end
end
