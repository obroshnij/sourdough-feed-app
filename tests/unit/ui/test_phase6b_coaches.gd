extends SliceUiCase
## Phase 6B, ux §23.7: the two hold coach marks, each shown once, ever (SettingsStore.hold_invite_seen and
## hold_coach_seen, D-099). The view's part (jar states) is played on the Bus. Owner: T3.

## 3 s at the tests' 5% time scale is 150 ms.
const IDLE_WAIT_S: float = 0.4

## The real view for the lift tests: World from world.tscn in a phone-sized SubViewport (the headless root
## viewport is 64 x 64), on the Bus beside the UI the way main.tscn has them.
var vp: SubViewport = null
var world: WorldView = null


func after_each() -> void:
	if vp != null:
		vp.free()
		vp = null
		world = null
	await super()


func _jar(state: StringName) -> void:
	tree.root.get_node(^"Bus").emit_signal(&"jar_hold_changed", state)
	await H.settle(tree)


## A finger down and up, by default on the jar band, where no control sits.
func _touch(at: Vector2 = Vector2.INF) -> void:
	if at == Vector2.INF:
		at = Vector2(ui.size.x * 0.5, ui.main_region().get_center().y)
	for pressed: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = at
		ev.global_position = at
		tree.root.push_input(ev)
	await H.settle(tree)


## The mark hugs its text and sits fully on screen (t2-view's windowed run: the first held mark was 1078 pt
## tall, sized from its label before the label had a width, with its text above the screen).
func _check_fit(hc: HoldCoach, top_limit: float, tag: String) -> void:
	var mark: Rect2 = hc.coach.get_global_rect()
	var need: float = hc.coach.get_combined_minimum_size().y
	check(mark.size.y <= need + 0.5, "%s: the mark is as tall as its text (%.1f, needs %.1f)" % [tag, mark.size.y, need])
	check(mark.size.y < 200.0, "%s: a few lines tall, not a wall (%.1f)" % [tag, mark.size.y])
	check(mark.position.y >= top_limit - 0.5, "%s: its top is in the free region (%.1f >= %.1f)" % [tag,
		mark.position.y, top_limit])


## World goes on the Bus before the UI boots, so it hears the UI's first jar region and jar_hold_allowed, as in
## main.tscn. It runs on real frames and the real clock: nothing is stepped by hand.
func _mount_world(device: String, state: StringName) -> void:
	var screen: Vector2 = H.device_size(device)
	world = (load("res://src/view/world.tscn") as PackedScene).instantiate() as WorldView
	world.follow_session = false
	world.screen_h_pt = screen.y
	vp = SubViewport.new()
	vp.size = Vector2i(screen)
	tree.root.add_child(vp)
	vp.add_child(world)
	world.set_visuals(StateLooks.look_for(state))


## A finger's double tap on the jar: four screen touches pushed into World's viewport at the center of its hit
## rect, 50 ms apart. They take the game's own path (OrbitCamera._unhandled_input, World's press router, the
## double tap, the lift), and the UI only hears the Bus.
func _double_tap_jar() -> void:
	var at: Vector2 = world.jar_hit_rect().get_center()
	for i: int in 2:
		for pressed: bool in [true, false]:
			var ev := InputEventScreenTouch.new()
			ev.index = 0
			ev.pressed = pressed
			ev.position = at
			vp.push_input(ev, true)
			await wait(0.05)


## Boots the UI and the real view, lifts the jar with a double tap and waits for the view to say it is held.
func _real_lift(device: String, text_scale: float) -> HoldCoach:
	_mount_world(device, &"hungry")
	await boot("hungry", device)
	if text_scale != 1.0:
		ui.set_text_scale(text_scale)
	await H.settle(tree, 3)
	check(not ui.settings.hold_coach_seen, "a fresh install: the held coach is still to come")
	check(ui.hold_allowed() and world.lift_allowed(), "the main screen lets the jar be lifted")
	await _double_tap_jar()
	var waited: float = 0.0
	while ui.jar_state != &"held" and waited < JarHold.LIFT_S + 2.0:
		await wait(0.05)
		waited += 0.05
	check(world.is_held() and ui.jar_state == &"held", "the view lifted the jar and said so on the Bus")
	var states: Array = heard(&"jar_hold_changed")
	check(states.has(&"lifting") and not states.is_empty() and states.back() == &"held",
		"lifting, then held (%s)" % str(states))
	await H.settle(tree, 3)
	return ui.hold_coach


## The real lift that found the bug (t2-view, windowed): the held mark was 280 x 1078 pt, empty over the jar,
## with its text above the screen. The label had measured itself with no width, and the mark kept that height.
func _check_real_lift_card(hc: HoldCoach, tag: String) -> void:
	check_eq(hc.shown_key, HoldCoach.HELD_KEY, "%s: the first hold shows HOLD_COACH_HELD" % tag)
	check(ui.hud.is_holding(), "%s: over the hold bar" % tag)
	var mark: Rect2 = hc.coach.get_global_rect()
	_check_fit(hc, ui.hold_region().position.y, tag)
	var bottom: float = ui.hud.bar_top() - HoldCoach.GAP - CoachMark.POINTER
	check(absf(mark.end.y - bottom) <= 0.5, "%s: it sits just above the hold bar, its pointer in the gap (%.1f, want %.1f)" % [
		tag, mark.end.y, bottom])
	check(not mark.intersects(ui.hud.action_bar.get_global_rect()), "%s: it never covers the bar" % tag)
	var text: Rect2 = hc.coach.label.get_global_rect()
	check(text.size.y > 0.0 and mark.grow(0.5).encloses(text), "%s: its text is inside it (%s in %s)" % [tag, str(text), str(mark)])
	check(Rect2(Vector2.ZERO, ui.size).encloses(mark), "%s: all of it is on the screen" % tag)


func test_a_real_lift_shows_the_held_card_at_its_text_size_above_the_bar() -> void:
	var hc: HoldCoach = await _real_lift("iphone_17e_390x844", 1.0)
	_check_real_lift_card(hc, "17e at 100%")


func test_a_real_lift_on_the_se_at_150_percent_text() -> void:
	var hc: HoldCoach = await _real_lift("iphone_se_375x667", 1.5)
	_check_real_lift_card(hc, "SE at 150%")


func _saved(flag: String) -> bool:
	var store := SettingsStore.new(session.get_settings().path)
	store.load_settings()
	return store.get(flag) as bool


func test_the_invite_shows_once_after_3_idle_seconds() -> void:
	await boot("active")
	var hc: HoldCoach = ui.hold_coach
	await wait(0.05)
	check(not hc.is_shown(), "not before 3 s of idle")
	await wait(IDLE_WAIT_S)
	check_eq(hc.shown_key, HoldCoach.INVITE_KEY, "the invite shows on an idle main screen")
	check_eq(hc.coach.label.text, tr(&"HOLD_COACH_INVITE"), "with its text")
	check(not hc.coach.skip_button.visible, "and no Skip tour")
	check(hc.spotlight.target == hc.jar_ring, "a soft ring around the jar")
	var jar: Rect2 = hc.jar_ring.get_global_rect()
	check(ui.main_region().encloses(jar), "the ring sits in the jar region")
	check(absf(jar.get_center().y - ui.main_region().get_center().y) <= ui.main_region().size.y * 0.03, "near its center, like the jar")
	var mark: Rect2 = hc.coach.get_global_rect()
	check(is_equal_approx(mark.end.y, ui.hud.bar_top() - 12.0), "the mark sits in the card slot above the bar")
	_check_fit(hc, ui.main_region().position.y, "invite")
	check(ui.settings.hold_invite_seen and _saved("hold_invite_seen"), "the flag is set and saved as it shows")
	await wait(1.0)
	check(hc.is_shown(), "it never auto-hides")
	await _touch()
	check(not hc.is_shown(), "any touch dismisses it")
	await wait(IDLE_WAIT_S * 2.0)
	check(not hc.is_shown(), "it never shows again")


## The layout matrix found this at 150% on the SE: the mark's wrapped label grew it down over the bar a frame
## after it was placed, and the press meant for Feed landed on the mark.
func test_the_invite_never_covers_the_bar_and_lets_touches_through() -> void:
	await boot("at_peak", "iphone_se_375x667")
	ui.set_text_scale(1.5)
	await H.settle(tree, 3)
	var hc: HoldCoach = ui.hold_coach
	await wait(IDLE_WAIT_S)
	check(hc.is_shown(), "the invite is up at 150% on the SE")
	await H.settle(tree, 5)
	var mark: Rect2 = hc.coach.get_global_rect()
	check(mark.end.y <= ui.hud.bar_top() - 12.0 + 0.5, "it ends 12 pt above the bar, after its label wraps (%.1f)" % mark.end.y)
	check(not mark.intersects(ui.hud.action_bar.get_global_rect()), "it never covers the bar")
	_check_fit(hc, ui.main_region().position.y, "invite at 150% on the SE")
	check_eq(hc.coach.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the mark takes no touch: a press goes on to what's under it")
	# The headless root viewport is 64 x 64, so a pushed press can't reach the bar here; the windowed layout
	# matrix taps it for real. This checks that the press dismisses the mark and the tap still opens Feed.
	await _touch(ui.hud.bar_button(&"feed").get_global_rect().get_center())
	check(not hc.is_shown(), "a press dismisses it")
	await tap_action(&"feed")
	check_eq(ui.sheets.current_id(), &"feed", "and Feed opens")


func test_the_invite_waits_for_a_quiet_screen_and_a_rising_starter() -> void:
	await boot("active")
	var hc: HoldCoach = ui.hold_coach
	for i: int in 6:
		await _touch()
		await wait(0.05)
	check(not hc.is_shown(), "touches keep resetting the 3 s")
	tree.root.get_node(^"Bus").emit_signal(&"interaction_started")
	await wait(0.1)
	check(not hc.is_shown(), "so does a camera move")
	ui.open_sheet(&"journal")
	await wait(IDLE_WAIT_S)
	check(not hc.is_shown(), "not over a sheet")
	ui.sheets.close_current()
	await wait(IDLE_WAIT_S + 0.3)
	check(hc.is_shown(), "then on the idle main screen")


func test_no_invite_for_a_starter_that_isnt_rising() -> void:
	await boot("hungry")
	await wait(IDLE_WAIT_S * 2.0)
	check(not ui.hold_coach.is_shown(), "hungry: no invite (ux §23.7: active, near_peak or at_peak)")
	check(not ui.settings.hold_invite_seen, "and the flag stays unset")


func test_no_invite_during_the_tour() -> void:
	await boot_new()
	await wait(IDLE_WAIT_S * 2.0)
	check(ui.onboarding.active, "the tour runs")
	check(not ui.hold_coach.is_shown(), "no invite during it")


func test_a_lift_drops_the_invite() -> void:
	await boot("at_peak")
	await wait(IDLE_WAIT_S)
	check(ui.hold_coach.shown_key == HoldCoach.INVITE_KEY, "the invite is up")
	await _jar(&"lifting")
	check(ui.hold_coach.shown_key != HoldCoach.INVITE_KEY, "a lift dismisses it")


func test_a_player_who_lifts_first_never_gets_the_invite() -> void:
	await boot("active")
	await _jar(&"lifting")
	check(ui.settings.hold_invite_seen and _saved("hold_invite_seen"), "they found the gesture: no invite needed")
	await _jar(&"held")
	await _touch()
	await _jar(&"setting_down")
	await _jar(&"on_counter")
	await wait(IDLE_WAIT_S * 2.0)
	check(not ui.hold_coach.is_shown(), "so it never shows")


func test_the_held_coach_shows_once() -> void:
	await boot("hungry")
	var hc: HoldCoach = ui.hold_coach
	await _jar(&"lifting")
	check(not hc.is_shown(), "not while lifting")
	await _jar(&"held")
	await wait(0.1)
	check_eq(hc.shown_key, HoldCoach.HELD_KEY, "the first hold shows HOLD_COACH_HELD")
	check_eq(hc.coach.label.text, tr(&"HOLD_COACH_HELD"), "with its text")
	check(hc.spotlight.target == ui.hud.action_bar, "a ring on the bar")
	var mark: Rect2 = hc.coach.get_global_rect()
	check(mark.end.y <= ui.hud.bar_top() - 12.0 + 0.5, "above the hold bar")
	_check_fit(hc, ui.hold_region().position.y, "held")
	check_eq(hc.coach.pointer_dir, 1, "pointing down at it")
	check(ui.settings.hold_coach_seen and _saved("hold_coach_seen"), "the flag is set and saved")
	await _touch()
	check(not hc.is_shown(), "any touch dismisses it")
	await _jar(&"setting_down")
	await _jar(&"on_counter")
	await _jar(&"lifting")
	await _jar(&"held")
	await wait(0.1)
	check(not hc.is_shown(), "the next hold: no coach")


func test_the_held_coach_goes_with_the_put_back() -> void:
	await boot("hungry")
	await _jar(&"lifting")
	await _jar(&"held")
	await wait(0.1)
	check(ui.hold_coach.is_shown(), "the held coach is up")
	await _jar(&"setting_down")
	check(not ui.hold_coach.is_shown(), "the put back dismisses it")

