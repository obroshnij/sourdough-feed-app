extends Node
## QA, Phase 5 (test-plan §9.3): the layout check for one iPhone size in a Mac window, at the device's point
## size and safe areas. The simulator can't render (D-044), so every number and capture here is a
## Mac estimate, never a device result. Windowed only: the headless renderer draws nothing.
## Lives under tests/ so the iOS export leaves it out. Not a test file (no test_ prefix); the gate only
## parses it (tests/layout/test_layout_capture_parses.gd). Run all four sizes with tools/qa/layout_matrix.sh.
##
##   Godot --path . res://tests/layout/layout_capture.tscn -- --device=iphone_17_pro --out=build/qa/layout/x
##     --fixture=res://tests/unit/ui/fixtures/at_peak.json   read by Session (DevFlags), the starter shown
##     --texts=1.0,1.5                                       text sizes (TypeScale.SCALES)
##     --views=main,feed,environment,inspect,settings,journal
##     --scale=auto|1|2   window px per pt. auto = the screen's scale if the tallest window fits, else 1
##
## For each text size and view it prints one LAYOUT line, a CHECK line per failed rule, saves a PNG, and
## ends with "LAYOUT_RESULT device=... views=N failed=K". Exit 0 when K is 0, 1 otherwise, 2 on bad args.
##
## Rules (ux-design §2, §15, D-043, D-062, test-plan §9.3):
##   main view: plate top = safe top + 8; bar bottom = H - (safe bottom + 8); gutters 16; bar 72 pt;
##              jar region >= 55% of H; the jar's rims inside the region.
##   a sheet:   band above a non-full sheet >= 160 pt (Sheet.JAR_BAND) and the jar inside it.
##   both:      every fully shown button >= 44 x 44, on screen, clear of the safe areas, hit areas apart;
##              every label's text fits (one-line width, or all wrapped lines shown).
##   info line (Phase 6A, D-086, test-plan AC-38.10): on the main screen T3's `Hud.info_line` is shown,
##              on screen and clear of the safe areas, inside the top plate when it sits in it, overlaps no
##              other HUD text or button, is not squeezed below its minimum width, and its numbers are
##              exactly the snapshot's rounded temperature, age (age_days or day_number) and weight. Over a
##              sheet it never covers the sheet's panel. Read through get() and call(), so the driver still
##              parses on a tree without the line, and a missing line fails the matrix, not the gate.

const MAIN_SCENE: String = "res://src/main/main.tscn"
const SAVE_DIR: String = "user://qa_layout_saves"
const EPS: float = 0.5
## ux §8.1: a stacked tile (one a row) is at least 48 pt tall.
const STACKED_MIN: int = 48
## Equal widths in a tile row: a grid hands its leftover whole points to the first cells.
const ROW_WIDTH_TOL: float = 1.0 + EPS
const MIN_TARGET: float = 44.0
const REGION_FLOOR: float = 0.55
const RIM_SAMPLES: int = 32
## Size in pt, safe top, safe bottom (ux-design §2; sizes match the Xcode 27.2 simulator profiles).
const DEVICES: Dictionary[String, Array] = {
	"iphone_se_3": [Vector2i(375, 667), 20.0, 0.0],
	"iphone_17e": [Vector2i(390, 844), 47.0, 34.0],
	"iphone_17_pro": [Vector2i(402, 874), 62.0, 34.0],
	"iphone_17_pro_max": [Vector2i(440, 956), 62.0, 34.0],
}
## ux-design §2 "Stage budget" (T3, 5ef89e9): the jar region in pt at 100% and 150% text. Reported, not
## enforced; the 55% floor is the rule.
const UX_REGION: Dictionary[String, Vector2] = {
	"iphone_se_3": Vector2(415, 406), "iphone_17e": Vector2(531, 522), "iphone_17_pro_max": Vector2(628, 619),
}
const VIEWS: Array[String] = ["main", "feed", "environment", "inspect", "settings", "journal"]
## T3's hook names for the info line (agreed 2026-12-06): the node "InfoLine" as `Hud.info_line`, and
## `Hud.info_text()`, the line's shown text as one string.
const INFO_LINE_PROP: StringName = &"info_line"
const INFO_TEXT_METHOD: StringName = &"info_text"

var args: Dictionary[String, String] = {}
var failures: int = 0
var views_done: int = 0
var _view_failures: int = 0
## WorldView turns window pixels into pt with the screen scale, so its framing is only right when the window
## runs at the screen's scale. At 1x on a 2x screen the jar checks are skipped and the LAYOUT line says so.
var framing_valid: bool = true
var session: GameSession = null


func _ready() -> void:
	_parse_args()
	var device: String = _arg("device", "")
	if not DEVICES.has(device):
		printerr("LAYOUT_ERROR unknown --device=%s (one of %s)" % [device, ", ".join(DEVICES.keys())])
		get_tree().quit(2)
		return
	var row: Array = DEVICES[device]
	var pt: Vector2i = row[0]
	var safe := Vector2(float(row[1]), float(row[2]))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	session = get_node(^"/root/Session") as GameSession
	var clock := DebugClock.new(1.0)
	var cur_min: int = LocalDay.minute_of_day(clock.now_unix(), clock.local_utc_offset_s())
	clock.advance(float(posmod(13 * 60 - cur_min, 24 * 60) * 60))  # 13:00 local: the day palette
	session.setup(clock, SaveStore.new(SAVE_DIR), SettingsStore.new(""))
	ProjectSettings.set_setting("display/window/size/viewport_width", pt.x)
	ProjectSettings.set_setting("display/window/size/viewport_height", pt.y)
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(main)
	await main.ready
	var px_per_pt: float = _apply_window(pt)
	framing_valid = is_equal_approx(px_per_pt, DisplayServer.screen_get_scale()) \
			and DisplayServer.get_name() != "headless"
	var ui: UiRoot = main.get_node(^"UI/Root") as UiRoot
	var world: WorldView = main.get_node(^"World") as WorldView
	ui.set_insets_override(SafeInsets.make(safe.x, safe.y))
	ui.set_reduce_motion(_arg("reduce-motion", "1") == "1")
	# T3's launch cover (2490310) lifts at session_ready plus a 0.5 s reveal, or at its 3 s cap. Wait past
	# the cap so no branch measures or shoots it.
	await _settle(3.5)
	var out: String = _arg("out", "build/qa/layout")
	DirAccess.make_dir_recursive_absolute(out)
	print("LAYOUT_ENV device=%s pt=%dx%d px_per_pt=%.0f window_px=%s screen_scale=%.2f renderer=%s godot=%s (Mac estimate)" % [
		device, pt.x, pt.y, px_per_pt, str(DisplayServer.window_get_size()), DisplayServer.screen_get_scale(),
		world.renderer, Engine.get_version_info()["string"]])
	var shown: Vector2 = ui.get_global_rect().size
	if absf(shown.x - pt.x) > EPS or absf(shown.y - pt.y) > EPS:
		_fail("window", "UI is %s pt, expected %dx%d (window clamped by the screen?)" % [str(shown), pt.x, pt.y])
	for t: String in _arg("texts", "1.0,1.5").split(","):
		if _arg("set-text", "1") == "1":
			ui.set_text_scale(t.to_float())
		await _settle(0.6)
		for view: String in _arg("views", ",".join(VIEWS)).split(","):
			if not VIEWS.has(view):
				_fail("args", "unknown view %s" % view)
				continue
			if view != "main":
				await _open(ui, view, px_per_pt)
			await _settle(float(_arg("settle", "0.8")))
			# Tag by the size the driver set, and fail if the UI no longer reports it (t2-view saw lines
			# tagged t100 with a 150% layout on the Pro Max).
			var want_text: float = t.to_float()
			_measure(device, pt, safe, want_text, view, ui, world)
			await _shoot("%s/%s_t%d_%s.png" % [out, device, roundi(want_text * 100.0), view])
			if view != "main":
				ui.sheets.close_current()
				await _settle(0.5)
	print("LAYOUT_RESULT device=%s views=%d failed=%d (Mac estimate)" % [device, views_done, failures])
	# Free the game before quitting, so its tweens and sheets don't show up as resources leaked at exit.
	main.queue_free()
	for i: int in 3:
		await get_tree().process_frame
	get_tree().quit(0 if failures == 0 else 1)


## Opens a sheet the way a player does: a mouse press and release at the center of its HUD button
## (the settings gear for settings), in window pixels. --open=call uses UiRoot.open_sheet() instead.
func _open(ui: UiRoot, view: String, px_per_pt: float) -> void:
	if _arg("open", "tap") == "call":
		ui.open_sheet(StringName(view))
		return
	var target: Control = ui.hud.settings_button if view == "settings" else ui.hud.bar_button(StringName(view))
	if target == null:
		_fail(view, "no HUD button opens %s" % view)
		return
	var at: Vector2 = target.get_global_rect().get_center() * px_per_pt
	for pressed: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = at
		ev.global_position = at
		Input.parse_input_event(ev)
		await get_tree().process_frame
		await get_tree().process_frame


## Sizes the window to the device in pt. 2x when the tallest device fits the screen, else 1x (same layout in
## pt, a lower-resolution capture). Main already sized it from the project settings at the screen scale.
func _apply_window(pt: Vector2i) -> float:
	var win: Window = get_window()
	var screen: int = DisplayServer.window_get_current_screen()
	var screen_scale: float = maxf(DisplayServer.screen_get_scale(screen), 1.0)
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(screen)
	var want: String = _arg("scale", "auto")
	var s: float = 1.0
	if want == "2":
		s = 2.0
	elif want == "auto":
		# The title bar is about 28 pt; keep 40 pt spare.
		s = screen_scale if float(956) * screen_scale + 40.0 * screen_scale <= float(usable.size.y) else 1.0
	win.size = Vector2i(roundi(pt.x * s), roundi(pt.y * s))
	win.content_scale_factor = s
	win.position = usable.position + Vector2i(roundi(20.0 * screen_scale), roundi(40.0 * screen_scale))
	return s


func _measure(device: String, pt: Vector2i, safe: Vector2, text: float, view: String, ui: UiRoot,
		world: WorldView) -> void:
	_view_failures = 0
	views_done += 1
	var tag: String = "%s t%d %s" % [device, roundi(text * 100.0), view]
	if _arg("set-text", "1") == "1" and absf(ui.text_scale - text) > 0.001:
		_fail(tag, "UiRoot.text_scale reads %.2f after the driver set %.2f" % [ui.text_scale, text])
	var h: float = float(pt.y)
	var w: float = float(pt.x)
	var region: Rect2 = ui.jar_region()
	var jar: Vector2 = _jar_extent_pt(world)
	var detail: String = ""
	var scope: Node = ui.hud
	if view == "main":
		var plate: Rect2 = ui.hud.top_plate.get_global_rect()
		var bar: Rect2 = ui.hud.action_bar.get_global_rect()
		_expect(tag, "plate top", plate.position.y, safe.x + 8.0)
		_expect(tag, "bar bottom", bar.end.y, h - (safe.y + 8.0))
		_expect(tag, "plate gutter left", plate.position.x, 16.0)
		_expect(tag, "plate gutter right", w - plate.end.x, 16.0)
		_expect(tag, "bar gutter left", bar.position.x, 16.0)
		_expect(tag, "bar gutter right", w - bar.end.x, 16.0)
		_expect(tag, "bar height", bar.size.y, Hud.BAR_HEIGHT)
		var share: float = region.size.y / h
		if share < REGION_FLOOR - 0.0005:
			_fail(tag, "jar region %.1f pt is %.1f%% of %d, under the 55%% floor" % [region.size.y, share * 100.0, pt.y])
		_check_jar_inside(tag, region, jar)
		var ux: String = "n/a"
		if UX_REGION.has(device):
			var ref: Vector2 = UX_REGION[device]
			ux = "%.0f" % (ref.x if text < 1.2 else (ref.y if text > 1.4 else -1.0))
		detail = "plate=[%.1f..%.1f] bar=[%.1f..%.1f] region=[%.1f..%.1f] %.1fpt %.1f%% ux_table=%s jar=[%.1f..%.1f] center_off=%.1f" % [
			plate.position.y, plate.end.y, bar.position.y, bar.end.y, region.position.y, region.end.y,
			region.size.y, share * 100.0, ux, jar.x, jar.y, (jar.x + jar.y) * 0.5 - region.get_center().y]
		detail += " " + _check_info_line(tag, ui, Rect2(Vector2.ZERO, Vector2(w, h)), safe)
	else:
		var s: Sheet = ui.sheets.sheet(StringName(view))
		if s == null or ui.sheets.current_id() != StringName(view):
			_fail(tag, "sheet %s did not open (current: %s)" % [view, ui.sheets.current_id()])
			_line(tag, "sheet missing")
			return
		scope = s
		var kind: String = str(Sheet.Height.keys()[s.height_kind])
		var top: float = s.get_global_rect().position.y + s.open_top()
		# The panel the player sees. After the settle it must sit at open_top(), and the band the view frames
		# the jar in must end exactly there (t2-view saw a 160 pt band ending 206 pt above a sheet's top).
		var shown: float = s.panel.get_global_rect().position.y if s.panel != null else top
		if absf(shown - top) > EPS:
			_fail(tag, "the %s panel shows its top at %.1f pt, open_top() says %.1f" % [view, shown, top])
		if s.height_kind == Sheet.Height.FULL:
			detail = "sheet=%s top=%.1f band=covered" % [kind, top]
		else:
			if region.size.y < Sheet.JAR_BAND - EPS:
				_fail(tag, "jar band %.1f pt is under %.0f (D-062)" % [region.size.y, Sheet.JAR_BAND])
			if absf(region.end.y - shown) > EPS:
				_fail(tag, "the jar band ends at %.1f pt but the sheet's top is at %.1f: the view frames a stale band" % [
					region.end.y, shown])
			_check_jar_inside(tag, region, jar)
			detail = "sheet=%s top=%.1f band=[%.1f..%.1f] %.1fpt jar=[%.1f..%.1f]" % [kind, top, region.position.y,
				region.end.y, region.size.y, jar.x, jar.y]
		# The info line tucks with the HUD or stays clear of the panel; it never covers the sheet.
		var line: Control = _info_line(ui)
		if line != null and line.is_visible_in_tree() and s.panel != null \
				and line.get_global_rect().grow(-EPS).intersects(s.panel.get_global_rect()):
			_fail(tag, "the info line %s covers the %s panel %s" % [_rect(line.get_global_rect()), view,
				_rect(s.panel.get_global_rect())])
	var counts: Vector3i = _check_controls(tag, scope, Rect2(Vector2.ZERO, Vector2(w, h)), safe)
	_line(tag, "%s buttons=%d labels=%d smallest_button=%s%s" % [detail, counts.x, counts.y,
		"none" if counts.z < 0 else "%dpt" % counts.z, "" if framing_valid else " jar_checks=skipped(1x window)"])


## Returns (buttons checked, labels checked, smallest button side in pt or -1).
func _check_controls(tag: String, scope: Node, screen: Rect2, safe: Vector2) -> Vector3i:
	var buttons: Array[Control] = []
	var labels: int = 0
	var smallest: float = INF
	var safe_rect := Rect2(0.0, safe.x, screen.size.x, screen.size.y - safe.x - safe.y)
	for c: Control in _visible_controls(scope):
		var r: Rect2 = c.get_global_rect()
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		var clip: Rect2 = _clip_rect(c, r)
		var fully_shown: bool = clip.size.x >= r.size.x - EPS and clip.size.y >= r.size.y - EPS
		if c is BaseButton and fully_shown:
			buttons.append(c)
			smallest = minf(smallest, minf(r.size.x, r.size.y))
			if r.size.x < MIN_TARGET - EPS or r.size.y < MIN_TARGET - EPS:
				_fail(tag, "button %s is %.1f x %.1f, under 44 x 44" % [_name(c), r.size.x, r.size.y])
			if not safe_rect.grow(EPS).encloses(r):
				_fail(tag, "button %s %s reaches into the safe area (%s)" % [_name(c), _rect(r), _rect(safe_rect)])
		if fully_shown and not screen.grow(EPS).encloses(r):
			_fail(tag, "%s %s runs off the %dx%d screen" % [_name(c), _rect(r), int(screen.size.x), int(screen.size.y)])
		var label: Label = c as Label
		if label != null and label.text != "":
			labels += 1
			_check_label(tag, label)
		var button: Button = c as Button
		if button != null and button.text != "":
			_check_button_text(tag, button)
		var tile: ChoiceTile = c as ChoiceTile
		if tile != null and tile.title_text != "":
			labels += 1
			_check_tile(tag, tile)
	_check_tile_rows(tag, scope)
	for i: int in buttons.size():
		for j: int in range(i + 1, buttons.size()):
			if buttons[i].is_ancestor_of(buttons[j]) or buttons[j].is_ancestor_of(buttons[i]):
				continue
			var a: Rect2 = buttons[i].get_global_rect().grow(-EPS)
			var b: Rect2 = buttons[j].get_global_rect().grow(-EPS)
			if a.intersects(b):
				_fail(tag, "hit areas %s and %s overlap" % [_name(buttons[i]), _name(buttons[j])])
	return Vector3i(buttons.size(), labels, -1 if smallest == INF else floori(smallest + 0.001))


## The part of `r` left after every clipping ancestor (scroll areas). Content scrolled out of view is not a
## layout failure, so only fully shown controls get the size and screen checks.
func _clip_rect(c: Control, r: Rect2) -> Rect2:
	var out: Rect2 = r
	var p: Node = c.get_parent()
	while p != null:
		var pc: Control = p as Control
		if pc != null and pc.clip_contents:
			out = out.intersection(pc.get_global_rect())
		p = p.get_parent()
	return out


func _check_label(tag: String, label: Label) -> void:
	var font: Font = label.get_theme_font(&"font")
	var fsize: int = label.get_theme_font_size(&"font_size")
	if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
		var tw: float = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
		if tw > label.size.x + EPS:
			_fail(tag, "label %s '%s' is cut: %.1f pt of text in %.1f pt" % [_name(label), _short(label.text), tw,
				label.size.x])
	else:
		var lines: int = label.get_line_count()
		var shown: int = label.get_visible_line_count()
		if lines > shown:
			_fail(tag, "label %s '%s' shows %d of %d lines" % [_name(label), _short(label.text), shown, lines])
		# A wrapped label narrower than its longest word breaks inside words ("F e e d", one letter a line).
		var longest: float = 0.0
		for word: String in label.text.replace("\n", " ").split(" ", false):
			longest = maxf(longest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x)
		if longest > label.size.x + EPS:
			_fail(tag, "label %s '%s' breaks inside a word: longest word %.1f pt, label %.1f pt wide" % [
				_name(label), _short(label.text), longest, label.size.x])
	# Text drawn past the edge of the tile, chip or plate that holds it.
	var box: Control = _box_of(label)
	if box != null and not box.get_global_rect().grow(EPS).encloses(label.get_global_rect()):
		_fail(tag, "label %s '%s' %s spills out of %s %s" % [_name(label), _short(label.text),
			_rect(label.get_global_rect()), _name(box), _rect(box.get_global_rect())])


## The nearest button or panel around a label, the shape the player reads its text inside.
func _box_of(c: Control) -> Control:
	var p: Node = c.get_parent()
	while p != null:
		if p is BaseButton or p is PanelContainer:
			return p as Control
		if p is Sheet or p is UiRoot:
			return null
		p = p.get_parent()
	return null


func _check_button_text(tag: String, b: Button) -> void:
	var font: Font = b.get_theme_font(&"font")
	var fsize: int = b.get_theme_font_size(&"font_size")
	var box: StyleBox = b.get_theme_stylebox(&"normal")
	var tw: float = font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	var room: float = b.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT)
	if b.icon != null and b.vertical_icon_alignment != VERTICAL_ALIGNMENT_TOP:
		room -= b.get_theme_constant(&"icon_max_width") + b.get_theme_constant(&"h_separation")
	if b.autowrap_mode == TextServer.AUTOWRAP_OFF and tw > room + EPS:
		_fail(tag, "button %s text '%s' is cut: %.1f pt in %.1f pt" % [_name(b), _short(b.text), tw, room])


## ux §8.1 and §13 (9307b38): a row of choice tiles or place cards that can't fit a word changes layout
## as a whole. Every tile or card in a group has the same width (within a point of rounding), so a short
## last row keeps the column width and is never stretched (ux §13). Every row of a ChoiceTile group holds
## the same number (never 2 + 1), and stacked tiles (one a row) are at least STACKED_MIN pt tall. The
## place grid may end on a short row (ux §13: 3 cards 2 across, 5 cards 3 across).
func _check_tile_rows(tag: String, scope: Node) -> void:
	var groups: Dictionary[Node, Array] = {}
	for c: Control in _visible_controls(scope):
		var card: ChoiceButton = c as ChoiceButton
		if not (c is ChoiceTile or (card != null and card.style == ChoiceButton.Style.CARD)):
			continue
		var r: Rect2 = c.get_global_rect()
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		var parent: Node = c.get_parent()
		if not groups.has(parent):
			groups[parent] = []
		groups[parent].append(c)
	for parent: Node in groups:
		var tiles: Array = groups[parent]
		if tiles.size() < 2:
			continue
		var rows: Dictionary[int, Array] = {}
		for t: Control in tiles:
			var y: int = roundi(t.get_global_rect().position.y)
			if not rows.has(y):
				rows[y] = []
			rows[y].append(t)
		var w0: float = (tiles[0] as Control).size.x
		for t: Control in tiles:
			if absf(t.size.x - w0) > ROW_WIDTH_TOL:
				_fail(tag, "tiles of %s differ in width (%.1f and %.1f pt): a short row is stretched or a row is uneven" % [
					_name(parent), w0, t.size.x])
				break
		var counts: PackedInt32Array = PackedInt32Array()
		for y: int in rows:
			counts.append(rows[y].size())
			if not (rows[y][0] is ChoiceTile):
				continue
			if rows[y].size() == 1 and (rows[y][0] as Control).size.y < STACKED_MIN - EPS:
				_fail(tag, "stacked tile %s is %.1f pt tall, under %d" % [_name(rows[y][0] as Node),
					(rows[y][0] as Control).size.y, STACKED_MIN])
		for n: int in counts:
			if (tiles[0] is ChoiceTile) and n != counts[0]:
				_fail(tag, "%s rows hold %s tiles: every row must hold the same number" % [_name(parent),
					str(Array(counts))])
				break


## A ChoiceTile draws its own text: it must fit the tile's width (no word breaks) and its height.
func _check_tile(tag: String, tile: ChoiceTile) -> void:
	if not tile.text_fits():
		_fail(tag, "tile %s '%s' text doesn't fit its width (longest word %.1f pt, tile %.1f pt)" % [_name(tile),
			_short(tile.title_text), tile.longest_word_width(), tile.size.x])
	var need: float = tile.content_height(tile.size.x)
	if need > tile.size.y + EPS:
		_fail(tag, "tile %s '%s' needs %.1f pt of height, has %.1f: text is cut" % [_name(tile),
			_short(tile.title_text), need, tile.size.y])


func _check_jar_inside(tag: String, region: Rect2, jar: Vector2) -> void:
	if not framing_valid:
		return
	if jar.x < region.position.y - EPS or jar.y > region.end.y + EPS:
		_fail(tag, "jar [%.1f..%.1f] leaves the region [%.1f..%.1f]" % [jar.x, jar.y, region.position.y, region.end.y])


## T3's info line, or null on a tree without it.
func _info_line(ui: UiRoot) -> Control:
	return ui.hud.get(INFO_LINE_PROP) as Control


## The line's shown text: `Hud.info_text()` when T3 provides it, else the line's own Label text.
func _info_text(ui: UiRoot, line: Control) -> String:
	if ui.hud.has_method(INFO_TEXT_METHOD):
		return str(ui.hud.call(INFO_TEXT_METHOD))
	var label: Label = line as Label
	return label.text if label != null else ""


## Phase 6A (D-086, AC-38.10): the info line on the main screen. Returns the LAYOUT line's fragment.
func _check_info_line(tag: String, ui: UiRoot, screen: Rect2, safe: Vector2) -> String:
	var line: Control = _info_line(ui)
	if line == null:
		_fail(tag, "no info line on the main screen (Hud.%s, D-086)" % INFO_LINE_PROP)
		return "info=missing"
	if not line.is_visible_in_tree():
		_fail(tag, "the info line is hidden on the main screen (D-086)")
		return "info=hidden"
	var r: Rect2 = line.get_global_rect()
	var safe_rect := Rect2(0.0, safe.x, screen.size.x, screen.size.y - safe.x - safe.y)
	if not safe_rect.grow(EPS).encloses(r):
		_fail(tag, "the info line %s leaves the screen or reaches into a safe area %s" % [_rect(r), _rect(safe_rect)])
	var plate: Control = ui.hud.top_plate
	if plate.is_ancestor_of(line) and not plate.get_global_rect().grow(EPS).encloses(r):
		_fail(tag, "the info line %s spills out of the top plate %s" % [_rect(r), _rect(plate.get_global_rect())])
	var min_w: float = line.get_combined_minimum_size().x
	if min_w > r.size.x + EPS:
		_fail(tag, "the info line is %.1f pt wide, under its minimum %.1f: its parts overflow" % [r.size.x, min_w])
	# No other HUD text or button may sit on it (the plate rows, the pill, the gear, the bar).
	for c: Control in _visible_controls(ui.hud):
		if c == line or line.is_ancestor_of(c) or c.is_ancestor_of(line):
			continue
		var label: Label = c as Label
		if not (c is BaseButton or (label != null and label.text != "")):
			continue
		var cr: Rect2 = c.get_global_rect()
		if cr.size.x > 0.0 and cr.size.y > 0.0 and cr.grow(-EPS).intersects(r.grow(-EPS)):
			_fail(tag, "the info line %s overlaps %s %s" % [_rect(r), _name(c), _rect(cr)])
	var text: String = _info_text(ui, line)
	_check_info_numbers(tag, text)
	return "info=[%.1f..%.1f] %.1fx%.1fpt \"%s\"" % [r.position.y, r.end.y, r.size.x, r.size.y, text.replace("\n", " / ")]


## The line's numbers are exactly the snapshot's rounded temperature and weight plus one age reading
## (age_days or day_number, whichever ux and narrative pick), and the temperature carries its degree sign.
## Read through get(), so the driver parses on a tree without T1's p6a_readings.
func _check_info_numbers(tag: String, text: String) -> void:
	var snap: StarterSnapshot = session.get_snapshot()
	var temp: Variant = snap.get(&"temperature_c")
	var mass: Variant = snap.get(&"mass_g")
	var age: Variant = snap.get(&"age_days")
	var day: Variant = snap.get(&"day_number")
	if temp == null or mass == null or (age == null and day == null):
		_fail(tag, "the snapshot has no info line readings (T1 p6a_readings: temperature_c, mass_g, age_days)")
		return
	if not text.contains("°"):
		_fail(tag, "the info line '%s' shows no degree sign: the temperature needs its unit, not a color" % _short(text))
	var got: Array[int] = []
	for m: RegExMatch in RegEx.create_from_string("[0-9]+").search_all(text):
		got.append(m.get_string().to_int())
	var left: Array[int] = got.duplicate()
	for want: int in [roundi(float(temp)), roundi(float(mass))]:
		if left.has(want):
			left.erase(want)
		else:
			_fail(tag, "the info line '%s' lacks %d (numbers %s; temperature_c %.2f, mass_g %.2f)" % [_short(text),
				want, str(got), float(temp), float(mass)])
	var ages: Array[int] = []
	if age != null:
		ages.append(int(age))
	if day != null:
		ages.append(int(day))
	if left.size() != 1 or not ages.has(left[0]):
		_fail(tag, "the info line '%s' should add exactly one age reading %s, has %s left over" % [_short(text),
			str(ages), str(left)])


## Top and bottom of the jar on screen in pt: the glass rims plus any visible cover.
func _jar_extent_pt(world: WorldView) -> Vector2:
	var cam: Camera3D = world.rig.camera
	var xf: Transform3D = world.jar.global_transform
	var pts: Array[Vector3] = []
	for i: int in range(RIM_SAMPLES):
		var a: float = TAU * float(i) / float(RIM_SAMPLES)
		var p := Vector3(sin(a) * JarGeometry.OUTER_RADIUS_M, 0.0, cos(a) * JarGeometry.OUTER_RADIUS_M)
		pts.append(xf * p)
		pts.append(xf * (p + Vector3(0.0, JarGeometry.HEIGHT_M, 0.0)))
	for cover: MeshInstance3D in world.jar.covers.values():
		if cover.is_visible_in_tree():
			var box: AABB = cover.global_transform * cover.get_aabb()
			for k: int in range(8):
				pts.append(box.get_endpoint(k))
	var lo: float = INF
	var hi: float = -INF
	for p: Vector3 in pts:
		var sp: Vector2 = cam.unproject_position(p)
		lo = minf(lo, sp.y)
		hi = maxf(hi, sp.y)
	return Vector2(lo, hi)


func _shoot(path: String) -> void:
	# Headless (a smoke run of the control checks only): nothing is drawn, so frame_post_draw never comes.
	if DisplayServer.get_name() == "headless":
		print("SHOT skipped (headless) %s" % path)
		return
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var err: Error = img.save_png(path)
	print("SHOT %s %dx%d err=%s" % [path, img.get_width(), img.get_height(), error_string(err)])


func _settle(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	for i: int in range(3):
		await get_tree().process_frame


func _expect(tag: String, what: String, got: float, want: float) -> void:
	if absf(got - want) > EPS:
		_fail(tag, "%s is %.1f, expected %.1f" % [what, got, want])


func _fail(tag: String, msg: String) -> void:
	failures += 1
	_view_failures += 1
	print("CHECK FAIL %s: %s" % [tag, msg])


func _line(tag: String, detail: String) -> void:
	print("LAYOUT %s %s %s" % [tag, "PASS" if _view_failures == 0 else "FAIL(%d)" % _view_failures, detail])


func _visible_controls(node: Node) -> Array[Control]:
	var out: Array[Control] = []
	_collect(node, out)
	return out


func _collect(node: Node, out: Array[Control]) -> void:
	var c: Control = node as Control
	if c != null:
		if not c.is_visible_in_tree():
			return
		out.append(c)
	for child: Node in node.get_children():
		_collect(child, out)


static func _name(c: Node) -> String:
	return "%s/%s" % [c.get_parent().name, c.name] if c.get_parent() != null else String(c.name)


static func _rect(r: Rect2) -> String:
	return "[%.0f,%.0f %.0fx%.0f]" % [r.position.x, r.position.y, r.size.x, r.size.y]


static func _short(s: String) -> String:
	var one: String = s.replace("\n", " ")
	return one if one.length() <= 32 else one.substr(0, 31) + "..."


func _parse_args() -> void:
	for a: String in OS.get_cmdline_user_args():
		var clean: String = a.trim_prefix("--")
		var eq: int = clean.find("=")
		if eq >= 0:
			args[clean.substr(0, eq)] = clean.substr(eq + 1)
		else:
			args[clean] = "1"


func _arg(key: String, fallback: String) -> String:
	return args[key] if args.has(key) else fallback
