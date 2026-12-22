// SourdoughIOS: Sourdough's own iOS plugin (architecture §18.1, ADR-021, D-128). See sourdough_ios.h.
// Imports only Foundation and UIKit. No network API of any kind (hard rule 6, LINT-NET).

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

#include "sourdough_ios.h"

#include "core/config/engine.h"

static const char *SHARE_FINISHED_SIGNAL = "share_finished";

SourdoughIOS *SourdoughIOS::singleton = nullptr;
static SourdoughIOS *sourdough_ios_instance = nullptr;

// The view controller on top: the key window of the foreground scene, then whatever it presents.
static UIViewController *sdi_top_view_controller() {
	UIWindow *window = nil;
	for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
		if (![scene isKindOfClass:[UIWindowScene class]]) {
			continue;
		}
		UIWindowScene *window_scene = (UIWindowScene *)scene;
		for (UIWindow *w in window_scene.windows) {
			if (w.isKeyWindow) {
				window = w;
				break;
			}
		}
		if (window == nil && window_scene.activationState == UISceneActivationStateForegroundActive) {
			window = window_scene.windows.firstObject;
		}
		if (window != nil) {
			break;
		}
	}
	UIViewController *vc = window.rootViewController;
	while (vc.presentedViewController != nil && !vc.presentedViewController.isBeingDismissed) {
		vc = vc.presentedViewController;
	}
	return vc;
}

void SourdoughIOS::_bind_methods() {
	ClassDB::bind_method(D_METHOD("share_image", "path"), &SourdoughIOS::share_image);
	ClassDB::bind_method(D_METHOD("text_size_category"), &SourdoughIOS::text_size_category);
	ADD_SIGNAL(MethodInfo(SHARE_FINISHED_SIGNAL, PropertyInfo(Variant::BOOL, "completed")));
}

SourdoughIOS *SourdoughIOS::get_singleton() {
	return singleton;
}

Error SourdoughIOS::share_image(const String &p_path) {
	// UIKit is main-thread only. GDScript calls come from the main loop, which runs on the main thread.
	ERR_FAIL_COND_V_MSG(![NSThread isMainThread], ERR_UNAVAILABLE, "SourdoughIOS: share_image() off the main thread.");
	if (sharing) {
		return ERR_BUSY;
	}
	ERR_FAIL_COND_V(p_path.is_empty(), ERR_INVALID_PARAMETER);
	NSString *path = [NSString stringWithUTF8String:p_path.utf8().get_data()];
	BOOL is_dir = NO;
	if (path == nil || ![[NSFileManager defaultManager] fileExistsAtPath:path isDirectory:&is_dir] || is_dir) {
		return ERR_FILE_NOT_FOUND;
	}
	UIViewController *top = sdi_top_view_controller();
	ERR_FAIL_NULL_V_MSG(top, ERR_UNAVAILABLE, "SourdoughIOS: no view controller to present the share sheet from.");

	// One local file and nothing else: no caption, no link, no custom activities (D-128, ADR-022).
	NSURL *url = [NSURL fileURLWithPath:path isDirectory:NO];
	UIActivityViewController *sheet = [[UIActivityViewController alloc] initWithActivityItems:@[ url ]
																	  applicationActivities:nil];
	sheet.completionWithItemsHandler = ^(UIActivityType activity_type, BOOL completed, NSArray *returned_items,
			NSError *activity_error) {
		// Only the boolean crosses into Godot. The activity type (which app) is dropped here, so the game never
		// knows where a card went (architecture §18.1, §18.2).
		SourdoughIOS *plugin = SourdoughIOS::get_singleton();
		if (plugin != nullptr) {
			plugin->finish_share(completed == YES);
		}
	};
	// The game is iPhone only (targeted_device_family=0). On an iPad the sheet is a popover and needs an anchor:
	// the center of the root view, with no arrow.
	UIPopoverPresentationController *popover = sheet.popoverPresentationController;
	if (popover != nil) {
		CGRect bounds = top.view.bounds;
		popover.sourceView = top.view;
		popover.sourceRect = CGRectMake(CGRectGetMidX(bounds), CGRectGetMidY(bounds), 0, 0);
		popover.permittedArrowDirections = 0;
	}
	sharing = true;
	[top presentViewController:sheet animated:YES completion:nil];
	return OK;
}

void SourdoughIOS::finish_share(bool p_completed) {
	// Only the first answer for an open sheet counts.
	if (!sharing) {
		return;
	}
	sharing = false;
	call_deferred("emit_signal", SHARE_FINISHED_SIGNAL, p_completed);
}

String SourdoughIOS::text_size_category() const {
	if (![NSThread isMainThread]) {
		return String();
	}
	NSString *category = UIApplication.sharedApplication.preferredContentSizeCategory;
	if (category == nil) {
		return String();
	}
	return String::utf8(category.UTF8String);
}

SourdoughIOS::SourdoughIOS() {
	ERR_FAIL_COND(singleton != nullptr);
	singleton = this;
}

SourdoughIOS::~SourdoughIOS() {
	if (singleton == this) {
		singleton = nullptr;
	}
}

void sourdough_ios_init() {
	ERR_FAIL_COND(sourdough_ios_instance != nullptr);
	sourdough_ios_instance = memnew(SourdoughIOS);
	Engine::get_singleton()->add_singleton(Engine::Singleton("SourdoughIOS", sourdough_ios_instance));
}

void sourdough_ios_deinit() {
	if (sourdough_ios_instance != nullptr) {
		memdelete(sourdough_ios_instance);
		sourdough_ios_instance = nullptr;
	}
}
