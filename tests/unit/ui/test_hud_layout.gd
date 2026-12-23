extends TestCase
## Headless layout of the HUD shell at fixed root sizes (AC-12.1, AC-12.2, AC-12.6, ux-design §2 and §16):
## every device profile x every text size x every status, with the longest copy the pill and hint show.
## U4 (ux §26.3): the jar region ends at Hud.bar_top(), the raised Feed's disc top where Feed rises (rule 3: never
## on short screens at larger text), and the disc stays on screen, clear of every other target.
## U5 (ux §26.3): B's status strip sits 8 pt above the dock (or the raised disc) on screens 660 pt and taller, and
## the jar region ends at its top. Shorter screens (360 x 640) keep the pill in the tag. D-043's floors hold.

const H := preload("res://tests/unit/ui/ui_harness.gd")
const MIN_TARGET: float = 44.0
const BAR_SLOT: float = 64.0
const EPS: float = 0.51

var _tree: SceneTree = null
var _ui: UiRoot = null


func before_each() -> void:
	I18nLoader.load_all()
	# No press or pulse scaling, so rects are the laid-out rects.
	UiMotion.reduce = true
	_tree = Engine.get_main_loop() as SceneTree
	# The root only takes children once the first frame has run.
	await _tree.process_frame


func after_each() -> void:
	UiMotion.reduce = false
	if _ui != null:
		_ui.get_parent().queue_free()
		_ui = null
	await _tree.process_frame


func test_insets_gutters_and_jar_region() -> void:
	for device: String in H.DEVICES:
		for scale: float in TypeScale.SCALES:
			await _mount(device, scale)
			_ui.apply_snapshot(H.snapshot(&"at_peak"))
			await H.settle(_tree)
			var insets: SafeInsets = H.device_insets(device)
			var size: Vector2 = H.device_size(device)
			var plate: Rect2 = _ui.hud.top_plate.get_global_rect()
			var bar: Rect2 = _ui.hud.action_bar.get_global_rect()
			var tag: String = "%s @%d%%" % [device, roundi(scale * 100)]
			check_close(plate.position.y, insets.top + 8.0, 0.0, EPS, tag + " plate top = safe top + 8")
			check_close(size.y - bar.end.y, insets.bottom + 8.0, 0.0, EPS, tag + " bar bottom = safe bottom + 8")
			check(plate.position.x >= 16.0 - EPS and size.x - plate.end.x >= 16.0 - EPS, tag + " plate gutters >= 16")
			check(bar.position.x >= 16.0 - EPS and size.x - bar.end.x >= 16.0 - EPS, tag + " bar gutters >= 16")
			if device.begins_with("android"):
				check(size.y - bar.end.y >= 56.0 - EPS, tag + " Android bar gap >= 56 dp")
			check_close(bar.size.y, 72.0, 0.0, EPS, tag + " the bar plate is 72 pt")
			var region: Rect2 = _ui.jar_region()
			check_close(region.position.y, plate.end.y, 0.0, EPS, tag + " jar region starts under the plate")
			var raised: bool = size.y >= Hud.FEED_RISE_MIN_H
			check_eq(_ui.hud.is_feed_raised(), raised, tag + " Feed rises above the dock only where ux §26.3 rule 3 allows")
			var rise: float = ActionBarButton.RISE if raised else 0.0
			var strip_on: bool = size.y >= Hud.STRIP_MIN_SCREEN_H
			check_eq(_ui.hud.status_strip.visible, strip_on, tag + " the status strip shows on screens 660 pt and taller")
			check_eq(_ui.hud.status_pill.strip, strip_on, tag + " the pill takes the strip look only in the strip")
			var under: float = bar.position.y - rise
			if strip_on:
				var strip: Rect2 = _ui.hud.status_pill.get_global_rect()
				check_close(strip.end.y, bar.position.y - rise - Hud.STRIP_GAP, 0.0, EPS, tag + " the strip sits 8 pt above the dock")
				check(strip.position.x >= 16.0 - EPS and size.x - strip.end.x >= 16.0 - EPS, tag + " strip gutters >= 16")
				check(strip.size.y >= StatusPill.STRIP_MIN_H - EPS, tag + " the strip is at least 56 tall")
				under = strip.position.y
			else:
				check(_ui.hud.status_row.is_visible_in_tree() and _ui.hud.status_row.is_ancestor_of(_ui.hud.status_pill),
					tag + " a short screen keeps the pill in the tag")
			check_close(_ui.hud.bar_top(), under, 0.0, EPS, tag + " bar_top() is the strip's top (or the disc's)")
			check_close(region.end.y, under, 0.0, EPS, tag + " jar region ends at the strip (or the disc)")
			print("    jar region %s: %.0f pt (%.1f%%)" % [tag, region.size.y, 100.0 * region.size.y / size.y])
			# D-043 floors: 55% at normal text on every phone and at every size on iPhones; 360 x 640 may
			# drop to 51% at normal text and 45% at the largest.
			var floor_share: float = 0.0
			if not device.begins_with("android"):
				floor_share = 0.55
			elif device == "android_360x640":
				floor_share = 0.51 if is_equal_approx(scale, 1.0) else (0.45 if is_equal_approx(scale, 1.5) else 0.0)
			elif is_equal_approx(scale, 1.0):
				floor_share = 0.55
			if floor_share > 0.0:
				check(region.size.y >= floor_share * size.y, "%s jar region %.0f pt is >= %d%% of %.0f" % [
					tag, region.size.y, roundi(floor_share * 100.0), size.y])
			await after_each()


func test_targets_text_and_names_for_every_status() -> void:
	for device: String in H.DEVICES:
		for scale: float in TypeScale.SCALES:
			await _mount(device, scale)
			for snap: StarterSnapshot in H.all_snapshots("Gluten Morgen"):
				_ui.apply_snapshot(snap)
				await H.settle(_tree, 2)
				var tag: String = "%s @%d%% %s/%s" % [device, roundi(scale * 100), snap.state, snap.dormant_cause]
				_check_hud(tag)
			await after_each()


func test_routing_filters_on_the_top_plate() -> void:
	await _mount("iphone_17e_390x844", 1.0)
	_ui.apply_snapshot(H.snapshot(&"active"))
	await H.settle(_tree)
	var stops: Array[String] = []
	for c: Control in H.visible_controls(_ui.hud.top_plate):
		if c.mouse_filter == Control.MOUSE_FILTER_STOP:
			stops.append(String(c.name))
	stops.sort()
	check_eq(stops, ["NameBlock", "Settings", "Share"],
		"only the name block (the readings card, ux 6A), Share and settings stop touches on the top plate")
	var strip_stops: Array[String] = []
	for c: Control in H.visible_controls(_ui.hud.status_strip):
		if c.mouse_filter == Control.MOUSE_FILTER_STOP:
			strip_stops.append(String(c.name))
	check_eq(strip_stops, ["Status"], "the strip is one button, the status explainer (U5)")
	check_eq(_ui.hud.status_strip.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the strip's holder ignores touches")
	check_eq(_ui.hud.mouse_filter, Control.MOUSE_FILTER_IGNORE, "HUD layer ignores touches")
	check_eq(_ui.mouse_filter, Control.MOUSE_FILTER_IGNORE, "UI root ignores touches")
	check_eq(_ui.hud.action_bar.mouse_filter, Control.MOUSE_FILTER_STOP, "the whole bar plate stops touches")


func test_feed_emphasis_and_moldy_lock() -> void:
	await _mount("iphone_se_375x667", 1.0)
	var feed: ActionBarButton = _ui.hud.bar_button(&"feed")
	_ui.apply_snapshot(H.snapshot(&"hungry"))
	check(feed.emphasized, "hungry: Feed gets the halo and dot")
	_ui.apply_snapshot(H.snapshot(&"collapsing"))
	check(feed.emphasized, "collapsing: Feed gets the halo and dot")
	_ui.apply_snapshot(H.snapshot(&"at_peak"))
	check(not feed.emphasized, "at_peak: no emphasis")
	var others: int = 0
	for b: ActionBarButton in _ui.hud.bar_buttons():
		if b != feed and b.emphasized:
			others += 1
	check_eq(others, 0, "no other button ever gets a badge")
	_ui.apply_snapshot(H.snapshot(&"moldy"))
	await H.settle(_tree)
	check_eq(feed.locked_reason_key, &"MOLD_FEED_BLOCKED", "moldy: Feed is locked with a reason")
	check(not feed.emphasized, "moldy: no feed emphasis")
	var reasons: Array[StringName] = []
	feed.locked_pressed.connect(func(_id: StringName, k: StringName) -> void: reasons.append(k))
	feed.pressed.emit()
	await H.settle(_tree)
	check_eq(reasons, [&"MOLD_FEED_BLOCKED"], "a tap on locked Feed reports the reason")
	check(_ui.toast.is_shown(), "the reason is shown in a toast")
	check_eq(_ui.toast.label.text, tr(&"MOLD_FEED_BLOCKED"), "toast shows the reason text")
	check(not _ui.sheets.has_open_sheet(), "a locked Feed opens no sheet")


func _mount(device: String, scale: float) -> void:
	_ui = H.mount(_tree.root, device, scale)
	await H.settle(_tree)


func _check_hud(tag: String) -> void:
	var root_rect: Rect2 = _ui.get_global_rect()
	var targets: Array[Control] = []
	for c: Control in H.visible_controls(_ui.hud):
		var r: Rect2 = c.get_global_rect()
		if c is BaseButton:
			targets.append(c)
			check(r.size.x >= MIN_TARGET - EPS and r.size.y >= MIN_TARGET - EPS,
				"%s %s target %s >= 44 x 44" % [tag, c.name, r.size])
			check(c.accessibility_name.length() > 0 and c.accessibility_name.length() <= 40,
				"%s %s accessibility_name 1..40 chars: '%s'" % [tag, c.name, c.accessibility_name])
		var slot: ActionBarButton = c as ActionBarButton
		if slot != null:
			check(r.size.x >= BAR_SLOT - EPS and r.size.y >= BAR_SLOT - EPS, "%s %s bar slot %s >= 64 x 64" % [tag, c.name, r.size])
			var lr: Rect2 = slot.label_rect()
			check(slot.label_text() != "", "%s %s has a label" % [tag, c.name])
			check(lr.position.x >= 2.0 - EPS and lr.end.x <= slot.size.x - 2.0 + EPS,
				"%s %s label '%s' fits the slot width (%.1f of %.1f)" % [tag, c.name, slot.label_text(), lr.size.x, slot.size.x])
			check(slot.size.y - lr.end.y >= 10.0 - EPS, "%s %s label keeps >= 10 pt below (%.1f)" % [tag, c.name, slot.size.y - lr.end.y])
		# A spacer squeezed to nothing (Share and the gear beside a long pill) has no area to grow inward.
		var inner: Rect2 = r.grow(-EPS) if r.size.x > 2.0 * EPS and r.size.y > 2.0 * EPS else Rect2(r.position, Vector2.ZERO)
		check(root_rect.encloses(inner), "%s %s %s stays on screen" % [tag, c.name, r])
		var label: Label = c as Label
		if label != null and label.text != "":
			_check_label(tag, label)
		var button: Button = c as Button
		if button != null and button.text != "":
			_check_button_text(tag, button)
	for i: int in targets.size():
		for j: int in range(i + 1, targets.size()):
			var a: Rect2 = targets[i].get_global_rect().grow(-EPS)
			var b: Rect2 = targets[j].get_global_rect().grow(-EPS)
			check(not a.intersects(b), "%s hit areas %s and %s don't overlap" % [tag, targets[i].name, targets[j].name])
	# The raised disc is a hit area too (ActionBarButton._has_point): on screen and clear of every other target.
	var feed: ActionBarButton = _ui.hud.bar_button(&"feed")
	if feed.raised and feed.is_visible_in_tree():
		var disc: Rect2 = feed.disc_rect()
		disc.position += feed.global_position
		check(root_rect.encloses(disc.grow(-EPS)), "%s the raised Feed %s stays on screen" % [tag, disc])
		for t: Control in targets:
			if t != feed:
				check(not disc.grow(-EPS).intersects(t.get_global_rect()), "%s the raised Feed %s clears %s %s" % [
					tag, disc, t.name, t.get_global_rect()])


func _check_label(tag: String, label: Label) -> void:
	var font: Font = label.get_theme_font(&"font")
	var fsize: int = label.get_theme_font_size(&"font_size")
	if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
		var w: float = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
		var fits: bool = w <= label.size.x + EPS
		if label is FitLabel:
			check(fits, "%s name '%s' fits at %d pt (%.1f of %.1f)" % [tag, label.text, fsize, w, label.size.x])
		else:
			check(fits, "%s label %s '%s' fits on one line" % [tag, label.name, label.text])
	else:
		check(label.get_line_count() <= label.get_visible_line_count(),
			"%s label %s shows all %d lines" % [tag, label.name, label.get_line_count()])
		check(label.size.y >= label.get_minimum_size().y - EPS, "%s label %s is as tall as its text" % [tag, label.name])


func _check_button_text(tag: String, b: Button) -> void:
	var font: Font = b.get_theme_font(&"font")
	var fsize: int = b.get_theme_font_size(&"font_size")
	var box: StyleBox = b.get_theme_stylebox(&"normal")
	var w: float = font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	var room: float = b.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT)
	if b.icon != null and b.vertical_icon_alignment != VERTICAL_ALIGNMENT_TOP:
		room -= b.get_theme_constant(&"icon_max_width") + b.get_theme_constant(&"h_separation")
	check(w <= room + EPS, "%s button %s text '%s' fits (%.1f of %.1f)" % [tag, b.name, b.text, w, room])
