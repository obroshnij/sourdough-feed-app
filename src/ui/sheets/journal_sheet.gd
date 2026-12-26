class_name JournalSheet
extends Sheet
## The journal (ux-design §14.1 and §14.2, game-copy §11, D-017, D-068): a starter card on top (the name,
## "Since", the trait row once revealed, Rename), then the timeline newest first, one chapter per starter:
## feeds, events (the trait page), unlock milestones, Day one, renames and memorial pages. Order is the
## journal's uid order (Session.get_journal()), never at_unix, which can run backwards across a clock hold
## (architecture §5.3). Every line renders through Session.format_text(), so the save holds keys and args,
## never text. A journal_appended that repeats a uid replaces that row (OD-22's merged place moves): the
## open journal rebuilds from the Session's list, which already holds the merged entry.
## Rename replaces the journal's content (no sheet over a sheet): 16 characters at most after trimming;
## empty or unchanged writes nothing.

## Phase 8 (mechanics §17.4, ux §26.11): `spill`, the line for what ran over the top, with its wipe-up body.
const SHOWN_KINDS: Array[StringName] = [&"feed", &"event", &"milestone", &"memorial", &"rename", &"spill"]
const NAME_MAX: int = 16
## ux §14.1: a tap on the trait row flashes its entry (surface_alt, 600 ms).
const FLASH_S: float = 0.6

var rows: int = 0
## uid -> the row's first control, so a merged uid stays one row and the trait row can scroll to it.
var row_for_uid: Dictionary[int, Control] = {}
var page: StringName = &"journal"
var trait_row: SdButton = null
var rename_field: LineEdit = null
var starter_name_label: FitLabel = null

var _trait_uid: int = 0
var _bound: GameSession = null


func _init() -> void:
	sheet_id = &"journal"
	title_key = &"JOURNAL_SCREEN_TITLE"
	height_kind = Sheet.Height.FULL


func _on_open() -> void:
	if session != null and _bound != session:
		_bound = session
		session.journal_appended.connect(_on_appended)
	page = &"journal"
	rebuild()


func _on_appended(_entry: JournalEntry) -> void:
	if is_open() and page == &"journal":
		rebuild()


func rebuild() -> void:
	page = &"journal"
	title_key = &"JOURNAL_SCREEN_TITLE"
	_refresh_text()
	done_button.text_key = &"UI_DONE_BTN"
	# Deferred: the press that confirmed a rename still sends its own moment after this runs.
	done_button.set_deferred(&"feedback_moment", &"tap")
	clear_content()
	rows = 0
	row_for_uid.clear()
	trait_row = null
	if session == null:
		return
	var entries: Array[JournalEntry] = session.get_journal()
	_trait_uid = 0
	var current_id: String = session.get_starter().id
	for e: JournalEntry in entries:
		if e.starter_id == current_id and e.kind == &"event" and str(e.data.get("event_id", "")) == "trait_revealed":
			_trait_uid = e.uid
	if not session.is_jar_empty():
		_starter_card()
	var offset: int = session.local_utc_offset_s()
	var last_day: String = ""
	var last_starter: String = current_id
	for i: int in range(entries.size() - 1, -1, -1):
		var e: JournalEntry = entries[i]
		if not SHOWN_KINDS.has(e.kind):
			continue
		if e.starter_id != last_starter and e.kind != &"memorial":
			# A chapter per starter: an earlier starter's lines sit under its own heading.
			last_starter = e.starter_id
			last_day = ""
		var day: String = Keys.format_date(e.at_unix, offset)
		if day != last_day:
			last_day = day
			add_label(&"HintLabel", day)
		var first: Control = _memorial(e) if e.kind == &"memorial" else _entry(e)
		if first != null:
			row_for_uid[e.uid] = first
		rows += 1
	if rows == 0:
		add_label(&"SectionLabel", tr(&"JOURNAL_EMPTY_TITLE"))
		add_label(&"BodyLabel", tr(&"JOURNAL_EMPTY_BODY"))


## The starter card (ux §14.1): name in the display face, "Since", the trait row once revealed (never on the
## main screen), and Rename.
func _starter_card() -> void:
	var s: StarterState = session.get_starter()
	var card := PanelContainer.new()
	card.name = "StarterCard"
	card.theme_type_variation = &"CardPanel"
	content.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 4)
	card.add_child(box)
	starter_name_label = FitLabel.new()
	starter_name_label.name = "StarterName"
	starter_name_label.theme_type_variation = &"NameLabel"
	starter_name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(starter_name_label)
	starter_name_label.set_fit_text(s.name)
	var since := Label.new()
	since.theme_type_variation = &"HintLabel"
	since.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	since.text = session.format_text(&"JOURNAL_CHAPTER_SINCE",
		{"start_date": Keys.format_date(s.born_unix, session.local_utc_offset_s())})
	box.add_child(since)
	var trait_id: StringName = session.get_trait()
	if trait_id != &"":
		trait_row = SdButton.new(StringName("TRAIT_%s_JOURNAL_TITLE" % Keys.up(trait_id)), SdButton.Variant.TEXT)
		trait_row.name = "TraitRow"
		trait_row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		trait_row.icon = UiIcon.texture(&"ui_chevron_right") if _trait_uid > 0 else null
		trait_row.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		trait_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		trait_row.pressed.connect(_show_trait_entry)
		box.add_child(trait_row)
	var rename := SdButton.new(&"JOURNAL_RENAME_BTN", SdButton.Variant.SECONDARY)
	rename.name = "Rename"
	rename.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rename.pressed.connect(show_rename)
	box.add_child(rename)


## Scrolls the timeline to the trait entry and flashes it. Without the entry (dropped by the cap), nothing.
func _show_trait_entry() -> void:
	var target: Control = row_for_uid.get(_trait_uid, null)
	if target == null:
		return
	scroll.ensure_control_visible(target)
	if UiMotion.reduce:
		return
	var tw: Tween = create_tween()
	target.modulate = get_theme_color(&"surface_alt", ThemeBuilder.PALETTE_TYPE)
	tw.tween_property(target, "modulate", UiPalette.NO_TINT, FLASH_S * UiMotion.time_scale)


func _entry(e: JournalEntry) -> Control:
	var head: Label = add_label(&"SectionLabel", session.format_text(e.text_key, _args(e)))
	var body: StringName = e.body_key()
	if body != &"":
		add_label(&"BodyLabel", session.format_text(body, _args(e)))
	return head


## A memorial page inside the journal (narrative §9.3): the name, the dates, the epitaph, the cause and the
## "Character" stat when a trait was revealed.
func _memorial(e: JournalEntry) -> Control:
	var m: Memorial = Memorial.from_dict(e.data)
	if m == null:
		return null
	var head: Label = add_label(&"TitleLabel", session.format_text(&"MEMORIAL_TITLE", {"name": m.name}))
	add_label(&"HintLabel", session.format_text(&"MEMORIAL_DATES", m.dates_args()))
	add_label(&"BodyLabel", tr(m.epitaph_key()))
	add_label(&"BodyLabel", session.format_text(m.cause_key(), m.cause_args()))
	if m.trait_id != &"":
		add_label(&"HintLabel", "%s: %s" % [tr(&"MEMORIAL_STAT_TRAIT"), tr(StringName("TRAIT_%s_NAME" % Keys.up(m.trait_id)))])
	return head


## The entry's args plus the fields its keys use from data ({name} on Day one and renames).
func _args(e: JournalEntry) -> Dictionary:
	var args: Dictionary = e.data.duplicate()
	args.merge(e.args, true)
	return args


# ------------------------------------------------------------------ rename (ux §14.2)
func show_rename() -> void:
	page = &"rename"
	clear_content()
	title_key = &"JOURNAL_RENAME_TITLE"
	_refresh_text()
	var back := SdButton.new(&"", SdButton.Variant.TEXT)
	back.name = "Back"
	back.icon = UiIcon.texture(&"ui_back")
	back.a11y_key = &"UI_BACK_A11Y"
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(rebuild)
	content.add_child(back)
	rename_field = LineEdit.new()
	rename_field.name = "RenameField"
	rename_field.max_length = NAME_MAX
	rename_field.custom_minimum_size = Vector2(0, 52)
	rename_field.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	rename_field.accessibility_name = tr(&"NAME_FIELD_A11Y")
	rename_field.text = session.get_starter().name
	rename_field.text_submitted.connect(func(_t: String) -> void: _on_done())
	content.add_child(rename_field)
	var suggest := SdButton.new(&"NAME_BTN_SUGGEST", SdButton.Variant.TEXT)
	suggest.name = "Suggest"
	suggest.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var presses: Array[int] = [0]
	suggest.pressed.connect(func() -> void:
		presses[0] += 1
		rename_field.text = tr(session.name_suggestion_key(presses[0])))
	content.add_child(suggest)
	done_button.text_key = &"NAME_BTN_CONFIRM"
	done_button.feedback_moment = &"name"
	if rename_field.is_inside_tree():
		rename_field.grab_focus()
		rename_field.select_all()


func _on_done() -> void:
	if page != &"rename":
		close()
		return
	var new_name: String = rename_field.text.strip_edges()
	if new_name != "" and new_name != session.get_starter().name:
		session.apply(RenameAction.new(new_name))
	else:
		done_button.feedback_moment = &"tap"
	rebuild()
	if not UiMotion.reduce and starter_name_label != null:
		starter_name_label.pivot_offset = starter_name_label.size * 0.5
		var tw: Tween = create_tween()
		tw.tween_property(starter_name_label, "scale", Vector2.ONE * UiMotion.STATUS_PULSE, 0.125 * UiMotion.time_scale)
		tw.tween_property(starter_name_label, "scale", Vector2.ONE, 0.125 * UiMotion.time_scale)


func close() -> void:
	page = &"journal"
	done_button.text_key = &"UI_DONE_BTN"
	done_button.set_deferred(&"feedback_moment", &"tap")
	super.close()
