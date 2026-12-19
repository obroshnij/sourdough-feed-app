class_name HandFeedQa
extends Node
## The --qa-hand-feed=<point> driver (HF-07b, HF-07c, QA-P6-39; debug builds only). Once the Session is ready and
## the screen is free it opens the counter and walks the usual feed's points in order, landing each op at once
## the way Skip does:
##   open   the counter is open, the lid on
##   pour   the lid off, starter poured out to the usual kept grams
##   flour  the usual flour in
##   blend  10 g of a second bag (the first bag that isn't the usual one)
##   water  the usual water in
##   stir   stirred
##   commit the band, then Lid on: the flow prints `QA_HAND_FEED commit ...` before Session.apply() and
##          `QA_HAND_FEED applied` after it
## At the point it prints `QA_HAND_FEED at <point> kept=%.3f <flour_id>=%.3f ... water=%.3f` (every bag in
## JarDraft.bags order) and idles there. A refused open prints `QA_HAND_FEED refused <reason_key>`. A lid that
## doesn't move within STEP_WAIT_S prints `QA_HAND_FEED stuck at <point>` and idles. Without the view's World (a
## harness), the driver answers its own lid requests on the Bus. It never seeds or erases the save (T1's flag picks
## the folder).

const READY_WAIT_S: float = 30.0
const STEP_WAIT_S: float = 10.0
const POINTS: Array[StringName] = [&"open", &"pour", &"flour", &"blend", &"water", &"stir", &"commit"]
const COMMIT: StringName = &"commit"
const BLEND_G: float = 10.0

var ui: UiRoot = null
## The point to stop at (one of POINTS).
var target: StringName = &""
## Answer Bus.lid_requested here (no World in the tree).
var answer_lid: bool = false


func run() -> void:
	if ui == null or not POINTS.has(target):
		return
	if not await _wait_until(func() -> bool: return _ready_to_feed(), READY_WAIT_S):
		print("QA_HAND_FEED refused %s" % String(GameSession.NOT_READY_KEY))
		return
	var refusal: StringName = ui.open_counter()
	var flow: HandFeedFlow = ui.hand_flow
	if refusal != &"" or not flow.is_active():
		print("QA_HAND_FEED refused %s" % String(refusal if refusal != &"" else flow.last_refusal))
		return
	flow.qa_lines = true
	var stop_at: int = POINTS.find(target)
	var plan: Array[Dictionary] = flow.draft.assist_ops()
	for i: int in range(1, stop_at + 1):
		var point: StringName = POINTS[i]
		if not flow.is_active():
			return
		if point == &"pour" and not await _lid(flow, true):
			print("QA_HAND_FEED stuck at %s" % String(point))
			return
		_land_point(flow, plan, point)
		if point == COMMIT:
			flow.lid_on()
			if answer_lid:
				await _wait_until(func() -> bool: return flow.draft == null or flow.draft.loose_g() <= 0.0, STEP_WAIT_S)
				if flow.is_active():
					_answer(&"on")
			if not await _wait_until(func() -> bool: return not flow.is_active(), STEP_WAIT_S):
				print("QA_HAND_FEED stuck at %s" % String(point))
			return
	if flow.is_active():
		print("QA_HAND_FEED at %s %s" % [String(target), HandFeedFlow.qa_grams(flow.draft)])


## The ops of one point, landed at once.
func _land_point(flow: HandFeedFlow, plan: Array[Dictionary], point: StringName) -> void:
	var d: JarDraft = flow.draft
	match point:
		&"pour":
			for s: Dictionary in plan:
				if s["op"] == JarDraft.OP_POUR_OUT or (s["op"] == JarDraft.ASSIST_STIR_TO and _before_pour(plan, s)):
					flow.land(s)
		&"flour":
			for s: Dictionary in plan:
				if s["op"] == JarDraft.OP_POUR_FLOUR:
					flow.land(s)
		&"blend":
			for id: StringName in d.bags:
				if float(d.flours_g.get(id, 0.0)) <= 0.0:
					flow.pick_bag(id)
					flow.apply_op(JarDraft.OP_POUR_FLOUR, BLEND_G)
					break
		&"water":
			for s: Dictionary in plan:
				if s["op"] == JarDraft.OP_POUR_WATER:
					flow.land(s)
		&"stir":
			for s: Dictionary in plan:
				if s["op"] == JarDraft.ASSIST_STIR_TO and not _before_pour(plan, s):
					flow.land(s)
		&"commit":
			for s: Dictionary in plan:
				if s["op"] == JarDraft.ASSIST_BAND:
					flow.land(s)


## A stir_to before the pour out (hooch stirred in) belongs to the pour point.
func _before_pour(plan: Array[Dictionary], s: Dictionary) -> bool:
	var at: int = plan.find(s)
	for i: int in range(at + 1, plan.size()):
		if plan[i]["op"] == JarDraft.OP_POUR_OUT:
			return true
	return false


## Asks the lid off (or on) and waits for it. In a harness the driver answers itself.
func _lid(flow: HandFeedFlow, off: bool) -> bool:
	var want: StringName = &"off" if off else &"on"
	if flow.lid_state == want:
		return true
	if off:
		flow.lid_off()
	if answer_lid:
		_answer(want)
	return await _wait_until(func() -> bool: return flow.lid_state == want, STEP_WAIT_S)


func _answer(state: StringName) -> void:
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null:
		bus.emit_signal(&"lid_changed", state, &"player")


func _ready_to_feed() -> bool:
	var s: GameSession = ui.session
	return s != null and s.is_booted() and not s.is_catching_up() and ui.is_idle()


func _wait_until(done: Callable, secs: float) -> bool:
	var end_ms: int = Time.get_ticks_msec() + int(secs * 1000.0)
	while not bool(done.call()):
		if Time.get_ticks_msec() > end_ms:
			return false
		await get_tree().process_frame
	return true
