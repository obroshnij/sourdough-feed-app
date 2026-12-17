extends FeedDraft
## A FeedDraft for the UI's 6C tests: the contract's behavior (architecture §16.2) with simple fixed bounds, so
## HandFeedFlow and the step panel can be tested apart from T1's FeedBounds math. Grams clamp the way the real
## draft's do (setters return what they accepted); the numbers are this file's, not mechanics §15's.

const KEEP_MIN_G: float = 10.0
const FLOUR_MIN_G: float = 10.0
const FLOUR_MAX_G: float = 150.0
const WATER_MAX_G: float = 150.0
const TOTAL_MIN_G: float = 50.0


## A draft on `jar` grams of starter (`hooch` of it hooch) aiming at `plan`'s grams.
static func make(jar: float, plan: FeedAction, hooch: float = 0.0) -> FeedDraft:
	var d: FeedDraft = (load("res://tests/unit/ui/fake_feed_draft.gd") as GDScript).new() as FeedDraft
	d.jar_g = jar
	d.hooch_g = hooch
	d.kept_g = jar - hooch
	d.hooch_choice = FeedDraft.HOOCH_STIR_IN
	d.target = plan.copy()
	d.flour_id = plan.main_flour()
	return d


func available_g() -> float:
	return jar_g - hooch_poured_g


func set_kept(g: float) -> float:
	kept_g = clampf(g, KEEP_MIN_G, available_g())
	return kept_g


func add_flour(g: float) -> float:
	var was: float = flour_g
	flour_g = clampf(flour_g + g, 0.0, FLOUR_MAX_G)
	return flour_g - was


func add_water(g: float) -> float:
	var was: float = water_g
	water_g = clampf(water_g + g, 0.0, WATER_MAX_G)
	return water_g - was


func pour_hooch(g: float) -> float:
	var was: float = hooch_poured_g
	hooch_poured_g = clampf(hooch_poured_g + g, 0.0, hooch_g)
	if hooch_poured_g > 0.0:
		hooch_choice = FeedDraft.HOOCH_POUR_OFF
	kept_g = minf(kept_g, available_g())
	return hooch_poured_g - was


func finish_hooch() -> void:
	if hooch_poured_g > 0.0:
		hooch_poured_g = hooch_g
		hooch_choice = FeedDraft.HOOCH_POUR_OFF
	else:
		hooch_choice = FeedDraft.HOOCH_STIR_IN
	kept_g = available_g()


func add_stir(amount: float) -> float:
	var was: float = stir
	stir = clampf(stir + amount, 0.0, 1.0)
	return stir - was


func set_band(k: float) -> float:
	band_k = clampf(k, 0.0, 1.0) if k >= 0.0 else FeedDraft.BAND_SKIPPED
	return band_k


func apply_input(input_step: StringName, amount: float) -> float:
	match input_step:
		FeedDraft.STEP_HOOCH:
			return pour_hooch(amount)
		FeedDraft.STEP_DISCARD:
			var was: float = kept_g
			set_kept(kept_g - amount)
			return was - kept_g
		FeedDraft.STEP_FLOUR:
			return add_flour(amount)
		FeedDraft.STEP_WATER:
			return add_water(amount)
		FeedDraft.STEP_STIR:
			return add_stir(amount)
		FeedDraft.STEP_BAND:
			return set_band(amount)
	return 0.0


func can_advance() -> StringName:
	match step:
		FeedDraft.STEP_FLOUR:
			return FeedDraft.NOTE_FLOUR_MIN if flour_g < FLOUR_MIN_G else &""
		FeedDraft.STEP_WATER:
			if water_g < flour_g * 0.5:
				return FeedDraft.NOTE_WATER_MIN
			return FeedDraft.NOTE_TOTAL_MIN if kept_g + flour_g + water_g < TOTAL_MIN_G else &""
		FeedDraft.STEP_STIR:
			return FeedDraft.WAIT_STIR if stir < 1.0 else &""
	return &""


func limit_key() -> StringName:
	match step:
		FeedDraft.STEP_DISCARD:
			return FeedDraft.NOTE_KEEP_MIN if kept_g <= KEEP_MIN_G else &""
		FeedDraft.STEP_FLOUR:
			return FeedDraft.NOTE_FLOUR_MAX if flour_g >= FLOUR_MAX_G else &""
		FeedDraft.STEP_WATER:
			return FeedDraft.NOTE_WATER_MAX if water_g >= WATER_MAX_G else &""
	return &""


func bound_g(note_key: StringName) -> int:
	match note_key:
		FeedDraft.NOTE_KEEP_MIN:
			return roundi(KEEP_MIN_G)
		FeedDraft.NOTE_FLOUR_MIN:
			return roundi(FLOUR_MIN_G)
		FeedDraft.NOTE_WATER_MIN:
			return ceili(flour_g * 0.5)
		FeedDraft.NOTE_TOTAL_MIN:
			return roundi(TOTAL_MIN_G)
	return -1


func notes() -> Array[StringName]:
	var out: Array[StringName] = []
	return out


func back_step() -> StringName:
	if step == FeedDraft.STEP_FLOUR and flour_g <= 0.0:
		return FeedDraft.STEP_DISCARD
	if step == FeedDraft.STEP_WATER and stir <= 0.0:
		return FeedDraft.STEP_FLOUR
	return &""


func scale_g() -> int:
	match step:
		FeedDraft.STEP_OPEN_LID, FeedDraft.STEP_HOOCH:
			return roundi(jar_g - hooch_poured_g)
		FeedDraft.STEP_DISCARD:
			return roundi(kept_g)
		FeedDraft.STEP_FLOUR:
			return roundi(flour_g)
		FeedDraft.STEP_WATER:
			return roundi(water_g)
	return roundi(kept_g + flour_g + water_g)


func target_g(for_step: StringName) -> int:
	if target == null:
		return -1
	match for_step:
		FeedDraft.STEP_DISCARD:
			return roundi(minf(target.kept_g, available_g()))
		FeedDraft.STEP_FLOUR:
			return roundi(target.flour_total_g())
		FeedDraft.STEP_WATER:
			return roundi(target.water_g)
	return -1


func to_action() -> FeedAction:
	var a := FeedAction.new()
	a.kept_g = kept_g
	a.flour_g = {flour_id: flour_g}
	a.water_g = water_g
	a.hooch_choice = hooch_choice
	return a
