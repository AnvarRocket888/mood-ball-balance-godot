// hatch_platform.mm
// Godot-плагин HatchPlatform: то, чего нет в движке на iOS —
// legacy SharedPreferences, буфер обмена, haptics, safe area, настройки.

#import <UIKit/UIKit.h>

#include "../shared/hatch_shared.h"

namespace {

UIWindow *key_window() {
	for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
		if (![scene isKindOfClass:UIWindowScene.class]) {
			continue;
		}
		for (UIWindow *window in ((UIWindowScene *)scene).windows) {
			if (window.isKeyWindow) {
				return window;
			}
		}
	}
	return nil;
}

} // namespace

class HatchPlatform : public Object {
	GDCLASS(HatchPlatform, Object);

protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("read_flutter_prefs"), &HatchPlatform::read_flutter_prefs);
		ClassDB::bind_method(D_METHOD("documents_dir"), &HatchPlatform::documents_dir);
		ClassDB::bind_method(D_METHOD("safe_area_insets"), &HatchPlatform::safe_area_insets);
		ClassDB::bind_method(D_METHOD("set_clipboard", "text"), &HatchPlatform::set_clipboard);
		ClassDB::bind_method(D_METHOD("get_clipboard"), &HatchPlatform::get_clipboard);
		ClassDB::bind_method(D_METHOD("haptic", "kind"), &HatchPlatform::haptic);
		ClassDB::bind_method(D_METHOD("open_app_settings"), &HatchPlatform::open_app_settings);
	}

public:
	String read_flutter_prefs() const {
		NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
		NSMutableDictionary *out = [NSMutableDictionary dictionary];
		for (NSString *key in [defaults dictionaryRepresentation]) {
			if (![key hasPrefix:@"flutter."]) {
				continue;
			}
			id value = [defaults objectForKey:key];
			if (value == nil) {
				continue;
			}
			// isValidJSONObject: требует контейнер верхнего уровня, поэтому
			// проверяем значение внутри массива — иначе NSNumber/Bool теряют тип.
			if ([NSJSONSerialization isValidJSONObject:@[value]]) {
				out[key] = value;
			} else {
				out[key] = [value description];
			}
		}
		NSData *data = [NSJSONSerialization dataWithJSONObject:out options:0 error:nil];
		if (!data) {
			return String("{}");
		}
		return hatch::to_godot(std::string((const char *)data.bytes, (size_t)data.length));
	}

	String documents_dir() const {
		NSArray *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
		if (paths.count == 0) {
			return String();
		}
		return hatch::to_godot(std::string([[paths firstObject] UTF8String]));
	}

	String safe_area_insets() const {
		UIWindow *window = key_window();
		UIEdgeInsets insets = window ? window.safeAreaInsets : UIEdgeInsetsZero;
		NSString *json = [NSString stringWithFormat:@"{\"top\":%f,\"bottom\":%f,\"left\":%f,\"right\":%f}",
			insets.top, insets.bottom, insets.left, insets.right];
		return hatch::to_godot(std::string(json.UTF8String));
	}

	void set_clipboard(const String &p_text) {
		[UIPasteboard generalPasteboard].string = [NSString stringWithUTF8String:p_text.utf8().get_data()];
	}

	String get_clipboard() const {
		NSString *value = [UIPasteboard generalPasteboard].string;
		return value ? hatch::to_godot(std::string(value.UTF8String)) : String();
	}

	void haptic(const String &p_kind) {
		std::string kind = hatch::to_std(p_kind);
		if (kind == "selection") {
			UISelectionFeedbackGenerator *generator = [[UISelectionFeedbackGenerator alloc] init];
			[generator selectionChanged];
		} else {
			UIImpactFeedbackStyle style = kind == "light" ? UIImpactFeedbackStyleLight : UIImpactFeedbackStyleMedium;
			UIImpactFeedbackGenerator *generator = [[UIImpactFeedbackGenerator alloc] initWithStyle:style];
			[generator impactOccurred];
		}
	}

	void open_app_settings() {
		hatch::run_on_main([]() {
			NSURL *url = [NSURL URLWithString:UIApplicationOpenSettingsURLString];
			[[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
		});
	}
};

HatchPlatform *g_hatch_platform = nullptr;

void hatch_platform_init() {
	HATCH_REGISTER_SINGLETON(HatchPlatform, "HatchPlatform", g_hatch_platform);
}

void hatch_platform_deinit() {
	HATCH_UNREGISTER_SINGLETON(g_hatch_platform);
}
