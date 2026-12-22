// SourdoughIOS: Sourdough's own iOS plugin (architecture §18.1, ADR-021, D-128).
// Three members and nothing more: share_image(path), signal share_finished(completed) and text_size_category().
// It imports only Foundation and UIKit, and makes no network call of any kind (hard rule 6, LINT-NET).
// Built against the Godot 4.7.2 engine headers by tools/build/build_sourdough_ios.sh.

#ifndef SOURDOUGH_IOS_H
#define SOURDOUGH_IOS_H

#include "core/object/class_db.h"
#include "core/object/object.h"

class SourdoughIOS : public Object {
	GDCLASS(SourdoughIOS, Object);

	static SourdoughIOS *singleton;
	// True from an accepted share_image() until the sheet's completion handler runs.
	bool sharing = false;

protected:
	static void _bind_methods();

public:
	static SourdoughIOS *get_singleton();

	// Presents the system share sheet with the one local image file at p_path, and nothing else (no caption, no
	// link, D-128). OK when the sheet is presented; share_finished follows. ERR_BUSY while a sheet is open.
	Error share_image(const String &p_path);
	// The raw UIContentSizeCategory value, for example "UICTContentSizeCategoryL", or "" when unknown.
	String text_size_category() const;

	// Called once from the sheet's completion handler, on the main thread. Emits share_finished next frame.
	void finish_share(bool p_completed);

	SourdoughIOS();
	~SourdoughIOS();
};

// Named in ios/plugins/SourdoughIOS.gdip; the iOS export calls them at engine start and exit.
void sourdough_ios_init();
void sourdough_ios_deinit();

#endif // SOURDOUGH_IOS_H
