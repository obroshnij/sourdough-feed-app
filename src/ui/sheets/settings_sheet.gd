class_name SettingsSheet
extends Sheet
## Settings (ux-design §14.3, §21.1, Phase 8 order §26.6): a full sheet with one Done, groups split by dividers with
## no titles:
## 1 Daily share reminder (toggle) and Reminder time (a value row, hidden while the reminder is off) | 2 Warning alert
## (§21.5; hidden with its divider when there's no plugin) | 3 Vibration, Reduce motion, Keep messages on screen,
## Time-lapse on return, then the text size note ("Text size follows your iPhone's Text Size setting.") | 4 Privacy,
## Credits and licenses (LinkRows) | 5 Start a new starter (§26.7, as Session.start_over_row() says: hidden, the
## confirm page, or the mold discard flow while moldy), then Erase all data (LinkRow, last, hidden while is_first_run()).
## There is no Sound or Volume row (D-081): the phone's volume buttons and silent switch control the sound. There is
## no text size row either (D-128): the step comes from the iPhone's Text Size (Session.text_size_step()).
## Sub-pages replace the content, never a sheet over a sheet: the reminder time picker (§26.5), Privacy (§21.3),
## Credits, a license page, Godot's parts and one part (§21.4), the start-over confirm (§26.7) and the two erase
## steps (§21.2). A sub-page's header is ‹ plus its title; a swipe down on the header goes back one level. Read-only
## pages pin Back; the start-over and erase pages pin their two buttons; the time picker pins nothing, as any chip tap
## goes back. Back restores the page's scroll. Done exists only on the root.
## Reduce motion stays an in-app setting because Godot 4.7.2 can't read the phone's value.

signal reduce_motion_toggled(on: bool)
## &"haptics", &"keep_messages" or &"show_time_lapse".
signal toggle_changed(setting: StringName, on: bool)
## Step 2's "Erase everything" (§21.2). UiRoot covers the screen, then calls Session.erase_all_data().
signal erase_confirmed()
## "Start a new starter" on its confirm page (§26.7). UiRoot puts up the STOP layer, closes Settings, applies
## DiscardStarterAction.to_empty_jar(&"retired") and opens restart naming.
signal start_over_confirmed()
## The start-over row while moldy (§26.7): UiRoot closes Settings and opens today's mold discard flow.
signal start_over_mold()

const PAGE_ROOT: StringName = &"root"
const PAGE_SHARE_TIME: StringName = &"share_time"
const PAGE_PRIVACY: StringName = &"privacy"
const PAGE_CREDITS: StringName = &"credits"
const PAGE_LICENSE: StringName = &"license"
const PAGE_PARTS: StringName = &"parts"
const PAGE_PART: StringName = &"part"
const PAGE_ERASE_1: StringName = &"erase_1"
const PAGE_ERASE_2: StringName = &"erase_2"
const PAGE_START_OVER: StringName = &"start_over"

## ux §21.2: a destructive button ignores taps until this long after its page's transition ends.
const ERASE_GUARD_S: float = 0.5
## ux §21.4: license text is laid out over frames so the 200 ms push never stalls. The first frame lays out
## about a screen; later frames a little more each, and the Parts list a batch of rows each.
const FIRST_FRAME_CHARS: int = 1600
const CHARS_PER_FRAME: int = 2400
const ROWS_PER_FRAME: int = 24
## The smallest the Privacy page's address shrinks to.
const ADDRESS_MIN_PT: int = 12
const BULLET: float = 6.0
## The time picker (ux §26.5): 3 across at 100% and 125%, 2 across at 150%, 8 pt gaps.
const TIME_GAP: int = 8
const TIME_COLUMNS: int = 3
const TIME_COLUMNS_LARGEST: int = 2
## The text size note's "Aa" icon (art's), when it's there.
const TEXT_SIZE_ICON: String = "res://assets/icons/ui_textsize.svg"
const NOTE_ICON: float = 24.0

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
## The start-over page's two lists (game-copy §3.10): what you keep ({name} in the first), and what starts fresh.
const START_OVER_KEEP: Array[StringName] = [&"START_OVER_KEEP_1", &"START_OVER_KEEP_2", &"START_OVER_KEEP_3"]
const START_OVER_FRESH: Array[StringName] = [&"START_OVER_FRESH_1", &"START_OVER_FRESH_2"]

var share_box: VBoxContainer = null
var share_row: ToggleRow = null
## The share reminder's note while iOS says no (NOTIF_PERM_DENIED_NOTE, as the warning alert's §21.5).
var share_note: Label = null
var share_time_row: ValueLinkRow = null
var text_size_note: HBoxContainer = null
## The time picker's chips, in time order, while its page is open.
var time_chips: Array[TimeChip] = []
## The text step UiRoot applies (1.0, 1.25 or 1.5): the time picker's columns follow it.
var text_scale: float = 1.0
## Settings the share rows read and write when no Session is bound (tests). UiRoot hands it its store.
var store: SettingsStore = null
var reduce_motion_row: ToggleRow = null
var haptics_row: ToggleRow = null
var keep_messages_row: ToggleRow = null
var time_lapse_row: ToggleRow = null
var alert_row: AlertRow = null
var privacy_row: LinkRow = null
var credits_row: LinkRow = null
var erase_row: LinkRow = null
var erase_divider: HSeparator = null
## Group 5's first row (§26.7), above Erase.
var start_over_row: LinkRow = null
## What the row does now: Session.start_over_row() at the last open.
var start_over_mode: StringName = &"hidden"
## The start-over page's pinned footer: "Start a new starter" (Secondary) above "Keep {name}" (Primary).
var start_over_box: VBoxContainer = null
var start_over_yes: SdButton = null
var start_over_no: NamedButton = null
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

var _time_group: ButtonGroup = null
var _time_grid: GridContainer = null
var _syncing: bool = false
## Page stack, root first: {"id", "node", "title_key", "title", "scroll"}.
var _stack: Array[Dictionary] = []
var _erase_armed: bool = false
var _erase_busy: bool = false
var _start_over_busy: bool = false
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
	# 1. The daily share reminder and its time (ux §26.5, §26.6).
	share_box = VBoxContainer.new()
	share_box.name = "ShareReminder"
	share_box.add_theme_constant_override(&"separation", 4)
	box.add_child(share_box)
	share_row = ToggleRow.new(&"SETTINGS_SHARE_REMINDER")
	share_row.name = "Toggle"
	share_row.toggled.connect(_on_share_toggled)
	share_box.add_child(share_row)
	share_note = _text_label(&"HintLabel", "")
	share_note.name = "Note"
	share_note.visible = false
	share_box.add_child(share_note)
	share_time_row = ValueLinkRow.new(&"SETTINGS_SHARE_TIME")
	share_time_row.name = "ShareTime"
	share_time_row.pressed.connect(open_share_time)
	box.add_child(share_time_row)
	box.add_child(_divider("Divider1"))
	# 2. Warning alert (§21.5), with its own divider so both hide together.
	alert_row = AlertRow.new()
	box.add_child(alert_row)
	alert_row.divider = _divider("AlertDivider")
	box.add_child(alert_row.divider)
	alert_row.toggled_by_player.connect(_on_alert_toggled)
	alert_row.open_settings_pressed.connect(func() -> void: SessionSeam.open_settings(session))
	alert_row.show_state(SessionSeam.UNAVAILABLE, false, false)
	# 3. Vibration, Reduce motion, Keep messages on screen, Time-lapse on return, then the text size note.
	haptics_row = _toggle(box, &"SETTINGS_HAPTICS", &"haptics")
	reduce_motion_row = ToggleRow.new(&"SETTINGS_REDUCE_MOTION")
	reduce_motion_row.name = "ReduceMotion"
	reduce_motion_row.toggled.connect(func(on: bool) -> void:
		if not _syncing:
			reduce_motion_toggled.emit(on))
	box.add_child(reduce_motion_row)
	keep_messages_row = _toggle(box, &"SETTINGS_KEEP_MESSAGES", &"keep_messages")
	time_lapse_row = _toggle(box, &"SETTINGS_TIME_LAPSE", &"show_time_lapse")
	text_size_note = _text_size_note()
	box.add_child(text_size_note)
	box.add_child(_divider("Divider4"))
	# 4. Privacy, Credits and licenses.
	privacy_row = LinkRow.new(&"SETTINGS_PRIVACY")
	privacy_row.name = "Privacy"
	privacy_row.pressed.connect(open_privacy)
	box.add_child(privacy_row)
	credits_row = LinkRow.new(&"SETTINGS_CREDITS")
	credits_row.name = "Credits"
	credits_row.pressed.connect(open_credits)
	box.add_child(credits_row)
	# 5. Start a new starter (§26.7), then Erase all data, last, under their own divider.
	erase_divider = _divider("EraseDivider")
	box.add_child(erase_divider)
	start_over_row = LinkRow.new(&"SETTINGS_START_OVER")
	start_over_row.name = "StartOver"
	start_over_row.pressed.connect(_on_start_over_row)
	start_over_row.visible = false
	box.add_child(start_over_row)
	erase_row = LinkRow.new(&"SETTINGS_ERASE")
	erase_row.name = "Erase"
	erase_row.pressed.connect(open_erase)
	box.add_child(erase_row)


## "Aa" and SETTINGS_TEXT_SIZE_NOTE (ux §26.6): a note, not a control. The icon shows once art's file is in.
func _text_size_note() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "TextSizeNote"
	row.add_theme_constant_override(&"separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(TEXT_SIZE_ICON):
		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.texture = load(TEXT_SIZE_ICON) as Texture2D
		icon.custom_minimum_size = Vector2(NOTE_ICON, NOTE_ICON)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		icon.modulate = get_theme_color(&"ink_muted", ThemeBuilder.PALETTE_TYPE)
		row.add_child(icon)
	var text: Label = _text_label(&"HintLabel", tr(&"SETTINGS_TEXT_SIZE_NOTE"))
	text.name = "Text"
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	return row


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
	start_over_box = VBoxContainer.new()
	start_over_box.name = "StartOverButtons"
	start_over_box.add_theme_constant_override(&"separation", 8)
	start_over_box.visible = false
	footer_box.add_child(start_over_box)
	start_over_yes = SdButton.new(&"START_OVER_YES", SdButton.Variant.SECONDARY)
	start_over_yes.name = "StartOverYes"
	start_over_yes.pressed.connect(_on_start_over_yes)
	start_over_box.add_child(start_over_yes)
	start_over_no = NamedButton.new(&"START_OVER_NO", SdButton.Variant.PRIMARY)
	start_over_no.name = "StartOverNo"
	start_over_no.pressed.connect(go_root)
	start_over_box.add_child(start_over_no)


func _toggle(box: VBoxContainer, key: StringName, setting: StringName) -> ToggleRow:
	var row := ToggleRow.new(key)
	row.name = String(setting).capitalize().replace(" ", "")
	row.toggled.connect(func(on: bool) -> void:
		if not _syncing:
			toggle_changed.emit(setting, on))
	box.add_child(row)
	return row


## Shows the stored haptics, keep-messages and time-lapse values without emitting.
func sync_toggles(store: SettingsStore) -> void:
	_syncing = true
	haptics_row.set_pressed_no_signal(store.haptics)
	keep_messages_row.set_pressed_no_signal(store.keep_messages)
	time_lapse_row.set_pressed_no_signal(store.show_time_lapse)
	for row: ToggleRow in [haptics_row, keep_messages_row, time_lapse_row]:
		row.queue_redraw()
	_syncing = false


## Shows the stored reduce motion value without emitting.
func sync_reduce_motion(reduce_motion: bool) -> void:
	_syncing = true
	reduce_motion_row.set_pressed_no_signal(reduce_motion)
	reduce_motion_row.queue_redraw()
	_syncing = false


## The text step UiRoot applies: the time picker's columns follow it (2 across at 150%).
func set_text_step(step: float) -> void:
	text_scale = step
	if _time_grid != null and is_instance_valid(_time_grid):
		_time_grid.columns = time_columns()


## Redraws the warning alert row from the Session's permission and the player's intent (§21.5).
func sync_alert(animate: bool) -> void:
	alert_row.show_state(SessionSeam.permission(session), SessionSeam.intent(session), animate)


func _refresh_text() -> void:
	super._refresh_text()
	if text_size_note != null:
		(text_size_note.get_node(^"Text") as Label).text = tr(&"SETTINGS_TEXT_SIZE_NOTE")
	if share_note != null and share_note.visible:
		share_note.text = tr(&"NOTIF_PERM_DENIED_NOTE")
	if not _stack.is_empty() and page != PAGE_ROOT and title_label != null:
		title_label.text = _title_of(_stack.back())


func _on_open() -> void:
	_reset_to_root()
	SessionSeam.listen(session, &"notification_permission_changed", _on_permission_changed)
	sync_alert(false)
	sync_share()
	var erasable: bool = session != null and not session.is_first_run()
	start_over_mode = session.start_over_row() if session != null else GameSession.START_OVER_HIDDEN
	start_over_row.visible = start_over_mode != GameSession.START_OVER_HIDDEN
	erase_row.visible = erasable
	erase_divider.visible = erasable or start_over_row.visible


func _on_permission_changed(_state: StringName) -> void:
	if is_open():
		sync_alert(true)
		sync_share(true)


# ------------------------------------------------------------------ the share reminder (ux §26.5)
## The settings the share rows show: the Session's, else the one UiRoot handed over.
func share_settings() -> SettingsStore:
	if session != null and session.get_settings() != null:
		return session.get_settings()
	return store


## Draws the reminder rows. The toggle shows on only while nudges are planned (coordinator's ruling, wave 3d): the
## stored intent is on, the offer is answered (share_offer_seen, here or on the offer card) and iOS has allowed, the
## same three things ShareNudgePrefs plans from. So the default intent (on) shows off until the player answers.
## Without notifications (UNAVAILABLE: the Mac, tests) there is no iOS answer to wait for, so it reads as allowed.
## While iOS is asking it shows off and takes no taps, and the answer slides it (`animate`). iOS says no: off and
## disabled with the warning alert's denied note, as §21.5's row does; Open iOS Settings stays on the warning alert
## row, one row below, because one iOS permission covers both. The time row hides while the toggle is off.
func sync_share(animate: bool = false) -> void:
	var st: SettingsStore = share_settings()
	var intent: bool = st.share_reminder if st != null else true
	var answered: bool = st.share_offer_seen if st != null else false
	var minutes: int = st.share_time_min if st != null else SettingsStore.new("").share_time_min
	var perm: StringName = SessionSeam.permission(session)
	var denied: bool = perm == SessionSeam.DENIED
	var allowed: bool = perm == SessionSeam.GRANTED or perm == SessionSeam.UNAVAILABLE
	var on: bool = intent and answered and allowed
	_syncing = true
	if share_row.button_pressed != on or share_row.is_sliding():
		var secs: float = 0.0
		if animate and share_row.is_visible_in_tree():
			secs = AlertRow.SLIDE_ON_S if on else AlertRow.SLIDE_BACK_S
		share_row.slide_to(on, secs)
	share_row.disabled = denied
	share_row.mouse_filter = Control.MOUSE_FILTER_IGNORE if perm == SessionSeam.ASKING else Control.MOUSE_FILTER_STOP
	share_row.queue_redraw()
	_syncing = false
	share_note.visible = denied
	share_note.text = tr(&"NOTIF_PERM_DENIED_NOTE") if denied else ""
	share_time_row.visible = on
	share_time_row.set_value(Keys.format_time(minutes * 60, 0))


## The player's tap on the reminder toggle: the intent is saved and the offer card marked as seen (architecture
## §18.3), so a tap here answers the offer and the card never comes. Turning it on asks iOS in context when iOS
## hasn't been asked yet (coordinator's ruling 1, ux §26.5), through Session.request_share_permission(), which turns
## the reminder on and never touches the warning alert's setting. The toggle shows off until iOS's answer comes back
## on notification_permission_changed (sync_share). With iOS already allowed it simply turns on. Once iOS has said
## no the toggle is disabled, so it never asks again.
func _on_share_toggled(on: bool) -> void:
	if _syncing:
		return
	if session != null:
		if on and SessionSeam.permission(session) == SessionSeam.NOT_ASKED:
			ask_share_permission(session)
		else:
			session.set_share_reminder(on)
	elif store != null:
		store.share_reminder = on
		store.share_offer_seen = true
	sync_share()


## Asks iOS for the share reminder through Session.request_share_permission() (T1, 3880d20: it turns the reminder on,
## marks the offer seen and never touches the warning alert's setting), or through the seam's stand-in in tests, like
## every other permission call (SessionSeam.override; a stand-in without the call only saves the intent).
static func ask_share_permission(s: GameSession) -> void:
	var fake: Object = SessionSeam.override
	if fake == null:
		s.request_share_permission()
	elif fake.has_method(&"request_share_permission"):
		fake.call(&"request_share_permission")
	else:
		s.set_share_reminder(true)


## The time picker's columns at the current text step.
func time_columns() -> int:
	return TIME_COLUMNS_LARGEST if TypeScale.index_of(text_scale) >= TypeScale.SCALES.size() - 1 else TIME_COLUMNS


## The reminder time sub-page (ux §26.5): 28 chips from 8:00 AM to 9:30 PM in 30 minute steps. The chosen time
## scrolls to the middle when the page opens. One tap picks and goes back; a tap on the chosen time goes back too.
func open_share_time() -> void:
	var box: VBoxContainer = _page_box("ShareTimes", 12)
	_time_grid = GridContainer.new()
	_time_grid.name = "Times"
	_time_grid.columns = time_columns()
	_time_grid.add_theme_constant_override(&"h_separation", TIME_GAP)
	_time_grid.add_theme_constant_override(&"v_separation", TIME_GAP)
	box.add_child(_time_grid)
	_time_group = ButtonGroup.new()
	time_chips.clear()
	var st: SettingsStore = share_settings()
	var chosen_min: int = st.share_time_min if st != null else SettingsStore.new("").share_time_min
	var chosen: TimeChip = null
	var m: int = SettingsStore.SHARE_TIME_MIN
	while m <= SettingsStore.SHARE_TIME_MAX:
		var chip := TimeChip.new(m)
		chip.name = "Time%02d%02d" % [floori(m / 60.0), m % 60]
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.button_group = _time_group
		chip.pressed.connect(_on_time_chosen.bind(m))
		_time_grid.add_child(chip)
		time_chips.append(chip)
		if m == chosen_min:
			chosen = chip
		m += SettingsStore.SHARE_TIME_STEP
	if chosen != null:
		chosen.set_pressed_no_signal(true)
	_push(PAGE_SHARE_TIME, box, &"SETTINGS_SHARE_TIME", "")
	if chosen != null:
		get_tree().process_frame.connect(_center_chip.bind(chosen), CONNECT_ONE_SHOT)


## The chosen chip.
func chosen_time_chip() -> TimeChip:
	for chip: TimeChip in time_chips:
		if is_instance_valid(chip) and chip.button_pressed:
			return chip
	return null


## Scrolls so `chip` sits in the middle of the visible area (after the page's own layout).
func _center_chip(chip: TimeChip) -> void:
	if not is_instance_valid(chip) or page != PAGE_SHARE_TIME:
		return
	var y_in_content: float = chip.get_global_rect().get_center().y - content.get_global_rect().position.y
	scroll.scroll_vertical = maxi(int(y_in_content - scroll.size.y * 0.5), 0)


func _on_time_chosen(minutes: int) -> void:
	var st: SettingsStore = share_settings()
	if st != null and SettingsStore.is_share_time(minutes) and st.share_time_min != minutes:
		st.share_time_min = minutes
		if session != null:
			session.save_settings()
	go_back()
	sync_share()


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
	box.add_child(_policy_line())
	_push(PAGE_PRIVACY, box, &"PRIVACY_TITLE", "")


## PRIVACY_BODY_7: where the full policy is. Plain text that opens nothing (hard rule 6). The address, its last word,
## gets a line of its own and shrinks to fit it, so it is never cut off or split: at 150% on the SE it is wider than
## the page.
func _policy_line() -> VBoxContainer:
	var text: String = tr(&"PRIVACY_BODY_7")
	var at: int = text.rfind(" ")
	var line: VBoxContainer = _page_box("Policy", 0)
	line.add_child(_text_label(&"BodyLabel", text.left(maxi(at, 0))))
	var address := FitLabel.new()
	address.name = "Address"
	address.theme_type_variation = &"BodyLabel"
	address.floor_pt = ADDRESS_MIN_PT
	address.text = text.substr(at + 1)
	line.add_child(address)
	return line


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
	if _guarded(id):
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
	_start_over_busy = false
	_apply_chrome()


func _title_of(entry: Dictionary) -> String:
	var plain: String = entry["title"]
	var key: StringName = entry["title_key"]
	return plain if plain != "" else tr(key)


## The header and footer for the page shown now (§21.1).
func _apply_chrome() -> void:
	var on_root: bool = page == PAGE_ROOT
	var erase: bool = page == PAGE_ERASE_1 or page == PAGE_ERASE_2
	var starting_over: bool = page == PAGE_START_OVER
	back_button.visible = not on_root
	close_button.visible = on_root and dismissable
	title_label.text = tr(title_key) if on_root else _title_of(_stack.back())
	footer_box.visible = erase or starting_over
	erase_box.visible = erase
	start_over_box.visible = starting_over
	done_button.visible = not erase and not starting_over and page != PAGE_SHARE_TIME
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
	if _guarded(page):
		_arm_erase_later()


## The pages whose destructive button waits ERASE_GUARD_S after the page settles (§21.2, §26.7).
static func _guarded(id: StringName) -> bool:
	return id == PAGE_ERASE_1 or id == PAGE_ERASE_2 or id == PAGE_START_OVER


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
	start_over_yes.feedback_moment = &""


func _arm_erase_later() -> void:
	_arm_token += 1
	var token: int = _arm_token
	get_tree().create_timer(ERASE_GUARD_S * UiMotion.time_scale).timeout.connect(func() -> void:
		if token == _arm_token:
			_erase_armed = true
			erase_yes.feedback_moment = &"tap" if page == PAGE_ERASE_1 else &""
			start_over_yes.feedback_moment = &"tap")


## True once the destructive button (Erase's or Start a new starter's) takes taps (500 ms after its page settled).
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


# ------------------------------------------------------------------ start a new starter (§26.7)
## The row: the confirm page, or while moldy today's mold discard flow (UiRoot's), as Session.start_over_row() says.
func _on_start_over_row() -> void:
	if session != null:
		start_over_mode = session.start_over_row()
	match start_over_mode:
		GameSession.START_OVER_MOLD_FLOW:
			start_over_mold.emit()
		GameSession.START_OVER_ROW:
			open_start_over()


## The confirm page (b_start_over): the story, what you keep, what starts fresh and a pointer to Erase all data. One
## step only: nothing is lost for good (the journal keeps the old chapter and its memorial page).
func open_start_over() -> void:
	var starter_name: String = session.get_starter().name if session != null else ""
	var args: Dictionary = {"name": starter_name}
	var box: VBoxContainer = _page_box("StartOver", 12)
	box.add_child(_text_label(&"BodyLabel", _named(&"START_OVER_BODY", args)))
	for part: Array in [["Keep", &"START_OVER_KEEP_HEAD", START_OVER_KEEP], ["Fresh", &"START_OVER_FRESH_HEAD", START_OVER_FRESH]]:
		var head: Label = _text_label(&"SectionLabel", tr(part[1] as StringName))
		head.name = "%sHead" % part[0]
		box.add_child(head)
		var list := VBoxContainer.new()
		list.name = part[0] as String
		list.add_theme_constant_override(&"separation", 8)
		box.add_child(list)
		for key: StringName in part[2] as Array[StringName]:
			list.add_child(_bullet(_named(key, args)))
	var hint: Label = _text_label(&"HintLabel", tr(&"START_OVER_ERASE_HINT"))
	hint.name = "EraseHint"
	box.add_child(hint)
	start_over_no.args = args
	_start_over_busy = false
	_push(PAGE_START_OVER, box, &"START_OVER_TITLE", "")


func _on_start_over_yes() -> void:
	if not _erase_armed or _start_over_busy or page != PAGE_START_OVER:
		return
	_start_over_busy = true
	start_over_confirmed.emit()


## A catalog line with {name} filled in.
func _named(key: StringName, args: Dictionary) -> String:
	return session.format_text(key, args) if session != null else tr(key).format(args)


## An SdButton whose catalog text carries arguments ("Keep {name}"). The text still comes only from its key.
class NamedButton:
	extends SdButton

	var args: Dictionary = {}:
		set(v):
			args = v
			_refresh_text()

	func _refresh_text() -> void:
		super._refresh_text()
		if is_node_ready() and text_key != &"" and not args.is_empty():
			text = tr(text_key).format(args)
			accessibility_name = text
