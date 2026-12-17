class_name HandFeedQa
extends Node
## The --qa-hand-feed=<step> driver (HF-07b and HF-07c, debug builds only). Once the Session is ready and the
## screen is free, it opens the feed sheet, presses By hand, then presses "Do it for me" on each step until the
## flow reaches <step>, prints `QA_HAND_FEED at <step> kept=<g> flour=<g> water=<g>` and idles there. With
## `commit` it goes on through Lid on: the flow prints `QA_HAND_FEED commit ...` just before Session.apply()
## and `QA_HAND_FEED applied` after it. A refused start prints `QA_HAND_FEED refused <reason_key>`. The lid
## steps need the view's World to answer Bus.lid_requested; a step that doesn't move within STEP_WAIT_S prints
## `QA_HAND_FEED stuck at <step>` and idles. It never seeds or erases the save (T1's flag picks the folder).

## Waits, in real seconds (the driver runs at the game's own speed).
const READY_WAIT_S: float = 30.0
const STEP_WAIT_S: float = 10.0
const COMMIT: StringName = &"commit"

var ui: UiRoot = null
## The step to stop at (one of FeedDraft.STEPS) or &"commit".
var target: StringName = &""


func run() -> void:
	if ui == null or target == &"":
		return
	if not await _wait_until(func() -> bool: return _ready_to_feed(), READY_WAIT_S):
		print("QA_HAND_FEED refused %s" % String(GameSession.NOT_READY_KEY))
		return
	ui.open_sheet(&"feed")
	if not await _wait_until(func() -> bool: return ui.feed_sheet.is_open() and not ui.feed_sheet.is_animating(),
			STEP_WAIT_S):
		print("QA_HAND_FEED stuck at sheet")
		return
	ui.feed_sheet.by_hand_button.pressed.emit()
	var flow: HandFeedFlow = ui.hand_flow
	if not flow.is_active():
		print("QA_HAND_FEED refused %s" % String(ui.feed_sheet.last_refusal))
		return
	var stop_at: int = FeedDraft.STEPS.size() if target == COMMIT else FeedDraft.STEPS.find(target)
	while flow.is_active() and FeedDraft.STEPS.find(flow.step) < stop_at:
		var was: StringName = flow.step
		if not await _wait_until(func() -> bool: return not flow.is_busy(), STEP_WAIT_S):
			break
		flow.do_it()
		if not await _wait_until(func() -> bool: return flow.step != was or not flow.is_active(), STEP_WAIT_S):
			print("QA_HAND_FEED stuck at %s" % String(was))
			return
	if flow.is_active() and target != COMMIT:
		var d: FeedDraft = flow.draft
		print("QA_HAND_FEED at %s kept=%d flour=%d water=%d" % [String(flow.step), roundi(d.kept_g),
			roundi(d.flour_g), roundi(d.water_g)])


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
