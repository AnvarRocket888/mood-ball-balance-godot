// NotificationService.swift
// Notification Service Extension: изображения в пуш-уведомлениях.
// Срабатывает на пуши с mutable-content=1: скачивает картинку и прикрепляет её
// к уведомлению. Поддерживает и Firebase (fcm_options.image), и generic ключи.

import UserNotifications

class NotificationService: UNNotificationServiceExtension {

	var contentHandler: ((UNNotificationContent) -> Void)?
	var bestAttemptContent: UNMutableNotificationContent?

	override func didReceive(
		_ request: UNNotificationRequest,
		withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void
	) {
		self.contentHandler = contentHandler
		bestAttemptContent = request.content.mutableCopy() as? UNMutableNotificationContent

		guard let content = bestAttemptContent else {
			contentHandler(request.content)
			return
		}

		guard let imageURL = Self.imageURL(from: content.userInfo) else {
			contentHandler(content)
			return
		}

		Self.downloadImage(url: imageURL) { attachment in
			if let attachment = attachment {
				content.attachments = [attachment]
			}
			contentHandler(content)
		}
	}

	override func serviceExtensionTimeWillExpire() {
		if let contentHandler = contentHandler, let content = bestAttemptContent {
			contentHandler(content)
		}
	}

	// Пути к картинке: Firebase (aps.fcm_options.image), APNs (attachment-url),
	// data.image — на случай кастомной отправки.
	private static func imageURL(from userInfo: [AnyHashable: Any]) -> URL? {
		if let fcmOptions = userInfo["fcm_options"] as? [String: Any],
		   let value = fcmOptions["image"] as? String,
		   let url = URL(string: value),
		   url.scheme?.hasPrefix("http") == true {
			return url
		}
		if let aps = userInfo["aps"] as? [String: Any],
		   let fcmOptions = aps["fcm_options"] as? [String: Any],
		   let value = fcmOptions["image"] as? String,
		   let url = URL(string: value),
		   url.scheme?.hasPrefix("http") == true {
			return url
		}
		if let attachment = userInfo["attachment-url"] as? String,
		   let url = URL(string: attachment),
		   url.scheme?.hasPrefix("http") == true {
			return url
		}
		if let data = userInfo["data"] as? [String: Any],
		   let value = (data["image"] as? String) ?? (data["image_url"] as? String),
		   let url = URL(string: value),
		   url.scheme?.hasPrefix("http") == true {
			return url
		}
		return nil
	}

	private static func downloadImage(url: URL, completion: @escaping (UNNotificationAttachment?) -> Void) {
		let task = URLSession.shared.downloadTask(with: url) { location, _, _ in
			guard let location = location else {
				completion(nil)
				return
			}
			let extensionName = url.pathExtension.isEmpty ? "jpg" : url.pathExtension
			let target = URL(fileURLWithPath: NSTemporaryDirectory())
				.appendingPathComponent(UUID().uuidString + "." + extensionName)
			do {
				try FileManager.default.moveItem(at: location, to: target)
				let attachment = try UNNotificationAttachment(identifier: "image", url: target, options: nil)
				completion(attachment)
			} catch {
				completion(nil)
			}
		}
		task.resume()
	}
}
