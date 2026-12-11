#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <rootless.h>

@interface CSCoverSheetView : UIView
- (void)forwardTouchesAsPointer:(NSSet<UITouch *> *)touches type:(NSString *)eventType;
@end

@interface CSCoverSheetViewController : UIViewController
@end

static WKWebView *fluidWebView = nil;

%hook CSCoverSheetViewController

- (void)viewDidLoad {
    %orig;

    if (!fluidWebView) {
        WKWebViewConfiguration *config = [[WKWebViewConfiguration alloc] init];
        config.allowsInlineMediaPlayback = YES;

        fluidWebView = [[WKWebView alloc] initWithFrame:self.view.bounds configuration:config];
        fluidWebView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        fluidWebView.opaque = YES;
        fluidWebView.backgroundColor = [UIColor blackColor];
        fluidWebView.scrollView.scrollEnabled = NO;
        fluidWebView.scrollView.bounces = NO;
        fluidWebView.userInteractionEnabled = NO;

        NSString *htmlPath = ROOT_PATH_NS(@"/Library/Application Support/LockScreenFluid/fluid.html");
        NSURL *fileURL = [NSURL fileURLWithPath:htmlPath];
        NSURL *dirURL = [fileURL URLByDeletingLastPathComponent];

        if ([[NSFileManager defaultManager] fileExistsAtPath:htmlPath]) {
            [fluidWebView loadFileURL:fileURL allowingReadAccessToURL:dirURL];
        }

        [self.view insertSubview:fluidWebView atIndex:0];
    }
}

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

%hook CSCoverSheetView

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
