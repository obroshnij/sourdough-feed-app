class_name Memorial
extends RefCounted
## A starter that was lost to mold, or retired by a start over (data-models.md §6, D-002; Phase 8 §11.5). Saved
## list, never trimmed.
## The memorial page (narrative.md §9.2 step 5, §9.3) reads these fields: MEMORIAL_TITLE {name},
## MEMORIAL_DATES from `dates_args()`, the stats, `epitaph_key()`, `cause_key()` with `cause_args()`, and
## MEMORIAL_TIP when shows_tip(). Fields added in Phase 3 are optional on load, so Phase 2 saves still load (0 for
## unknown).

var starter_id: String = ""
var name: String = ""
var born_unix: int = 0
var ended_unix: int = 0
var feeds_count: int = 0
## DiscardStarterAction.CAUSES: &"mold", or &"retired" (Phase 8 start over). Optional on load, default mold.
var cause: StringName = &"mold"
## Times it reached its peak (MEMORIAL_STAT_PEAKS).
var peaks_count: int = 0
## The tallest rise, as a ratio of the fed level such as 2.3 (MEMORIAL_STAT_BEST, shown as "2.3×").
var best_rise: float = 0.0
## Whole days since the last feed spent at 11 C or warmer before mold ({days} in MEMORIAL_CAUSE_UNFED).
## Fridge days don't count (narrative §9.3).
var unfed_days: int = 0
## Phase 4, optional on load (&""). The trait revealed before the loss (Traits.IDS), or &"" if none.
## MEMORIAL_STAT_TRAIT shows TRAIT_<ID>_NAME, and the epitaph uses MEMORIAL_EPITAPH_<ID>.
var trait_id: StringName = &""


## MEMORIAL_STAT_DAYS: whole days from adoption to the discard.
func days_together() -> int:
	@warning_ignore("integer_division")
	return maxi(ended_unix - born_unix, 0) / 86400


## narrative §9.3: the trait epitaph when a trait was revealed (P1), else MEMORIAL_EPITAPH_<1 + seed % 3>.
func epitaph_key() -> StringName:
	if trait_id != &"":
		return StringName("MEMORIAL_EPITAPH_%s" % String(trait_id).to_upper())
	return StringName("MEMORIAL_EPITAPH_%d" % (1 + posmod(StarterState.seed_of(starter_id), 3)))


## MEMORIAL_CAUSE_UNFED for mold; MEMORIAL_CAUSE_RETIRED (no args, no unfed line) for a start over.
func cause_key() -> StringName:
	return &"MEMORIAL_CAUSE_RETIRED" if cause == &"retired" else &"MEMORIAL_CAUSE_UNFED"


func cause_args() -> Dictionary:
	return {} if cause == &"retired" else {"days": unfed_days}


## MEMORIAL_TIP is the fridge tip about avoiding mold: shown only on a mold memorial (narr-p8).
func shows_tip() -> bool:
	return cause != &"retired"


## Args for MEMORIAL_DATES: Keys.format turns them into {start_date} and {end_date}.
func dates_args() -> Dictionary:
	return {"start_unix": born_unix, "end_unix": ended_unix}


func to_dict() -> Dictionary:
	return {
		"starter_id": starter_id, "name": name, "born_unix": born_unix, "ended_unix": ended_unix,
		"feeds_count": feeds_count, "cause": String(cause), "peaks_count": peaks_count, "best_rise": best_rise,
		"unfed_days": unfed_days, "trait_id": String(trait_id),
	}


static func from_dict(d: Dictionary) -> Memorial:
	var r := DictReader.new(d)
	var m := Memorial.new()
	m.starter_id = r.text("starter_id")
	m.name = r.text("name")
	m.born_unix = r.integer("born_unix")
	m.ended_unix = r.integer("ended_unix")
	m.feeds_count = r.integer("feeds_count")
	m.cause = StringName(r.text_or("cause", "mold"))
	if not DiscardStarterAction.CAUSES.has(m.cause):
		return null
	m.peaks_count = r.integer_or("peaks_count", 0)
	m.best_rise = r.num_or("best_rise", 0.0)
	m.unfed_days = r.integer_or("unfed_days", 0)
	m.trait_id = StringName(r.text_or("trait_id", ""))
	if m.trait_id != &"" and not Traits.IDS.has(m.trait_id):
		return null
	return m if r.ok else null
