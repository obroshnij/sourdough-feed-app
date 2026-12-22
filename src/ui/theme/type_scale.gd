class_name TypeScale
extends RefCounted
## The type scale from ux-design.md §17, in pt at each text size. Text size scales these Theme font sizes only,
## never content_scale_factor (architecture.md §9.1), so touch targets don't balloon. The three steps are the
## ones TextSizeMap maps the iPhone's Text Size to (architecture §18.4).
##
## U2 (architecture §18.10), direction B (ux §26.2, §26.3): the starter's name and the sheet titles get their own
## Fraunces rows. Both grow less than the steps, as the bar label does, because Fraunces Black is a display
## face on one line or two:
## - NAME: 27 at 100% (ux §26.3), then 30 and 33. At 33 every suggested name fits the 240 pt name row without
##   shrinking, and a 16-character name fits after FitLabel's 85% (test_font_metrics).
## - SHEET_TITLE: 24 at 100% (b.css), then 28 and 32. At 32 every sheet title stays within 2 lines in the
##   narrowest title row, the SE's with a button at each end (ux §21.1, test_font_metrics).

enum Role { TITLE, BUTTON, BODY, BAR_LABEL, BAR_POPUP, NAME, SHEET_TITLE }

## Standard 100%, Large 125%, Largest 150%.
const SCALES: Array[float] = [1.0, 1.25, 1.5]

## Role -> [100%, 125%, 150%]. Card titles and values; status word and buttons; body, hint, chip and toast;
## action bar label (capped at 16; the long-press popup shows it at 200%, 28); the name; sheet titles.
const SIZES: Dictionary[Role, Array] = {
	Role.TITLE: [20, 25, 30],
	Role.BUTTON: [17, 21, 26],
	Role.BODY: [16, 20, 24],
	Role.BAR_LABEL: [14, 16, 16],
	Role.BAR_POPUP: [28, 28, 28],
	Role.NAME: [27, 30, 33],
	Role.SHEET_TITLE: [24, 28, 32],
}

## Line height: 1.35 for body text, 1.2 for titles and buttons.
const BODY_LINE_HEIGHT: float = 1.35
const TITLE_LINE_HEIGHT: float = 1.2


## The nearest supported scale index for a text scale.
static func index_of(text_scale: float) -> int:
	var best: int = 0
	for i: int in SCALES.size():
		if absf(SCALES[i] - text_scale) < absf(SCALES[best] - text_scale):
			best = i
	return best


static func size(role: Role, text_scale: float) -> int:
	var row: Array = SIZES[role]
	var v: int = row[index_of(text_scale)]
	return v
