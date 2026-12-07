// hatch_webview_controller.h
// Полноэкранный WKWebView поверх игры с закрытием, загрузкой и обработкой схем.

#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface HatchWebViewController : UIViewController <WKNavigationDelegate, WKUIDelegate>

/// Вызывается после закрытия (крестик).
@property (nonatomic, copy, nullable) void (^onClose)(void);

- (instancetype)initWithURL:(NSURL *)url;
- (void)loadURL:(NSURL *)url;
/// Дописывает суффикс (appid/appname) к стандартному User-Agent WKWebView.
- (void)setCustomUserAgent:(nullable NSString *)userAgent;
/// Блокировка: в web-режиме кнопка закрытия скрыта, свайп-закрытие запрещено.
- (void)setLocked:(BOOL)locked;
/// Белый фон для светлых страниц (политика). По умолчанию чёрный.
- (void)setWhiteBackground:(BOOL)white;
- (nullable NSURL *)currentURL;

@end

NS_ASSUME_NONNULL_END
