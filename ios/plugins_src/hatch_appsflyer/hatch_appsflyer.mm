// hatch_appsflyer.mm
// Godot-плагин HatchAppsFlyer: AppsFlyer (attribution, UDL, deeplink).
//
// SDK подключается к Xcode-проекту через SPM на этапе патча (ios/scripts/patch_xcode.sh),
// поэтому на этапе сборки плагина заголовков AppsFlyerLib нет — работаем через
// runtime-вызовы (NSClassFromString + KVC + objc_msgSend). Это стабильный контракт
// публичного ObjC API AppsFlyer.
//
// Контракт для GDScript (см. core/bridges/native_bridge.gd):
//   start(dev_key, apple_app_id, timeout_seconds)
//   request_conversion_data()          — активный GCD-запрос финальной attribution
//   get_appsflyer_uid() -> String
//   get_conversion_data() -> String    — JSON последних данных конверсии
//   take_events() -> String (JSON: {type:"conversion", data:{...}}, {type:"deeplink", data:{...}})

#import <UIKit/UIKit.h>
#import <objc/message.h>

#include "../shared/hatch_shared.h"
#include "godot_app_delegate.h"

namespace {

hatch::EventQueue g_af_events;
NSDictionary *g_last_conversion = nil;
NSDictionary *g_last_deeplink = nil;
std::string g_conversion_json = "{}";
std::string g_dev_key;
std::string g_app_id;

std::string json_from_object(id object) {
	if (!object) {
		return "{}";
	}
	NSData *data = [NSJSONSerialization dataWithJSONObject:object options:0 error:nil];
	if (!data) {
		return "{}";
	}
	NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
	return std::string(text.UTF8String ?: "{}");
}

id appsflyer_lib() {
	static Class afClass = nil;
	if (!afClass) {
		afClass = NSClassFromString(@"AppsFlyerLib");
	}
	if (!afClass) {
		return nil;
	}
	return [afClass performSelector:@selector(shared)];
}

} // namespace

@interface HatchAppsFlyerDelegate : NSObject
@end

@implementation HatchAppsFlyerDelegate

- (void)onConversionDataSuccess:(NSDictionary *)conversionInfo {
	if (![conversionInfo isKindOfClass:NSDictionary.class]) {
		return;
	}
	g_last_conversion = [conversionInfo copy];
	g_conversion_json = json_from_object(conversionInfo);
	g_af_events.push_json("{\"type\":\"conversion\",\"data\":" + json_from_object(conversionInfo) + "}");
}

- (void)onConversionDataFail:(NSError *)error {
	NSLog(@"[HatchAppsFlyer] conversion data fail: %@", error);
}

- (void)onAppOpenAttribution:(NSDictionary *)attributionData {
	if (![attributionData isKindOfClass:NSDictionary.class]) {
		return;
	}
	g_last_deeplink = [attributionData copy];
	g_af_events.push_json("{\"type\":\"deeplink\",\"data\":" + json_from_object(attributionData) + "}");
}

- (void)onAppOpenAttributionFailure:(NSError *)error {
	NSLog(@"[HatchAppsFlyer] app open attribution fail: %@", error);
}

// UDL: AppsFlyerDeepLinkDelegate (вызывается, только если объявлен селектор).
- (void)didResolveDeepLink:(id)result {
	if (!result) {
		return;
	}
	id status = [result valueForKey:@"status"];
	NSInteger statusValue = [status respondsToSelector:@selector(integerValue)] ? [status integerValue] : -1;
	if (statusValue != 0) { // 0 = FOUND
		return;
	}
	id deepLink = [result valueForKey:@"deepLink"];
	id clickEvent = deepLink ? [deepLink valueForKey:@"clickEvent"] : nil;
	if (![clickEvent isKindOfClass:NSDictionary.class]) {
		return;
	}
	g_last_deeplink = [clickEvent copy];
	g_af_events.push_json("{\"type\":\"deeplink\",\"data\":" + json_from_object(clickEvent) + "}");
}

@end

namespace {

HatchAppsFlyerDelegate *g_af_delegate = nil;

} // namespace

// Сервис GDTApplicationDelegate: пересылаем открытие URL и universal links в SDK.
@interface HatchAppsFlyerService : NSObject <UIApplicationDelegate, UIWindowSceneDelegate>
@end

@implementation HatchAppsFlyerService

- (void)forwardOpenURL:(NSURL *)url options:(NSDictionary<UIApplicationOpenURLOptionsKey, id> *)options {
	id lib = appsflyer_lib();
	if (!lib) {
		return;
	}
	SEL selector = NSSelectorFromString(@"handleOpenUrl:options:");
	if ([lib respondsToSelector:selector]) {
		((void (*)(id, SEL, id, id))objc_msgSend)(lib, selector, url, options ?: @{});
		return;
	}
	SEL legacySelector = NSSelectorFromString(@"handleOpenURL:");
	if ([lib respondsToSelector:legacySelector]) {
		((void (*)(id, SEL, id))objc_msgSend)(lib, legacySelector, url);
	}
}

- (BOOL)application:(UIApplication *)application openURL:(NSURL *)url options:(NSDictionary<UIApplicationOpenURLOptionsKey, id> *)options {
	[self forwardOpenURL:url options:options];
	return NO;
}

- (BOOL)application:(UIApplication *)application continueUserActivity:(NSUserActivity *)userActivity restorationHandler:(void (^)(NSArray<id<UIUserActivityRestoring>> *))restorationHandler {
	if ([userActivity.activityType isEqualToString:NSUserActivityTypeBrowsingWeb]) {
		id lib = appsflyer_lib();
		SEL selector = NSSelectorFromString(@"continueUserActivity:restorationHandler:");
		if (lib && [lib respondsToSelector:selector]) {
			((void (*)(id, SEL, id, id))objc_msgSend)(lib, selector, userActivity, restorationHandler);
		}
	}
	return NO;
}

- (void)scene:(UIScene *)scene openURLContexts:(NSSet<UIOpenURLContext *> *)URLContexts {
	for (UIOpenURLContext *context in URLContexts) {
		[self forwardOpenURL:context.URL options:@{}];
	}
}

- (void)scene:(UIScene *)scene continueUserActivity:(NSUserActivity *)userActivity {
	if ([userActivity.activityType isEqualToString:NSUserActivityTypeBrowsingWeb]) {
		id lib = appsflyer_lib();
		SEL selector = NSSelectorFromString(@"continueUserActivity:restorationHandler:");
		if (lib && [lib respondsToSelector:selector]) {
			((void (*)(id, SEL, id, id))objc_msgSend)(lib, selector, userActivity, nil);
		}
	}
}

@end

class HatchAppsFlyer : public Object {
	GDCLASS(HatchAppsFlyer, Object);

protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("start", "dev_key", "apple_app_id", "timeout_seconds"), &HatchAppsFlyer::start);
		ClassDB::bind_method(D_METHOD("request_conversion_data"), &HatchAppsFlyer::request_conversion_data);
		ClassDB::bind_method(D_METHOD("get_appsflyer_uid"), &HatchAppsFlyer::get_appsflyer_uid);
		ClassDB::bind_method(D_METHOD("get_conversion_data"), &HatchAppsFlyer::get_conversion_data);
		ClassDB::bind_method(D_METHOD("take_events"), &HatchAppsFlyer::take_events);
	}

public:
	void start(const String &p_dev_key, const String &p_apple_app_id, float p_timeout_seconds) {
		std::string dev_key = hatch::to_std(p_dev_key);
		std::string apple_id = hatch::to_std(p_apple_app_id);
		g_dev_key = dev_key;
		g_app_id = apple_id;
		float timeout = p_timeout_seconds;
		hatch::run_on_main([dev_key, apple_id, timeout]() {
			id lib = appsflyer_lib();
			if (!lib) {
				ERR_PRINT("[HatchAppsFlyer] AppsFlyerLib not linked");
				return;
			}
			[lib setValue:[NSString stringWithUTF8String:dev_key.c_str()] forKey:@"appsFlyerDevKey"];
			[lib setValue:[NSString stringWithUTF8String:apple_id.c_str()] forKey:@"appleAppID"];
			[lib setValue:g_af_delegate forKey:@"delegate"];
			[lib setValue:g_af_delegate forKey:@"deepLinkDelegate"];
#ifdef DEBUG_ENABLED
			// AppsFlyer объявляет setter=isDebug:, KVC по ключу isDebug падает
			// с NSUnknownKeyException и роняет приложение на старте.
			SEL debugSelector = NSSelectorFromString(@"isDebug:");
			if ([lib respondsToSelector:debugSelector]) {
				((void (*)(id, SEL, BOOL))objc_msgSend)(lib, debugSelector, YES);
			}
#endif
			(void)timeout;
			SEL selector = @selector(start);
			if ([lib respondsToSelector:selector]) {
				((void (*)(id, SEL))objc_msgSend)(lib, selector);
			}
			NSLog(@"[HatchAppsFlyer] started");
		});
	}

	void request_conversion_data() {
		// Активный GCD-запрос: проверяем, не пришла ли уже финальная
		// Non-organic-атрибуция, даже если SDK-callback задержался.
		hatch::run_on_main([]() {
			static bool inflight = false;
			if (inflight) {
				return;
			}
			id lib = appsflyer_lib();
			if (!lib) {
				return;
			}
			SEL uidSelector = NSSelectorFromString(@"getAppsFlyerUID");
			if (![lib respondsToSelector:uidSelector]) {
				return;
			}
			id uid = ((id (*)(id, SEL))objc_msgSend)(lib, uidSelector);
			if (![uid isKindOfClass:NSString.class] || [((NSString *)uid) length] == 0) {
				return;
			}
			NSString *appID = [NSString stringWithUTF8String:g_app_id.c_str()];
			NSString *devKey = [NSString stringWithUTF8String:g_dev_key.c_str()];
			if (appID.length == 0 || devKey.length == 0) {
				return;
			}
			NSURLComponents *components = [NSURLComponents componentsWithString:@"https://gcdsdk.appsflyer.com/install_data/v4.0/"];
			components.path = [components.path stringByAppendingString:appID];
			components.queryItems = @[
				[NSURLQueryItem queryItemWithName:@"devkey" value:devKey],
				[NSURLQueryItem queryItemWithName:@"device_id" value:(NSString *)uid],
			];
			if (!components.URL) {
				return;
			}
			inflight = true;
			NSURLSessionDataTask *task = [NSURLSession.sharedSession dataTaskWithURL:components.URL
				completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
					inflight = false;
					if (error || !data.length) {
						return;
					}
					id parsed = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
					if (![parsed isKindOfClass:NSDictionary.class]) {
						return;
					}
					NSDictionary *dict = parsed;
					if (![dict[@"af_status"] isKindOfClass:NSString.class] && [dict[@"data"] isKindOfClass:NSDictionary.class]) {
						dict = dict[@"data"];
					}
					if (![dict[@"af_status"] isKindOfClass:NSString.class]) {
						return;
					}
					dispatch_async(dispatch_get_main_queue(), ^{
						NSDictionary *copy = [dict copy];
						g_last_conversion = copy;
						g_conversion_json = json_from_object(copy);
						g_af_events.push_json("{\"type\":\"conversion\",\"data\":" + json_from_object(copy) + "}");
					});
				}];
			[task resume];
		});
	}

	String get_appsflyer_uid() const {
		id lib = appsflyer_lib();
		if (!lib) {
			return String();
		}
		SEL selector = NSSelectorFromString(@"getAppsFlyerUID");
		if (![lib respondsToSelector:selector]) {
			return String();
		}
		id uid = ((id (*)(id, SEL))objc_msgSend)(lib, selector);
		if (![uid isKindOfClass:NSString.class]) {
			return String();
		}
		return hatch::to_godot(std::string(((NSString *)uid).UTF8String ?: ""));
	}

	String get_conversion_data() const {
		return hatch::to_godot(g_conversion_json);
	}

	String take_events() {
		return hatch::to_godot(g_af_events.take_json_array());
	}
};

HatchAppsFlyer *g_hatch_appsflyer = nullptr;
HatchAppsFlyerService *g_af_service = nil;

void hatch_appsflyer_init() {
	HATCH_REGISTER_SINGLETON(HatchAppsFlyer, "HatchAppsFlyer", g_hatch_appsflyer);
	g_af_delegate = [[HatchAppsFlyerDelegate alloc] init];
	g_af_service = [[HatchAppsFlyerService alloc] init];
	[GDTApplicationDelegate addService:g_af_service];
}

void hatch_appsflyer_deinit() {
	HATCH_UNREGISTER_SINGLETON(g_hatch_appsflyer);
}
