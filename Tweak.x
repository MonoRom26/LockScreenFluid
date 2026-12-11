#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <rootless.h>

@interface CSCoverSheetView : UIView
- (void)forwardTouchesAsPointer:(NSSet<UITouch *> *)touches type:(NSString *)eventType;
@end

@interface CSCoverSheetViewController : UIViewController
@end

static WKWebView *fluidWebView = nil;

%hook CSCoverSheetView

- (void)layoutSubviews {
    %orig;

    if (!fluidWebView) {
        WKWebViewConfiguration *config = [[WKWebViewConfiguration alloc] init];
        config.allowsInlineMediaPlayback = YES;

        fluidWebView = [[WKWebView alloc] initWithFrame:self.bounds configuration:config];
        fluidWebView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        fluidWebView.opaque = YES;
        fluidWebView.backgroundColor = [UIColor blackColor];
        fluidWebView.scrollView.backgroundColor = [UIColor blackColor];
        fluidWebView.scrollView.scrollEnabled = NO;
        fluidWebView.scrollView.bounces = NO;
        fluidWebView.userInteractionEnabled = NO;

        NSString *htmlPath = ROOT_PATH_NS(@"/Library/Application Support/LockScreenFluid/fluid.html");
        NSError *error = nil;
        NSString *htmlString = [NSString stringWithContentsOfFile:htmlPath encoding:NSUTF8StringEncoding error:&error];

        if (htmlString.length > 0) {
            [fluidWebView loadHTMLString:htmlString baseURL:nil];
        } else {
            NSString *fallback = [NSString stringWithFormat:@"<html><body style='background:#000;color:#fff;padding:60px;font-family:sans-serif;'>Missing HTML at: %@</body></html>", htmlPath];
            [fluidWebView loadHTMLString:fallback baseURL:nil];
        }

        // Insert right above the background wallpaper view, behind clock & notifications
        NSUInteger targetIndex = 0;
        for (NSUInteger i = 0; i < self.subviews.count; i++) {
            UIView *sub = self.subviews[i];
            NSString *clsName = NSStringFromClass([sub class]);
            if ([clsName containsString:@"Wallpaper"] || [clsName containsString:@"Background"]) {
                targetIndex = i + 1;
            }
        }
        [self insertSubview:fluidWebView atIndex:targetIndex];
    } else {
        fluidWebView.frame = self.bounds;
    }
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    %orig;
    [self forwardTouchesAsPointer:touches type:@"pointerdown"];
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    %orig;
    [self forwardTouchesAsPointer:touches type:@"pointermove"];
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    %orig;
    [self forwardTouchesAsPointer:touches type:@"pointerup"];
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    %orig;
    [self forwardTouchesAsPointer:touches type:@"pointercancel"];
}

%new
- (void)forwardTouchesAsPointer:(NSSet<UITouch *> *)touches type:(NSString *)eventType {
    if (!fluidWebView || fluidWebView.hidden) return;

    UITouch *touch = [touches anyObject];
    if (!touch) return;

    CGPoint pt = [touch locationInView:fluidWebView];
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

    [fluidWebView evaluateJavaScript:js completionHandler:nil];
}

%end

%hook CSCoverSheetViewController

- (void)viewWillAppear:(BOOL)animated {
    %orig;
    if (fluidWebView) {
        fluidWebView.hidden = NO;
    }
}

- (void)viewDidDisappear:(BOOL)animated {
    %orig;
    if (fluidWebView) {
        fluidWebView.hidden = YES;
    }
}

%end
