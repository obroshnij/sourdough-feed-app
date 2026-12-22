class_name TextSizeMap
extends RefCounted
## The system text size to the game's text step (architecture §18.4, ux-p7's table). Pure. In core, not ui, because
## Session maps NativeBridge.text_size_category() and emits Bus.text_scale_changed(step); T3 only applies the step.

## The steps the theme knows (SettingsStore.TEXT_SCALES).
const STEP_DEFAULT: float = 1.0
const STEP_LARGE: float = 1.25
const STEP_LARGEST: float = 1.5
## UIContentSizeCategory raw values that give STEP_LARGE.
const LARGE: Array[String] = ["UICTContentSizeCategoryXL", "UICTContentSizeCategoryXXL"]
## Every Accessibility size starts with this, and gives STEP_LARGEST, as does XXXL.
const ACCESSIBILITY_PREFIX: String = "UICTContentSizeCategoryAccessibility"
const LARGEST: Array[String] = ["UICTContentSizeCategoryXXXL"]


## 1.0 for "" , unknown values and XS to L; 1.25 for XL and XXL; 1.5 for XXXL and every Accessibility size.
static func step_for(category: String) -> float:
	if LARGE.has(category):
		return STEP_LARGE
	if LARGEST.has(category) or category.begins_with(ACCESSIBILITY_PREFIX):
		return STEP_LARGEST
	return STEP_DEFAULT
