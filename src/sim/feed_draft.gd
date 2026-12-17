class_name FeedDraft
extends RefCounted
## A hand feed in progress (D-088, D-094; data-models §4.2, architecture §16.2). Pure, and never saved: T3's
## HandFeedFlow holds the one instance in memory, so a kill can't apply half a feed (ADR-018). The commit is
## Session.apply(draft.to_action()), once, when the lid goes back on.
##
## Grams. The draft holds the measured grams as floats, so a hold's small steps add up. The scale shows whole
## grams (scale_g()), and to_action() hands the sim exactly those whole grams. Every bound the draft applies is in
## whole grams, inside FeedBounds.cap()'s, so a draft's action is always a fixed point of cap() and passes
## FeedBounds.check() (the flour top is (200 - kept) / 2 rounded down: 97 g at a 5 g keep, mechanics §15.4).
##
## Inputs. Bus.hand_feed_input(step, amount) goes through apply_input(), which says what each step's amount
## means. Setters clamp and return what they accepted, so T3 answers with Bus.hand_feed_changed.
##
## Back rules (mechanics §15.5, ux §24.5). Discard stays open until flour goes in. Flour and water are add-only,
## and the player may move between them until stirring starts. After that the grams are locked. back_step() says
## where ‹ goes. The step order and Next are T3's (HandFeedFlow); can_advance() says what Next waits for.

# --- steps (mechanics §15.2). `step` is one of STEPS; T3 sets it. STEP_DONE is the flow's end, set before apply().
const STEP_OPEN_LID: StringName = &"open_lid"
const STEP_HOOCH: StringName = &"hooch"
const STEP_DISCARD: StringName = &"discard"
const STEP_FLOUR: StringName = &"flour"
const STEP_WATER: StringName = &"water"
const STEP_STIR: StringName = &"stir"
const STEP_BAND: StringName = &"band"
const STEP_CLOSE_LID: StringName = &"close_lid"
const STEP_DONE: StringName = &"done"
const STEPS: Array[StringName] = [
	STEP_OPEN_LID, STEP_HOOCH, STEP_DISCARD, STEP_FLOUR, STEP_WATER, STEP_STIR, STEP_BAND, STEP_CLOSE_LID,
]

# --- how a hand feed ends: Bus.hand_feed_ended(ending) (architecture §16.5)
const ENDING_APPLIED: StringName = &"applied"
const ENDING_CANCELED: StringName = &"canceled"
const ENDING_REFUSED: StringName = &"refused"
const ENDING_MOLD: StringName = &"mold"
const ENDING_EXPIRED: StringName = &"expired"
const ENDINGS: Array[StringName] = [ENDING_APPLIED, ENDING_CANCELED, ENDING_REFUSED, ENDING_MOLD, ENDING_EXPIRED]

## A background shorter than this (Session's catch-up span) resumes the feed; this long or longer drops it.
const RESUME_MAX_S: int = 600
## band_k when the band step was skipped.
const BAND_SKIPPED: float = -1.0
const HOOCH_POUR_OFF: StringName = &"pour_off"
const HOOCH_STIR_IN: StringName = &"stir_in"

# --- what Next waits for and the bound notes (narrative's keys, game-copy §7.3). can_advance() returns one of
# the WAIT keys; limit_key() one of the LIMIT keys; notes() NOTE_THIN and NOTE_BIG.
const NOTE_KEEP_MIN: StringName = &"HAND_NOTE_KEEP_MIN"
const NOTE_KEEP_MAX: StringName = &"HAND_NOTE_KEEP_MAX"
const NOTE_FLOUR_MIN: StringName = &"HAND_NOTE_FLOUR_MIN"
const NOTE_FLOUR_MAX: StringName = &"HAND_NOTE_FLOUR_MAX"
const NOTE_WATER_MIN: StringName = &"HAND_NOTE_WATER_MIN"
const NOTE_WATER_MAX: StringName = &"HAND_NOTE_WATER_MAX"
const NOTE_TOTAL_MIN: StringName = &"HAND_NOTE_TOTAL_MIN"
const NOTE_TOTAL_MAX: StringName = &"HAND_NOTE_TOTAL_MAX"
const NOTE_THIN: StringName = &"HAND_NOTE_THIN"
const NOTE_BIG: StringName = &"HAND_NOTE_BIG"
## Not a copy key: Next is hidden on Stir (ux §24.3), and the step goes on once `stir` reaches 1.
const WAIT_STIR: StringName = &"stir_unfinished"

## One of STEPS, or STEP_DONE.
var step: StringName = STEP_OPEN_LID
## g. mass_g when the feed began.
var jar_g: float = 0.0
## g. FeedBounds.hooch_g() when the feed began, when there was visible hooch (a Hooch step); else 0.
var hooch_g: float = 0.0
## g, 0..hooch_g. Poured off so far (pour_hooch()). Any pouring makes the choice pour_off.
var hooch_poured_g: float = 0.0
## pour_off or stir_in. stir_in until any hooch pours when there is a Hooch step; pour_off when there is none.
var hooch_choice: StringName = HOOCH_POUR_OFF
## g. The starter left in the jar: all of it until the discard.
var kept_g: float = 0.0
## g. Flour added.
var flour_g: float = 0.0
## g. Water added.
var water_g: float = 0.0
## One canonical flour per hand feed.
var flour_id: StringName = &"white_bread"
## The suggested amount, a marker on the scale. Never required. Null on a refused draft.
var target: FeedAction = null
## 0..1. Mixing progress. The sim has no mixing term.
var stir: float = 0.0
## 0..1, where the player slid the band, or BAND_SKIPPED.
var band_k: float = BAND_SKIPPED
## Set, and nothing else, when Session.begin_hand_feed() refuses: REASON_NOT_READY, MOLD_FEED_BLOCKED,
## REASON_EMPTY_JAR (or REASON_FLOUR for a flour id that isn't canonical).
var reason_key: StringName = &""


## True when a background with this catch-up span keeps the feed: not reanchored, and to_unix - from_unix under
## RESUME_MAX_S. The span is the real absence plus the 0 to 59 s the background was past its grid point, so an
## absence of 9:00 or less always resumes and 10:00 or more always drops (architecture §16.5). A clock that went
## backwards gives an empty span (hold), which resumes. T2 and T3 both call it on Session.resumed.
static func survives_resume(summary: CatchUpResult) -> bool:
	return summary != null


## True when Session.begin_hand_feed() refused this draft (reason_key is set).
func is_refused() -> bool:
	return reason_key != &""


## g. The starter in the jar before the discard: jar_g less the hooch poured off.
func available_g() -> float:
	return jar_g


## Discard: keeps `g` grams. Only down (starter can't be put back), never under the keep floor (min(5 g, the
## jar)), and only until flour goes in. Returns kept_g after the change.
func set_kept(g: float) -> float:
	return kept_g


## Flour: adds up to `g` grams, never past the flour top or the 200 g total, and not once stirring starts.
## Returns the grams added (0 or more).
func add_flour(g: float) -> float:
	return 0.0


## Water: adds up to `g` grams, never past 150% of the flour or the 200 g total, and not once stirring starts.
## Returns the grams added (0 or more).
func add_water(g: float) -> float:
	return 0.0


## Hooch: pours off up to `g` grams (the scale drops by it). Any pouring makes the choice pour_off. Returns the
## grams poured.
func pour_hooch(g: float) -> float:
	return 0.0


## Hooch's Next (mechanics §15.2): before any pouring, stir it in; once any has poured, pour off the rest.
func finish_hooch() -> void:
	pass


## Stir: adds `amount` of mixing progress, up to 1. Returns the progress added.
func add_stir(amount: float) -> float:
	return 0.0


## Band: where the player slid it, 0..1. Returns band_k.
func set_band(k: float) -> float:
	return band_k


## Bus.hand_feed_input(step, amount), clamped through the draft. amount is: grams poured in `hooch`, grams
## removed in `discard`, grams added in `flour` and `water`, progress added in `stir`, the band's level 0..1 in
## `band`. Returns what was accepted, in the same unit (for `band`, the level). Other steps accept nothing.
func apply_input(input_step: StringName, amount: float) -> float:
	return 0.0


## &"" when Next may go on from `step`, or the key of what it waits for: NOTE_KEEP_MAX (Discard, over 100 g
## kept), NOTE_FLOUR_MIN (Flour), NOTE_WATER_MIN (Water, under 50% of the flour), NOTE_TOTAL_MIN (Water, under
## 50 g in all), WAIT_STIR (Stir, until stir is 1). Open, Hooch, Band and Close never wait on the draft.
func can_advance() -> StringName:
	return &""


## The note for the bound the current step's amount sits on, or &"": NOTE_KEEP_MIN (the spoon came up empty),
## NOTE_FLOUR_MAX, NOTE_WATER_MAX, or NOTE_TOTAL_MAX when the 200 g total stops flour or water first.
func limit_key() -> StringName:
	return &""


## The {grams} of a NOTE_* key (game-copy §7.3): the bound itself, from the draft's grams. -1 for a key without
## {grams}.
func bound_g(note_key: StringName) -> int:
	return -1


## The soft notes, NOTE_THIN and NOTE_BIG, from the Water step on (ux §24.4: a reading on its way up during
## Flour isn't the feed yet). Never a block.
func notes() -> Array[StringName]:
	var out: Array[StringName] = []
	return out


## Where ‹ goes from `step`, or &"" when going back isn't allowed: Flour to Discard while no flour has gone in,
## Water to Flour until stirring starts (ux §24.5).
func back_step() -> StringName:
	return &""


## Whole grams on the scale at `step` (ux §24.3): the starter in the jar on Open and Hooch, the starter kept on
## Discard, flour added on Flour, water added on Water, the total on Stir, Band and Close.
func scale_g() -> int:
	return 0


## The whole-gram target of a gram step (discard, flour, water), clamped to its bounds, so "Do it for me"
## lands on it exactly: the plan's keep, or all of it when the jar holds less. -1 for other steps.
func target_g(for_step: StringName) -> int:
	return -1


## The feed to apply: the scale's whole grams, {flour_id: flour}, the hooch choice. Capped once more through
## FeedBounds.cap() against the jar the draft measured.
func to_action() -> FeedAction:
	return FeedAction.new()


func copy() -> FeedDraft:
	return FeedDraft.new()
