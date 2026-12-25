// hatch_webview_controller.mm
// Полноэкранный WKWebView поверх игры.
//
// Требования ТЗ, реализованные здесь:
// - JS, DOM storage, cookies (persistent), inline autoplay, file upload (система);
// - http/https внутри, остальные схемы — внешним приложением;
// - popup/target=_blank и window.open — в текущем окне;
// - свои обработки ошибок без системных error-страниц, ограниченные retry;
// - safe area, клавиатура не перекрывает поля (JS scrollIntoView);
// - back по истории (жесты), первая страница не закрывает WebView;
// - кнопка закрытия; чёрный фон без белой вспышки при открытии.

#import "hatch_webview_controller.h"

// iOS text autosizing may enlarge fonts after an orientation change. The test
// checklist page (and many real sites) don't set text-size-adjust themselves.
static NSString *const kHatchTextSizeFixJS =
	@"(function(){"
	@" var id = 'hatch-text-size-fix';"
	@" if (document.getElementById(id)) { return; }"
	@" var style = document.createElement('style');"
	@" style.id = id;"
	@" style.textContent = 'html{-webkit-text-size-adjust:100%!important;text-size-adjust:100%!important;}';"
	@" (document.head || document.documentElement).appendChild(style);"
	@"})();";

static NSString *const kHatchScrollFocusedFieldJS =
	@"(function(){"
	@" if (window.__hatchHooksInstalled) { return; }"
	@" window.__hatchHooksInstalled = true;"
	@" var originalWindowOpen = window.open;"
	@" window.open = function(url, target, features){"
	@"   if (url) { window.location.href = url; }"
	@"   return null;"
	@" };"
	@" document.addEventListener('click', function(e){"
	@"   var element = e.target;"
	@"   while (element && element.nodeName !== 'A') { element = element.parentElement; }"
	@"   if (element && element.target === '_blank' && element.href) {"
	@"     e.preventDefault();"
	@"     window.location.href = element.href;"
	@"   }"
	@" }, true);"
	@" if (window.visualViewport) {"
	@"   window.visualViewport.addEventListener('resize', function(){"
	@"     var el = document.activeElement;"
	@"     if (el && (el.tagName === 'INPUT' || el.tagName === 'TEXTAREA' || el.isContentEditable)) {"
	@"       setTimeout(function(){ el.scrollIntoView({block:'center', behavior:'smooth'}); }, 100);"
	@"     }"
	@"   });"
	@" }"
	@"})();";

@interface HatchWebViewController ()
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, strong) UIImageView *navigationCover;
@property (nonatomic, strong) NSMutableDictionary<NSString *, UIImage *> *pageSnapshots;
@property (nonatomic, copy, nullable) NSString *pendingSnapshotURL;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, strong) UIButton *closeButton;
@property (nonatomic, strong) NSURL *initialURL;
@property (nonatomic, copy, nullable) NSString *userAgentSuffix;
@property (nonatomic, copy, nullable) NSString *defaultUserAgent;
@property (nonatomic, assign) BOOL locked;
@property (nonatomic, assign) BOOL initialRequestStarted;
@property (nonatomic, assign) NSInteger retryCount;
@property (nonatomic, assign) BOOL firstLoadFinished;
@property (nonatomic, assign) BOOL whiteBackground;

- (void)prepareUserAgentThenLoadInitialURL;
- (void)applyUserAgentSuffix;
- (void)loadInitialURLIfNeeded;
- (void)applyBackgroundColor;
- (void)configureUserScripts:(WKUserContentController *)controller;
- (void)capturePageSnapshot;
- (void)hideNavigationCover;
@end

@implementation HatchWebViewController

- (instancetype)initWithURL:(NSURL *)url {
	self = [super initWithNibName:nil bundle:nil];
	if (self) {
		_initialURL = url;
		_retryCount = 0;
		_firstLoadFinished = NO;
		_pageSnapshots = [NSMutableDictionary dictionary];
		self.modalPresentationStyle = UIModalPresentationFullScreen;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	WKWebViewConfiguration *configuration = [[WKWebViewConfiguration alloc] init];
	configuration.allowsInlineMediaPlayback = YES;
	configuration.mediaTypesRequiringUserActionForPlayback = WKAudiovisualMediaTypeNone;
	configuration.preferences.javaScriptCanOpenWindowsAutomatically = YES;
	if (@available(iOS 14.0, *)) {
		configuration.defaultWebpagePreferences.allowsContentJavaScript = YES;
	}
	[self configureUserScripts:configuration.userContentController];
	WKWebView *webView = [[WKWebView alloc] initWithFrame:CGRectZero configuration:configuration];
	webView.translatesAutoresizingMaskIntoConstraints = NO;
	webView.opaque = NO;
	webView.backgroundColor = UIColor.blackColor;
	webView.scrollView.backgroundColor = UIColor.blackColor;
	webView.scrollView.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
	webView.allowsBackForwardNavigationGestures = YES;
	webView.navigationDelegate = self;
	webView.UIDelegate = self;
	if (@available(iOS 16.4, *)) {
		webView.inspectable = NO;
	}
	self.webView = webView;
	[self.view addSubview:webView];

	UIImageView *navigationCover = [[UIImageView alloc] initWithFrame:CGRectZero];
	navigationCover.translatesAutoresizingMaskIntoConstraints = NO;
	navigationCover.contentMode = UIViewContentModeScaleAspectFill;
	navigationCover.clipsToBounds = YES;
	navigationCover.userInteractionEnabled = NO;
	navigationCover.backgroundColor = UIColor.blackColor;
	navigationCover.hidden = YES;
	self.navigationCover = navigationCover;
	[self.view addSubview:navigationCover];

	UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleLarge];
	spinner.translatesAutoresizingMaskIntoConstraints = NO;
	[spinner startAnimating];
	self.spinner = spinner;
	[self.view addSubview:spinner];

	UIButton *closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
	closeButton.translatesAutoresizingMaskIntoConstraints = NO;
	closeButton.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.45];
	[closeButton setTitle:@"✕" forState:UIControlStateNormal];
	[closeButton setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
	closeButton.titleLabel.font = [UIFont boldSystemFontOfSize:18];
	closeButton.layer.cornerRadius = 18;
	closeButton.clipsToBounds = YES;
	[closeButton addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
	self.closeButton = closeButton;
	[self.view addSubview:closeButton];
	[self applyBackgroundColor];
	// В web-режиме закрывать нечего: кнопки нет, свайп-закрытие запрещено.
	closeButton.hidden = self.locked;
	self.modalInPresentation = self.locked;

	// WebView — в рамках Safe Area (ТЗ: контент не перекрывается вырезом и системными зонами).
	UILayoutGuide *safeArea = self.view.safeAreaLayoutGuide;
	[NSLayoutConstraint activateConstraints:@[
		[webView.topAnchor constraintEqualToAnchor:safeArea.topAnchor],
		[webView.bottomAnchor constraintEqualToAnchor:safeArea.bottomAnchor],
		[webView.leadingAnchor constraintEqualToAnchor:safeArea.leadingAnchor],
		[webView.trailingAnchor constraintEqualToAnchor:safeArea.trailingAnchor],

		[navigationCover.topAnchor constraintEqualToAnchor:webView.topAnchor],
		[navigationCover.bottomAnchor constraintEqualToAnchor:webView.bottomAnchor],
		[navigationCover.leadingAnchor constraintEqualToAnchor:webView.leadingAnchor],
		[navigationCover.trailingAnchor constraintEqualToAnchor:webView.trailingAnchor],

		[spinner.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
		[spinner.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor],

		[closeButton.topAnchor constraintEqualToAnchor:safeArea.topAnchor constant:8],
		[closeButton.trailingAnchor constraintEqualToAnchor:safeArea.trailingAnchor constant:-8],
		[closeButton.widthAnchor constraintEqualToConstant:36],
		[closeButton.heightAnchor constraintEqualToConstant:36],
	]];

	// UA собирается из стандартного UA WKWebView + суффикс из настроек.
	// Именно поэтому первый запрос стартует после получения navigator.userAgent.
	[self prepareUserAgentThenLoadInitialURL];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	self.view.window.windowLevel = UIWindowLevelNormal;
}

- (void)viewWillTransitionToSize:(CGSize)size withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {
	[super viewWillTransitionToSize:size withTransitionCoordinator:coordinator];
	__weak typeof(self) weakSelf = self;
	[coordinator animateAlongsideTransition:nil completion:^(__unused id<UIViewControllerTransitionCoordinatorContext> context) {
		[weakSelf.webView evaluateJavaScript:kHatchTextSizeFixJS completionHandler:nil];
	}];
}

- (void)dealloc {
	self.webView.navigationDelegate = nil;
	self.webView.UIDelegate = nil;
}

// ── API ───────────────────────────────────────────────────────────────────────

- (void)loadURL:(NSURL *)url {
	if (!url) {
		return;
	}
	if (![NSThread isMainThread]) {
		__weak typeof(self) weakSelf = self;
		dispatch_async(dispatch_get_main_queue(), ^{
			[weakSelf loadURL:url];
		});
		return;
	}
	self.retryCount = 0;
	[self.webView stopLoading];
	[self.webView loadRequest:[NSURLRequest requestWithURL:url]];
}

- (void)setCustomUserAgent:(nullable NSString *)userAgent {
	_userAgentSuffix = [userAgent copy];
	if (![NSThread isMainThread]) {
		__weak typeof(self) weakSelf = self;
		dispatch_async(dispatch_get_main_queue(), ^{
			[weakSelf applyUserAgentSuffix];
		});
		return;
	}
	[self applyUserAgentSuffix];
}

- (void)setWhiteBackground:(BOOL)white {
	_whiteBackground = white;
	if (![NSThread isMainThread]) {
		__weak typeof(self) weakSelf = self;
		dispatch_async(dispatch_get_main_queue(), ^{
			[weakSelf setWhiteBackground:white];
		});
		return;
	}
	if (self.isViewLoaded) {
		[self configureUserScripts:self.webView.configuration.userContentController];
		[self applyBackgroundColor];
	}
}

- (void)applyBackgroundColor {
	UIColor *background = self.whiteBackground ? UIColor.whiteColor : UIColor.blackColor;
	self.view.backgroundColor = background;
	self.webView.backgroundColor = background;
	self.webView.scrollView.backgroundColor = background;
	if (@available(iOS 15.0, *)) {
		self.webView.underPageBackgroundColor = background;
	}
	self.navigationCover.backgroundColor = background;
	self.spinner.color = self.whiteBackground ? UIColor.darkGrayColor : UIColor.whiteColor;
}

// Document canvas defaults to white until the page CSS loads — fix background at document start.
- (void)configureUserScripts:(WKUserContentController *)controller {
	[controller removeAllUserScripts];
	WKUserScript *textSizeScript = [[WKUserScript alloc]
		initWithSource:kHatchTextSizeFixJS
		injectionTime:WKUserScriptInjectionTimeAtDocumentStart
		forMainFrameOnly:NO];
	[controller addUserScript:textSizeScript];
	NSString *source = [NSString stringWithFormat:
		@"(function(){"
		@" var id = 'hatch-bg-fix';"
		@" if (document.getElementById(id)) { return; }"
		@" var style = document.createElement('style');"
		@" style.id = id;"
		@" style.textContent = 'html{background-color:%@!important;}';"
		@" (document.head || document.documentElement).appendChild(style);"
		@"})();",
		self.whiteBackground ? @"#fff" : @"#000"];
	WKUserScript *backgroundScript = [[WKUserScript alloc]
		initWithSource:source
		injectionTime:WKUserScriptInjectionTimeAtDocumentStart
		forMainFrameOnly:YES];
	[controller addUserScript:backgroundScript];
}

- (void)setLocked:(BOOL)locked {
	_locked = locked;
	if (![NSThread isMainThread]) {
		__weak typeof(self) weakSelf = self;
		dispatch_async(dispatch_get_main_queue(), ^{
			[weakSelf setLocked:locked];
		});
		return;
	}
	self.modalInPresentation = locked;
	self.closeButton.hidden = locked;
}

// ── User-Agent ────────────────────────────────────────────────────────────────

- (void)prepareUserAgentThenLoadInitialURL {
	__weak typeof(self) weakSelf = self;
	[self.webView evaluateJavaScript:@"navigator.userAgent" completionHandler:^(id result, NSError *error) {
		HatchWebViewController *strongSelf = weakSelf;
		if (!strongSelf) {
			return;
		}
		if ([result isKindOfClass:NSString.class] && [result length] > 0) {
			strongSelf.defaultUserAgent = result;
		}
		[strongSelf applyUserAgentSuffix];
		[strongSelf loadInitialURLIfNeeded];
	}];
}

- (void)applyUserAgentSuffix {
	if (!self.webView) {
		return;
	}
	NSString *suffix = self.userAgentSuffix;
	if (suffix.length == 0) {
		self.webView.customUserAgent = nil;
		return;
	}
	NSString *base = self.defaultUserAgent;
	// Суффикс дописывается к стандартному UA, чтобы не ломать сайты,
	// которым важны Safari-токены; суффикс при этом не ломает стандартные токены.
	self.webView.customUserAgent = base.length > 0
		? [base stringByAppendingFormat:@" %@", suffix]
		: suffix;
}

- (void)loadInitialURLIfNeeded {
	if (self.initialRequestStarted || !self.initialURL) {
		return;
	}
	self.initialRequestStarted = YES;
	[self.webView loadRequest:[NSURLRequest requestWithURL:self.initialURL]];
}

- (nullable NSURL *)currentURL {
	return self.webView.URL;
}

- (void)closeTapped {
	if (self.locked) {
		return;
	}
	[self dismissViewControllerAnimated:NO completion:^{
		if (self.onClose) {
			self.onClose();
		}
	}];
}

// ── WKNavigationDelegate ──────────────────────────────────────────────────────

- (void)webView:(WKWebView *)webView decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler {
	NSURL *url = navigationAction.request.URL;
	NSString *scheme = url.scheme.lowercaseString ?: @"";

	// Внутренние схемы остаются во вью.
	if ([scheme isEqualToString:@"http"] || [scheme isEqualToString:@"https"] ||
			[scheme isEqualToString:@"about"] || [scheme isEqualToString:@"javascript"] ||
			[scheme isEqualToString:@"data"] || [scheme isEqualToString:@"blob"] ||
			[scheme isEqualToString:@"file"]) {
		if (navigationAction.targetFrame.isMainFrame) {
			self.pendingSnapshotURL = navigationAction.navigationType == WKNavigationTypeBackForward
				? url.absoluteString
				: nil;
		}
		decisionHandler(WKNavigationActionPolicyAllow);
		return;
	}

	// Всё остальное — внешние приложения (mailto, tel, банки, мессенджеры...).
	// Для программных редиректов без URL ничего не делаем.
	if (url && navigationAction.navigationType != WKNavigationTypeReload) {
		[self openExternalURL:url];
	}
	decisionHandler(WKNavigationActionPolicyCancel);
}

- (void)webView:(WKWebView *)webView didStartProvisionalNavigation:(WKNavigation *)navigation {
	// Back/forward на страницу, вытесненную из кэша WebKit, иначе покажет белый документ до CSS.
	if (self.pendingSnapshotURL) {
		UIImage *snapshot = self.pageSnapshots[self.pendingSnapshotURL];
		self.navigationCover.image = snapshot;
		self.navigationCover.hidden = NO;
	}
}

- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation {
	self.retryCount = 0;
	[self.spinner stopAnimating];
	[webView evaluateJavaScript:kHatchTextSizeFixJS completionHandler:nil];
	[webView evaluateJavaScript:kHatchScrollFocusedFieldJS completionHandler:nil];
	self.firstLoadFinished = YES;
	// Hide after the page has painted so the white document surface never shows.
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
		[weakSelf hideNavigationCover];
		[weakSelf capturePageSnapshot];
	});
}

- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error {
	[self hideNavigationCover];
	[self handleLoadError:error];
}

- (void)webView:(WKWebView *)webView didFailNavigation:(WKNavigation *)navigation withError:(NSError *)error {
	[self hideNavigationCover];
	[self handleLoadError:error];
}

- (void)hideNavigationCover {
	self.navigationCover.hidden = YES;
	self.navigationCover.image = nil;
	self.pendingSnapshotURL = nil;
}

- (void)capturePageSnapshot {
	NSURL *url = self.webView.URL;
	if (!url || self.webView.bounds.size.width <= 0 || self.webView.bounds.size.height <= 0) {
		return;
	}
	NSString *key = url.absoluteString;
	WKSnapshotConfiguration *config = [[WKSnapshotConfiguration alloc] init];
	config.rect = self.webView.bounds;
	__weak typeof(self) weakSelf = self;
	[self.webView takeSnapshotWithConfiguration:config completionHandler:^(UIImage *image, NSError *error) {
		HatchWebViewController *strongSelf = weakSelf;
		if (!strongSelf || !image || error) {
			return;
		}
		if (strongSelf.pageSnapshots.count > 16) {
			[strongSelf.pageSnapshots removeAllObjects];
		}
		strongSelf.pageSnapshots[key] = image;
	}];
}

- (void)handleLoadError:(NSError *)error {
	if (![error.domain isEqualToString:NSURLErrorDomain]) {
		return;
	}
	// Отменённые загрузки — норма (переходы по схемам, новые запросы).
	if (error.code == NSURLErrorCancelled) {
		return;
	}

	// ERR_TOO_MANY_REDIRECTS и временные ошибки: продолжаем с последнего адреса,
	// ограниченное число попыток (ТЗ: retry без зацикливания, без системной error-страницы).
	NSArray<NSNumber *> *retryable = @[
		@(NSURLErrorHTTPTooManyRedirects),
		@(NSURLErrorCannotConnectToHost),
		@(NSURLErrorNetworkConnectionLost),
		@(NSURLErrorNotConnectedToInternet),
		@(NSURLErrorTimedOut),
	];
	if (![retryable containsObject:@(error.code)]) {
		return;
	}
	if (self.retryCount >= 3) {
		return;
	}
	self.retryCount += 1;

	NSURL *failedURL = error.userInfo[NSURLErrorFailingURLErrorKey];
	if (!failedURL) {
		failedURL = self.webView.URL;
	}
	if (!failedURL) {
		return;
	}
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
		HatchWebViewController *strongSelf = weakSelf;
		if (!strongSelf) {
			return;
		}
		[strongSelf.webView loadRequest:[NSURLRequest requestWithURL:failedURL]];
	});
}

// ── WKUIDelegate ──────────────────────────────────────────────────────────────

- (nullable WKWebView *)webView:(WKWebView *)webView createWebViewWithConfiguration:(WKWebViewConfiguration *)configuration forNavigationAction:(WKNavigationAction *)navigationAction windowFeatures:(WKWindowFeatures *)windowFeatures {
	// target=_blank и window.open — открываем в текущем окне (ТЗ).
	if (!navigationAction.targetFrame) {
		NSURL *url = navigationAction.request.URL;
		if (url) {
			[webView loadRequest:navigationAction.request];
		}
	}
	return nil;
}

- (void)webViewDidClose:(WKWebView *)webView {
	// window.close() игнорируем: приложение не должно оставаться без содержимого.
}

- (void)webView:(WKWebView *)webView requestMediaCapturePermissionForOrigin:(WKSecurityOrigin *)origin initiatedByFrame:(WKFrameInfo *)frame type:(WKMediaCaptureType)type decisionHandler:(void (^)(WKPermissionDecision))decisionHandler {
	decisionHandler(WKPermissionDecisionGrant);
}

// ── Внешние ссылки ────────────────────────────────────────────────────────────

- (void)openExternalURL:(NSURL *)url {
	__weak typeof(self) weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		HatchWebViewController *strongSelf = weakSelf;
		[UIApplication.sharedApplication openURL:url options:@{} completionHandler:^(BOOL success) {
			if (!success && strongSelf) {
				// Приложение не установлено и открыть не удалось.
				NSLog(@"[HatchWebView] cannot open external url: %@", url.absoluteString);
			}
		}];
	});
}

@end
