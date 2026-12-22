// hatch_push.mm
// Godot-плагин HatchPush: уведомления (разрешение, APNs, тапы, локальные показы).
//
// Контракт для GDScript (см. core/bridges/native_bridge.gd):
//   request_permission()                 — системный запрос разрешения
//   get_authorization_status() -> int    — 0 notDetermined, 1 denied, 2 authorized, 3 provisional, 4 ephemeral
//   open_settings()                      — системные настройки приложения
//   register_for_remote_notifications()
//   get_apns_token() -> String
//   show_local_notification(title, body, data_json)
//   take_events() -> String (JSON:
//       {type:"permission", granted:"0|1"},
//       {type:"tap", url, message_id, seq},
//       {type:"apns", token})
//
// Холодный старт: iOS доставляет тап в didReceiveNotificationResponse после запуска —
// отдельная обработка launchOptions не нужна, событие попадёт в очередь до решения
// координатора о режиме.
//
// APNs-токен передаётся плагину HatchFCM через NSNotificationCenter (см. hatch_fcm.mm).

#import <UIKit/UIKit.h>
#import <UserNotifications/UserNotifications.h>
#import <objc/runtime.h>

#include "../shared/hatch_shared.h"

namespace {

hatch::EventQueue g_push_events;

// Монотонный seq тапов: старый тап никогда не переоткрывает страницу нового.
std::atomic<uint32_t> g_tap_seq{0};

int g_authorization_status = 0; // UNAuthorizationStatus
NSString *g_apns_token = nil;

// Пользователь уже мог ответить на системный запрос — статус обновляем при старте.
void refresh_authorization_status() {
	[UNUserNotificationCenter.currentNotificationCenter getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *settings) {
		g_authorization_status = (int)settings.authorizationStatus;
	}];
}

// Достаёт URL из payload пуша (как Flutter-эталон: url в data/aps/root + click_url фолбэк).
NSURL *push_url_from_user_info(NSDictionary *userInfo, NSString **selectedField) {
	if (selectedField) {
		*selectedField = nil;
	}
	if (![userInfo isKindOfClass:NSDictionary.class]) {
		return nil;
	}
	NSMutableArray *containers = [NSMutableArray arrayWithObjects:
		userInfo,
		userInfo[@"data"] ?: NSNull.null,
		userInfo[@"aps"] ?: NSNull.null,
		nil];
	NSMutableArray *names = [NSMutableArray arrayWithObjects:@"root", @"data", @"aps", nil];
	id gcmNotification = userInfo[@"gcm.notification"];
	if ([gcmNotification isKindOfClass:NSDictionary.class]) {
		[containers addObject:gcmNotification];
		[names addObject:@"gcm.notification"];
	}
	NSURL *(^parse)(id) = ^NSURL *(id value) {
		if (![value isKindOfClass:NSString.class]) {
			return nil;
		}
		NSString *text = [value stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
		if (text.length == 0) {
			return nil;
		}
		NSURL *url = [NSURL URLWithString:text];
		NSString *scheme = url.scheme.lowercaseString;
		if (url.host.length > 0 && ([scheme isEqualToString:@"http"] || [scheme isEqualToString:@"https"])) {
			return url;
		}
		return nil;
	};
	for (NSString *key in @[@"url", @"click_url", @"link", @"deeplink"]) {
		for (NSUInteger index = 0; index < containers.count; ++index) {
			id container = containers[index];
			if (![container isKindOfClass:NSDictionary.class]) {
				continue;
			}
			NSURL *url = parse([(NSDictionary *)container objectForKey:key]);
			if (url) {
				if (selectedField) {
					*selectedField = [NSString stringWithFormat:@"%@.%@", names[index], key];
				}
				return url;
			}
		}
	}
	// Some FCM APNs payloads flatten custom keys as "gcm.notification.url".
	for (NSString *flatKey in @[@"gcm.notification.url", @"gcm.notification.click_url", @"gcm.notification.link"]) {
		NSURL *url = parse(userInfo[flatKey]);
		if (url) {
			if (selectedField) {
				*selectedField = flatKey;
			}
			return url;
		}
	}
	return nil;
}

NSString *message_id_from_user_info(NSDictionary *userInfo) {
	id messageID = userInfo[@"gcm.message_id"] ?: userInfo[@"google.message_id"] ?: userInfo[@"message_id"];
	return [messageID isKindOfClass:NSString.class] ? messageID : nil;
}

} // namespace

@class HatchPushDelegate;
static HatchPushDelegate *g_push_delegate = nil;

@interface HatchPushDelegate : NSObject <UNUserNotificationCenterDelegate>
@end

@implementation HatchPushDelegate

// Становимся делегатом как можно раньше, ещё до инициализации плагина Godot:
// иначе cold-start тап по пушу может прийти в nil-делегат и потеряться.
+ (void)load {
	dispatch_async(dispatch_get_main_queue(), ^{
		if (!g_push_delegate) {
			g_push_delegate = [[HatchPushDelegate alloc] init];
		}
		UNUserNotificationCenter.currentNotificationCenter.delegate = g_push_delegate;
	});
}

- (void)userNotificationCenter:(UNUserNotificationCenter *)center
		willPresentNotification:(UNNotification *)notification
		withCompletionHandler:(void (^)(UNNotificationPresentationOptions))completionHandler {
	// Показываем баннер и звук даже когда приложение на переднем плане (ТЗ: баннер виден).
	NSString *messageID = message_id_from_user_info(notification.request.content.userInfo);
	if (messageID.length > 0) {
		// Отметка для HatchFCM: этот remote push уже показан системой,
		// локальный дубль из FCM-моста показывать не нужно.
		NSString *key = [@"HatchPushPresented_" stringByAppendingString:messageID];
		[NSUserDefaults.standardUserDefaults setDouble:NSDate.date.timeIntervalSince1970 forKey:key];
	}
	if (@available(iOS 14.0, *)) {
		completionHandler(UNNotificationPresentationOptionBanner | UNNotificationPresentationOptionSound);
	} else {
		completionHandler(UNNotificationPresentationOptionAlert | UNNotificationPresentationOptionSound);
	}
}

- (void)userNotificationCenter:(UNUserNotificationCenter *)center
		didReceiveNotificationResponse:(UNNotificationResponse *)response
		withCompletionHandler:(void (^)(void))completionHandler {
	if ([response.actionIdentifier isEqualToString:UNNotificationDismissActionIdentifier]) {
		completionHandler();
		return;
	}
	NSDictionary *userInfo = response.notification.request.content.userInfo;
	NSURL *url = push_url_from_user_info(userInfo, nil);
	if (url) {
		uint32_t seq = ++g_tap_seq;
		NSString *messageID = message_id_from_user_info(userInfo) ?: @"";
		g_push_events.push_json(hatch::make_event("tap", {
			{"url", std::string(url.absoluteString.UTF8String ?: "")},
			{"message_id", std::string(messageID.UTF8String ?: "")},
			{"seq", std::to_string(seq)},
		}));
	}
	completionHandler();
}

@end

namespace {

// Белая вспышка при повороте — это фон UIWindow/корневого view до перерисовки
// Godot. Красим нативно в чёрный, чтобы совпадало с clear color.
void apply_black_window_background() {
	for (UIWindow *window in UIApplication.sharedApplication.windows) {
		window.backgroundColor = UIColor.blackColor;
		UIViewController *root = window.rootViewController;
		if (!root) {
			continue;
		}
		root.view.backgroundColor = UIColor.blackColor;
		for (UIView *subview in root.view.subviews) {
			subview.backgroundColor = UIColor.blackColor;
		}
	}
}

void post_apns_token(NSString *token) {
	g_apns_token = [token copy];
	// Сохраняем, чтобы HatchFCM мог забрать токен даже если его observer
	// ещё не был установлен в момент APNs-колбэка.
	if (token.length > 0) {
		[NSUserDefaults.standardUserDefaults setObject:token forKey:@"HatchPushAPNsToken"];
	}
	g_push_events.push_json(hatch::make_event("apns", {{"token", std::string(token.UTF8String ?: "")}}));
	// HatchFCM подписан на это уведомление (установка APNSToken в Firebase).
	NSLog(@"[HatchPush] APNs token received");
	[NSNotificationCenter.defaultCenter postNotificationName:@"HatchPushAPNsToken"
		object:nil
		userInfo:token ? @{ @"token": token } : @{}];
}

// GDTApplicationDelegate (движок) не форвардит APNs-колбэки сервисам,
// поэтому аккуратно подменяем их у класса делегата: наш обработчик
// и, если у движка была своя реализация, вызов оригинала.
void swizzle_delegate_methods() {
	Class delegateClass = NSClassFromString(@"GDTApplicationDelegate");
	if (!delegateClass) {
		NSLog(@"[HatchPush] GDTApplicationDelegate not found for APNs hook");
		return;
	}

	SEL registerSelector = @selector(application:didRegisterForRemoteNotificationsWithDeviceToken:);
	Method registerMethod = class_getInstanceMethod(delegateClass, registerSelector);
	void (^registerBlock)(id, UIApplication *, NSData *) = ^(id self, UIApplication *application, NSData *deviceToken) {
		NSMutableString *hex = [NSMutableString stringWithCapacity:deviceToken.length * 2];
		const unsigned char *bytes = (const unsigned char *)deviceToken.bytes;
		for (NSUInteger index = 0; index < deviceToken.length; ++index) {
			[hex appendFormat:@"%02x", bytes[index]];
		}
		post_apns_token(hex);
	};
	IMP registerImp = imp_implementationWithBlock(registerBlock);
	if (registerMethod) {
		IMP originalImp = method_getImplementation(registerMethod);
		Method replacement = class_getInstanceMethod(delegateClass, registerSelector);
		IMP previous = method_setImplementation(replacement, registerImp);
		(void)originalImp;
		(void)previous;
	} else {
		class_addMethod(delegateClass, registerSelector, registerImp, "v@:@@");
	}

	SEL failSelector = @selector(application:didFailToRegisterForRemoteNotificationsWithError:);
	if (!class_getInstanceMethod(delegateClass, failSelector)) {
		void (^failBlock)(id, UIApplication *, NSError *) = ^(id self, UIApplication *application, NSError *error) {
			NSLog(@"[HatchPush] APNs registration failed: %@", error);
		};
		class_addMethod(delegateClass, failSelector, imp_implementationWithBlock(failBlock), "v@:@@");
	}
}

} // namespace

class HatchPush : public Object {
	GDCLASS(HatchPush, Object);

protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("request_permission"), &HatchPush::request_permission);
		ClassDB::bind_method(D_METHOD("get_authorization_status"), &HatchPush::get_authorization_status);
		ClassDB::bind_method(D_METHOD("open_settings"), &HatchPush::open_settings);
		ClassDB::bind_method(D_METHOD("register_for_remote_notifications"), &HatchPush::register_for_remote_notifications);
		ClassDB::bind_method(D_METHOD("reclaim_notification_delegate"), &HatchPush::reclaim_notification_delegate);
		ClassDB::bind_method(D_METHOD("get_apns_token"), &HatchPush::get_apns_token);
		ClassDB::bind_method(D_METHOD("show_local_notification", "title", "body", "data_json"), &HatchPush::show_local_notification);
		ClassDB::bind_method(D_METHOD("take_events"), &HatchPush::take_events);
	}

public:
	void request_permission() {
		hatch::run_on_main([]() {
			UNAuthorizationOptions options = UNAuthorizationOptionBadge | UNAuthorizationOptionSound | UNAuthorizationOptionAlert;
			[UNUserNotificationCenter.currentNotificationCenter requestAuthorizationWithOptions:options
				completionHandler:^(BOOL granted, NSError *error) {
					g_authorization_status = granted ? 2 : 1;
					g_push_events.push_json(hatch::make_event("permission", {
						{"granted", granted ? "1" : "0"},
					}));
					if (granted) {
						if (g_push_delegate) {
							UNUserNotificationCenter.currentNotificationCenter.delegate = g_push_delegate;
						}
						[UIApplication.sharedApplication registerForRemoteNotifications];
					}
				}];
		});
	}

	int get_authorization_status() const {
		return g_authorization_status;
	}

	void open_settings() {
		hatch::run_on_main([]() {
			NSURL *url = [NSURL URLWithString:UIApplicationOpenSettingsURLString];
			if (url && [UIApplication.sharedApplication canOpenURL:url]) {
				[UIApplication.sharedApplication openURL:url options:@{} completionHandler:nil];
			}
		});
	}

	void register_for_remote_notifications() {
		hatch::run_on_main([]() {
			if (g_push_delegate) {
				UNUserNotificationCenter.currentNotificationCenter.delegate = g_push_delegate;
			}
			[UIApplication.sharedApplication registerForRemoteNotifications];
		});
	}

	// Firebase/local-notifications могут перехватить UNUserNotificationCenter
	// delegate уже после init. Возвращаем его себе, иначе тапы теряются.
	void reclaim_notification_delegate() {
		hatch::run_on_main([]() {
			if (g_push_delegate) {
				UNUserNotificationCenter.currentNotificationCenter.delegate = g_push_delegate;
			}
		});
	}

	String get_apns_token() const {
		return hatch::to_godot(std::string(g_apns_token.UTF8String ?: ""));
	}

	void show_local_notification(const String &p_title, const String &p_body, const String &p_data_json) {
		std::string title = hatch::to_std(p_title);
		std::string body = hatch::to_std(p_body);
		std::string data_json = hatch::to_std(p_data_json);
		hatch::run_on_main([title, body, data_json]() {
			UNMutableNotificationContent *content = [[UNMutableNotificationContent alloc] init];
			content.title = [NSString stringWithUTF8String:title.c_str()];
			content.body = [NSString stringWithUTF8String:body.c_str()];
			content.sound = UNNotificationSound.defaultSound;
			NSDictionary *userInfo = nil;
			NSData *data = [[NSString stringWithUTF8String:data_json.c_str()] dataUsingEncoding:NSUTF8StringEncoding];
			if (data) {
				id parsed = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
				if ([parsed isKindOfClass:NSDictionary.class]) {
					userInfo = parsed;
				}
			}
			if (userInfo) {
				content.userInfo = userInfo;
			}
			UNNotificationRequest *request = [UNNotificationRequest requestWithIdentifier:[[NSUUID UUID] UUIDString]
				content:content trigger:nil];
			[UNUserNotificationCenter.currentNotificationCenter addNotificationRequest:request withCompletionHandler:nil];
		});
	}

	String take_events() {
		return hatch::to_godot(g_push_events.take_json_array());
	}
};

HatchPush *g_hatch_push = nullptr;

void hatch_push_init() {
	HATCH_REGISTER_SINGLETON(HatchPush, "HatchPush", g_hatch_push);
	// Становимся делегатом уведомлений до первого показа (и после — см. справку ТЗ).
	if (!g_push_delegate) {
		g_push_delegate = [[HatchPushDelegate alloc] init];
	}
	UNUserNotificationCenter.currentNotificationCenter.delegate = g_push_delegate;
	refresh_authorization_status();
	swizzle_delegate_methods();
	// Окно может создаваться позже инициализации плагина — красим сразу и с задержкой.
	apply_black_window_background();
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
		apply_black_window_background();
	});

	// Firebase может назначить свой UNUserNotificationCenter delegate после
	// старта. При каждом возврате в foreground возвращаем делегат себе.
	[NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidBecomeActiveNotification
		object:nil
		queue:NSOperationQueue.mainQueue
		usingBlock:^(NSNotification *note) {
			if (g_push_delegate) {
				UNUserNotificationCenter.currentNotificationCenter.delegate = g_push_delegate;
			}
		}];

	// Страховка от позднего перехвата delegate сторонними SDK.
	[NSTimer scheduledTimerWithTimeInterval:2.0 repeats:YES block:^(NSTimer *timer) {
		if (g_push_delegate && UNUserNotificationCenter.currentNotificationCenter.delegate != g_push_delegate) {
			UNUserNotificationCenter.currentNotificationCenter.delegate = g_push_delegate;
		}
	}];

	// Локальные показы из других плагинов (например foreground push из HatchFCM).
	[NSNotificationCenter.defaultCenter addObserverForName:@"HatchPushShowLocalNotification"
		object:nil
		queue:NSOperationQueue.mainQueue
		usingBlock:^(NSNotification *note) {
			NSString *title = note.userInfo[@"title"] ?: @"";
			NSString *body = note.userInfo[@"body"] ?: @"";
			NSDictionary *data = note.userInfo[@"data"];
			UNMutableNotificationContent *content = [[UNMutableNotificationContent alloc] init];
			content.title = title;
			content.body = body;
			content.sound = UNNotificationSound.defaultSound;
			if (data) {
				content.userInfo = data;
			}
			UNNotificationRequest *request = [UNNotificationRequest requestWithIdentifier:[[NSUUID UUID] UUIDString]
				content:content trigger:nil];
			[UNUserNotificationCenter.currentNotificationCenter addNotificationRequest:request withCompletionHandler:nil];
		}];
}

void hatch_push_deinit() {
	HATCH_UNREGISTER_SINGLETON(g_hatch_push);
}
