extends SliceUiCase
## Phase 6B, ux §23.7: the two hold coach marks, each shown once, ever (SettingsStore.hold_invite_seen and
## hold_coach_seen, D-099). The view's part (jar states) is played on the Bus. Owner: T3.

## 3 s at the tests' 5% time scale is 150 ms.
const IDLE_WAIT_S: float = 0.4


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

