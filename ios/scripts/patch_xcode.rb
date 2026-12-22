#!/usr/bin/env ruby
# Патч экспортированного Xcode-проекта Godot под кор:
#   - SPM-пакеты AppsFlyer и Firebase (FirebaseCore, FirebaseMessaging);
#   - Info.plist: тумблеры Firebase-прокси, фоновые пуши, описания разрешений;
#   - entitlements: aps-environment (пуши);
#   - GoogleService-Info.plist из ios/config (если есть).
#
# Правки plist делаются через plutil (встроен в macOS), pbxproj — через гем
# Xcodeproj (ставится локально в build/gems, см. patch_xcode.sh).

require "xcodeproj"

PROJECT_PATH = ARGV[0] || "build/xcode/Godot.xcodeproj"
TARGET_NAME = ARGV[1] || "Godot"
GOOGLE_PLIST = ARGV[2] || "ios/config/GoogleService-Info.plist"

APPSFLYER_URL = "https://github.com/AppsFlyerSDK/AppsFlyerFramework"
APPSFLYER_MIN = "7.0.3"
FIREBASE_URL = "https://github.com/firebase/firebase-ios-sdk"
FIREBASE_MIN = "13.0.0"

project = Xcodeproj::Project.open(PROJECT_PATH)
target = project.targets.find { |t| t.name == TARGET_NAME }
abort("target #{TARGET_NAME} not found") unless target

puts "── Патч Xcode-проекта: #{PROJECT_PATH} ──"

# AppsFlyer SPM — статическая библиотека. Плагин ищет классы через
# NSClassFromString, поэтому без -ObjC линкер выкидывает SDK.
target.build_configurations.each do |config|
  flags = config.build_settings["OTHER_LDFLAGS"]
  flags = [flags] if flags.is_a?(String)
  flags ||= ["$(inherited)"]
  flags << "-ObjC" unless flags.include?("-ObjC")
  config.build_settings["OTHER_LDFLAGS"] = flags
end
puts "   OTHER_LDFLAGS: + -ObjC (AppsFlyer static)"


# ── 1. Swift Package Manager: AppsFlyer + Firebase ────────────────────────────

def add_swift_package(project, target, url, minimum_version, products)
  package_ref = project.root_object.package_references.find { |ref| ref.repositoryURL == url }
  unless package_ref
    package_ref = project.new(Xcodeproj::Project::Object::XCRemoteSwiftPackageReference)
    package_ref.repositoryURL = url
    package_ref.requirement = { "kind" => "upToNextMajorVersion", "minimumVersion" => minimum_version }
    project.root_object.package_references << package_ref
  end

  products.each do |product|
    next if target.package_product_dependencies.any? { |d| d.product_name == product }
    product_dependency = project.new(Xcodeproj::Project::Object::XCSwiftPackageProductDependency)
    product_dependency.product_name = product
    product_dependency.package = package_ref
    target.package_product_dependencies << product_dependency

    build_file = project.new(Xcodeproj::Project::Object::PBXBuildFile)
    build_file.product_ref = product_dependency
    target.frameworks_build_phase.files << build_file
  end
end

add_swift_package(project, target, APPSFLYER_URL, APPSFLYER_MIN, ["AppsFlyerLib"])
add_swift_package(project, target, FIREBASE_URL, FIREBASE_MIN, ["FirebaseCore", "FirebaseMessaging"])
puts "   SPM: AppsFlyerLib >= #{APPSFLYER_MIN}, FirebaseCore/FirebaseMessaging >= #{FIREBASE_MIN}"

# ── 2. Info.plist ─────────────────────────────────────────────────────────────

info_plist = File.join(File.dirname(PROJECT_PATH), "Godot", "Godot-Info.plist")

def plutil_set(path, key, *args)
  return false unless File.exist?(path)
  # replace, затем insert (если ключа нет).
  return true if system("plutil", "-replace", key, *args, path, out: File::NULL, err: File::NULL)
  system("plutil", "-insert", key, *args, path, out: File::NULL, err: File::NULL)
  true
end

if File.exist?(info_plist)
  plutil_set(info_plist, "FirebaseAppDelegateProxyEnabled", "-bool", "NO")
  plutil_set(info_plist, "UIBackgroundModes", "-json", '["remote-notification"]')
  # Кор сам управляет ориентацией: plist разрешает все стороны, игра
  # фиксируется через DisplayServer/HatchOrientation.
  plutil_set(info_plist, "UISupportedInterfaceOrientations", "-json",
    '["UIInterfaceOrientationPortrait","UIInterfaceOrientationLandscapeLeft","UIInterfaceOrientationLandscapeRight"]')
  plutil_set(info_plist, "UISupportedInterfaceOrientations~ipad", "-json",
    '["UIInterfaceOrientationPortrait","UIInterfaceOrientationPortraitUpsideDown","UIInterfaceOrientationLandscapeLeft","UIInterfaceOrientationLandscapeRight"]')
  plutil_set(info_plist, "NSCameraUsageDescription", "-string", "Camera is used for uploading photos")
  plutil_set(info_plist, "NSMicrophoneUsageDescription", "-string", "Microphone is used for media capture")
  plutil_set(info_plist, "NSPhotoLibraryUsageDescription", "-string", "Photos are used for uploading files")
  puts "   Info.plist: proxy off, remote-notification, разрешения"
else
  warn "   Info.plist не найден: #{info_plist}"
end

# ── 3. Entitlements: aps-environment ──────────────────────────────────────────

entitlements = File.join(File.dirname(PROJECT_PATH), "Godot", "Godot.entitlements")
if File.exist?(entitlements)
  # TestFlight/App Store: APNs production. С development entitlement пуши
  # регистрируются в sandbox и не доставляются в сборку из TestFlight.
  plutil_set(entitlements, "aps-environment", "-string", "production")
  puts "   entitlements: aps-environment=production"
else
  warn "   entitlements не найден: #{entitlements}"
end

# ── 4. GoogleService-Info.plist ───────────────────────────────────────────────

if File.exist?(GOOGLE_PLIST)
  group = project.main_group.find_subpath("Godot", false) || project.main_group
  file_ref = group.files.find { |f| f.display_name == "GoogleService-Info.plist" }
  unless file_ref
    file_ref = group.new_file(File.expand_path(GOOGLE_PLIST))
    file_ref.name = "GoogleService-Info.plist"
  end
  unless target.resources_build_phase.files_references.include?(file_ref)
    target.add_resources([file_ref])
  end
  puts "   GoogleService-Info.plist подключён"
else
  abort("GoogleService-Info.plist не найден: #{GOOGLE_PLIST} — FCM/пуши не заработают")
end

# ── 5. Notification Service Extension (картинки в пушах) ──────────────────────

EXT_NAME = "NotificationServiceExtension"

def add_notification_service_extension(project, app_target, root)
  existing = project.targets.find { |t| t.name == EXT_NAME }
  return if existing

  # Исходники расширения копируем рядом с проектом (refs относительные).
  ext_dir = File.join(File.dirname(project.path), EXT_NAME)
  require "fileutils"
  FileUtils.mkdir_p(ext_dir)
  FileUtils.cp(File.join(root, "ios/extension/NotificationService.swift"), ext_dir)
  FileUtils.cp(File.join(root, "ios/extension/Info.plist"), ext_dir)

  deployment_target = app_target.build_configurations.first
    .build_settings["IPHONEOS_DEPLOYMENT_TARGET"] || "15.0"

  ext_target = project.new_target(:app_extension, EXT_NAME, :ios, deployment_target)
  group = project.main_group.find_subpath(EXT_NAME, true)
  source_ref = group.new_file(File.join(ext_dir, "NotificationService.swift"))
  ext_target.add_file_references([source_ref])

  app_config = app_target.build_configurations.first
  app_bundle_id = app_config.build_settings["PRODUCT_BUNDLE_IDENTIFIER"] || "com.example.game"
  app_version = (app_config.build_settings["MARKETING_VERSION"] || "1.0").to_s
  app_build = (app_config.build_settings["CURRENT_PROJECT_VERSION"] || "1").to_s

  # Продукт расширения: имя и путь (иначе Xcode генерирует ".appex").
  ext_target.product_reference.name = "#{EXT_NAME}.appex"
  ext_target.product_reference.path = "#{EXT_NAME}.appex"
  ext_target.product_reference.explicit_file_type = "wrapper.app-extension"
  ext_target.product_reference.include_in_index = "1"

  ext_target.build_configurations.each do |config|
    config.build_settings.update(
      "PRODUCT_NAME" => "$(TARGET_NAME)",
      "PRODUCT_BUNDLE_IDENTIFIER" => "#{app_bundle_id}.#{EXT_NAME}",
      "INFOPLIST_FILE" => "#{EXT_NAME}/Info.plist",
      "MARKETING_VERSION" => app_version,
      "CURRENT_PROJECT_VERSION" => app_build,
      "SWIFT_VERSION" => "5.0",
      "IPHONEOS_DEPLOYMENT_TARGET" => deployment_target,
      "CODE_SIGN_STYLE" => "Automatic",
      "TARGETED_DEVICE_FAMILY" => "1,2",
      "GENERATE_INFOPLIST_FILE" => "NO",
      "SKIP_INSTALL" => "YES"
    )
  end

  # Встраиваем расширение в приложение.
  app_target.add_dependency(ext_target)
  embed_phase = app_target.build_phases.find { |p| p.respond_to?(:name) && p.name == "Embed App Extensions" }
  unless embed_phase
    embed_phase = app_target.new_copy_files_build_phase("Embed App Extensions")
    embed_phase.symbol_dst_subfolder_spec = :plug_ins
  end
  build_file = project.new(Xcodeproj::Project::Object::PBXBuildFile)
  build_file.file_ref = ext_target.product_reference
  build_file.settings = { "ATTRIBUTES" => ["RemoveHeadersOnCopy"] }
  embed_phase.files << build_file

  puts "   NotificationServiceExtension добавлен (картинки в пушах)"
end

root = File.expand_path(File.join(File.dirname(__FILE__), "..", ".."))
add_notification_service_extension(project, target, root)

project.save
puts "   готово"
