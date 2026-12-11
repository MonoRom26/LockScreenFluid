#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <rootless.h>

@interface CSCoverSheetView : UIView
@end

@interface SBHomeScreenView : UIView
@end

@interface SBWallpaperController : NSObject
@property (nonatomic, readonly) UIView *wallpaperContainerView;
+ (instancetype)sharedInstance;
@end

static WKWebView *sharedFluidWebView = nil;

static WKWebView *GetFluidWebView(CGRect bounds) {
    if (!sharedFluidWebView) {
        WKWebViewConfiguration *config = [[WKWebViewConfiguration alloc] init];
        config.allowsInlineMediaPlayback = YES;

        sharedFluidWebView = [[WKWebView alloc] initWithFrame:bounds configuration:config];
        sharedFluidWebView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        sharedFluidWebView.opaque = YES;
        sharedFluidWebView.backgroundColor = [UIColor blackColor];
        sharedFluidWebView.scrollView.backgroundColor = [UIColor blackColor];
        sharedFluidWebView.scrollView.scrollEnabled = NO;
        sharedFluidWebView.scrollView.bounces = NO;
        sharedFluidWebView.userInteractionEnabled = NO;

        NSString *htmlPath = ROOT_PATH_NS(@"/Library/Application Support/LockScreenFluid/fluid.html");
        NSError *error = nil;
        NSString *htmlString = [NSString stringWithContentsOfFile:htmlPath encoding:NSUTF8StringEncoding error:&error];

        if (htmlString.length > 0) {
            [sharedFluidWebView loadHTMLString:htmlString baseURL:nil];
        }
    }
    return sharedFluidWebView;
}

static void ForwardTouchesAsPointer(NSSet<UITouch *> *touches, NSString *eventType) {
    if (!sharedFluidWebView || !sharedFluidWebView.window) return;

    UITouch *touch = [touches anyObject];
    if (!touch) return;

    CGPoint pt = [touch locationInView:sharedFluidWebView];
    NSUInteger pointerId = (NSUInteger)[touch hash];

    NSString *js = [NSString stringWithFormat:
        @"window.dispatchEvent(new PointerEvent('%@', {"
        "pointerId: %lu,"
        "pointerType: 'touch',"
        "isPrimary: true,"
        "clientX: %f,"
        "clientY: %f,"
        "bubbles: true"
        "}));",
        eventType, pointerId, pt.x, pt.y];

    [sharedFluidWebView evaluateJavaScript:js completionHandler:nil];
}

// 1. Attach to SpringBoard's shared wallpaper layer (covers both Lock Screen & Home Screen)
%hook SBWallpaperController

- (void)_updateWallpaperForLocations:(long long)locations options:(id)options withCompletion:(id)completion {
    %orig;
    UIView *container = [self valueForKey:@"_wallpaperContainerView"];
    if (container) {
        WKWebView *webView = GetFluidWebView(container.bounds);
        webView.frame = container.bounds;
        if (webView.superview != container) {
            [container addSubview:webView];
        }
        [container bringSubviewToFront:webView];
    }
}

%end

// Fallback hook in case wallpaper container loads early on Home Screen
%hook SBHomeScreenView

- (void)layoutSubviews {
    %orig;
    SBWallpaperController *wc = [%c(SBWallpaperController) sharedInstance];
    UIView *container = [wc valueForKey:@"_wallpaperContainerView"];
    if (container) {
        WKWebView *webView = GetFluidWebView(container.bounds);
        webView.frame = container.bounds;
        if (webView.superview != container) {
            [container addSubview:webView];
        }
        [container bringSubviewToFront:webView];
    }
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    %orig;
    ForwardTouchesAsPointer(touches, @"pointerdown");
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    %orig;
    ForwardTouchesAsPointer(touches, @"pointermove");
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    %orig;
    ForwardTouchesAsPointer(touches, @"pointerup");
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    %orig;
    ForwardTouchesAsPointer(touches, @"pointercancel");
}

%end

// 2. Forward Lock Screen touches
%hook CSCoverSheetView

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    %orig;
    ForwardTouchesAsPointer(touches, @"pointerdown");
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    %orig;
    ForwardTouchesAsPointer(touches, @"pointermove");
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    %orig;
    ForwardTouchesAsPointer(touches, @"pointerup");
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    %orig;
    ForwardTouchesAsPointer(touches, @"pointercancel");
}

%end

// 3. Forward Home Screen page swipes (UIScrollView inside SpringBoard) so dragging between pages swirls the fluid
%hook UIScrollView

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    %orig;
    if ([NSStringFromClass([self class]) containsString:@"SBIconScrollView"]) {
        ForwardTouchesAsPointer(touches, @"pointermove");
    }
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    %orig;
    if ([NSStringFromClass([self class]) containsString:@"SBIconScrollView"]) {
        ForwardTouchesAsPointer(touches, @"pointerdown");
    }
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    %orig;
    if ([NSStringFromClass([self class]) containsString:@"SBIconScrollView"]) {
        ForwardTouchesAsPointer(touches, @"pointerup");
    }
}

%end
