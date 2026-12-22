// hatch_fcm.mm
// Godot-плагин HatchFCM: мост к Firebase Messaging (FCM-токен, project id, события токена).
//
// Firebase подключается к Xcode-проекту через SPM на этапе патча
// (ios/scripts/patch_xcode.sh), поэтому заголовков FirebaseCore/Messaging на этапе
// сборки плагина нет — работаем через runtime-вызовы (NSClassFromString + KVC).
//
// Контракт для GDScript (см. core/bridges/native_bridge.gd):
//   get_fcm_token() -> String
//   get_firebase_project_id() -> String
//   is_ready() -> bool
//   take_events() -> String (JSON: {type:"token", token:"..."})
//
// APNs-токен приходит от HatchPush через NSNotificationCenter ("HatchPushAPNsToken").

#import <UIKit/UIKit.h>
#import <objc/message.h>

#include "../shared/hatch_shared.h"

namespace {

hatch::EventQueue g_fcm_events;

NSString *g_fcm_token = nil;
NSString *g_project_id = nil;
BOOL g_ready = NO;

id fir_app_class() {
	return NSClassFromString(@"FIRApp");
}

id fir_messaging() {
	Class messagingClass = NSClassFromString(@"FIRMessaging");
	if (!messagingClass) {
		return nil;
	}
	return [messagingClass performSelector:@selector(messaging)];
}

void configure_firebase() {
	if (g_ready) {
		return;
	}
	NSString *plistPath = [NSBundle.mainBundle pathForResource:@"GoogleService-Info" ofType:@"plist"];
	if (!plistPath) {
		NSLog(@"[HatchFCM] GoogleService-Info.plist not found — FCM disabled (non-fatal)");
		return;
	}
	Class appClass = fir_app_class();
	if (!appClass) {
		NSLog(@"[HatchFCM] FirebaseCore not linked — FCM disabled (non-fatal)");
		return;
	}
	[appClass performSelector:@selector(configure)];

	id app = [appClass performSelector:@selector(defaultApp)];
	if (!app) {
		NSLog(@"[HatchFCM] FIRApp defaultApp is nil");
		return;
	}
	id options = [app valueForKey:@"options"];
	id projectID = options ? [options valueForKey:@"projectID"] : nil;
	if ([projectID isKindOfClass:NSString.class]) {
		g_project_id = [projectID copy];
	}
	if (g_project_id.length == 0) {
		// options может быть недоступен сразу — читаем напрямую из plist.
		NSString *path = [NSBundle.mainBundle pathForResource:@"GoogleService-Info" ofType:@"plist"];
		NSDictionary *dict = path ? [NSDictionary dictionaryWithContentsOfFile:path] : nil;
		id plistProject = dict[@"PROJECT_ID"];
		if ([plistProject isKindOfClass:NSString.class]) {
			g_project_id = [plistProject copy];
		}
	}
	g_ready = YES;
	NSLog(@"[HatchFCM] Firebase configured (project: %@)", g_project_id ?: @"unknown");
}

void store_token(NSString *token) {
	if (token.length == 0) {
		return;
	}
	BOOL changed = ![g_fcm_token isEqualToString:token];
	g_fcm_token = [token copy];
	if (changed) {
		NSLog(@"[HatchFCM] FCM token ready (length %lu)", (unsigned long)token.length);
		g_fcm_events.push_json(hatch::make_event("token", {{"token", std::string(token.UTF8String ?: "")}}));
	}
}

} // namespace

@interface HatchFCMTracker : NSObject
@end

@implementation HatchFCMTracker

// FIRMessagingDelegate.didReceiveRegistrationToken
- (void)messaging:(id)messaging didReceiveRegistrationToken:(NSString *)fcmToken {
	store_token(fcmToken);
}

// FIRMessagingDelegate.didReceiveMessage (foreground)
- (void)messaging:(id)messaging didReceiveMessage:(id)message {
	id data = [message respondsToSelector:@selector(data)] ? [message valueForKey:@"data"] : nil;
	NSString *title = nil;
	NSString *body = nil;
	id notification = [message respondsToSelector:@selector(notification)] ? [message valueForKey:@"notification"] : nil;
	if (notification) {
		id titleValue = [notification valueForKey:@"title"];
		id bodyValue = [notification valueForKey:@"body"];
		if ([titleValue isKindOfClass:NSString.class]) {
			title = titleValue;
		}
		if ([bodyValue isKindOfClass:NSString.class]) {
			body = bodyValue;
		}
	}
	// data-only push: title/body могут лежать в data, а не в notification.
	if ((title.length == 0 && body.length == 0) && [data isKindOfClass:NSDictionary.class]) {
		id dataTitle = data[@"title"];
		id dataBody = data[@"body"];
		if ([dataTitle isKindOfClass:NSString.class]) {
			title = dataTitle;
		}
		if ([dataBody isKindOfClass:NSString.class]) {
			body = dataBody;
		}
	}
	// Показ на переднем плане — силами HatchPush (локальное уведомление).
	if (title.length > 0 || body.length > 0) {
		NSMutableDictionary *info = [NSMutableDictionary dictionary];
		if (title) {
			info[@"title"] = title;
		}
		if (body) {
			info[@"body"] = body;
		}
		if ([data isKindOfClass:NSDictionary.class]) {
			info[@"data"] = data;
		}
		void (^postLocal)(void) = ^{
			[NSNotificationCenter.defaultCenter postNotificationName:@"HatchPushShowLocalNotification"
				object:nil
				userInfo:info];
		};
		id messageID = [message respondsToSelector:NSSelectorFromString(@"messageID")] ? [message valueForKey:@"messageID"] : nil;
		if (![messageID isKindOfClass:NSString.class] && [data isKindOfClass:NSDictionary.class]) {
			messageID = data[@"gcm.message_id"] ?: data[@"google.message_id"] ?: data[@"message_id"];
		}
		if ([messageID isKindOfClass:NSString.class] && [messageID length] > 0) {
			NSString *key = [@"HatchPushPresented_" stringByAppendingString:messageID];
			// APNs и FCM приходят почти одновременно. Небольшая задержка даёт
			// HatchPush отметить уже показанный системный remote push.
			dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
				double presentedAt = [NSUserDefaults.standardUserDefaults doubleForKey:key];
				if (presentedAt > 0 && NSDate.date.timeIntervalSince1970 - presentedAt < 3.0) {
					return;
				}
				postLocal();
			});
		} else {
			postLocal();
		}
	}
}

@end

namespace {

HatchFCMTracker *g_fcm_tracker = nil;

void attach_apns_token(NSString *token) {
	id messaging = fir_messaging();
	if (!messaging || token.length == 0) {
		return;
	}
	// FIRMessaging.setAPNSToken ожидает NSData.
	NSMutableData *data = [NSMutableData dataWithCapacity:token.length / 2];
	for (NSUInteger index = 0; index + 1 < token.length; index += 2) {
		unsigned int byte = 0;
		NSString *pair = [token substringWithRange:NSMakeRange(index, 2)];
		NSScanner *scanner = [NSScanner scannerWithString:pair];
		if ([scanner scanHexInt:&byte]) {
			uint8_t value = (uint8_t)byte;
			[data appendBytes:&value length:1];
		}
	}
	SEL setter = NSSelectorFromString(@"setAPNSToken:");
	SEL typedSetter = NSSelectorFromString(@"setAPNSToken:type:");
	if (messaging && [messaging respondsToSelector:typedSetter]) {
		// TestFlight/App Store: production APNs (FIRMessagingAPNSTokenTypeProd = 2).
		((void (*)(id, SEL, id, NSInteger))objc_msgSend)(messaging, typedSetter, data, 2);
		NSLog(@"[HatchFCM] APNs token attached (prod)");
	} else if (messaging && [messaging respondsToSelector:setter]) {
		((void (*)(id, SEL, id))objc_msgSend)(messaging, setter, data);
		NSLog(@"[HatchFCM] APNs token attached");
	}
}

} // namespace

class HatchFCM : public Object {
	GDCLASS(HatchFCM, Object);

protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("get_fcm_token"), &HatchFCM::get_fcm_token);
		ClassDB::bind_method(D_METHOD("get_firebase_project_id"), &HatchFCM::get_firebase_project_id);
		ClassDB::bind_method(D_METHOD("is_ready"), &HatchFCM::is_ready);
		ClassDB::bind_method(D_METHOD("take_events"), &HatchFCM::take_events);
	}

public:
	String get_fcm_token() const {
		if (g_fcm_token.length > 0) {
			return hatch::to_godot(std::string(g_fcm_token.UTF8String ?: ""));
		}
		// Свежий токен может уже быть в SDK.
		id messaging = fir_messaging();
		id token = messaging ? [messaging valueForKey:@"FCMToken"] : nil;
		if ([token isKindOfClass:NSString.class]) {
			return hatch::to_godot(std::string(((NSString *)token).UTF8String ?: ""));
		}
		return String();
	}

	String get_firebase_project_id() const {
		if (g_project_id.length > 0) {
			return hatch::to_godot(std::string(g_project_id.UTF8String ?: ""));
		}
		NSString *path = [NSBundle.mainBundle pathForResource:@"GoogleService-Info" ofType:@"plist"];
		NSDictionary *dict = path ? [NSDictionary dictionaryWithContentsOfFile:path] : nil;
		id project = dict[@"PROJECT_ID"];
		if ([project isKindOfClass:NSString.class]) {
			return hatch::to_godot(std::string(((NSString *)project).UTF8String ?: ""));
		}
		return String();
	}

	bool is_ready() const {
		return g_ready;
	}

	String take_events() {
		return hatch::to_godot(g_fcm_events.take_json_array());
	}
};

HatchFCM *g_hatch_fcm = nullptr;

void hatch_fcm_init() {
	HATCH_REGISTER_SINGLETON(HatchFCM, "HatchFCM", g_hatch_fcm);
	if (!hatch::is_main_thread()) {
		NSLog(@"[HatchFCM] init off main thread — delayed configure");
		hatch::run_on_main([]() { configure_firebase(); });
	} else {
		configure_firebase();
	}

	// Делегат FIRMessaging (токены и входящие сообщения).
	id messaging = fir_messaging();
	if (messaging && !g_fcm_tracker) {
		g_fcm_tracker = [[HatchFCMTracker alloc] init];
		SEL setter = NSSelectorFromString(@"setDelegate:");
		if ([messaging respondsToSelector:setter]) {
			((void (*)(id, SEL, id))objc_msgSend)(messaging, setter, g_fcm_tracker);
		}
	}

	// APNs-токен из HatchPush.
	[NSNotificationCenter.defaultCenter addObserverForName:@"HatchPushAPNsToken"
		object:nil
		queue:NSOperationQueue.mainQueue
		usingBlock:^(NSNotification *note) {
			id token = note.userInfo[@"token"];
			if ([token isKindOfClass:NSString.class]) {
				attach_apns_token(token);
			}
		}];

	// Если APNs-токен уже приходил до установки observer — берём из кэша.
	NSString *cachedAPNS = [NSUserDefaults.standardUserDefaults stringForKey:@"HatchPushAPNsToken"];
	if (cachedAPNS.length > 0) {
		attach_apns_token(cachedAPNS);
	}
}

void hatch_fcm_deinit() {
	HATCH_UNREGISTER_SINGLETON(g_hatch_fcm);
}
