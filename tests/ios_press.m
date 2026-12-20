// Test only, iOS simulator only: presses the buttons of Google's consent form, which is a web page, by their text.
// UMP_PRESS="a|b;c": in the first form press a, then b; in the second form press c. ump_ios_sim.sh puts it in the app.
#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <objc/runtime.h>

static WKWebView* findWeb(UIView* v)
{
    if ([v isKindOfClass:WKWebView.class]) return (WKWebView*)v;
    for (UIView* s in v.subviews) { WKWebView* w = findWeb(s); if (w) return w; }
    return nil;
}

static WKWebView* findForm(void)
{
    for (UIScene* sc in UIApplication.sharedApplication.connectedScenes)
        if ([sc isKindOfClass:UIWindowScene.class])
            for (UIWindow* w in ((UIWindowScene*)sc).windows)
            {
                // only a form the player sees: the SDK also keeps a loaded form that is not shown yet
                UIViewController* top = w.rootViewController;
                while (top.presentedViewController) top = top.presentedViewController;
                WKWebView* f = (top && top != w.rootViewController) ? findWeb(top.view) : nil;
                if (f && f.window) return f;
            }
    return nil;
}

// UMP_OFFLINE=1: every web request of the app fails at once, as without network.
@interface UmpNoNetwork : NSURLProtocol @end
@implementation UmpNoNetwork
+ (BOOL)canInitWithRequest:(NSURLRequest*)r { return YES; }
+ (NSURLRequest*)canonicalRequestForRequest:(NSURLRequest*)r { return r; }
- (void)startLoading { printf("UMPPRESS no network for %s\n", self.request.URL.host.UTF8String ?: ""); fflush(stdout);
    [self.client URLProtocol:self didFailWithError:[NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorNotConnectedToInternet userInfo:nil]]; }
- (void)stopLoading {}
@end
static void noNetwork(SEL name)
{
    Method m = class_getClassMethod(NSURLSessionConfiguration.class, name);
    NSURLSessionConfiguration* (*old)(id, SEL) = (void*)method_getImplementation(m);
    method_setImplementation(m, imp_implementationWithBlock(^(id me) { NSURLSessionConfiguration* c = old(me, name); c.protocolClasses = @[UmpNoNetwork.class]; return c; }));
}

__attribute__((constructor)) static void start(void)
{
    if (getenv("UMP_OFFLINE"))
    {
        [NSURLProtocol registerClass:UmpNoNetwork.class];
        noNetwork(@selector(defaultSessionConfiguration));
        noNetwork(@selector(ephemeralSessionConfiguration));
    }
    const char* env = getenv("UMP_PRESS");
    if (!env) return;
    NSArray<NSString*>* forms = [@(env) componentsSeparatedByString:@";"];
    __block NSUInteger form = 0, press = 0; __block int seen = 0; __block WKWebView* last = nil;
    dispatch_async(dispatch_get_main_queue(), ^{
        [NSTimer scheduledTimerWithTimeInterval:1 repeats:YES block:^(NSTimer* t) {
            WKWebView* w = findForm();
            if (!w) { seen = 0; return; }
            if (w != last) { if (last) form++; last = w; press = 0; seen = 0; } // each form has its own web view
            if (form >= forms.count || ++seen < 3) return;
            NSArray<NSString*>* list = [forms[form] componentsSeparatedByString:@"|"];
            if (press >= list.count) return;
            seen = 0;
            // the innermost visible element with this text: not every button of the forms is a <button>
            NSString* js = [NSString stringWithFormat:@"(function(t){var v=function(e){var r=e.getBoundingClientRect();return r.width>0&&r.height>0};"
                "var n=function(e){return (e.innerText||e.getAttribute('aria-label')||'').trim().replace(/\\u2019/g,\"'\")};"
                "var all=[].slice.call(document.querySelectorAll('body *')).filter(function(e){return v(e)&&n(e)==t});var h=all[all.length-1];"
                "if(h)h.click();return (h?'pressed ':'NOT FOUND ')+t+(h?'':' | text: '+document.body.innerText.slice(0,400).replace(/\\s+/g,' '))})(\"%@\")", list[press]];
            [w evaluateJavaScript:js completionHandler:^(id r, NSError* e) {
                NSLog(@"UMPPRESS form %lu: %@ %@", (unsigned long)form + 1, r, e ?: @"");
                printf("UMPPRESS form %lu: %s\n", (unsigned long)form + 1, [[r description] UTF8String] ?: "error"); fflush(stdout);
                if ([r isKindOfClass:NSString.class] && [r hasPrefix:@"pressed"]) press++;
            }];
        }];
    });
}
