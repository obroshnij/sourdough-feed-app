class_name HandFeedFlow
extends Node
## The hand feed's steps (D-088, ADR-018; architecture §16.1 and §16.5, ux-design §24, mechanics §15). It owns
## the one FeedDraft, in memory only: nothing here is ever saved, so a kill can't apply half a feed. The commit
## is Session.apply(draft.to_action()), once, when the lid goes back on at close_lid with cause player or assist.
##
## Bus: every input (the step panel's, the view's Bus.hand_feed_input, and "Do it for me") goes through the
## draft's clamps, then Bus.hand_feed_changed(draft, Session.feed_draft_visuals(draft)) goes out in the same
## call. It also goes out at the start, on every step change and on every Session.state_changed during the feed,
## so the starter under the flour keeps breathing with the real state. Bus.hand_feed_ended(ending) goes out
## exactly once per feed. Haptics (Bus.feedback): this flow sends feed_target (the scale reaches the target from
## any source; T2 plays the scale's beep on it), feed_bound twice (a bound reached, or a tap on a waiting Next)
## and stir_done; the press on the action button also sends feed_hold, feed_tick and stir_circle, which the view
## sends for its own jar gestures.

## The draft changed (grams, step or notes): the panel redraws.
signal changed()
## The step changed (the onboarding coach follows it).
signal step_changed(step: StringName)
## A tap on a waiting Next: the panel pulses its note.
signal note_pulsed()
## The feed ended. `result` is apply()'s on applied and refused; `preview` the forecast for the applied grams.
signal ended(ending: StringName, result: ActionResult, preview: FeedPreview)

## Step -> the copy keys' middle part (HAND_STEP_<X>_TITLE, game-copy §7.3).
const STEP_KEYS: Dictionary[StringName, String] = {
	&"open_lid": "OPEN", &"hooch": "HOOCH", &"discard": "DISCARD", &"flour": "FLOUR", &"water": "WATER",
	&"stir": "STIR", &"band": "BAND", &"close_lid": "CLOSE",
}
## The steps with grams to aim for: a target, a tap of 1 g, "Do it for me" landing on target_g().
const GRAM_STEPS: Array[StringName] = [&"discard", &"flour", &"water"]
## The steps with an action button (ux §24.3: hidden on Open, Band and Close).
const ACTION_STEPS: Array[StringName] = [&"hooch", &"discard", &"flour", &"water", &"stir"]
## The steps with Next (ux §24.3: hidden on Open, Stir and Close).
const NEXT_STEPS: Array[StringName] = [&"hooch", &"discard", &"flour", &"water", &"band"]
## "Do it for me" on a gram step: the ramp's speed, held between ASSIST_MIN_S and ASSIST_MAX_S (ux §24.2).
const ASSIST_RATE_G_S: float = 60.0
const ASSIST_MIN_S: float = 0.6
const ASSIST_MAX_S: float = 2.5
## The assist holds its result this long, then goes to the next step.
const ASSIST_HOLD_S: float = 0.5
## Hooch's assist pours it all over the hold's pour time; Next after some pouring pours the rest in this.
const HOOCH_REST_S: float = 0.6
## Stir's assist fills the ring in STIR_ASSIST_S, then the SCRAPE_S scrape-down: 2.5 s in all (ux §24.2).
const STIR_ASSIST_S: float = 1.5
const SCRAPE_S: float = 1.0
const BAND_ASSIST_S: float = 0.6
## feed_tick on the action button's hold: one per this many grams (T2's jar gestures use the same).
const TICK_G: float = 5.0
## stir_circle on the action button: one per this much stir (a jar circle adds 0.25).
const STIR_CIRCLE: float = 0.25

var session: GameSession = null
## The one draft. Null when no feed is open.
var draft: FeedDraft = null
## The last feed's draft, kept after it ends (tests read it). Never saved.
var last_draft: FeedDraft = null
## Mirrors draft.step while a feed is open, else &"".
var step: StringName = &""
## The steps this feed shows, in order (Open only with the lid on, Hooch only with hooch).
var steps: Array[StringName] = []
## The action button's press.
var hold: HandHold = HandHold.new()
## The clock the assists and the waits run on, in ms (tests replace it with hold.now_ms).
var now_ms: Callable = Time.get_ticks_msec
## Bus.hand_feed_ended emits so far (HF-09, HF-15).
var ending_count: int = 0
var last_ending: StringName = &""
## APPLICATION_PAUSED or FOCUS_OUT: the draft is kept and state_changed is ignored until on_resumed().
var suspended: bool = false
## Mirrors Bus.lid_changed.
var lid_state: StringName = &"on"
## The --qa-hand-feed driver prints QA_HAND_FEED commit and applied around the commit (debug builds).
var qa_lines: bool = false
## The bound note shows from the moment the amount reaches it (limit_key()).
var bound_key: StringName = &""

var _bus: Node = null
var _prev_g: int = 0
var _prev_limit: StringName = &""
var _assisting: bool = false
var _assist_from: float = 0.0
var _assist_to: float = 0.0
var _assist_t0: int = 0
var _assist_ms: int = 0
var _assist_then: Callable = Callable()
var _advance_at_ms: int = -1
var _scraping: bool = false
var _tick_moved: float = 0.0
var _hold_sent: bool = false


func _ready() -> void:
	_bus = get_node_or_null(^"/root/Bus")
	if _bus != null and _bus.has_signal(&"hand_feed_input"):
		_bus.connect(&"hand_feed_input", _on_bus_input)
		_bus.connect(&"lid_changed", _on_lid_changed)


func bind(s: GameSession) -> void:
	session = s
	if not s.state_changed.is_connected(_on_state_changed):
		s.state_changed.connect(_on_state_changed)


func is_active() -> bool:
	return draft != null


## An assist or the wait after it (or after the scrape-down) runs: the panel's controls wait, ✕ still works.
func is_busy() -> bool:
	return _assisting or _advance_at_ms >= 0


## Starts a hand feed (tests and the QA driver; UiRoot checks first, then calls begin()). Returns &"" when it
## started, else the refusal's key (Session.begin_hand_feed()), and nothing starts.
func start(flour_id: StringName, hydration_pct: float, amount_id: StringName, plan: FeedAction,
		lid: StringName) -> StringName:
	if is_active():
		return &""
	if session == null:
		return GameSession.NOT_READY_KEY
	var d: FeedDraft = session.begin_hand_feed(flour_id, hydration_pct, amount_id)
	if d == null:
		return GameSession.NOT_READY_KEY
	if d.is_refused():
		return d.reason_key
	begin(d, plan, lid)
	return &""


## Opens the flow on a draft the Session gave (not refused). `plan` is the feed sheet's preview action: its
## grams are the targets and its hooch choice the Hooch step's plan (T1: the target can be replaced). `lid` is
## the lid's state now: Open shows only when it isn't off. The first Bus.hand_feed_changed goes out here.
func begin(d: FeedDraft, plan: FeedAction, lid: StringName) -> void:
	if is_active() or d == null:
		return
	if plan != null:
		d.target = plan.copy()
	lid_state = lid
	suspended = false
	steps = steps_for(d, lid != &"off")
	draft = d
	last_draft = d
	_enter(steps[0])
	_send_changed()


## The steps a feed shows (mechanics §15.2): Open only with the lid on, Hooch only with visible hooch.
static func steps_for(d: FeedDraft, lid_on: bool) -> Array[StringName]:
	var out: Array[StringName] = []
	for s: StringName in FeedDraft.STEPS:
		if s == FeedDraft.STEP_OPEN_LID and not lid_on:
			continue
		if s == FeedDraft.STEP_HOOCH and d.hooch_g <= 0.0:
			continue
		out.append(s)
	return out


# ------------------------------------------------------------------ what the panel shows
## The step's title, prompt and action keys.
func title_key() -> StringName:
	return StringName("HAND_STEP_%s_TITLE" % STEP_KEYS.get(step, "OPEN"))


func prompt_key() -> StringName:
	if step == FeedDraft.STEP_HOOCH and draft != null and draft.hooch_poured_g > 0.0:
		return &"HAND_STEP_HOOCH_POURING_PROMPT"
	if step == FeedDraft.STEP_DISCARD and keeps_all():
		return &"HAND_STEP_DISCARD_ALL_PROMPT"
	return StringName("HAND_STEP_%s_PROMPT" % STEP_KEYS.get(step, "OPEN"))


## The prompt's placeholders: {keep_g}, {flour_g}, {water_g} (the targets), {grams} (all of the jar).
func prompt_args() -> Dictionary:
	if draft == null:
		return {}
	return {
		"keep_g": maxi(draft.target_g(FeedDraft.STEP_DISCARD), 0),
		"flour_g": maxi(draft.target_g(FeedDraft.STEP_FLOUR), 0),
		"water_g": maxi(draft.target_g(FeedDraft.STEP_WATER), 0),
		"grams": maxi(draft.target_g(FeedDraft.STEP_DISCARD), 0),
	}


## Discard when the jar holds no more than the keep: keep all of it (narrative's DISCARD_ALL prompt).
func keeps_all() -> bool:
	return draft != null and draft.target_g(FeedDraft.STEP_DISCARD) >= roundi(draft.available_g())


func action_key() -> StringName:
	return StringName("HAND_ACTION_%s" % STEP_KEYS.get(step, "OPEN")) if ACTION_STEPS.has(step) else &""


## The target line's key, HAND_TARGET_KEEP or _ADD, or &"" on steps with no target.
func target_key() -> StringName:
	match step:
		FeedDraft.STEP_DISCARD:
			return &"HAND_TARGET_KEEP"
		FeedDraft.STEP_FLOUR, FeedDraft.STEP_WATER:
			return &"HAND_TARGET_ADD"
	return &""


func target_g() -> int:
	return draft.target_g(step) if draft != null and GRAM_STEPS.has(step) else -1


## The note slot (ux §24.3): why Next waits, then a bound reached, then a soft note, then HAND_ON_TARGET.
## &"" for none. Never a color alone: the note is the words.
func note_key() -> StringName:
	if draft == null:
		return &""
	if NEXT_STEPS.has(step):
		var wait: StringName = draft.can_advance()
		if wait != &"" and wait != FeedDraft.WAIT_STIR:
			return wait
	if bound_key != &"":
		return bound_key
	var soft: Array[StringName] = draft.notes()
	if not soft.is_empty():
		return soft[0]
	var t: int = target_g()
	if t >= 0 and draft.scale_g() == t:
		return &"HAND_ON_TARGET"
	return &""


func note_args(key: StringName) -> Dictionary:
	if draft == null:
		return {}
	var g: int = draft.bound_g(key)
	return {"grams": g} if g >= 0 else {}


## Next shows on this step (the panel greys it while it waits).
func has_next() -> bool:
	return NEXT_STEPS.has(step)


## Next waits on the draft (it stays tappable and pulses the note).
func next_waits() -> bool:
	return draft != null and has_next() and draft.can_advance() != &""


func can_go_back() -> bool:
	return draft != null and draft.back_step() != &""


## Past the target nothing can be taken back out, so "Do it for me" dims for that step (ux §24.2).
func do_it_dimmed() -> bool:
	if draft == null:
		return true
	var t: int = target_g()
	if t < 0:
		return false
	var g: int = draft.scale_g()
	return g < t if step == FeedDraft.STEP_DISCARD else g > t


## The action button's fill, 0..1: how far the step's amount is toward its end.
func action_fill() -> float:
	if draft == null:
		return 0.0
	match step:
		FeedDraft.STEP_HOOCH:
			return clampf(draft.hooch_poured_g / maxf(draft.hooch_g, 0.001), 0.0, 1.0)
		FeedDraft.STEP_STIR:
			return clampf(draft.stir, 0.0, 1.0)
		FeedDraft.STEP_DISCARD:
			var span: float = draft.available_g() - float(target_g())
			return clampf((draft.available_g() - draft.kept_g) / span, 0.0, 1.0) if span > 0.0 else 1.0
		FeedDraft.STEP_FLOUR, FeedDraft.STEP_WATER:
			var t: int = target_g()
			return clampf(float(draft.scale_g()) / float(t), 0.0, 1.0) if t > 0 else 0.0
	return 0.0


# ------------------------------------------------------------------ the player's controls
## Next (ux §24.2). A waiting Next pulses its note with two light haptics.
func next() -> void:
	if draft == null or is_busy() or not has_next():
		return
	if draft.can_advance() != &"":
		_bus_emit(&"feedback", &"feed_bound")
		_bus_emit(&"feedback", &"feed_bound")
		note_pulsed.emit()
		return
	if step == FeedDraft.STEP_HOOCH:
		if draft.hooch_poured_g > 0.0 and draft.hooch_poured_g < draft.hooch_g:
			# The sim's choice is all or nothing: Next pours off the rest on its own (ux §24.2).
			_ramp(draft.hooch_poured_g, draft.hooch_g, HOOCH_REST_S, _finish_hooch)
			return
		draft.finish_hooch()
	_advance()


## ‹ (ux §24.5): Flour to Discard while no flour is in, Water to Flour until stirring starts.
func back() -> void:
	if draft == null or is_busy():
		return
	var to: StringName = draft.back_step()
	if to == &"":
		return
	_enter(to)
	_send_changed()


## HAND_BTN_MORE_FLOUR, inline in HAND_NOTE_TOTAL_MIN: back to Flour.
func more_flour() -> void:
	if step == FeedDraft.STEP_WATER:
		back()


## ✕: ends the feed with nothing applied, no confirm (mechanics §15.5).
func cancel() -> void:
	if draft != null:
		_end(FeedDraft.ENDING_CANCELED)


## "Do it for me" (ux §24.2): lands exactly on the target, holds it 500 ms, then goes to the next step.
func do_it() -> void:
	if draft == null or is_busy():
		return
	hold.cancel()
	match step:
		FeedDraft.STEP_OPEN_LID:
			_bus_emit(&"lid_requested", true)
		FeedDraft.STEP_CLOSE_LID:
			_bus_emit(&"lid_requested", false)
		FeedDraft.STEP_HOOCH:
			var pour: bool = draft.target != null and draft.target.hooch_choice == FeedDraft.HOOCH_POUR_OFF
			if pour or draft.hooch_poured_g > 0.0:
				var secs: float = HandHold.HOOCH_POUR_S * (1.0 - draft.hooch_poured_g / maxf(draft.hooch_g, 0.001))
				_ramp(draft.hooch_poured_g, draft.hooch_g, maxf(secs, ASSIST_MIN_S), _finish_hooch)
			else:
				draft.finish_hooch()
				_send_changed()
				_advance_after(ASSIST_HOLD_S)
		FeedDraft.STEP_DISCARD, FeedDraft.STEP_FLOUR, FeedDraft.STEP_WATER:
			if do_it_dimmed():
				return
			var t: float = float(target_g())
			var now: float = _value()
			var secs: float = clampf(absf(t - now) / ASSIST_RATE_G_S, ASSIST_MIN_S, ASSIST_MAX_S)
			_ramp(now, t, secs, _advance_after.bind(ASSIST_HOLD_S))
		FeedDraft.STEP_STIR:
			_ramp(draft.stir, 1.0, STIR_ASSIST_S * (1.0 - draft.stir), Callable())
		FeedDraft.STEP_BAND:
			var from: float = draft.band_k if draft.band_k >= 0.0 else 0.0
			_ramp(from, surface_k(), BAND_ASSIST_S, _advance_after.bind(ASSIST_HOLD_S))


## The band's level at the starter's surface (T2's k): the draft's visuals' level over the jar's top level.
func surface_k() -> float:
	if session == null or draft == null:
		return 0.0
	var v: VisualParams = session.feed_draft_visuals(draft)
	return clampf(v.level_m / VisualMapper.LEVEL_M_MAX, 0.0, 1.0) if v != null else 0.0


## The action button goes down (a hold, or a tap on release).
func press_action() -> void:
	if draft == null or is_busy() or not ACTION_STEPS.has(step):
		return
	hold.press(step, draft.hooch_g)
	_tick_moved = 0.0
	_hold_sent = false


func release_action() -> void:
	if not hold.held:
		return
	var tap: float = hold.release()
	if tap > 0.0 and draft != null:
		_bus_emit(&"feedback", &"feed_tick")
		_apply_amount(step, tap)


## One frame of the press, the assist and the waits (also called by tests after moving now_ms).
func tick() -> void:
	if draft == null:
		return
	var now: int = int(now_ms.call())
	if hold.held and not suspended:
		_pull_hold()
	if _assisting:
		_step_assist(now)
	if _advance_at_ms >= 0 and now >= _advance_at_ms and draft != null:
		_advance_at_ms = -1
		_scraping = false
		_advance()


func _process(_delta: float) -> void:
	tick()


# ------------------------------------------------------------------ the Bus and the Session
func _on_bus_input(input_step: StringName, amount: float) -> void:
	if draft == null or suspended or _assisting:
		return
	_apply_amount(input_step, amount)


func _on_lid_changed(state: StringName, cause: StringName) -> void:
	lid_state = state
	if draft == null:
		return
	if step == FeedDraft.STEP_OPEN_LID and state == &"off":
		_advance()
	elif step == FeedDraft.STEP_CLOSE_LID and state == &"on" and (cause == &"player" or cause == &"assist"):
		# The lid's own snap or auto close never applies a feed (HF-15).
		_commit()


func _on_state_changed(snapshot: StarterSnapshot, _visuals: VisualParams) -> void:
	if draft == null or suspended or step == FeedDraft.STEP_DONE:
		return
	if snapshot != null and not snapshot.can_feed:
		_end(FeedDraft.ENDING_MOLD)
		return
	_send_changed()


## UiRoot calls this first on Session.resumed (architecture §16.5): resume at the same step, or end with mold
## or expired. T2 runs the same FeedDraft.survives_resume() on the same summary.
func on_resumed(summary: CatchUpResult) -> void:
	if draft == null:
		return
	suspended = false
	var snap: StarterSnapshot = session.get_snapshot() if session != null else null
	if snap != null and not snap.can_feed:
		_end(FeedDraft.ENDING_MOLD)
	elif not FeedDraft.survives_resume(summary):
		_end(FeedDraft.ENDING_EXPIRED)
	else:
		_send_changed()


## APPLICATION_PAUSED or FOCUS_OUT: keep the draft, drop the press, ignore state_changed until resumed.
func suspend() -> void:
	if draft == null:
		return
	suspended = true
	hold.cancel()


## WM_CLOSE_REQUEST (a desktop quit): the draft is dropped with the process. No signal: nothing is left to show.
func drop() -> void:
	draft = null
	step = &""
	suspended = false
	_stop_motion()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			suspend()
		NOTIFICATION_WM_CLOSE_REQUEST:
			drop()


# ------------------------------------------------------------------ internals
## Every amount, whatever moved it, goes through the draft here. Returns what the draft accepted.
func _apply_amount(input_step: StringName, amount: float) -> float:
	if draft == null or input_step != step or step == FeedDraft.STEP_DONE:
		return 0.0
	var accepted: float = draft.apply_input(input_step, amount)
	_after_change()
	return accepted


## Haptics and notes from the change, then hand_feed_changed in the same call (T2 reads the draft right after).
func _after_change() -> void:
	var g: int = draft.scale_g()
	var t: int = target_g()
	if t >= 0 and g != _prev_g and ((_prev_g < t and g >= t) or (_prev_g > t and g <= t)):
		_bus_emit(&"feedback", &"feed_target")
	var limit: StringName = draft.limit_key()
	if limit != &"" and limit != _prev_limit:
		_bus_emit(&"feedback", &"feed_bound")
		_bus_emit(&"feedback", &"feed_bound")
	bound_key = limit
	_prev_limit = limit
	_prev_g = g
	if step == FeedDraft.STEP_STIR and draft.stir >= 1.0 and not _scraping:
		# The ring is full: the scrape-down plays (T2), then Band (ux §24.2).
		_scraping = true
		_assisting = false
		hold.cancel()
		_bus_emit(&"feedback", &"stir_done")
		_advance_at_ms = int(now_ms.call()) + _ms(SCRAPE_S)
	_send_changed()


func _pull_hold() -> void:
	var distance: float = INF
	var t: int = target_g()
	if t >= 0:
		distance = _value() - float(t) if step == FeedDraft.STEP_DISCARD else float(t) - _value()
	var amount: float = hold.pull(distance)
	if hold.is_holding() and not _hold_sent:
		_hold_sent = true
		_bus_emit(&"feedback", &"feed_hold")
	if amount <= 0.0:
		return
	var accepted: float = _apply_amount(step, amount)
	if accepted < amount - 0.0001:
		hold.stop()
	_tick_moved += accepted
	var unit: float = STIR_CIRCLE if step == FeedDraft.STEP_STIR else TICK_G
	if step != FeedDraft.STEP_HOOCH:
		while _tick_moved >= unit:
			_tick_moved -= unit
			_bus_emit(&"feedback", &"stir_circle" if step == FeedDraft.STEP_STIR else &"feed_tick")


## The step's measured value in the assist's unit: kept, flour or water grams, hooch poured, stir, band.
func _value() -> float:
	match step:
		FeedDraft.STEP_DISCARD:
			return draft.kept_g
		FeedDraft.STEP_FLOUR:
			return draft.flour_g
		FeedDraft.STEP_WATER:
			return draft.water_g
		FeedDraft.STEP_HOOCH:
			return draft.hooch_poured_g
		FeedDraft.STEP_STIR:
			return draft.stir
		FeedDraft.STEP_BAND:
			return draft.band_k
	return 0.0


func _ramp(from: float, to: float, secs: float, then: Callable) -> void:
	_assisting = true
	_assist_from = from
	_assist_to = to
	_assist_t0 = int(now_ms.call())
	_assist_ms = maxi(_ms(secs), 1)
	_assist_then = then
	_step_assist(_assist_t0)


func _step_assist(now: int) -> void:
	var p: float = clampf(float(now - _assist_t0) / float(_assist_ms), 0.0, 1.0)
	var want: float = lerpf(_assist_from, _assist_to, p) if p < 1.0 else _assist_to
	var amount: float = want - _value()
	if step == FeedDraft.STEP_DISCARD:
		amount = -amount
	if step == FeedDraft.STEP_BAND:
		amount = want
	if absf(amount) > 0.0 or step == FeedDraft.STEP_BAND:
		_apply_amount(step, amount)
	if p >= 1.0 and _assisting and draft != null:
		_assisting = false
		var then: Callable = _assist_then
		_assist_then = Callable()
		if then.is_valid():
			then.call()


func _finish_hooch() -> void:
	if draft == null:
		return
	draft.finish_hooch()
	_send_changed()
	_advance_after(ASSIST_HOLD_S)


func _advance_after(secs: float) -> void:
	_advance_at_ms = int(now_ms.call()) + _ms(secs)


## To the next shown step. close_lid has none: the lid's close commits.
func _advance() -> void:
	if draft == null:
		return
	var i: int = steps.find(step)
	if i < 0 or i + 1 >= steps.size():
		return
	_enter(steps[i + 1])
	_send_changed()


func _enter(s: StringName) -> void:
	_stop_motion()
	step = s
	draft.step = s
	_prev_g = draft.scale_g()
	_prev_limit = draft.limit_key()
	bound_key = &""
	step_changed.emit(s)


func _stop_motion() -> void:
	hold.cancel()
	_assisting = false
	_assist_then = Callable()
	_advance_at_ms = -1
	_scraping = false


## The commit (architecture §16.5): leave close_lid for done, then apply once, then hand_feed_ended(applied).
func _commit() -> void:
	if draft == null or step != FeedDraft.STEP_CLOSE_LID:
		return
	_enter(FeedDraft.STEP_DONE)
	var action: FeedAction = draft.to_action()
	var preview: FeedPreview = session.preview_feed(action.copy())
	if qa_lines:
		print("QA_HAND_FEED commit kept=%d flour=%d water=%d" % [roundi(action.kept_g),
			roundi(action.flour_total_g()), roundi(action.water_g)])
	var result: ActionResult = session.apply(action)
	if qa_lines and result.ok:
		print("QA_HAND_FEED applied")
	if result.ok:
		_end(FeedDraft.ENDING_APPLIED, result, preview)
	else:
		_end(FeedDraft.ENDING_REFUSED, result)


func _end(ending: StringName, result: ActionResult = null, preview: FeedPreview = null) -> void:
	if draft == null:
		return
	draft = null
	step = &""
	suspended = false
	bound_key = &""
	_stop_motion()
	ending_count += 1
	last_ending = ending
	_bus_emit(&"hand_feed_ended", ending)
	ended.emit(ending, result, preview)


func _send_changed() -> void:
	if draft == null or suspended or step == FeedDraft.STEP_DONE:
		return
	var visuals: VisualParams = session.feed_draft_visuals(draft) if session != null else VisualParams.new()
	_bus_emit2(&"hand_feed_changed", draft, visuals)
	changed.emit()


func _ms(secs: float) -> int:
	return int(secs * UiMotion.time_scale * 1000.0)


func _bus_emit(signal_name: StringName, arg: Variant) -> void:
	if _bus != null and _bus.has_signal(signal_name):
		_bus.emit_signal(signal_name, arg)


func _bus_emit2(signal_name: StringName, a: Variant, b: Variant) -> void:
	if _bus != null and _bus.has_signal(signal_name):
		_bus.emit_signal(signal_name, a, b)
