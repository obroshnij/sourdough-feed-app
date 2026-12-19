class_name HandFeedFlow
extends Node
## The counter (D-115, ADR-018, ADR-020; architecture §17, ux-design §25, mechanics §16). It owns the one JarDraft,
## in memory only: nothing here is ever saved, so a kill can't apply half a feed. The commit is
## Session.apply(draft.to_action()), once, when the lid goes back on with cause player or assist (HF-15: snap and
## auto never apply). A feed adds flour; an adjust moves grams or stirs with no flour; nothing done is a quiet
## cancel.
##
## Every change, whatever made it (a gesture's Bus.feed_op, a counter button, "Do it for me", the close stir),
## goes through the draft's ops. Bus.feed_draft_changed(draft, Session.jar_draft_visuals(draft)) goes out at the
## start, at most once per frame after a change, on every lid_changed and on every Session.state_changed during
## the feed. Bus.hand_feed_ended(ending) goes out exactly once per feed.
##
## The controls rule (ux §25.5): Bus.feed_manual(true) hides the controls and stops a running assist (manual
## wins); Bus.feed_tapped or the handle shows them. No timer brings them back.
##
## Haptics (ux §25.11): the counter buttons send feed_hold (a flow starts), feed_tick (every 5 g, and a 1 g tap)
## and stir_circle; the buttons and the assists send feed_bound once per stop and stir_done when all is mixed.
## The view sends its own for gestures. No pulse at the commit (D-120): the applied feed's one moment is
## Bus.feed_moment(&"settle"), sent by UiRoot.

## The draft changed (grams, bag, lid or notes): the plate and the bar redraw.
signal changed()
## The controls were shown (true) or hidden (false).
signal controls_changed(shown: bool)
## The feed ended: `result` for applied or refused, `preview` for an applied feed.
signal ended(ending: StringName, result: ActionResult, preview: FeedPreview)
## A pour's tag (ux §25.7): op is a pour op, grams counts this pour (starter out without the hooch), hooch is
## true while only hooch has left. active false: the pour stopped (the tag lingers, then fades).
signal pour_changed(op: StringName, flour_id: StringName, grams: float, hooch: bool, active: bool)
## A tap in 3D (Bus.feed_tapped): the controls show the target's tooltip.
signal tapped(target: StringName, at: Vector2)

## The counter buttons' ids (ux §25.6) and the draft op each one runs.
const BUTTON_OPS: Dictionary[StringName, StringName] = {
	&"pour_out": JarDraft.OP_POUR_OUT, &"flour": JarDraft.OP_POUR_FLOUR, &"water": JarDraft.OP_POUR_WATER,
	&"stir": JarDraft.OP_STIR,
}
const POUR_OPS: Array[StringName] = [JarDraft.OP_POUR_OUT, JarDraft.OP_POUR_FLOUR, JarDraft.OP_POUR_WATER]
const TICK_G: float = 5.0
## "Do it for me" is tappable from 150 ms after Feed and starts when the entry ends (ux §25.6, §25.11).
const DO_IT_READY_S: float = 0.15
const ENTRY_S: float = 0.7
## The lid's assist (§23.6), and the longest wait for the view's answer before an assist goes on anyway.
const LID_ASSIST_S: float = 0.8
const LID_WAIT_MAX_S: float = 3.0
## The close stir: anything loose mixes in over 1.0 s before the lid (sourdough-scientist, ux §25.9). The audio
## check reads it by name (audio §11.5).
const CLOSE_STIR_S: float = 1.0
## "Do it for me"'s timings (ux §25.6): a fixed part, half before the grams move and half after, plus the grams at
## the op's rate.
const ASSIST_OUT_FIXED_S: float = 0.7
const ASSIST_OUT_G_S: float = 120.0
const ASSIST_POUR_FIXED_S: float = 0.9
const ASSIST_POUR_FAR_S: float = 1.1
const ASSIST_POUR_G_S: float = 80.0
const ASSIST_FAR_BAGS: Array[StringName] = [&"rye", &"spelt"]
const ASSIST_STIR_S: float = 1.8
const ASSIST_STIR_LEAD_S: float = 0.3
const ASSIST_BAND_S: float = 0.4
## A stir with nothing loose (hooch stirred in, or a stir for its own sake) still counts as a change.
const STIR_MARK: float = 0.0001

var session: GameSession = null
## The open counter's draft, or null.
var draft: JarDraft = null
## The last feed's draft as it ended (UiRoot reads its commit_kind() for the ending's toast).
var last_draft: JarDraft = null
var hold: HandHold = HandHold.new()
var notes: CounterNotes = CounterNotes.new()
## One clock (ms) for the holds, the assists and the note slot. Tests replace it, then call tick().
var now_ms: Callable = Time.get_ticks_msec:
	set(value):
		now_ms = value
		hold.now_ms = value
		notes.now_ms = value
var controls_shown: bool = true
## The reason key of the last refused start (a toast shows it), else &"".
var last_refusal: StringName = &""
var ending_count: int = 0
var last_ending: StringName = &""
var suspended: bool = false
## The lid as the view last said: &"on", &"opening", &"off" or &"closing".
var lid_state: StringName = &"on"
## B7: the hint always shows and Skip never does (ux §25.10). Onboarding sets it before the counter opens.
var tour: bool = false
## Skip shows while "Do it for me" runs, from the second feed ever and never in B7.
var skip_allowed: bool = false
## Debug builds: the QA driver's lines (QA-P6-39).
var qa_lines: bool = false
## T2's WorldView.prop_lead_s(op, flour_id) -> float: starts that prop's approach and says how long until it pours
## (0 when it's already in place). UiRoot sets it when the view has it; without it the leads are this flow's own.
var prop_lead: Callable = Callable()

var _bus: Node = null
var _dirty: bool = false
var _opened_ms: int = 0
## "Do it for me": the queue, the running step, its start and its value at the start.
var _steps: Array[Dictionary] = []
var _step: Dictionary = {}
var _step_t0: int = 0
var _step_from: float = 0.0
var _step_lead_ms: int = 0
## The close stir: running, its start and start k, and whether the lid is asked for after it (the button) or the
## view seats it (the carry).
var _closing: bool = false
var _close_t0: int = 0
var _close_from: float = 0.0
var _close_then_lid: bool = false
## Waiting for the lid to come off (a button pressed with the lid on, or the assist's open step).
var _lid_wait: bool = false
var _lid_wait_t0: int = 0
## Lid on was asked for: the commit comes with the view's lid_changed(&"on").
var _commit_wait: bool = false
## This pour's tag.
var _pour_op: StringName = &""
var _pour_flour: StringName = &""
var _pour_g: float = 0.0
var _pour_hooch: bool = false
## The press's haptics: the first flow sent, grams toward the next tick, circles toward the next circle, and a
## stop or a full mix already pulsed.
var _flow_sent: bool = false
var _tick_g: float = 0.0
var _circles: float = 0.0
var _bound_sent: bool = false
var _done_sent: bool = false
var _routine_recorded: bool = false


func _ready() -> void:
	_bus = get_node_or_null(^"/root/Bus")
	if _bus == null:
		return
	var wires: Dictionary[StringName, Callable] = {
		&"feed_op": _on_feed_op, &"feed_bag_picked": _on_bag_picked, &"feed_manual": _on_feed_manual,
		&"feed_tapped": _on_feed_tapped, &"feed_close_held": _on_close_held, &"lid_changed": _on_lid_changed,
	}
	for sig: StringName in wires:
		if _bus.has_signal(sig) and not _bus.is_connected(sig, wires[sig]):
			_bus.connect(sig, wires[sig])


func bind(s: GameSession) -> void:
	session = s
	if not s.state_changed.is_connected(_on_state_changed):
		s.state_changed.connect(_on_state_changed)


func is_active() -> bool:
	return draft != null


## Something runs on its own: "Do it for me", the close stir, a lid wait or the wait for the commit.
func is_busy() -> bool:
	return is_assisting() or _closing or _lid_wait or _commit_wait


## "Do it for me" is running: the bar and the lid button are disabled, Skip may show.
func is_assisting() -> bool:
	return not _step.is_empty() or not _steps.is_empty()


## The lid was asked for, or the close stir runs: the feed is finishing.
func is_closing() -> bool:
	return _closing or _commit_wait


## "Do it for me" can be tapped (150 ms after the counter opened, ux §25.6).
func can_do_it() -> bool:
	return is_active() and not suspended and not is_assisting() and not is_closing() \
		and _now() - _opened_ms >= _ms(DO_IT_READY_S)


# ------------------------------------------------------------------ opening
## Opens the counter: Session.begin_feed(), then begin(). Returns &"" when it opened, else the refusal's key, and
## nothing opens (last_refusal holds it).
func start() -> StringName:
	if is_active():
		return &""
	last_refusal = &""
	if session == null:
		last_refusal = GameSession.NOT_READY_KEY
		return last_refusal
	var d: JarDraft = session.begin_feed()
	if d == null:
		last_refusal = GameSession.NOT_READY_KEY
	elif d.is_refused():
		last_refusal = d.reason_key
	else:
		begin(d)
	return last_refusal


## Opens the flow on a draft the Session gave (not refused). The lid's real state goes in, and the first
## Bus.feed_draft_changed goes out here.
func begin(d: JarDraft) -> void:
	if is_active() or d == null or d.is_refused():
		return
	suspended = false
	d.lid_off = lid_state == &"off"
	if d.lid_off:
		d.was_opened = true
	draft = d
	last_draft = d
	controls_shown = true
	_opened_ms = _now()
	_routine_recorded = false
	_reset_motion()
	var history: PlayerHistory = session.get_history() if session != null else null
	skip_allowed = not tour and history != null and history.real_feeds >= 1
	notes.b7 = tour
	notes.open(_routine_due(), _last_time_args(history))
	notes.slot(d)
	_send_changed()


# ------------------------------------------------------------------ the buttons (ux §25.6)
## A counter button goes down: `op_or_button` is a button id (BUTTON_OPS) or the draft op. With the lid on it runs
## the lid-off assist first, and the hold carries on if the finger is still down. Buttons act only while the
## controls show and no assist runs.
func press(op_or_button: StringName) -> void:
	var op: StringName = BUTTON_OPS.get(op_or_button, op_or_button)
	if not _can_press() or not BUTTON_OPS.values().has(op):
		return
	notes.touch()
	_end_pour()
	hold.press(op)
	_flow_sent = false
	_tick_g = 0.0
	_circles = 0.0
	_bound_sent = false
	_done_sent = false
	if not draft.lid_off:
		_ask_lid_off()


## The button comes up. Returns true when it was a tap: Pour out and Water move 1 g, Stir one circle, and Flour
## moves nothing (its tap opens the tray, the controls' job).
func release(op_or_button: StringName) -> bool:
	var op: StringName = BUTTON_OPS.get(op_or_button, op_or_button)
	if draft == null or not hold.held or hold.op != op:
		return false
	var tap: float = hold.release()
	var was_tap: bool = hold.was_tap
	if was_tap and tap > 0.0 and draft.lid_off:
		var got: float = _apply(op, tap)
		if got > 0.0:
			_feedback(&"stir_circle" if op == JarDraft.OP_STIR else &"feed_tick")
			_check_mixed(op)
	_end_pour()
	notes.pour_ended()
	return was_tap


## Selects a bag (the tray's chips; T2's feed_bag_picked comes through here too).
func pick_bag(id: StringName) -> void:
	if draft != null and draft.pick_bag(id):
		_mark_dirty()


## The same path as Bus.feed_op (QA and tests).
func apply_op(op: StringName, amount: float) -> float:
	if draft == null or suspended:
		return 0.0
	return _apply(op, amount)


## One assist op (from JarDraft.assist_ops()) lands at once, as Skip lands it (the QA driver's points). The lid
## ops are the lid's job and do nothing here.
func land(step: Dictionary) -> void:
	if draft == null or suspended or not draft.lid_off:
		return
	_land(step)
	_end_pour()
	_mark_dirty()


## "Lid off" in the pill row: the §23.6 assist.
func lid_off() -> void:
	if draft == null or suspended or is_assisting() or lid_state != &"on":
		return
	notes.touch()
	_ask_lid_off()


## "Lid on" in the pill row: the close stir when anything is loose (1.0 s), then Bus.lid_requested(false). The
## commit comes with the view's lid_changed(&"on", &"assist").
func lid_on() -> void:
	if draft == null or suspended or is_assisting() or is_closing() or lid_state == &"on":
		return
	notes.touch()
	hold.cancel()
	_end_pour()
	notes.twist()
	if draft.loose_g() > 0.0:
		_start_close_stir(true)
	else:
		_ask_lid_on()


## ✕ or Android back: canceled, any time.
func cancel() -> void:
	if draft == null:
		return
	_end(JarDraft.ENDING_CANCELED)


## "Do it for me" (ux §25.6): the draft's assist ops from where the jar is now, toward the targets fixed at open.
## It waits for the entry to end, and a manual press stops it.
func do_it() -> void:
	if not can_do_it():
		return
	notes.touch()
	hold.cancel()
	_end_pour()
	_steps = draft.assist_ops()
	_step = {}
	_mark_dirty()


## Skip while "Do it for me" runs (from the second feed ever, never in B7): every remaining op lands at once, then
## the lid goes on and the feed commits.
func skip() -> void:
	if draft == null or suspended or not is_assisting() or not skip_allowed:
		return
	var rest: Array[Dictionary] = []
	if not _step.is_empty():
		rest.append(_step)
	rest.append_array(_steps)
	_stop_assist()
	_lid_wait = false
	_end_pour()
	for s: Dictionary in rest:
		_land(s)
	_end_pour()
	_mark_dirty()
	notes.twist()
	if lid_state == &"on":
		_commit()
	else:
		_ask_lid_on()


## The handle, or any tap in 3D: the controls come back (220 ms, the controls' job).
func show_controls() -> void:
	if draft == null or controls_shown:
		return
	controls_shown = true
	controls_changed.emit(true)


func hide_controls() -> void:
	if draft == null or not controls_shown:
		return
	controls_shown = false
	controls_changed.emit(false)


## Steps the holds, the assists and the close stir, and sends the frame's feed_draft_changed. _process calls it
## every frame; tests call it after moving now_ms.
func tick() -> void:
	if draft == null or suspended:
		return
	_check_lid_wait()
	_pull_hold()
	_step_close()
	if draft == null:
		return
	_step_assist()
	if draft == null:
		return
	notes.slot(draft)
	_record_routine()
	if _dirty:
		_send_changed()


func _process(_delta: float) -> void:
	tick()


# ------------------------------------------------------------------ the Bus and the Session
func _on_feed_op(op: StringName, amount: float) -> void:
	if draft == null or suspended:
		return
	_apply(op, amount)


func _on_bag_picked(flour_id: StringName) -> void:
	pick_bag(flour_id)


func _on_feed_manual(active: bool) -> void:
	if draft == null or suspended:
		return
	notes.touch()
	if active:
		_stop_assist()
		hold.cancel()
		hide_controls()
		notes.pour_started()
	else:
		_end_pour()
		notes.pour_ended()


func _on_feed_tapped(target: StringName, at: Vector2) -> void:
	if draft == null or suspended:
		return
	notes.touch()
	var was_shown: bool = controls_shown
	show_controls()
	# A tap while the controls show names the prop (ux §25.5); a tap that brings them back does only that.
	if was_shown:
		tapped.emit(target, at)


## The carried lid hovers at the mouth with something loose: the close stir, then the view seats the lid.
func _on_close_held() -> void:
	if draft == null or suspended or _closing:
		return
	notes.twist()
	_start_close_stir(false)


func _on_lid_changed(state: StringName, cause: StringName) -> void:
	lid_state = state
	if draft == null:
		return
	draft.lid_off = state == &"off"
	if draft.lid_off:
		draft.was_opened = true
	if state == &"closing":
		notes.twist()
	_mark_dirty()
	if state == &"on" and (cause == &"player" or cause == &"assist") and not suspended:
		# The lid's own snap or auto close never applies a feed (HF-15).
		_commit()


func _on_state_changed(snapshot: StarterSnapshot, _visuals: VisualParams) -> void:
	if draft == null or suspended:
		return
	if snapshot != null and not snapshot.can_feed:
		_end(JarDraft.ENDING_MOLD)
		return
	_mark_dirty()


## UiRoot calls this first on Session.resumed (architecture §16.5, kept for 6D): resume as it was, or end with
## mold or expired.
func on_resumed(summary: CatchUpResult) -> void:
	if draft == null:
		return
	suspended = false
	var snap: StarterSnapshot = session.get_snapshot() if session != null else null
	if snap != null and not snap.can_feed:
		_end(JarDraft.ENDING_MOLD)
	elif not JarDraft.survives_resume(summary):
		_end(JarDraft.ENDING_EXPIRED)
	else:
		_send_changed()


## The background: keep the draft (and the controls as they were), drop the press and any motion.
func suspend() -> void:
	if draft == null:
		return
	suspended = true
	hold.cancel()
	_stop_assist()
	_closing = false
	_lid_wait = false
	_end_pour()


## A desktop quit: the draft goes with the process, with no signal.
func drop() -> void:
	draft = null
	suspended = false
	_reset_motion()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			suspend()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			# D-116: a QA run behind other windows keeps its feed (Session.ignores_focus_loss()).
			if session == null or not session.ignores_focus_loss():
				suspend()
		NOTIFICATION_WM_CLOSE_REQUEST:
			drop()


# ------------------------------------------------------------------ the commit and the endings
## The one commit (ADR-018): a feed or an adjust applies once; nothing done cancels quietly.
func _commit() -> void:
	if draft == null:
		return
	_commit_wait = false
	_closing = false
	hold.cancel()
	_stop_assist()
	_end_pour()
	var kind: StringName = draft.commit_kind()
	if kind == JarDraft.COMMIT_NONE:
		_end(JarDraft.ENDING_CANCELED)
		return
	var action: FeedAction = draft.to_action()
	var preview: FeedPreview = null
	if kind == JarDraft.COMMIT_FEED and session != null:
		preview = session.preview_feed(action.copy())
	if qa_lines:
		print("QA_HAND_FEED commit " + qa_grams(draft))
	if session == null:
		_end(JarDraft.ENDING_REFUSED)
		return
	var result: ActionResult = session.apply(action)
	if result != null and result.ok:
		if qa_lines:
			print("QA_HAND_FEED applied")
		_end(JarDraft.ENDING_APPLIED, result, preview)
	else:
		_end(JarDraft.ENDING_REFUSED, result)


func _end(ending: StringName, result: ActionResult = null, preview: FeedPreview = null) -> void:
	if draft == null:
		return
	last_draft = draft
	draft = null
	suspended = false
	_reset_motion()
	controls_shown = true
	ending_count += 1
	last_ending = ending
	_bus_emit(&"hand_feed_ended", ending)
	ended.emit(ending, result, preview)


## QA-P6-39: `kept=%.3f <flour_id>=%.3f ... water=%.3f`, every bag in JarDraft.bags order (0.000 if none).
static func qa_grams(d: JarDraft) -> String:
	var parts: PackedStringArray = PackedStringArray(["kept=%.3f" % d.kept_g])
	for id: StringName in d.bags:
		parts.append("%s=%.3f" % [id, float(d.flours_g.get(id, 0.0))])
	parts.append("water=%.3f" % d.water_g)
	return " ".join(parts)


# ------------------------------------------------------------------ internals
func _can_press() -> bool:
	return draft != null and not suspended and controls_shown and not is_assisting() and not is_closing()


## Every change goes through the draft here. Returns what the draft accepted.
func _apply(op: StringName, amount: float) -> float:
	var hooch_before: bool = draft.hooch_state == JarDraft.HOOCH_ON_TOP
	var hooch_g: float = draft.hooch_g if hooch_before else 0.0
	var got: float = draft.apply_op(op, amount)
	_after_op(op, got, hooch_before, hooch_g)
	return got


## What every op shares: the note slot, the limit, the pour tag and the frame's redraw.
func _after_op(op: StringName, got: float, hooch_before: bool, hooch_g: float) -> void:
	if draft.last_limit != &"":
		notes.limit(draft.last_limit)
		_mark_dirty()
	if not got > 0.0:
		return
	if op != JarDraft.OP_BAND:
		notes.changed()
	_mark_dirty()
	if not POUR_OPS.has(op):
		return
	var flour_id: StringName = draft.bag if op == JarDraft.OP_POUR_FLOUR else &""
	if _pour_op != op or _pour_flour != flour_id:
		_end_pour()
		_pour_op = op
		_pour_flour = flour_id
		_pour_g = 0.0
		_pour_hooch = false
	if hooch_before and draft.hooch_state != JarDraft.HOOCH_ON_TOP:
		_pour_hooch = true
		_pour_g += maxf(got - hooch_g, 0.0)
	else:
		_pour_g += got
	pour_changed.emit(_pour_op, _pour_flour, _pour_g, _tag_is_hooch(), true)


func _tag_is_hooch() -> bool:
	return _pour_hooch and _pour_g < 0.5


func _end_pour() -> void:
	if _pour_op == &"":
		return
	pour_changed.emit(_pour_op, _pour_flour, _pour_g, _tag_is_hooch(), false)
	_pour_op = &""
	_pour_flour = &""
	_pour_g = 0.0
	_pour_hooch = false


## How far a held gram op is from its limit, for the ease (ux §25.8, §25.11): x the grams left, y the grams over
## which the rate eases (0: none). Flour and water ease over the last 10 g of room; a pour-out over the last 5 g
## above the scrape, once any hooch on top has gone (it pours first, as in the view).
func _limit_left(op: StringName) -> Vector2:
	match op:
		JarDraft.OP_POUR_FLOUR, JarDraft.OP_POUR_WATER:
			return Vector2(draft.room_g(), HandHold.LIMIT_EASE_G)
		JarDraft.OP_POUR_OUT:
			if draft.hooch_state != JarDraft.HOOCH_ON_TOP:
				return Vector2(draft.total_g() - SimConstants.SCRAPE_G, HandHold.SCRAPE_EASE_G)
	return Vector2(INF, 0.0)


## A held button: the grams (or circles) since the last frame, with its haptics. The lid's wait moves nothing.
## Near a limit the grams ease down (_limit_left()).
func _pull_hold() -> void:
	if not hold.held or hold.stopped or _lid_wait:
		return
	if hold.is_holding() and not hold.lead_set:
		hold.lead_set = true
		hold.lead_ms = _prop_lead_ms(hold.op, draft.bag if hold.op == JarDraft.OP_POUR_FLOUR else &"", 0.0)
	var left: Vector2 = _limit_left(hold.op)
	var amount: float = hold.pull(left.x, left.y)
	if not amount > 0.0:
		return
	if POUR_OPS.has(hold.op) and not notes.is_pouring():
		notes.pour_started()
	var got: float = _apply(hold.op, amount)
	if hold.op == JarDraft.OP_STIR:
		_circles += got
		while _circles >= 1.0:
			_circles -= 1.0
			_feedback(&"stir_circle")
		_check_mixed(hold.op)
		return
	if got > 0.0:
		if not _flow_sent:
			_flow_sent = true
			_feedback(&"feed_hold")
		_tick_g += got
		while _tick_g >= TICK_G:
			_tick_g -= TICK_G
			_feedback(&"feed_tick")
	if draft.last_limit != &"":
		hold.stop()
		_bound_once()


func _bound_once() -> void:
	if not _bound_sent:
		_bound_sent = true
		_feedback(&"feed_bound")


## stir_done once, when a button or an assist leaves nothing loose (the view sends its own for the spoon).
func _check_mixed(op: StringName) -> void:
	if _done_sent or (op != JarDraft.OP_STIR and op != JarDraft.OP_STIR_TO):
		return
	if draft.stirred and draft.loose_g() <= 0.0:
		_done_sent = true
		_feedback(&"stir_done")


func _ask_lid_off() -> void:
	_lid_wait = true
	_lid_wait_t0 = _now()
	_bus_emit(&"lid_requested", true)


func _ask_lid_on() -> void:
	_commit_wait = true
	_bus_emit(&"lid_requested", false)


## The lid came off (or the view never answered): a held button carries on with a fresh ramp.
func _check_lid_wait() -> void:
	if not _lid_wait:
		return
	if draft.lid_off or _now() - _lid_wait_t0 >= _ms(LID_WAIT_MAX_S):
		_lid_wait = false
		if hold.held:
			hold.press(hold.op)


func _start_close_stir(then_lid: bool) -> void:
	_closing = true
	_close_then_lid = then_lid
	_close_t0 = _now()
	_close_from = draft.mixed_k()
	_done_sent = false


func _step_close() -> void:
	if not _closing:
		return
	var k: float = clampf(float(_now() - _close_t0) / float(maxi(_ms(CLOSE_STIR_S), 1)), 0.0, 1.0)
	draft.stir_to(lerpf(_close_from, 1.0, k))
	_after_op(JarDraft.OP_STIR_TO, STIR_MARK, false, 0.0)
	if k >= 1.0 or draft.loose_g() <= 0.0:
		draft.stir_to(1.0)
		_closing = false
		_check_mixed(JarDraft.OP_STIR_TO)
		if _close_then_lid:
			_ask_lid_on()


## "Do it for me": one step at a time, each a lead, a ramp of its value and a tail (ux §25.6's timings).
func _step_assist() -> void:
	if _step.is_empty():
		if _steps.is_empty() or _now() - _opened_ms < _ms(ENTRY_S):
			return
		_step = _steps.pop_front()
		_step_t0 = _now()
		_step_from = _value_of(_step)
		_step_lead_ms = _step_lead(_step)
		_bound_sent = false
		_done_sent = false
		var first: StringName = _step["op"]
		if first == JarDraft.HINT_OPEN_LID:
			if lid_state == &"on":
				_ask_lid_off()
			else:
				_step = {}
			return
		if first == JarDraft.HINT_CLOSE_LID:
			_step = {}
			notes.twist()
			if lid_state == &"on":
				_commit()
			else:
				_ask_lid_on()
			return
	var op: StringName = _step["op"]
	if op == JarDraft.HINT_OPEN_LID:
		if draft.lid_off:
			_step = {}
		elif not _lid_wait:
			# The view never took the lid off (LID_WAIT_MAX_S): nothing pours with the lid on, so the run stops.
			_stop_assist()
			_mark_dirty()
		return
	var timing: Vector3 = _timing(_step, _step_from)
	var t: float = float(_now() - _step_t0)
	if t >= timing.x:
		var k: float = clampf((t - timing.x) / maxf(timing.y, 1.0), 0.0, 1.0)
		_move_to(_step, lerpf(_step_from, float(_step["to"]), k))
		if k >= 1.0:
			_end_pour()
	if t >= timing.x + timing.y + timing.z:
		_step = {}


## A step's (lead, ramp, tail) in ms from its distance. The lead is the prop's approach (T2's, else half the
## fixed part); the tail lets the prop return as the next one starts.
func _timing(s: Dictionary, from: float) -> Vector3:
	var dist: float = absf(float(s["to"]) - from)
	var lead: float = float(_step_lead_ms)
	match s["op"]:
		JarDraft.OP_POUR_OUT:
			return Vector3(lead, _ms(dist / ASSIST_OUT_G_S), _ms(ASSIST_OUT_FIXED_S * 0.5))
		JarDraft.OP_POUR_FLOUR, JarDraft.OP_POUR_WATER:
			return Vector3(lead, _ms(dist / ASSIST_POUR_G_S), _ms(_fixed_s(s) * 0.5))
		JarDraft.ASSIST_STIR_TO:
			return Vector3(lead, _ms(ASSIST_STIR_S - 2.0 * ASSIST_STIR_LEAD_S), _ms(ASSIST_STIR_LEAD_S))
		JarDraft.ASSIST_BAND:
			return Vector3(0.0, _ms(ASSIST_BAND_S), 0.0)
	return Vector3.ZERO


func _fixed_s(s: Dictionary) -> float:
	match s["op"]:
		JarDraft.OP_POUR_OUT:
			return ASSIST_OUT_FIXED_S
		JarDraft.OP_POUR_FLOUR, JarDraft.OP_POUR_WATER:
			return ASSIST_POUR_FAR_S if ASSIST_FAR_BAGS.has(s["flour_id"]) else ASSIST_POUR_FIXED_S
		JarDraft.ASSIST_STIR_TO:
			return 2.0 * ASSIST_STIR_LEAD_S
	return 0.0


## An assist step's lead: T2's approach for its prop, else half its fixed part. The band has none.
func _step_lead(s: Dictionary) -> int:
	var op: StringName = s["op"]
	if not POUR_OPS.has(op) and op != JarDraft.ASSIST_STIR_TO:
		return 0
	var lead_op: StringName = JarDraft.OP_STIR if op == JarDraft.ASSIST_STIR_TO else op
	return _prop_lead_ms(lead_op, s["flour_id"], _fixed_s(s) * 0.5)


## T2's prop_lead_s() in ms (scaled like every UI time), or `fallback_s` without the view.
func _prop_lead_ms(op: StringName, flour_id: StringName, fallback_s: float) -> int:
	if not prop_lead.is_valid():
		return _ms(fallback_s)
	# The view's own time for the prop's approach, already in real seconds: not scaled again here.
	return int(roundf(maxf(float(prop_lead.call(op, flour_id)), 0.0) * 1000.0))


## Where a step's value is now: the keep, a flour's grams, the water, the mix or the band.
func _value_of(s: Dictionary) -> float:
	match s["op"]:
		JarDraft.OP_POUR_OUT:
			return draft.kept_g
		JarDraft.OP_POUR_FLOUR:
			return float(draft.flours_g.get(s["flour_id"], 0.0))
		JarDraft.OP_POUR_WATER:
			return draft.water_g
		JarDraft.ASSIST_STIR_TO:
			return draft.mixed_k()
		JarDraft.ASSIST_BAND:
			return draft.band_k if draft.band_k >= 0.0 else float(s["to"])
	return 0.0


## Moves a step's value to `v` through the draft's exact landings (architecture §17.2).
func _move_to(s: Dictionary, v: float) -> void:
	var hooch_before: bool = draft.hooch_state == JarDraft.HOOCH_ON_TOP
	var hooch_g: float = draft.hooch_g if hooch_before else 0.0
	var got: float = 0.0
	var as_op: StringName = s["op"]
	match s["op"]:
		JarDraft.OP_POUR_OUT:
			got = draft.pour_out_to_kept(v)
		JarDraft.OP_POUR_FLOUR:
			got = draft.pour_flour_to(s["flour_id"], v)
		JarDraft.OP_POUR_WATER:
			got = draft.pour_water_to(v)
		JarDraft.ASSIST_STIR_TO:
			draft.stir_to(v)
			as_op = JarDraft.OP_STIR_TO
			got = STIR_MARK
		JarDraft.ASSIST_BAND:
			got = draft.set_band(v) + STIR_MARK
			as_op = JarDraft.OP_BAND
	_after_op(as_op, got, hooch_before, hooch_g)
	if as_op == JarDraft.OP_STIR_TO and v >= float(s["to"]):
		_check_mixed(as_op)
	if draft.last_limit != &"":
		_bound_once()


## Skip: a step lands at once.
func _land(s: Dictionary) -> void:
	var op: StringName = s["op"]
	if op == JarDraft.HINT_OPEN_LID or op == JarDraft.HINT_CLOSE_LID:
		return
	_move_to(s, float(s["to"]))


func _stop_assist() -> void:
	_steps.clear()
	_step = {}


func _reset_motion() -> void:
	hold.cancel()
	_stop_assist()
	_closing = false
	_lid_wait = false
	_commit_wait = false
	_pour_op = &""
	_pour_flour = &""
	_pour_g = 0.0
	_pour_hooch = false
	_dirty = false


## The routine note (mechanics §16.7): due at open through Session (T1), recorded once when it shows.
func _routine_due() -> bool:
	if session == null or not session.has_method(&"routine_note_due"):
		return false
	return bool(session.call(&"routine_note_due"))


func _record_routine() -> void:
	if _routine_recorded or notes.kind != CounterNotes.KIND_ROUTINE or session == null:
		return
	_routine_recorded = true
	var s: SettingsStore = session.get_settings()
	if s != null and &"routine_note_unix" in s:
		s.set(&"routine_note_unix", session.now_unix())
		session.save_settings()


## COUNTER_NOTE_LAST_TIME's args, or empty before the first feed ever (ux §25.7 row 4).
func _last_time_args(history: PlayerHistory) -> Dictionary:
	if session == null or history == null or history.last_feed.is_empty():
		return {}
	var last: FeedAction = session.last_feed_action()
	if last == null or not last.kept_g > 0.0:
		return {}
	return {"ratio_text": CounterText.ratio_of(last), "pct": CounterText.pct(last.hydration_pct())}


func _mark_dirty() -> void:
	_dirty = true


func _send_changed() -> void:
	_dirty = false
	if draft == null or suspended:
		return
	var visuals: VisualParams = session.jar_draft_visuals(draft) if session != null else VisualParams.new()
	_bus_emit2(&"feed_draft_changed", draft, visuals)
	changed.emit()


func _feedback(moment: StringName) -> void:
	_bus_emit(&"feedback", moment)


func _now() -> int:
	return int(now_ms.call())


func _ms(secs: float) -> int:
	return int(secs * UiMotion.time_scale * 1000.0)


## The Bus helpers in ui_root.gd's shape (one argument, or two), so LINT's Bus-name check can count them.
func _bus_emit(signal_name: StringName, arg: Variant) -> void:
	if _bus != null and _bus.has_signal(signal_name):
		_bus.emit_signal(signal_name, arg)


func _bus_emit2(signal_name: StringName, a: Variant, b: Variant) -> void:
	if _bus != null and _bus.has_signal(signal_name):
		_bus.emit_signal(signal_name, a, b)
