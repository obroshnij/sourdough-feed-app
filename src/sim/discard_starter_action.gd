class_name DiscardStarterAction
extends GameAction
## Discard the starter (data-models.md §4, D-002; Phase 8 §11.5, architecture §18.6). Two causes:
## - &"mold" (the default): only when moldy.
## - &"retired" (Phase 8 start over, D-128, P8-OD-1): in any state except moldy and the empty jar. While moldy the
##   UI's start-over entry opens today's mold flow instead, so the safety copy always runs (rule 5). Session also
##   refuses it during the tour, before naming and mid-feed (GameSession.apply()).
## Two forms:
## - `to_empty_jar(cause)` (Phase 4, narrative §9.2 step 4): commits at "Discard". The memorial is written, the jar
##   is washed, and the jar stays empty until StartAgainAction. A kill after this relaunches to the empty jar.
## - `new(name)` (the slice's atomic form, D-047): memorial and the named new starter in one save.

const CAUSE_MOLD: StringName = &"mold"
const CAUSE_RETIRED: StringName = &"retired"
const CAUSES: Array[StringName] = [CAUSE_MOLD, CAUSE_RETIRED]

var new_name: String = ""
## True for the empty-jar form: no new starter, no name needed.
var keep_empty: bool = false
## One of CAUSES. Memorial.cause records it.
var cause: StringName = CAUSE_MOLD


func _init(name_text: String = "") -> void:
	kind = &"discard_starter"
	new_name = name_text


## The Phase 4 discard: memorial now, then an empty jar. Phase 8: `discard_cause` &"retired" is the start over.
static func to_empty_jar(discard_cause: StringName = CAUSE_MOLD) -> DiscardStarterAction:
	var a := DiscardStarterAction.new()
	a.keep_empty = true
	a.cause = discard_cause
	return a


func validate(state: StarterState, _env: EnvironmentState, _catalog: SimCatalog) -> StringName:
	match cause:
		CAUSE_MOLD:
			if state.empty or not state.moldy:
				return REASON_NOT_MOLDY
		CAUSE_RETIRED:
			if state.empty:
				return REASON_EMPTY_JAR
			if state.moldy:
				return REASON_MOLDY
		_:
			return REASON_NOT_MOLDY
	if keep_empty:
		return &""
	return &"" if valid_name(new_name) else REASON_NAME


func to_dict() -> Dictionary:
	var d: Dictionary = {"kind": "discard_starter"}
	if keep_empty:
		d["keep_empty"] = true
	else:
		d["new_name"] = new_name.strip_edges()
	if cause != CAUSE_MOLD:
		d["cause"] = String(cause)
	return d
