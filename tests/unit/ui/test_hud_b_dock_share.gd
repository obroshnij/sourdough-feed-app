extends TestCase
## Phase 8 U4 (ux §26.3, §26.4, D-128, T3a): B's dock and the top plate's Share button.
## The dock reads Smell, Inspect, Feed, Place, Journal on screen while Hud.ACTIONS keeps the canonical order; Feed
## rises above the dock as B's sticker disc on screens 700 pt and taller (rule 3; U5 keeps it in the dock on the SE
## too, under the status strip); the disc takes taps.
## Share sits left of the gear: hidden on the empty jar, before the name and in the tour, locked while moldy (a tap
## gives SHARE_REASON_MOLD), inert while the card can't be made. A typed name longer than the suggestions fits or
## shrinks in the top plate at every text size, and never pushes the plate wider or taller. U5: the name shares its
## row with Share and ⚙ (ux §26.3), so at 125% and 150% it may shrink to 85% of the 100% size.

const H := preload("res://tests/unit/ui/ui_harness.gd")
const EPS: float = 0.51
const SE: String = "iphone_se_375x667"
const E17: String = "iphone_17e_390x844"
const MAX: String = "iphone_17_pro_max_440x956"
## Typed names up to NAME_MAX_CHARS (16), wider than every suggestion: a plain one, a wide one and the widest
## letters there are.
const LONG_NAMES: Array[String] = ["Wolfgang Mozzart", "Mrs. Bubbleworth", "WWWWWWWWWWWWWWWW"]

var _tree: SceneTree = null
var _ui: UiRoot = null


func before_each() -> void:
	I18nLoader.load_all()
	UiMotion.reduce = true
	_tree = Engine.get_main_loop() as SceneTree
	await _tree.process_frame


func after_each() -> void:
	UiMotion.reduce = false
	if _ui != null:
		_ui.get_parent().queue_free()
		_ui = null
	await _tree.process_frame


# ------------------------------------------------------------------ the dock
func test_dock_reads_b_order_and_keeps_canonical_ids() -> void:
	await _mount(MAX, 1.0)
	check_eq(Hud.ACTIONS, [&"feed", &"smell", &"inspect", &"environment", &"journal"] as Array[StringName],
		"the canonical ids and order don't change (vision.md)")
	var ids: Array[StringName] = []
	for b: ActionBarButton in _ui.hud.bar_buttons():
		ids.append(b.action_id)
	check_eq(ids, Hud.ACTIONS, "bar_buttons() still lists the canonical order")
	var on_screen: Array[StringName] = []
	for c: Node in _ui.hud.action_slots.get_children():
		var b: ActionBarButton = c as ActionBarButton
		if b != null:
			on_screen.append(b.action_id)
	check_eq(on_screen, Hud.SCREEN_ORDER, "the dock's children are in B's screen order")
	var last_x: float = -1.0
	for id: StringName in Hud.SCREEN_ORDER:
		var x: float = _ui.hud.bar_button(id).get_global_rect().get_center().x
		check(x > last_x, "%s sits right of the one before it (%.1f > %.1f)" % [id, x, last_x])
		last_x = x
	var bar: Rect2 = _ui.hud.action_bar.get_global_rect()
	var feed: Rect2 = _ui.hud.bar_button(&"feed").get_global_rect()
	check_close(feed.get_center().x, bar.get_center().x, 0.0, 1.0, "Feed is the dock's center slot")


func test_raised_feed_is_the_regions_floor_and_takes_taps() -> void:
	await _mount(E17, 1.0)
	_ui.apply_snapshot(H.snapshot(&"at_peak"))
	await H.settle(_tree)
	var feed: ActionBarButton = _ui.hud.bar_button(&"feed")
	check(feed.raised, "the 17e at 100%: Feed rises above the dock")
	check_eq(feed.theme_type_variation, &"ActionBarRaised", "the raised type: no pressed plate, an Extra Bold label")
	var bar: Rect2 = _ui.hud.action_bar.get_global_rect()
	var disc: Rect2 = feed.disc_rect()
	disc.position += feed.global_position
	check_close(disc.position.y, bar.position.y - ActionBarButton.RISE, 0.0, EPS, "the disc's top is 26 pt above the dock")
	check_close(disc.size.x, ActionBarButton.DISC, 0.0, EPS, "the disc is 68 round")
	check_close(disc.get_center().x, bar.get_center().x, 0.0, 1.0, "the disc is centered on the dock")
	# U5: the status strip sits 8 pt above the disc, and the jar region ends at the strip's top.
	var strip: Rect2 = _ui.hud.status_pill.get_global_rect()
	check_close(strip.end.y, disc.position.y - Hud.STRIP_GAP, 0.0, EPS, "the strip sits 8 pt above the disc")
	check_close(_ui.jar_region().end.y, strip.position.y, 0.0, EPS, "the jar region ends at the strip's top")
	check_close(_ui.hud.bar_top(), strip.position.y, 0.0, EPS, "bar_top() is the strip's top")
	# b_home's Feed slot is bottom-aligned: its label sits at most 2 pt lower than the others, 10 pt above the slot's
	# bottom. The drop edge ends inside the label's line box but above its letters (checked on the captures).
	var line: float = _ui.hud.bar_button(&"smell").label_rect().position.y
	var lr: Rect2 = feed.label_rect()
	check(lr.position.y >= line - EPS and lr.position.y <= line + ActionBarButton.RAISED_LABEL_DROP + EPS,
		"Feed's label is on the others' line, at most 2 pt lower (%.1f, %.1f)" % [lr.position.y, line])
	check(feed.size.y - lr.end.y >= ActionBarButton.PAD_BOTTOM - EPS, "with 10 pt below it")
	# A press on the disc above the dock reaches Feed (its _has_point); one beside the disc, above the dock, doesn't.
	var got: Array[Vector2] = []
	feed.gui_input.connect(func(e: InputEvent) -> void:
		var mb: InputEventMouseButton = e as InputEventMouseButton
		if mb != null and mb.pressed:
			got.append(mb.position))
	var above: Vector2 = Vector2(disc.get_center().x, bar.position.y - ActionBarButton.RISE * 0.5)
	await _tap(above)
	check_eq(got.size(), 1, "the disc above the dock takes the press")
	check(got.size() == 1 and got[0].y < 0.0, "at a point above the slot (%s)" % [got])
	got.clear()
	await _tap(Vector2(disc.position.x - 12.0, bar.position.y - 6.0))
	check_eq(got.size(), 0, "beside the disc, above the dock, is not Feed")


func test_locked_raised_feed_explains_itself_and_presses() -> void:
	await _mount(E17, 1.0)
	_ui.apply_snapshot(H.snapshot(&"moldy"))
	await H.settle(_tree)
	var feed: ActionBarButton = _ui.hud.bar_button(&"feed")
	check(feed.raised, "still raised while locked")
	check_eq(feed.theme_type_variation, &"ActionBarRaisedLocked", "the locked raised type")
	var reasons: Array[StringName] = []
	_ui.hud.locked_pressed.connect(func(id: StringName, key: StringName) -> void:
		if id == &"feed":
			reasons.append(key))
	var rest: Vector2 = feed.disc_rest_center()
	# Motion on: the disc moves 3 pt down while pressed, and the button never scales.
	UiMotion.reduce = false
	check_close(feed.disc_center_when(true).y, rest.y + ThemeBuilder.STICKER_PRESS_MOVE, 0.0, EPS, "pressed: 3 pt down")
	feed.button_down.emit()
	await H.settle(_tree, 1)
	check_eq(feed.scale, Vector2.ONE, "the raised disc never scales")
	feed.button_up.emit()
	# Reduce motion: no move (the fill darkens instead).
	UiMotion.reduce = true
	check_close(feed.disc_center_when(true).y, rest.y, 0.0, EPS, "reduce motion: the disc stays put")
	# Headless pushed presses don't press a Button (test_hud_layout presses the same way).
	feed.pressed.emit()
	await H.settle(_tree)
	check_eq(reasons, [&"MOLD_FEED_BLOCKED"], "a tap on the disc gives the mold reason")
	check(_ui.toast.is_shown(), "in a toast")


func test_feed_sits_in_the_dock_on_short_screens() -> void:
	for device: String in [SE, "android_360x640"]:
		for scale: float in TypeScale.SCALES:
			await _mount(device, scale)
			_ui.apply_snapshot(H.snapshot(&"hungry"))
			await H.settle(_tree)
			var tag: String = "%s @%d%%" % [device, roundi(scale * 100.0)]
			check(not _ui.hud.is_feed_raised(), tag + ": in the dock on screens under 700 pt (ux §26.3 rule 3, U5)")
			var bar: Rect2 = _ui.hud.action_bar.get_global_rect()
			var under: float = bar.position.y
			if _ui.hud.status_strip.visible:
				var strip: Rect2 = _ui.hud.status_pill.get_global_rect()
				check_close(strip.end.y, bar.position.y - Hud.STRIP_GAP, 0.0, EPS, tag + ": the strip sits 8 pt above the dock")
				under = strip.position.y
			check_close(_ui.jar_region().end.y, under, 0.0, EPS, tag + ": the region ends at the strip or the dock")
			await after_each()
	# The text size changing at run time: Feed stays raised on a tall screen, the strip drops its hint (ux §26.3
	# rule 2), and the region follows the strip's top.
	await _mount(E17, 1.0)
	_ui.apply_snapshot(H.snapshot(&"hungry"))
	await H.settle(_tree)
	var bottom: float = _ui.jar_region().end.y
	var tall: float = _ui.hud.status_pill.size.y
	check(_ui.hud.hint_label.is_visible_in_tree(), "100%: the strip shows the hint")
	_ui.set_text_scale(1.25)
	await H.settle(_tree)
	check(_ui.hud.is_feed_raised(), "125%: Feed stays raised on a tall screen")
	check(not _ui.hud.hint_label.is_visible_in_tree(), "125%: the strip drops the hint")
	var short: float = _ui.hud.status_pill.size.y
	check(short < tall, "and gets shorter (%.1f < %.1f)" % [short, tall])
	check_close(_ui.jar_region().end.y, bottom + tall - short, 0.0, EPS, "the region follows the strip's top")
	_ui.set_text_scale(1.0)
	await H.settle(_tree)
	check(_ui.hud.hint_label.is_visible_in_tree(), "back at 100%: the hint is back")
	check_close(_ui.jar_region().end.y, bottom, 0.0, EPS, "and the region ends where it did")


# ------------------------------------------------------------------ Share
func test_share_sits_left_of_the_gear_and_taps() -> void:
	await _mount(SE, 1.0)
	_ui.apply_snapshot(H.snapshot(&"at_peak"))
	await H.settle(_tree)
	var share: IconButton = _ui.hud.share_button
	var gear: IconButton = _ui.hud.settings_button
	check(share.is_visible_in_tree(), "a living starter on the main screen: Share shows")
	check_eq(share.icon_id, &"ui_share", "art's ui_share icon")
	check_eq(share.accessibility_name, tr(&"SHARE_A11Y"), "named SHARE_A11Y")
	check_eq(share.get_parent(), gear.get_parent(), "in the gear's row")
	var s: Rect2 = share.get_global_rect()
	var g: Rect2 = gear.get_global_rect()
	check(s.end.x <= g.position.x + EPS, "left of the gear (%s, %s)" % [s, g])
	for r: Rect2 in [s, g]:
		check_close(r.size.x, IconButton.PLATE_SIZE, 0.0, EPS, "B's 44 pt plate button (%s)" % r)
		check_close(r.size.y, IconButton.PLATE_SIZE, 0.0, EPS, "B's 44 pt plate button (%s)" % r)
	check(_ui.hud.top_plate.get_global_rect().encloses(s), "inside the top plate")
	var shares: Array[bool] = []
	var locks: Array[StringName] = []
	_ui.hud.share_pressed.connect(func() -> void: shares.append(true))
	_ui.hud.locked_pressed.connect(func(id: StringName, _key: StringName) -> void: locks.append(id))
	share.pressed.emit()
	await H.settle(_tree)
	check_eq(shares.size(), 1, "a tap sends share_pressed once")
	check_eq(locks, [] as Array[StringName], "and no lock reason")


func test_share_is_locked_while_moldy() -> void:
	await _mount(SE, 1.0)
	_ui.apply_snapshot(H.snapshot(&"moldy"))
	await H.settle(_tree)
	var share: IconButton = _ui.hud.share_button
	check(share.is_visible_in_tree(), "moldy: Share still shows")
	check(share.locked, "locked")
	check_eq(share.theme_type_variation, &"IconButtonLocked", "dimmed")
	check(not share.disabled, "a locked Share still takes the tap, to explain itself")
	var shares: Array[bool] = []
	var reasons: Array[Array] = []
	_ui.hud.share_pressed.connect(func() -> void: shares.append(true))
	_ui.hud.locked_pressed.connect(func(id: StringName, key: StringName) -> void: reasons.append([id, key]))
	share.pressed.emit()
	await H.settle(_tree)
	check_eq(shares.size(), 0, "no share preview while moldy")
	check_eq(reasons, [[Hud.SHARE_ID, &"SHARE_REASON_MOLD"]], "the tap gives the mold reason")
	check(_ui.toast.is_shown(), "in a toast")
	check_eq(_ui.toast.label.text, tr(&"SHARE_REASON_MOLD"), "SHARE_REASON_MOLD's text")
	_ui.apply_snapshot(H.snapshot(&"at_peak"))
	await H.settle(_tree)
	check(not share.locked and share.theme_type_variation == &"IconButton", "fine again once the state is")


func test_share_inert_while_the_card_cant_be_made() -> void:
	await _mount(SE, 1.0)
	_ui.apply_snapshot(H.snapshot(&"active"))
	await H.settle(_tree)
	var share: IconButton = _ui.hud.share_button
	var shares: Array[bool] = []
	_ui.hud.share_pressed.connect(func() -> void: shares.append(true))
	_ui.hud.set_share_ready(false)
	await H.settle(_tree)
	check(share.is_visible_in_tree() and share.disabled, "a catch-up job: shown, dimmed")
	check(not share.locked, "with no lock badge")
	# A disabled Button takes no press: the route a finger takes. Its handler stays quiet even when called.
	_ui.hud.call(&"_on_share_pressed")
	check_eq(shares.size(), 0, "a tap does nothing")
	_ui.hud.set_share_ready(true)
	await H.settle(_tree)
	check(not share.disabled, "ready again")


func test_share_hides_on_the_empty_jar_before_the_name_and_in_the_tour() -> void:
	await _mount(SE, 1.0)
	var share: IconButton = _ui.hud.share_button
	var empty: StarterSnapshot = H.snapshot(&"at_peak")
	empty.empty_jar = true
	_ui.apply_snapshot(empty)
	await _settle_variant()
	check(not share.is_visible_in_tree(), "the empty jar: no Share (ux §26.3, the gear only)")
	check(_ui.hud.settings_button.is_visible_in_tree(), "the gear stays")
	_ui.apply_snapshot(H.snapshot(&"active", ""))
	await _settle_variant()
	check(not share.is_visible_in_tree(), "before the name: no Share")
	_ui.apply_snapshot(H.snapshot(&"active"))
	await _settle_variant()
	check(share.is_visible_in_tree(), "named: Share shows")
	_ui.hud.set_tour_allowed([&"smell"] as Array[StringName])
	check(not share.is_visible_in_tree(), "the tour: no Share")
	_ui.hud.set_tour_allowed([] as Array[StringName])
	check(share.is_visible_in_tree(), "after the tour: back")


# ------------------------------------------------------------------ a long typed name (coordinator's wave 2 ruling 2)
func test_long_typed_name_fits_or_shrinks_in_the_top_plate() -> void:
	for device: String in H.DEVICES:
		for scale: float in TypeScale.SCALES:
			await _mount(device, scale)
			var tag: String = "%s @%d%%" % [device, roundi(scale * 100.0)]
			_ui.apply_snapshot(H.snapshot(&"at_peak", "Bo"))
			await H.settle(_tree)
			var plate0: Rect2 = _ui.hud.top_plate.get_global_rect()
			for typed: String in LONG_NAMES:
				check(typed.length() <= GameAction.NAME_MAX_CHARS, "'%s' is a name the player can type" % typed)
				_ui.apply_snapshot(H.snapshot(&"at_peak", typed))
				await H.settle(_tree)
				var label: FitLabel = _ui.hud.name_label
				var plate: Rect2 = _ui.hud.top_plate.get_global_rect()
				var r: Rect2 = label.get_global_rect()
				var base: int = TypeScale.size(TypeScale.Role.NAME, scale)
				var fitted: int = label.fitted_font_size()
				var w: float = label.get_theme_font(&"font").get_string_size(typed, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x
				var fits: bool = w <= r.size.x + EPS
				var line: String = "%s '%s' at %d of %d pt: %.1f of %.1f %s" % [tag, typed, fitted, base, w, r.size.x,
					"fits" if fits else "trimmed"]
				print("    name " + line)
				check(plate.encloses(r.grow(-EPS)), line + ", inside the plate")
				check(r.size.x <= plate.size.x - 32.0 + EPS, line + ", inside the plate's padding")
				# U5: beside Share and ⚙, the floor is 85% of the 100% size at every text size (FitLabel.floor_pt).
				var floor_pt: int = ceili(TypeScale.size(TypeScale.Role.NAME, 1.0) * FitLabel.MIN_FIT)
				check_eq(label.min_fit_size(), mini(ceili(base * FitLabel.MIN_FIT), floor_pt), line + ", the floor")
				check(fitted >= label.min_fit_size(), line + ", never below the floor")
				check(fits or fitted == label.min_fit_size(), line + ", shrinks before it trims")
				check(fits or (label.clip_text and label.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS),
					line + ", trims with an ellipsis, never spills")
				check_close(plate.size.x, plate0.size.x, 0.0, EPS, line + ", the plate keeps its width")
				check_close(plate.size.y, plate0.size.y, 0.0, EPS, line + ", the plate keeps its height")
			# Plain long names fit (shrunk or not) everywhere; only W x 16 may trim.
			_ui.apply_snapshot(H.snapshot(&"at_peak", LONG_NAMES[0]))
			await H.settle(_tree)
			var lb: FitLabel = _ui.hud.name_label
			var ww: float = lb.get_theme_font(&"font").get_string_size(LONG_NAMES[0], HORIZONTAL_ALIGNMENT_LEFT, -1,
				lb.fitted_font_size()).x
			check(ww <= lb.size.x + EPS, "%s '%s' fits whole (%.1f of %.1f)" % [tag, LONG_NAMES[0], ww, lb.size.x])
			await after_each()


# ------------------------------------------------------------------ helpers
func _mount(device: String, scale: float) -> void:
	_ui = H.mount(_tree.root, device, scale)
	await H.settle(_tree)


## The variant swap runs a short fade even with reduce motion (REDUCED_SWAP_S).
func _settle_variant() -> void:
	await _tree.create_timer(Hud.REDUCED_SWAP_S + 0.25).timeout
	await H.settle(_tree)


func _mouse(at: Vector2, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = down
	ev.position = at
	ev.global_position = at
	_tree.root.push_input(ev)


func _tap(at: Vector2) -> void:
	_mouse(at, true)
	_mouse(at, false)
	await H.settle(_tree)
