class_name CounterNotes
extends RefCounted
## The live plate's note slot (ux §25.7): one note at a time, in priority order.
## 1. A limit (COUNTER_NOTE_FULL or _SCRAPE), for LIMIT_S after it's reached.
## 2. The usual-range words from JarDraft.notes(): the ratio's, then the hydration's, joined by " · ". They show
##    with flour and water both above 0, no pour in progress, SETTLE_S after the last pour; and from the moment
##    the lid's twist starts, for whatever is in the jar. A pour hides them. A tap swaps them for one _TAP line at
##    a time (ratio first, then hydration, then the words again); the words come back at the next pour or after
##    WORDS_BACK_S with no touch.
## 3. The routine note (Session.routine_note_due() at open), until the first change.
## 4. COUNTER_NOTE_LAST_TIME at open (not before the first feed ever), until the first change.
## 5. The usual next move (COUNTER_HINT_*, from next_hint()), after HINT_AFTER_S with no touch; always in B7. A
##    touch hides it.
## Quiet: no sound, haptic, color or icon. It reads the draft and its own clock (`now_ms`, the flow's), so tests
## script it without waiting. Keys only; the plate translates.

const LIMIT_S: float = 3.0
const SETTLE_S: float = 1.0
const WORDS_BACK_S: float = 8.0
const HINT_AFTER_S: float = 3.0

const LIMIT_KEYS: Dictionary[StringName, StringName] = {
	JarDraft.LIMIT_FULL: &"COUNTER_NOTE_FULL", JarDraft.LIMIT_SCRAPE: &"COUNTER_NOTE_SCRAPE",
}
const WORD_KEYS: Dictionary[StringName, StringName] = {
	FeedLimits.NOTE_SMALL_FEED: &"COUNTER_NOTE_SMALL_FEED", FeedLimits.NOTE_BIG_FEED: &"COUNTER_NOTE_BIG_FEED",
	FeedLimits.NOTE_DRY: &"COUNTER_NOTE_DRY", FeedLimits.NOTE_STIFF: &"COUNTER_NOTE_STIFF",
	FeedLimits.NOTE_RUNNY: &"COUNTER_NOTE_RUNNY",
}
const TAP_KEYS: Dictionary[StringName, StringName] = {
	FeedLimits.NOTE_SMALL_FEED: &"COUNTER_NOTE_SMALL_FEED_TAP", FeedLimits.NOTE_BIG_FEED: &"COUNTER_NOTE_BIG_FEED_TAP",
	FeedLimits.NOTE_DRY: &"COUNTER_NOTE_DRY_TAP", FeedLimits.NOTE_STIFF: &"COUNTER_NOTE_STIFF_TAP",
	FeedLimits.NOTE_RUNNY: &"COUNTER_NOTE_RUNNY_TAP",
}
const HINT_KEYS: Dictionary[StringName, StringName] = {
	JarDraft.HINT_OPEN_LID: &"COUNTER_HINT_LID_OFF", JarDraft.HINT_POUR_OUT: &"COUNTER_HINT_POUR_OUT",
	JarDraft.HINT_POUR_FLOUR: &"COUNTER_HINT_FLOUR", JarDraft.HINT_POUR_WATER: &"COUNTER_HINT_WATER",
	JarDraft.HINT_STIR: &"COUNTER_HINT_STIR", JarDraft.HINT_CLOSE_LID: &"COUNTER_HINT_LID_ON",
}
const HOOCH_HINT_KEY: StringName = &"COUNTER_HINT_HOOCH"
const ROUTINE_KEY: StringName = &"COUNTER_NOTE_ROUTINE"
const LAST_TIME_KEY: StringName = &"COUNTER_NOTE_LAST_TIME"

## What the slot shows: one of these kinds.
const KIND_NONE: StringName = &""
const KIND_LIMIT: StringName = &"limit"
const KIND_WORDS: StringName = &"words"
const KIND_TAP: StringName = &"tap"
const KIND_ROUTINE: StringName = &"routine"
const KIND_LAST_TIME: StringName = &"last_time"
const KIND_HINT: StringName = &"hint"

## The clock in ms (the flow sets its own, so one seam drives the holds, the assists and this slot).
var now_ms: Callable = Time.get_ticks_msec
## B7: the hint always shows (ux §25.10).
var b7: bool = false
## At open: the routine note is due (Session.routine_note_due()).
var routine: bool = false
## At open: COUNTER_NOTE_LAST_TIME's args ({ratio_text, pct}), or empty for none (the first feed ever).
var last_time_args: Dictionary = {}

## The last slot() answer, for the plate and QA.
var kind: StringName = KIND_NONE
var keys: Array[StringName] = []
var args: Dictionary = {}

var _changed: bool = false
var _limit: StringName = &""
var _limit_until_ms: int = -1
var _pouring: bool = false
var _pour_end_ms: int = -1
var _twist: bool = false
var _last_touch_ms: int = 0
var _tap: int = 0


## A fresh slot for a counter that just opened.
func open(routine_due: bool, last_time: Dictionary) -> void:
	routine = routine_due
	last_time_args = last_time.duplicate()
	_changed = false
	_limit = &""
	_limit_until_ms = -1
	_pouring = false
	_pour_end_ms = -1
	_twist = false
	_tap = 0
	_last_touch_ms = _now()
	kind = KIND_NONE
	keys = []
	args = {}


## Any touch on the screen (UI or 3D): the hint goes, and the 8 s word return restarts.
func touch() -> void:
	_last_touch_ms = _now()


## The draft changed: the routine and "Last time" notes go.
func changed() -> void:
	_changed = true


func pour_started() -> void:
	_pouring = true
	_tap = 0


func pour_ended() -> void:
	if _pouring:
		_pouring = false
		_pour_end_ms = _now()


func is_pouring() -> bool:
	return _pouring


## A limit was reached (JarDraft.LIMIT_FULL or LIMIT_SCRAPE).
func limit(which: StringName) -> void:
	if not LIMIT_KEYS.has(which):
		return
	_limit = which
	_limit_until_ms = _now() + int(LIMIT_S * 1000.0)


## The lid's twist (or the close) started: the words show for whatever is in the jar.
func twist() -> void:
	_twist = true


## A tap on the words: the next _TAP line, then the words again. False when no words show (nothing to explain).
func tap_words(draft: JarDraft) -> bool:
	var words: Array[StringName] = _words(draft)
	if words.is_empty() or not _words_show(draft):
		return false
	_tap = _tap + 1 if _tap < words.size() else 0
	return true


## True while the slot is a button (a usual-range word or its _TAP line shows).
func is_tappable() -> bool:
	return kind == KIND_WORDS or kind == KIND_TAP


## What shows now: sets `kind`, `keys` and `args` and returns `keys`.
func slot(draft: JarDraft) -> Array[StringName]:
	kind = KIND_NONE
	keys = []
	args = {}
	if draft == null:
		return keys
	var now: int = _now()
	if _limit != &"" and now < _limit_until_ms:
		kind = KIND_LIMIT
		keys = [LIMIT_KEYS[_limit]]
		return keys
	_limit = &""
	var words: Array[StringName] = _words(draft)
	if not words.is_empty() and _words_show(draft):
		if _tap > 0 and now - _last_touch_ms >= int(WORDS_BACK_S * 1000.0):
			_tap = 0
		if _tap > 0 and _tap <= words.size():
			kind = KIND_TAP
			keys = [TAP_KEYS[words[_tap - 1]]]
		else:
			_tap = 0
			kind = KIND_WORDS
			for w: StringName in words:
				keys.append(WORD_KEYS[w])
		return keys
	_tap = 0
	if not _changed and routine:
		kind = KIND_ROUTINE
		keys = [ROUTINE_KEY]
		return keys
	if not _changed and not last_time_args.is_empty():
		kind = KIND_LAST_TIME
		keys = [LAST_TIME_KEY]
		args = last_time_args.duplicate()
		return keys
	if b7 or now - _last_touch_ms >= int(HINT_AFTER_S * 1000.0):
		var hint: StringName = draft.next_hint()
		if draft.hooch_state == JarDraft.HOOCH_ON_TOP and draft.lid_off:
			kind = KIND_HINT
			keys = [HOOCH_HINT_KEY]
		elif HINT_KEYS.has(hint):
			kind = KIND_HINT
			keys = [HINT_KEYS[hint]]
			args = hint_args(draft)
	return keys


## The {keep_g}, {flour_g}, {water_g} and {flour_id} of the hints and the B7 coaches: "Do it for me"'s targets,
## whole grams (ux §25.10 "Numbers"). {flour_id} names the first bag still short (JarDraft.hint_bag()).
static func hint_args(draft: JarDraft) -> Dictionary:
	var out: Dictionary = {}
	if draft == null or draft.plan == null:
		return out
	var p: FeedAction = draft.plan
	var bag: StringName = draft.hint_bag()
	out["keep_g"] = int(roundf(p.kept_g))
	out["flour_g"] = int(roundf(float(p.flour_g.get(bag, p.flour_total_g()))))
	out["water_g"] = int(roundf(p.water_g))
	out["flour_id"] = bag
	return out


func _words(draft: JarDraft) -> Array[StringName]:
	var out: Array[StringName] = []
	for n: StringName in draft.notes():
		if WORD_KEYS.has(n):
			out.append(n)
	return out


func _words_show(draft: JarDraft) -> bool:
	if _twist:
		return true
	if _pouring or not (draft.flour_total_g() > 0.0 and draft.water_g > 0.0):
		return false
	return _pour_end_ms < 0 or _now() - _pour_end_ms >= int(SETTLE_S * 1000.0)


func _now() -> int:
	return int(now_ms.call())
