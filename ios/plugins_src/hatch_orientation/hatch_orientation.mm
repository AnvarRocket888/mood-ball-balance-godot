// hatch_orientation.mm
// Godot-плагин HatchOrientation: автоповорот экранов кора даже при
// заблокированном системном автоповороте.
//
// Контракт для GDScript (см. core/bridges/native_bridge.gd):
//   sensor(true)  — включить режим сенсора: следим за UIDevice orientation и
//                   принудительно просим геометрию окна через UIWindowScene;
//   sensor(false) — выключить режим сенсора (игра на фиксированной ориентации,
//                   её выставляет DisplayServer до вызова).
//
// Почему не только DisplayServer: на iOS SCREEN_SENSOR разрешает все
// ориентации, но системная блокировка не даёт автоповороту сработать.
// Принудительный requestGeometryUpdate игнорирует блокировку, как у видеоплееров.

#include "../shared/hatch_shared.h"

#import <UIKit/UIKit.h>

namespace {

bool g_sensor = false;
id g_orientation_observer = nil;
id g_active_observer = nil;
UIInterfaceOrientation g_last = UIInterfaceOrientationUnknown;

UIWindowScene *active_window_scene() {
	for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
		if (![scene isKindOfClass:UIWindowScene.class]) {
			continue;
		}
		if (scene.activationState == UISceneActivationStateForegroundActive) {
			return (UIWindowScene *)scene;
		}
	}
	for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
		if ([scene isKindOfClass:UIWindowScene.class]) {
			return (UIWindowScene *)scene;
		}
	}
	return nil;
}

UIInterfaceOrientation interface_from_device(UIDeviceOrientation device) {
	switch (device) {
		case UIDeviceOrientationPortrait:
			return UIInterfaceOrientationPortrait;
		case UIDeviceOrientationLandscapeLeft:
			// UIDevice и UIInterface называют стороны наоборот.
			return UIInterfaceOrientationLandscapeRight;
		case UIDeviceOrientationLandscapeRight:
			return UIInterfaceOrientationLandscapeLeft;
		default:
			// PortraitUpsideDown на iPhone не поддержан, faceUp/Down — не поворот.
			return UIInterfaceOrientationUnknown;
	}
}

void request_orientation(UIInterfaceOrientation orientation) {
	if (orientation == UIInterfaceOrientationUnknown) {
		return;
	}
	UIWindowScene *scene = active_window_scene();
	if (!scene) {
		return;
	}
	if (@available(iOS 16.0, *)) {
		UIInterfaceOrientationMask mask = (UIInterfaceOrientationMask)(1 << orientation);
		UIWindowSceneGeometryPreferencesIOS *preferences =
				[[UIWindowSceneGeometryPreferencesIOS alloc] initWithInterfaceOrientations:mask];
		[scene requestGeometryUpdateWithPreferences:preferences errorHandler:^(NSError *error) {
			if (error) {
				NSLog(@"[HatchOrientation] geometry update failed: %@", error.localizedDescription);
			}
		}];
		for (UIWindow *window in scene.windows) {
			[window.rootViewController setNeedsUpdateOfSupportedInterfaceOrientations];
			[window.rootViewController setNeedsStatusBarAppearanceUpdate];
		}
	} else {
		// iOS < 16: старый KVC-путь (у нас минимальная версия выше, но оставляем
		// безопасный фолбэк для сборок с другим deployment target).
		[UIDevice.currentDevice setValue:@(orientation) forKey:@"orientation"];
		[UIViewController attemptRotationToDeviceOrientation];
	}
}

void apply_current_orientation() {
	if (!g_sensor) {
		return;
	}
	UIInterfaceOrientation orientation = interface_from_device(UIDevice.currentDevice.orientation);
	if (orientation == UIInterfaceOrientationUnknown || orientation == g_last) {
		return;
	}
	g_last = orientation;
	request_orientation(orientation);
}

void start_sensor() {
	if (g_sensor) {
		return;
	}
	g_sensor = true;
	g_last = UIInterfaceOrientationUnknown;
	[UIDevice.currentDevice beginGeneratingDeviceOrientationNotifications];
	g_orientation_observer = [NSNotificationCenter.defaultCenter
			addObserverForName:UIDeviceOrientationDidChangeNotification
			object:nil
			queue:NSOperationQueue.mainQueue
			usingBlock:^(NSNotification *note) {
				apply_current_orientation();
			}];
	// После разблокировки/возврата из фона устройство могло повернуться.
	g_active_observer = [NSNotificationCenter.defaultCenter
			addObserverForName:UIApplicationDidBecomeActiveNotification
			object:nil
			queue:NSOperationQueue.mainQueue
			usingBlock:^(NSNotification *note) {
				apply_current_orientation();
			}];
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)),
			dispatch_get_main_queue(), ^{
				apply_current_orientation();
			});
}

void stop_sensor() {
	if (!g_sensor) {
		return;
	}
	g_sensor = false;
	[UIDevice.currentDevice endGeneratingDeviceOrientationNotifications];
	if (g_orientation_observer) {
		[NSNotificationCenter.defaultCenter removeObserver:g_orientation_observer];
		g_orientation_observer = nil;
	}
	if (g_active_observer) {
		[NSNotificationCenter.defaultCenter removeObserver:g_active_observer];
		g_active_observer = nil;
	}
	g_last = UIInterfaceOrientationUnknown;
}

} // namespace

class HatchOrientation : public Object {
	GDCLASS(HatchOrientation, Object);

protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("sensor", "enabled"), &HatchOrientation::sensor);
	}

public:
	void sensor(bool p_enabled) {
		hatch::run_on_main([p_enabled]() {
			if (p_enabled) {
				start_sensor();
			} else {
				stop_sensor();
			}
		});
	}
};

HatchOrientation *g_hatch_orientation = nullptr;

void hatch_orientation_init() {
	HATCH_REGISTER_SINGLETON(HatchOrientation, "HatchOrientation", g_hatch_orientation);
}

void hatch_orientation_deinit() {
	HATCH_UNREGISTER_SINGLETON(g_hatch_orientation);
}
