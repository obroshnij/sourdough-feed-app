class_name Sheet
extends Control
## Sheet (ux-design §3, §6, §15, §17): peek 42%, half 60%, fit (header + content + footer) or full
## (screen - safe top - 12). D-062: a non-full sheet's top edge stays at least 160 pt below safe top + 8, so the
## jar band above it is never shorter than that; past the cap a fit sheet's content scrolls, with the header
## and footer pinned and a fade at the bottom of the scroll area (the overflow cue). Surface, top radius 24, a 36 x 5 grabber, a title with a 48 pt Close, scrolling content, and a
## Done pinned to the bottom (the E-zone twin of Close). A full-screen scrim (ink at 30%, STOP) blocks the
## 3D view while the sheet is open; tapping it closes the sheet unless `dismiss_on_scrim` is off.
## Swipe down on the header closes it at 25% of its height or 700 pt/s.
## Open 300 ms cubic out, close 220 ms cubic in; reduce motion fades in 150 / out 120 ms.
## Subclasses fill `content` in `_build_content()` and refresh it in `_on_open()`, each time it opens.
## The footer button is Done by default; a sheet can make it its primary action (feed: Mix) and override
## `_on_done()`. Attention sheets that can't be deferred turn off `dismissable`: no Close, no scrim tap, no
## swipe.

signal opened(sheet_id: StringName)
signal closed(sheet_id: StringName)
## The open sheet's height changed (a fit sheet's content grew or shrank, the text size changed). UiRoot
## re-sends jar_region_changed (ux-design §3).
signal height_changed(sheet_id: StringName)

enum Height { PEEK, HALF, FULL, FIT }

const SHARES: Dictionary[Height, float] = {Height.PEEK: 0.42, Height.HALF: 0.60}
## D-062: the jar band above a non-full sheet is at least this tall, measured from safe top + BAND_TOP_GAP.
const JAR_BAND: float = 160.0
const BAND_TOP_GAP: float = 8.0
const FULL_TOP_GAP: float = 12.0
## ux §15: a fit sheet's height change (the place dial opening) takes 220 ms, cubic out.
const RESIZE_S: float = 0.22
## ux §3: the overflow cue is a 24 pt fade to the surface color at the bottom of the scroll area.
const FADE_H: float = 24.0
const GRABBER := Vector2(36, 5)
## An open sheet follows its content's height at most this many times in one frame. More means a layout
## feedback loop (the content's height moves the sheet, and the sheet's move changes the content again).
## Every step of such a loop is a deferred layout call, so it never leaves the frame: the game hangs and the
## engine's message queue overflows (the QA-P5-2 crash). Past the limit the sheet stops following its content
## for the rest of the frame and reports one error, so a test fails at once instead of flooding the log.
const MAX_REMEASURES_PER_FRAME: int = 16
## D-080: float noise, in quarter points, that the panel's quarter-point rounding ignores.
const QUARTER_SLACK: float = 0.001

@export var sheet_id: StringName = &""
@export var title_key: StringName = &""
@export var height_kind: Height = Height.HALF
@export var dismiss_on_scrim: bool = true
## Overrides the height share when above 0.
@export var custom_share: float = 0.0
## PEEK or HALF: grow to the content's fit height when that is taller than the share (the inspect grid, §10).
@export var grow_to_fit: bool = false
@export var done_key: StringName = &"UI_DONE_BTN"
@export var done_primary: bool = false

## Set by UiRoot. Sheets read Session outputs and change the game only through session.apply().
var session: GameSession = null
## False for sheets that must be acted on: hides Close, ignores the scrim and swipes.
var dismissable: bool = true:
	set(v):
		dismissable = v
		if close_button != null:
			close_button.visible = v

var content: VBoxContainer = null
## Pinned between the scroll area and the footer button (the feed sheet's result block). Empty by default.
var footer_box: VBoxContainer = null
var scroll: ScrollContainer = null
var scrim: ColorRect = null
var panel: PanelContainer = null
var title_label: Label = null
var close_button: IconButton = null
var done_button: SdButton = null

var _insets: SafeInsets = SafeInsets.new()
var _footer_pad: Control = null
var _header: Control = null
var _slide: float = 1.0
var _open: bool = false
var _tween: Tween = null
var _drag_active: bool = false
var _drag_start_y: float = 0.0
var _drag_offset: float = 0.0
var _drag_last_y: float = 0.0
var _drag_last_t: float = 0.0
var _drag_speed: float = 0.0
var _body: VBoxContainer = null
## D-080: the scroll area's wrapper. Its right margin is minus the scrollbar's reserved width, so only the
## scroll area reaches into the panel's right padding: the content ends where the header and footer do, and the
## bar sits in the padding.
var _scroll_reach: MarginContainer = null
var _fade: TextureRect = null
## The height drawn now; it eases toward sheet_height() when the content resizes while open.
var _shown_h: float = -1.0
var _resize_tween: Tween = null
var _last_h: float = -1.0
## The frame of the last height change from _on_content_resized, and how many it made in that frame.
var _remeasure_frame: int = -1
var _remeasures: int = 0


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build()
	_build_content(content)
	_refresh_text()
	resized.connect(_layout)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_refresh_text()
	elif what == NOTIFICATION_THEME_CHANGED:
		_apply_scroll_reach()


func is_open() -> bool:
	return _open


## An open, close, resize or drag-back animation is running (AC-23.2: the idle frame cap waits for it).
func is_animating() -> bool:
	return (_tween != null and _tween.is_running()) or (_resize_tween != null and _resize_tween.is_running()) \
		or _drag_active


func set_insets(insets: SafeInsets) -> void:
	_insets = insets
	if is_node_ready():
		_layout()


## The sheet's height for the current screen, before any drag.
func sheet_height() -> float:
	var h: float = size.y
	if height_kind == Height.FULL:
		return h - _insets.top - FULL_TOP_GAP
	var want: float = fit_height()
	if height_kind != Height.FIT:
		var share: float = custom_share if custom_share > 0.0 else SHARES[height_kind]
		want = maxf(h * share, want) if grow_to_fit else h * share
	return minf(want, max_height())


## D-062: the tallest a non-full sheet may be, so at least JAR_BAND of jar stays visible above it.
func max_height() -> float:
	return maxf(size.y - _insets.top - BAND_TOP_GAP - JAR_BAND, 0.0)


## The top of the jar band while a non-full sheet is open (the HUD is tucked away, ux §3).
func band_top() -> float:
	return _insets.top + BAND_TOP_GAP


## Header + content + footer at their minimum heights, plus the panel's padding (ux §3 "Fit sheet").
func fit_height() -> float:
	if _body == null:
		return 0.0
	var sep: float = float(_body.get_theme_constant(&"separation"))
	var total: float = 0.0
	var shown: int = 0
	for child: Node in _body.get_children():
		var c: Control = child as Control
		if c == null or not c.visible:
			continue
		total += content.get_combined_minimum_size().y if c == _scroll_reach else c.get_combined_minimum_size().y
		shown += 1
	total += sep * maxf(shown - 1, 0)
	var box: StyleBox = panel.get_theme_stylebox(&"panel")
	if box != null:
		total += box.get_minimum_size().y
	return ceilf(total)


## The panel's inner width from the sheet's own geometry: the screen less the safe sides and the panel's
## padding. Unlike a child's size it's right before the first layout and while the sheet is hidden, so
## width-driven layouts (tile rows, the place grid, the feed caption) never decide from a stale width.
func inner_width() -> float:
	var pad: float = 40.0
	if panel != null:
		var box: StyleBox = panel.get_theme_stylebox(&"panel")
		if box != null:
			pad = box.get_minimum_size().x
	return maxf(size.x - _insets.left - _insets.right - pad, 0.0)


## The content's width, the same whether or not it scrolls (D-080): inner_width(). The scroll area keeps the
## scrollbar's width free (SCROLL_MODE_RESERVE) and reaches that far into the panel's right padding.
func content_width() -> float:
	return inner_width()


## The scrollbar's reserved width.
func scrollbar_width() -> float:
	return scroll.get_v_scroll_bar().get_combined_minimum_size().x if scroll != null else 0.0


## True when the content is taller than the scroll area (the overflow cue shows).
func is_scrolling() -> bool:
	return scroll != null and content.get_combined_minimum_size().y > scroll.size.y + 0.5


## The sheet's top edge once open, in this control's coordinates: where the panel's top settles (D-080, whole
## quarter points), so the jar band ends exactly at the panel.
func open_top() -> float:
	return _panel_bottom(0.0) - panel_height(sheet_height())


## D-080: the panel's drawn height for a sheet height `h`, in whole quarter points. Rounded up so a fit sheet's
## content always fits, but never past the jar band's cap. A quarter point is exact in the engine's 32-bit floats,
## so the panel's height comes out exactly the same at every step of a slide or drag. With a free float the
## engine's edge math made a 283 pt panel 282.99994 at some steps, the body's box layout cut its 274.99994 pt
## down to 274 when anything re-sorted it, and the scroll area came out 1 pt short of its content: the bar and
## the fade showed on a still sheet, and stayed until the next real resize.
func panel_height(h: float) -> float:
	var q: float = _quarter_up(h)
	if height_kind != Height.FULL:
		q = minf(q, floorf(max_height() * 4.0 + QUARTER_SLACK) * 0.25)
	return maxf(q, 0.0)


## D-080: the panel's bottom edge for a slide or drag `shift`, rounded up to a whole quarter point. At rest it is
## the screen's bottom edge.
func _panel_bottom(shift: float) -> float:
	return _quarter_up(size.y + shift)


## `v` rounded up to a whole quarter point. Float noise just above a quarter (283.0000001) stays on it.
static func _quarter_up(v: float) -> float:
	return ceilf(v * 4.0 - QUARTER_SLACK) * 0.25


func open() -> void:
	if _open:
		return
	_open = true
	visible = true
	_on_open()
	_shown_h = -1.0
	_layout()
	_last_h = sheet_height()
	_animate(0.0, UiMotion.sheet_open() * UiMotion.time_scale, Tween.EASE_OUT)
	opened.emit(sheet_id)


func close() -> void:
	if not _open:
		return
	_open = false
	_animate(1.0, UiMotion.sheet_close() * UiMotion.time_scale, Tween.EASE_IN)
	closed.emit(sheet_id)


## Override to add rows to `box`.
func _build_content(_box: VBoxContainer) -> void:
	pass


## Override to refresh the rows from the Session each time the sheet opens.
func _on_open() -> void:
	pass


## The footer button. Done closes; a sheet whose footer is its primary action overrides this.
func _on_done() -> void:
	close()


## Removes every row from `content` (sheets that rebuild their page).
func clear_content() -> void:
	for child: Node in content.get_children():
		content.remove_child(child)
		child.queue_free()


## A wrapping label in one of the Theme's label types, text set from a key (and args) through tr().
func add_label(type: StringName, text: String) -> Label:
	var l := Label.new()
	l.theme_type_variation = type
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = text
	content.add_child(l)
	return l


func _refresh_text() -> void:
	if title_label != null:
		title_label.text = tr(title_key) if title_key != &"" else ""


func _build() -> void:
	scrim = ColorRect.new()
	scrim.name = "Scrim"
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	scrim.color = get_theme_color(&"scrim", ThemeBuilder.PALETTE_TYPE)
	scrim.gui_input.connect(_on_scrim_input)
	add_child(scrim)

	panel = PanelContainer.new()
	panel.name = "Panel"
	panel.theme_type_variation = &"SheetPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	# D-080: anchored at the top, so each edge is its own offset. Anchored at the bottom, each edge was a
	# fractional slide offset plus the screen's height, and the two sums rounded apart in 32-bit floats.
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	add_child(panel)

	var body := VBoxContainer.new()
	body.name = "Body"
	body.add_theme_constant_override(&"separation", 8)
	panel.add_child(body)

	_header = VBoxContainer.new()
	_header.name = "Header"
	_header.mouse_filter = Control.MOUSE_FILTER_STOP
	_header.add_theme_constant_override(&"separation", 4)
	_header.gui_input.connect(_on_header_input)
	body.add_child(_header)

	var grabber := Control.new()
	grabber.name = "Grabber"
	grabber.custom_minimum_size = Vector2(0, 13)
	grabber.mouse_filter = Control.MOUSE_FILTER_PASS
	grabber.draw.connect(_draw_grabber.bind(grabber))
	_header.add_child(grabber)

	var row := HBoxContainer.new()
	row.name = "TitleRow"
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	_header.add_child(row)
	title_label = Label.new()
	title_label.name = "Title"
	# B (ux §26.3, b.css .sh-title): sheet titles are Fraunces Black, as the name.
	title_label.theme_type_variation = &"SheetTitleLabel"
	title_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(title_label)
	close_button = IconButton.new(&"ui_close", &"UI_CLOSE_A11Y")
	close_button.name = "Close"
	close_button.pressed.connect(close)
	close_button.visible = dismissable
	row.add_child(close_button)

	scroll = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# The scrollbar shows only while the content scrolls, but its width is always kept free, so the content is
	# always content_width() wide. With AUTO the content got the bar's 6 pt back whenever it fit, so its
	# width hung on its own height: a place card at 150% on the SE wrapped to 169 pt with the bar and 140 without,
	# the fit sheet followed, and a 1 pt rounding miss mid-slide flipped the bar every step (QA-P5-2's crash).
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	_scroll_reach = MarginContainer.new()
	_scroll_reach.name = "ScrollReach"
	_scroll_reach.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_scroll_reach)
	_scroll_reach.add_child(scroll)
	_apply_scroll_reach()
	content = VBoxContainer.new()
	content.name = "Content"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override(&"separation", 12)
	scroll.add_child(content)
	content.minimum_size_changed.connect(_on_content_resized)
	scroll.resized.connect(_refresh_fade)
	_fade = TextureRect.new()
	_fade.name = "OverflowFade"
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fade.stretch_mode = TextureRect.STRETCH_SCALE
	_fade.visible = false
	add_child(_fade)

	footer_box = VBoxContainer.new()
	footer_box.name = "Footer"
	footer_box.add_theme_constant_override(&"separation", 2)
	footer_box.visible = false
	footer_box.minimum_size_changed.connect(_on_content_resized)
	body.add_child(footer_box)

	done_button = SdButton.new(done_key, SdButton.Variant.PRIMARY if done_primary else SdButton.Variant.SECONDARY)
	done_button.name = "Done"
	done_button.pressed.connect(_on_done)
	body.add_child(done_button)
	_footer_pad = Control.new()
	_footer_pad.name = "BottomInset"
	_footer_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_footer_pad)
	_body = body
	# QA-P5-6: the header, footer and Done button count toward a fit sheet's height too. A hidden sheet is
	# never laid out, so on its first open the title wraps at no width and comes out tall; when it settles,
	# only the body's minimum size changes (not the content's), and the band must follow it.
	body.minimum_size_changed.connect(_on_content_resized)


## D-080: the scroll area reaches into the panel's right padding by the scrollbar's reserved width, so the
## content is inner_width() wide and lines up with the header and footer. The theme sets the bar's width.
func _apply_scroll_reach() -> void:
	if _scroll_reach == null:
		return
	var reach: int = -roundi(scrollbar_width())
	for side: StringName in [&"margin_left", &"margin_top", &"margin_bottom"]:
		if not _scroll_reach.has_theme_constant_override(side):
			_scroll_reach.add_theme_constant_override(side, 0)
	if not _scroll_reach.has_theme_constant_override(&"margin_right") \
			or _scroll_reach.get_theme_constant(&"margin_right") != reach:
		_scroll_reach.add_theme_constant_override(&"margin_right", reach)


func _layout() -> void:
	if panel == null:
		return
	_footer_pad.custom_minimum_size = Vector2(0, _insets.bar_gap() - 8.0)
	var h: float = sheet_height() if _shown_h < 0.0 else _shown_h
	# Reduce motion: the sheet fades in place instead of sliding.
	var shift: float = (0.0 if UiMotion.reduce else _slide * h) + _drag_offset
	panel.offset_left = _insets.left
	panel.offset_right = -_insets.right
	# D-080: whole quarter points for both edges, so the panel is exactly panel_height(h) tall at every step and
	# the scroll area is never 1 pt short of its content mid-slide.
	var bottom: float = _panel_bottom(shift)
	panel.offset_top = bottom - panel_height(h)
	panel.offset_bottom = bottom
	panel.modulate.a = 1.0 - _slide if UiMotion.reduce else 1.0
	scrim.color = get_theme_color(&"scrim", ThemeBuilder.PALETTE_TYPE)
	scrim.modulate.a = 1.0 - _slide
	_refresh_fade()


## A fit sheet follows its content: the panel eases to the new height (220 ms, reduce motion: instant) and
## height_changed tells UiRoot to re-send the jar band.
func _on_content_resized() -> void:
	if not _open or panel == null:
		return
	var target: float = sheet_height()
	if absf(target - _last_h) < 0.5:
		_refresh_fade()
		return
	var frame: int = Engine.get_process_frames()
	if frame != _remeasure_frame:
		_remeasure_frame = frame
		_remeasures = 0
	_remeasures += 1
	if _remeasures > MAX_REMEASURES_PER_FRAME:
		if _remeasures == MAX_REMEASURES_PER_FRAME + 1:
			push_error("Sheet %s: its height changed %d times in one frame (now %.0f to %.0f pt), a layout feedback loop; it stops following its content for this frame" % [
				sheet_id, MAX_REMEASURES_PER_FRAME, _last_h, target])
		return
	var from: float = _last_h if _shown_h < 0.0 else _shown_h
	_last_h = target
	if _resize_tween != null and _resize_tween.is_valid():
		_resize_tween.kill()
	if UiMotion.reduce or _slide > 0.0:
		_shown_h = -1.0
		_layout()
	else:
		_shown_h = from
		_resize_tween = create_tween()
		_resize_tween.tween_method(_set_shown_h, from, target, RESIZE_S * UiMotion.time_scale) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_resize_tween.tween_callback(func() -> void:
			_shown_h = -1.0
			_layout())
	height_changed.emit(sheet_id)


func _set_shown_h(v: float) -> void:
	_shown_h = v
	_layout()


## The overflow cue: a fade to the surface color over the scroll area's bottom 24 pt while it scrolls.
func _refresh_fade() -> void:
	if _fade == null or scroll == null or not _fade.is_inside_tree():
		return
	_fade.visible = is_scrolling()
	if not _fade.visible:
		return
	var surface: Color = get_theme_color(&"surface", ThemeBuilder.PALETTE_TYPE)
	var grad := Gradient.new()
	grad.set_color(0, UiPalette.faded(surface, 0.0))
	grad.set_color(1, surface)
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 32
	_fade.texture = tex
	var r: Rect2 = scroll.get_global_rect()
	var origin: Vector2 = get_global_rect().position
	_fade.position = Vector2(r.position.x - origin.x, r.end.y - origin.y - FADE_H)
	_fade.size = Vector2(r.size.x, FADE_H)


func _set_slide(v: float) -> void:
	_slide = v
	_layout()


func _set_drag(v: float) -> void:
	_drag_offset = v
	_layout()


func _animate(target: float, duration: float, ease_type: Tween.EaseType) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_drag_offset = 0.0
	_tween = create_tween()
	_tween.tween_method(_set_slide, _slide, target, duration).set_trans(Tween.TRANS_CUBIC).set_ease(ease_type)
	if target >= 1.0:
		_tween.tween_callback(func() -> void: visible = false)


func _on_scrim_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and dismiss_on_scrim and dismissable:
		close()


func _on_header_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	var mm: InputEventMouseMotion = event as InputEventMouseMotion
	var now: float = Time.get_ticks_msec() / 1000.0
	if not dismissable:
		return
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_drag_active = true
			_drag_start_y = mb.global_position.y
			_drag_last_y = _drag_start_y
			_drag_last_t = now
			_drag_speed = 0.0
		elif _drag_active:
			_drag_active = false
			_finish_drag()
	elif mm != null and _drag_active:
		var dt: float = maxf(now - _drag_last_t, 0.001)
		_drag_speed = (mm.global_position.y - _drag_last_y) / dt
		_drag_last_y = mm.global_position.y
		_drag_last_t = now
		_drag_offset = maxf(mm.global_position.y - _drag_start_y, 0.0)
		_layout()


## A swipe down on the header past the threshold, or Android back. Sheets with sub-pages (Settings,
## ux §21.1) go back one level instead of closing: return true to keep the sheet open.
func back_one_level() -> bool:
	return false


func _finish_drag() -> void:
	if _drag_offset > sheet_height() * UiMotion.SWIPE_FRACTION or _drag_speed > UiMotion.SWIPE_SPEED:
		if back_one_level():
			var spring: Tween = create_tween()
			spring.tween_method(_set_drag, _drag_offset, 0.0, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			return
		_slide = _drag_offset / maxf(sheet_height(), 1.0)
		_drag_offset = 0.0
		close()
		return
	var back: Tween = create_tween()
	back.tween_method(_set_drag, _drag_offset, 0.0, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _draw_grabber(grabber: Control) -> void:
	var c: Color = get_theme_color(&"outline", ThemeBuilder.PALETTE_TYPE)
	var r := Rect2(Vector2((grabber.size.x - GRABBER.x) * 0.5, 4.0), GRABBER)
	var box := StyleBoxFlat.new()
	box.bg_color = UiPalette.faded(c, 0.6)
	box.set_corner_radius_all(3)
	grabber.draw_style_box(box, r)
