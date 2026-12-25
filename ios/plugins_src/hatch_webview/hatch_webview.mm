// hatch_webview.mm
// Godot-плагин HatchWebView: мост между GDScript и нативным WKWebView.
//
// Контракт для GDScript (см. core/bridges/native_bridge.gd):
//   open(url)             — открыть полноэкранный WebView
//   close()               — закрыть
//   load_url(url)         — загрузить новый адрес (переиспользует открытое окно)
//   is_open() -> bool
//   set_user_agent(ua)    — суффикс UA, применяется в open()
//   set_locked(bool)      — запрет закрытия (web-режим)
//   get_current_url() -> String
//   take_events() -> String (JSON: [{type:"closed"}])

#include "hatch_webview_controller.h"
#include "../shared/hatch_shared.h"

namespace {

hatch::EventQueue g_webview_events;
HatchWebViewController *g_controller = nil;
// Суффикс UA. Храним глобально: set_user_agent может прийти
// до создания контроллера, тогда применим его при открытии.
std::string g_user_agent_suffix;
// Блокировка web-режима: закрытие запрещено (кнопка скрыта, close игнорируется).
bool g_locked = false;
// Белый фон для страниц со светлым контентом (политика).
bool g_white_background = false;

UIViewController *top_view_controller() {
	UIWindow *keyWindow = nil;
	for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
		if (![scene isKindOfClass:UIWindowScene.class]) {
			continue;
		}
		for (UIWindow *window in ((UIWindowScene *)scene).windows) {
			if (window.isKeyWindow) {
				keyWindow = window;
				break;
			}
		}
		if (keyWindow) {
			break;
		}
	}
	if (!keyWindow) {
		for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
			if (![scene isKindOfClass:UIWindowScene.class]) {
				continue;
			}
			for (UIWindow *window in ((UIWindowScene *)scene).windows) {
				if (!window.hidden) {
					keyWindow = window;
					break;
				}
			}
			if (keyWindow) {
				break;
			}
		}
	}
	UIViewController *top = keyWindow.rootViewController;
	while (top.presentedViewController) {
		top = top.presentedViewController;
	}
	return top;
}

void close_controller_and_notify() {
	if (g_controller) {
		[g_controller dismissViewControllerAnimated:NO completion:^{
			g_controller = nil;
		}];
	}
	g_webview_events.push_json(hatch::make_event("closed", {}));
}

} // namespace

class HatchWebView : public Object {
	GDCLASS(HatchWebView, Object);

protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("open", "url"), &HatchWebView::open);
		ClassDB::bind_method(D_METHOD("close"), &HatchWebView::close);
		ClassDB::bind_method(D_METHOD("load_url", "url"), &HatchWebView::load_url);
		ClassDB::bind_method(D_METHOD("is_open"), &HatchWebView::is_open);
		ClassDB::bind_method(D_METHOD("set_user_agent", "user_agent"), &HatchWebView::set_user_agent);
		ClassDB::bind_method(D_METHOD("set_locked", "locked"), &HatchWebView::set_locked);
		ClassDB::bind_method(D_METHOD("set_white_background", "white"), &HatchWebView::set_white_background);
		ClassDB::bind_method(D_METHOD("get_current_url"), &HatchWebView::get_current_url);
		ClassDB::bind_method(D_METHOD("take_events"), &HatchWebView::take_events);
	}

public:
	void open(const String &p_url) {
		std::string url_text = hatch::to_std(p_url);
		hatch::run_on_main([url_text]() {
			NSString *urlString = [NSString stringWithUTF8String:url_text.c_str()];
			NSURL *url = [NSURL URLWithString:urlString];
			if (!url || urlString.length == 0) {
				ERR_PRINT("[HatchWebView] open: invalid url");
				return;
			}
			if (g_controller) {
				[g_controller setWhiteBackground:g_white_background];
				[g_controller loadURL:url];
				return;
			}
			HatchWebViewController *controller = [[HatchWebViewController alloc] initWithURL:url];
			// UA задаём до презентации: viewDidLoad применит его к первому запросу.
			NSString *agent = g_user_agent_suffix.empty()
				? nil
				: [NSString stringWithUTF8String:g_user_agent_suffix.c_str()];
			[controller setCustomUserAgent:agent];
			[controller setLocked:g_locked];
			[controller setWhiteBackground:g_white_background];
			controller.onClose = ^{
				g_webview_events.push_json(hatch::make_event("closed", {}));
				g_controller = nil;
			};
			g_controller = controller;

			UIViewController *presenter = top_view_controller();
			if (!presenter) {
				ERR_PRINT("[HatchWebView] open: no view controller to present");
				g_controller = nil;
				return;
			}
			// Без анимации презентации: меньше миганий (ТЗ: без белого экрана при открытии).
			[presenter presentViewController:controller animated:NO completion:nil];
		});
	}

	void close() {
		hatch::run_on_main([]() {
			if (g_locked) {
				ERR_PRINT("[HatchWebView] close ignored: web mode is locked");
				return;
			}
			close_controller_and_notify();
		});
	}

	void load_url(const String &p_url) {
		std::string url_text = hatch::to_std(p_url);
		hatch::run_on_main([url_text]() {
			if (!g_controller) {
				return;
			}
			NSString *urlString = [NSString stringWithUTF8String:url_text.c_str()];
			NSURL *url = [NSURL URLWithString:urlString];
			if (url) {
				[g_controller loadURL:url];
			}
		});
	}

	bool is_open() const {
		return g_controller != nil;
	}

	void set_user_agent(const String &p_user_agent) {
		std::string agent_text = hatch::to_std(p_user_agent);
		hatch::run_on_main([agent_text]() {
			g_user_agent_suffix = agent_text;
			if (!g_controller) {
				// Контроллер ещё не создан — суффикс применится при open().
				return;
			}
			NSString *agent = agent_text.empty() ? nil : [NSString stringWithUTF8String:agent_text.c_str()];
			[g_controller setCustomUserAgent:agent];
		});
	}

	void set_white_background(bool p_white) {
		hatch::run_on_main([p_white]() {
			g_white_background = p_white;
			if (g_controller) {
				[g_controller setWhiteBackground:p_white];
			}
		});
	}

	void set_locked(bool p_locked) {
		hatch::run_on_main([p_locked]() {
			g_locked = p_locked;
			if (g_controller) {
				[g_controller setLocked:p_locked];
			}
		});
	}

	String get_current_url() const {
		NSURL *url = [g_controller currentURL];
		if (!url || !url.absoluteString) {
			return String();
		}
		return hatch::to_godot(std::string(url.absoluteString.UTF8String));
	}

	String take_events() {
		return hatch::to_godot(g_webview_events.take_json_array());
	}
};

HatchWebView *g_hatch_webview = nullptr;

void hatch_webview_init() {
	HATCH_REGISTER_SINGLETON(HatchWebView, "HatchWebView", g_hatch_webview);
}

void hatch_webview_deinit() {
	HATCH_UNREGISTER_SINGLETON(g_hatch_webview);
}
