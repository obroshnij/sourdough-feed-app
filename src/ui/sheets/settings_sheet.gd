class_name SettingsSheet
extends Sheet
## Settings (ux-design §14.3, Phase 5 order §21.1): a full sheet with one Done, 6 groups split by dividers
## with no titles:
## 1 Text size | 2 Warning alert (§21.5; hidden with its divider when there's no plugin) | 3 to 5 Sound,
## Volume, Vibration | 6 to 8 Reduce motion, Keep messages on screen, Time-lapse on return | 9 Privacy,
## 10 Credits and licenses (LinkRows) | 11 Erase all data (LinkRow, last, hidden while is_first_run()).
## Sub-pages replace the content, never a sheet over a sheet: Privacy (§21.3), Credits, a license page,
## Godot's parts and one part (§21.4), and the two erase steps (§21.2). A sub-page's header is ‹ plus its title;
## a swipe down on the header goes back one level. Read-only pages pin Back; the erase pages pin their two
## buttons. Back restores the page's scroll. Done exists only on the root.
## Volume is 0 to 100% in 10% steps: each step ticks, the release previews the level (Bus.feedback
## &"preview"); it is dimmed while Sound is off. Text size and reduce motion are in-app settings because
## Godot 4.7.2 can't read the phone's values. "Change text size" is 2 taps: the gear, then a size chip.

signal text_scale_chosen(text_scale: float)
signal reduce_motion_toggled(on: bool)
## &"haptics", &"keep_messages", &"sound" or &"show_time_lapse".
signal toggle_changed(setting: StringName, on: bool)
## The volume slider moved (0..1); `done` on release.
signal volume_changed(value: float, done: bool)
## Step 2's "Erase everything" (§21.2). UiRoot covers the screen, then calls Session.erase_all_data().
signal erase_confirmed()

const SIZE_KEYS: Array[StringName] = [&"SETTINGS_TEXT_STANDARD", &"SETTINGS_TEXT_LARGE", &"SETTINGS_TEXT_LARGEST"]
## ux §17: the slider thumb is 28 pt.
const THUMB: int = 28

const PAGE_ROOT: StringName = &"root"
const PAGE_PRIVACY: StringName = &"privacy"
const PAGE_CREDITS: StringName = &"credits"
const PAGE_LICENSE: StringName = &"license"
const PAGE_PARTS: StringName = &"parts"
const PAGE_PART: StringName = &"part"
const PAGE_ERASE_1: StringName = &"erase_1"
const PAGE_ERASE_2: StringName = &"erase_2"

## ux §21.2: a destructive button ignores taps until this long after its page's transition ends.
const ERASE_GUARD_S: float = 0.5
## ux §21.4: license text is laid out over frames so the 200 ms push never stalls. The first frame lays out
## about a screen; later frames a little more each, and the Parts list a batch of rows each.
const FIRST_FRAME_CHARS: int = 1600
const CHARS_PER_FRAME: int = 2400
const ROWS_PER_FRAME: int = 24
const BULLET: float = 6.0

## Credits rows: the title and line keys, then what opens (&"godot", &"parts", a res:// file, or "" for none).
const CREDIT_ROWS: Array[Array] = [
	[&"CREDITS_GODOT_NAME", &"CREDITS_GODOT_LINE", "godot"],
	[&"CREDITS_GODOT_PARTS_NAME", &"CREDITS_GODOT_PARTS_LINE", "parts"],
	[&"CREDITS_FIGTREE_NAME", &"CREDITS_FIGTREE_LINE", LicenseText.FIGTREE_OFL],
	[&"CREDITS_FRAUNCES_NAME", &"CREDITS_FRAUNCES_LINE", LicenseText.FRAUNCES_OFL],
	[&"CREDITS_NOTIF_PLUGIN_NAME", &"CREDITS_NOTIF_PLUGIN_LINE", LicenseText.NOTIF_PLUGIN_LICENSE],
	[&"CREDITS_SOUNDS_NAME", &"CREDITS_SOUNDS_LINE", ""],
]
const ERASE_ITEMS: Array[StringName] = [&"ERASE_ITEM_STARTER", &"ERASE_ITEM_JOURNAL", &"ERASE_ITEM_SETTINGS"]

var size_label: Label = null
var size_chips: Array[Chip] = []
var reduce_motion_row: ToggleRow = null
var haptics_row: ToggleRow = null
var keep_messages_row: ToggleRow = null
var sound_row: ToggleRow = null
var time_lapse_row: ToggleRow = null
var volume_label: Label = null
var volume_slider: HSlider = null
var alert_row: AlertRow = null
var privacy_row: LinkRow = null
var credits_row: LinkRow = null
var erase_row: LinkRow = null
var erase_divider: HSeparator = null
var root_page: VBoxContainer = null
var pages: PageHost = null
var back_button: IconButton = null
## The erase pages' pinned footer: the error line, then the destructive and the safe button.
var erase_box: VBoxContainer = null
var erase_failed: Label = null
var erase_yes: SdButton = null
var erase_no: SdButton = null
## The page shown now: PAGE_ROOT or a sub-page id.
var page: StringName = PAGE_ROOT

var _group := ButtonGroup.new()
var _syncing: bool = false
## Page stack, root first: {"id", "node", "title_key", "title", "scroll"}.
var _stack: Array[Dictionary] = []
var _erase_armed: bool = false
var _erase_busy: bool = false
var _arm_token: int = 0
## Pages still being laid out over frames: {"box", "items", "i", "kind"}.
var _fills: Array[Dictionary] = []


func _init() -> void:
	sheet_id = &"settings"
	title_key = &"SETTINGS_TITLE"
	height_kind = Sheet.Height.FULL


func _build_content(box: VBoxContainer) -> void:
	pages = PageHost.new()
	pages.name = "Pages"
	pages.settled.connect(_on_page_settled)
	box.add_child(pages)
	root_page = VBoxContainer.new()
	root_page.name = "Root"
	root_page.add_theme_constant_override(&"separation", 12)
	pages.add_page(root_page)
	pages.show_now(root_page)
	_stack = [{"id": PAGE_ROOT, "node": root_page, "title_key": title_key, "title": "", "scroll": 0}]
	_build_root(root_page)
	_build_header()
	_build_erase_footer()


func _build_root(box: VBoxContainer) -> void:
	# 1. Text size.
	size_label = Label.new()
	size_label.name = "TextSizeLabel"
	size_label.theme_type_variation = &"SectionLabel"
	size_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	size_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(size_label)
	var flow := HFlowContainer.new()
	flow.name = "TextSizes"
	flow.add_theme_constant_override(&"h_separation", 8)
	flow.add_theme_constant_override(&"v_separation", 8)
	box.add_child(flow)
	for i: int in SIZE_KEYS.size():
		var chip := Chip.new(SIZE_KEYS[i])
		chip.name = "Size%d" % i
		chip.button_group = _group
		chip.toggled.connect(_on_size_toggled.bind(i))
		flow.add_child(chip)
		size_chips.append(chip)
	box.add_child(_divider("Divider1"))
	# 2. Warning alert (§21.5), with its own divider so both hide together.
	alert_row = AlertRow.new()
	box.add_child(alert_row)
	alert_row.divider = _divider("AlertDivider")
	box.add_child(alert_row.divider)
	alert_row.toggled_by_player.connect(_on_alert_toggled)
	alert_row.open_settings_pressed.connect(func() -> void: SessionSeam.open_settings(session))
	alert_row.show_state(SessionSeam.UNAVAILABLE, false, false)
	# 3 to 5. Sound, Volume, Vibration.
	sound_row = _toggle(box, &"SETTINGS_SOUND", &"sound")
	volume_label = Label.new()
	volume_label.name = "VolumeLabel"
	volume_label.theme_type_variation = &"SectionLabel"
	volume_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(volume_label)
	volume_slider = HSlider.new()
	volume_slider.name = "Volume"
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.1
	volume_slider.value = 1.0
	volume_slider.custom_minimum_size = Vector2(0, 48)
	volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_slider()
	volume_slider.value_changed.connect(func(v: float) -> void:
		if not _syncing:
			UiFeedback.send(self, &"tick")
			volume_changed.emit(v, false))
	volume_slider.drag_ended.connect(func(changed: bool) -> void:
		if changed and not _syncing:
			volume_changed.emit(volume_slider.value, true)
			UiFeedback.send(self, &"preview"))
	box.add_child(volume_slider)
	haptics_row = _toggle(box, &"SETTINGS_HAPTICS", &"haptics")
	box.add_child(_divider("Divider3"))
	# 6 to 8. Reduce motion, Keep messages on screen, Time-lapse on return.
	reduce_motion_row = ToggleRow.new(&"SETTINGS_REDUCE_MOTION")
	reduce_motion_row.name = "ReduceMotion"
	reduce_motion_row.toggled.connect(func(on: bool) -> void:
		if not _syncing:
			reduce_motion_toggled.emit(on))
	box.add_child(reduce_motion_row)
	keep_messages_row = _toggle(box, &"SETTINGS_KEEP_MESSAGES", &"keep_messages")
	time_lapse_row = _toggle(box, &"SETTINGS_TIME_LAPSE", &"show_time_lapse")
	sound_row.toggled.connect(func(on: bool) -> void: _set_volume_enabled(on))
	box.add_child(_divider("Divider4"))
	# 9 and 10. Privacy, Credits and licenses.
	privacy_row = LinkRow.new(&"SETTINGS_PRIVACY")
	privacy_row.name = "Privacy"
	privacy_row.pressed.connect(open_privacy)
	box.add_child(privacy_row)
	credits_row = LinkRow.new(&"SETTINGS_CREDITS")
	credits_row.name = "Credits"
	credits_row.pressed.connect(open_credits)
	box.add_child(credits_row)
	# 11. Erase all data, last, under its own divider.
	erase_divider = _divider("EraseDivider")
	box.add_child(erase_divider)
	erase_row = LinkRow.new(&"SETTINGS_ERASE")
	erase_row.name = "Erase"
	erase_row.pressed.connect(open_erase)
	box.add_child(erase_row)


func _divider(divider_name: String) -> HSeparator:
	var d := HSeparator.new()
	d.name = divider_name
	return d


## The ‹ button sits at the start of the title row; Close stays at its end on the root only.
func _build_header() -> void:
	back_button = IconButton.new(&"ui_back", &"UI_BACK_A11Y")
	back_button.name = "Back"
	back_button.visible = false
	back_button.pressed.connect(go_back)
	var row: Node = title_label.get_parent()
	row.add_child(back_button)
	row.move_child(back_button, 0)


func _build_erase_footer() -> void:
	erase_box = VBoxContainer.new()
	erase_box.name = "EraseButtons"
	erase_box.add_theme_constant_override(&"separation", 8)
	erase_box.visible = false
	footer_box.add_child(erase_box)
	erase_failed = Label.new()
	erase_failed.name = "EraseFailed"
	erase_failed.theme_type_variation = &"SectionLabel"
	erase_failed.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	erase_failed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	erase_failed.visible = false
	erase_box.add_child(erase_failed)
	erase_yes = SdButton.new(&"ERASE_CONFIRM_YES", SdButton.Variant.SECONDARY)
	erase_yes.name = "EraseYes"
	erase_yes.pressed.connect(_on_erase_yes)
	erase_box.add_child(erase_yes)
	erase_no = SdButton.new(&"ERASE_CONFIRM_NO", SdButton.Variant.PRIMARY)
	erase_no.name = "EraseNo"
	erase_no.pressed.connect(go_root)
	erase_box.add_child(erase_no)


## ux §14.3: track 6, fill accent, disabled in the disabled color while Sound is off.
func _style_slider() -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = UiPalette.SURFACE_ALT
	track.border_color = UiPalette.OUTLINE
	track.set_border_width_all(1)
	track.set_corner_radius_all(3)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	var fill := StyleBoxFlat.new()
	fill.bg_color = UiPalette.ACCENT
	fill.set_corner_radius_all(3)
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	volume_slider.add_theme_stylebox_override(&"slider", track)
	volume_slider.add_theme_stylebox_override(&"grabber_area", fill)
	volume_slider.add_theme_stylebox_override(&"grabber_area_highlight", fill)
	# ux §14.3 and §17: a 28 pt thumb (the row's 48 pt height is the hit area), accent, a disabled twin.
	volume_slider.add_theme_icon_override(&"grabber", thumb_texture(UiPalette.ACCENT))
	volume_slider.add_theme_icon_override(&"grabber_highlight", thumb_texture(UiPalette.pressed(UiPalette.ACCENT)))
	volume_slider.add_theme_icon_override(&"grabber_disabled", thumb_texture(UiPalette.DISABLED))


## A THUMB x THUMB filled circle with a soft edge.
static func thumb_texture(c: Color) -> Texture2D:
	var grad := Gradient.new()
	grad.set_color(0, c)
	grad.set_color(1, Color(c, 0.0))
	grad.add_point(0.92, c)
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = THUMB
	tex.height = THUMB
	return tex


func _set_volume_enabled(on: bool) -> void:
	volume_slider.editable = on
	volume_slider.modulate.a = 1.0 if on else 0.5
	volume_label.modulate.a = 1.0 if on else 0.5


func _toggle(box: VBoxContainer, key: StringName, setting: StringName) -> ToggleRow:
	var row := ToggleRow.new(key)
	row.name = String(setting).capitalize().replace(" ", "")
	row.toggled.connect(func(on: bool) -> void:
		if not _syncing:
			toggle_changed.emit(setting, on))
	box.add_child(row)
	return row


## Shows the stored haptics and keep-messages values without emitting.
func sync_toggles(store: SettingsStore) -> void:
	_syncing = true
	haptics_row.set_pressed_no_signal(store.haptics)
	keep_messages_row.set_pressed_no_signal(store.keep_messages)
	sound_row.set_pressed_no_signal(store.sound)
	time_lapse_row.set_pressed_no_signal(store.show_time_lapse)
	volume_slider.value = store.master_volume
	_set_volume_enabled(store.sound)
	for row: ToggleRow in [haptics_row, keep_messages_row, sound_row, time_lapse_row]:
		row.queue_redraw()
	_syncing = false


## Shows the stored values without emitting.
func sync_from(text_scale: float, reduce_motion: bool) -> void:
	_syncing = true
	var idx: int = TypeScale.index_of(text_scale)
	for i: int in size_chips.size():
		size_chips[i].set_pressed_no_signal(i == idx)
		size_chips[i].toggled.emit(i == idx)
	reduce_motion_row.set_pressed_no_signal(reduce_motion)
	reduce_motion_row.queue_redraw()
	_syncing = false


## Redraws the warning alert row from the Session's permission and the player's intent (§21.5).
func sync_alert(animate: bool) -> void:
	alert_row.show_state(SessionSeam.permission(session), SessionSeam.intent(session), animate)


func _refresh_text() -> void:
	super._refresh_text()
	if size_label != null:
		size_label.text = tr(&"SETTINGS_TEXT_SIZE")
	if volume_label != null:
		volume_label.text = tr(&"SETTINGS_VOLUME")
		volume_slider.accessibility_name = tr(&"SETTINGS_VOLUME")
	if not _stack.is_empty() and page != PAGE_ROOT and title_label != null:
		title_label.text = _title_of(_stack.back())


func _on_size_toggled(on: bool, index: int) -> void:
	if on and not _syncing:
		text_scale_chosen.emit(TypeScale.SCALES[index])


func _on_open() -> void:
	_reset_to_root()
	SessionSeam.listen(session, &"notification_permission_changed", _on_permission_changed)
	sync_alert(false)
	var erasable: bool = session != null and not session.is_first_run()
	erase_row.visible = erasable
	erase_divider.visible = erasable


func _on_permission_changed(_state: StringName) -> void:
	if is_open():
		sync_alert(true)


func _on_alert_toggled(on: bool) -> void:
	SessionSeam.set_alert(session, on)
	sync_alert(true)


func is_animating() -> bool:
	return super.is_animating() or (pages != null and pages.is_animating()) \
		or (alert_row != null and alert_row.is_animating())


# ------------------------------------------------------------------ pages (§21.1)
## Done on the root closes; on a read-only sub-page the same pinned button is Back.
func _on_done() -> void:
	if page == PAGE_ROOT:
		close()
	else:
		go_back()


func back_one_level() -> bool:
	if page == PAGE_ROOT:
		return false
	go_back()
	return true


func open_privacy() -> void:
	var box: VBoxContainer = _page_box("Privacy", 16)
	box.add_child(_text_label(&"TitleLabel", tr(&"PRIVACY_BODY_1")))
	for i: int in range(2, 7):
		box.add_child(_text_label(&"BodyLabel", tr(StringName("PRIVACY_BODY_%d" % i))))
	_push(PAGE_PRIVACY, box, &"PRIVACY_TITLE", "")


func open_credits() -> void:
	var box: VBoxContainer = _page_box("Credits", 12)
	var version: Label = _text_label(&"TitleLabel", tr(&"CREDITS_VERSION").format({"version": app_version()}))
	version.name = "Version"
	box.add_child(version)
	box.add_child(_text_label(&"BodyLabel", tr(&"CREDITS_INTRO")))
	box.add_child(_divider("CreditsDivider"))
	var rows := VBoxContainer.new()
	rows.name = "Rows"
	rows.add_theme_constant_override(&"separation", 4)
	box.add_child(rows)
	for spec: Array in CREDIT_ROWS:
		var title: StringName = spec[0]
		var line: StringName = spec[1]
		var source: String = spec[2]
		var row := LinkRow.new(title, line, source != "")
		row.name = String(title).trim_prefix("CREDITS_").trim_suffix("_NAME").capitalize().replace(" ", "")
		if source != "":
			row.pressed.connect(_open_credit.bind(source, title, line))
		rows.add_child(row)
	_push(PAGE_CREDITS, box, &"CREDITS_TITLE", "")


## The version shown on Credits: project.godot's application/config/version (GameSession.APP_VERSION repeats it).
static func app_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", ""))


func _open_credit(source: String, title: StringName, line: StringName) -> void:
	if source == "parts":
		open_parts()
		return
	var blocks: Array[Dictionary] = LicenseText.godot_blocks() if source == "godot" \
		else LicenseText.file_blocks(source, tr(line))
	open_license(blocks, title, "")


## A license page: `blocks` from LicenseText, laid out over frames.
func open_license(blocks: Array[Dictionary], page_title_key: StringName, plain_title: String) -> void:
	var box: VBoxContainer = _page_box("License", 12)
	_push(PAGE_LICENSE if plain_title == "" else PAGE_PART, box, page_title_key, plain_title)
	_fills.append({"box": box, "items": blocks, "i": 0, "kind": &"blocks"})
	_fill_step(true)


## "Libraries inside Godot": one LinkRow per part, by name, in the engine's order.
func open_parts() -> void:
	var box: VBoxContainer = _page_box("Parts", 4)
	var names: Array = Array(LicenseText.part_names())
	_push(PAGE_PARTS, box, &"CREDITS_GODOT_PARTS_NAME", "")
	_fills.append({"box": box, "items": names, "i": 0, "kind": &"parts"})
	_fill_step(true)


func open_part(part_name: String) -> void:
	open_license(LicenseText.part_blocks(part_name), &"", part_name)


## Step 1 of "Erase all data" (§21.2): what is lost.
func open_erase() -> void:
	var box: VBoxContainer = _page_box("Erase", 12)
	box.add_child(_text_label(&"BodyLabel", tr(&"ERASE_CONFIRM_BODY")))
	var list := VBoxContainer.new()
	list.name = "Lost"
	list.add_theme_constant_override(&"separation", 8)
	box.add_child(list)
	for key: StringName in ERASE_ITEMS:
		list.add_child(_bullet(tr(key)))
	var warn: Label = _text_label(&"SectionLabel", tr(&"ERASE_CONFIRM_WARN"))
	warn.name = "Warn"
	box.add_child(warn)
	_push(PAGE_ERASE_1, box, &"ERASE_CONFIRM_TITLE", "")


## Step 2: the final check. It replaces step 1.
func _open_erase_final() -> void:
	var box: VBoxContainer = _page_box("EraseFinal", 12)
	box.add_child(_text_label(&"BodyLabel", tr(&"ERASE_FINAL_BODY")))
	_stack.pop_back()
	_stack.append({"id": PAGE_ERASE_2, "node": box, "title_key": &"ERASE_FINAL_TITLE", "title": "", "scroll": 0})
	page = PAGE_ERASE_2
	_disarm_erase()
	pages.show_page(box, true, true, true)
	scroll.scroll_vertical = 0
	_apply_chrome()


## Back one level. From either erase step it goes straight to the root, with nothing changed (§21.2).
func go_back() -> void:
	if _stack.size() <= 1:
		return
	if page == PAGE_ERASE_1 or page == PAGE_ERASE_2:
		go_root()
		return
	var top: Dictionary = _stack.pop_back()
	var below: Dictionary = _stack.back()
	page = below["id"]
	_drop_fill(top["node"])
	pages.show_page(below["node"], false, true, true)
	_apply_chrome()
	_restore_scroll(int(below["scroll"]))


## Straight back to the Settings root ("Keep everything", ‹ or a swipe on an erase step).
func go_root() -> void:
	if _stack.size() <= 1:
		return
	var top: Dictionary = _stack.pop_back()
	while _stack.size() > 1:
		var mid: Dictionary = _stack.pop_back()
		_drop_fill(mid["node"])
		(mid["node"] as Node).queue_free()
	_drop_fill(top["node"])
	page = PAGE_ROOT
	pages.show_page(root_page, false, true, true)
	_apply_chrome()
	_restore_scroll(int(_stack[0]["scroll"]))


## The node of the page shown now.
func page_node() -> Control:
	return pages.current


## True while a license page or the Parts list is still being laid out.
func is_filling() -> bool:
	return not _fills.is_empty()


func _push(id: StringName, box: VBoxContainer, page_title_key: StringName, plain_title: String) -> void:
	var cur: Dictionary = _stack.back()
	cur["scroll"] = scroll.scroll_vertical
	_stack.append({"id": id, "node": box, "title_key": page_title_key, "title": plain_title, "scroll": 0})
	page = id
	if id == PAGE_ERASE_1 or id == PAGE_ERASE_2:
		_disarm_erase()
	pages.show_page(box, true)
	scroll.scroll_vertical = 0
	_apply_chrome()


func _reset_to_root() -> void:
	_fills.clear()
	set_process(false)
	while _stack.size() > 1:
		var top: Dictionary = _stack.pop_back()
		(top["node"] as Node).queue_free()
	page = PAGE_ROOT
	pages.show_now(root_page)
	_stack[0]["scroll"] = 0
	scroll.scroll_vertical = 0
	_erase_busy = false
	_apply_chrome()


func _title_of(entry: Dictionary) -> String:
	var plain: String = entry["title"]
	var key: StringName = entry["title_key"]
	return plain if plain != "" else tr(key)


## The header and footer for the page shown now (§21.1).
func _apply_chrome() -> void:
	var on_root: bool = page == PAGE_ROOT
	var erase: bool = page == PAGE_ERASE_1 or page == PAGE_ERASE_2
	back_button.visible = not on_root
	close_button.visible = on_root and dismissable
	title_label.text = tr(title_key) if on_root else _title_of(_stack.back())
	footer_box.visible = erase
	erase_box.visible = erase
	done_button.visible = not erase
	done_button.text_key = &"UI_DONE_BTN" if on_root else &"UI_BACK_BTN"
	if erase:
		var final: bool = page == PAGE_ERASE_2
		erase_yes.text_key = &"ERASE_FINAL_YES" if final else &"ERASE_CONFIRM_YES"
		erase_no.text_key = &"ERASE_FINAL_NO" if final else &"ERASE_CONFIRM_NO"
		erase_failed.visible = false


func _restore_scroll(value: int) -> void:
	# After the page's own layout, so its height is known.
	get_tree().process_frame.connect(_apply_scroll.bind(value), CONNECT_ONE_SHOT)


func _apply_scroll(value: int) -> void:
	scroll.scroll_vertical = value


func _on_page_settled() -> void:
	if page == PAGE_ERASE_1 or page == PAGE_ERASE_2:
		_arm_erase_later()


func _page_box(box_name: String, gap: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = box_name
	box.add_theme_constant_override(&"separation", gap)
	return box


func _text_label(type: StringName, text: String) -> Label:
	var l := Label.new()
	l.theme_type_variation = type
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = text
	return l


## A list item for the erase step: a 6 pt ink dot on the first line, the text wrapping beside it (§21.2).
func _bullet(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	var label: Label = _text_label(&"BodyLabel", text)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var dot := Control.new()
	dot.name = "Dot"
	dot.custom_minimum_size = Vector2(BULLET, BULLET)
	dot.size_flags_vertical = Control.SIZE_FILL
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.draw.connect(func() -> void:
		var line_h: float = label.get_line_height(0) if label.get_line_count() > 0 else dot.size.y
		dot.draw_circle(Vector2(BULLET * 0.5, line_h * 0.5), BULLET * 0.5,
			dot.get_theme_color(&"ink", ThemeBuilder.PALETTE_TYPE)))
	row.add_child(dot)
	row.add_child(label)
	return row


# ------------------------------------------------------------------ license layout over frames (§21.4)
func _process(_delta: float) -> void:
	_fill_step(false)


## Adds the next part of each pending page: about a screen on the first call, then CHARS_PER_FRAME (or
## ROWS_PER_FRAME rows) a frame, so opening the longest license at 150% never stalls the push.
func _fill_step(first: bool) -> void:
	var still: Array[Dictionary] = []
	for job: Dictionary in _fills:
		var box: VBoxContainer = job["box"]
		if not is_instance_valid(box) or box.is_queued_for_deletion():
			continue
		var items: Array = job["items"]
		var i: int = job["i"]
		var used: int = 0
		if job["kind"] == &"parts":
			var end: int = mini(i + ROWS_PER_FRAME, items.size())
			while i < end:
				var part_name: String = items[i]
				var row := LinkRow.new()
				row.name = "Part%d" % i
				row.set_plain_title(part_name)
				row.pressed.connect(open_part.bind(part_name))
				box.add_child(row)
				row.set_plain_title(part_name)
				i += 1
		else:
			var budget: int = FIRST_FRAME_CHARS if first else CHARS_PER_FRAME
			while i < items.size() and (used == 0 or used < budget):
				var b: Dictionary = items[i]
				box.add_child(_block(b))
				used += maxi(str(b["text"]).length(), 40)
				i += 1
		job["i"] = i
		if i < items.size():
			still.append(job)
	_fills = still
	set_process(not _fills.is_empty())


func _block(b: Dictionary) -> Control:
	var kind: StringName = b["kind"]
	if kind == LicenseText.KIND_RULE:
		return HSeparator.new()
	var l: Label = _text_label(&"SectionLabel" if kind == LicenseText.KIND_HEADING else &"BodyLabel", str(b["text"]))
	return l


func _drop_fill(node: Variant) -> void:
	var still: Array[Dictionary] = []
	for job: Dictionary in _fills:
		if job["box"] != node:
			still.append(job)
	_fills = still
	set_process(not _fills.is_empty())


# ------------------------------------------------------------------ erase (§21.2)
## While guarded the button looks normal but a tap does nothing, so it sends no tap feedback either. Armed,
## step 1's Continue taps as usual; step 2's Erase everything never makes a sound or haptic (ux §21.2).
func _disarm_erase() -> void:
	_erase_armed = false
	_arm_token += 1
	erase_yes.feedback_moment = &""


func _arm_erase_later() -> void:
	_arm_token += 1
	var token: int = _arm_token
	get_tree().create_timer(ERASE_GUARD_S * UiMotion.time_scale).timeout.connect(func() -> void:
		if token == _arm_token:
			_erase_armed = true
			erase_yes.feedback_moment = &"tap" if page == PAGE_ERASE_1 else &"")


## True once the destructive button takes taps (500 ms after its page settled).
func is_erase_armed() -> bool:
	return _erase_armed


func _on_erase_yes() -> void:
	if not _erase_armed or _erase_busy:
		return
	if page == PAGE_ERASE_1:
		_open_erase_final()
	elif page == PAGE_ERASE_2:
		_erase_busy = true
		erase_confirmed.emit()


## erase_all_data() returned an error: the cover has lifted back onto step 2, which now says so in words
## above the buttons, and "Erase everything" retries (§21.2).
func show_erase_failed() -> void:
	_erase_busy = false
	erase_failed.text = tr(&"ERASE_FAILED")
	erase_failed.visible = true
	_disarm_erase()
	_arm_erase_later()
