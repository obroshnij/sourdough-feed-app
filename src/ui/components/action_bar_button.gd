class_name ActionBarButton
extends Button
## ActionBarButton (ux-design §4 and §17): icon 28 over a 14 pt semibold label, at least 64 x 64.
## The button lays out its own icon and label in the 72 pt slot: 10 top, icon 28, gap 4, one label line
## (at most 20 at the 16 pt cap), and at least 10 below. Godot's own icon-over-text layout made the slot
## 76 to 80 tall, which pushed the bar to 84 and took that height from the jar.
## States: open (filled icon plus a 4 pt select pill under the label), emphasized (halo ring plus a 10 pt dot
## badge, a shape and not just color), locked (disabled look; a tap shows the reason instead of acting).
## Long-press (500 ms) shows the label at 200% for low vision and doesn't act.
## U4, direction B (ux §26.3): Feed can be `raised`, a 68 pt butter disc with B's sticker edge (2 pt ink border,
## 4 pt ink drop edge) that rises 26 pt above the dock, its label in the dock under it. The disc takes taps
## (_has_point). Pressed, it moves 3 pt down onto a 1 pt drop edge; with reduce motion it stays put and darkens
## 8%. Locked, it turns surface_alt with an ink_muted icon, keeps its edge and shows the lock badge. Emphasis rings
## the disc. The Hud decides when it rises (ux §26.3 rule 3: never on short screens at larger text).

signal activated(action_id: StringName)
signal locked_pressed(action_id: StringName, reason_key: StringName)

const MIN_SIZE := Vector2(64, 64)
const SLOT_HEIGHT: float = 72.0
const PAD_TOP: float = 10.0
const GAP: float = 4.0
const ICON: float = 28.0
const DOT: float = 10.0
## The lock badge on a locked button (D-043), a shape so the lock never relies on the gray alone.
const LOCK: float = 12.0
const OPEN_PILL := Vector2(16, 4)
## The raised disc (ux §26.3, b.css .fab): 68 round, its top 26 pt above the slot's, its icon 32.
const DISC: float = 68.0
const RISE: float = 26.0
const DISC_ICON: float = 32.0
## The raised Feed's label sits up to this much lower than the others, keeping 10 pt below it (b_home's Feed slot is
## bottom-aligned), so the disc's drop edge clears the word.
const RAISED_LABEL_DROP: float = 2.0
## The room a label keeps below it in the 72 pt slot (ux-design §4).
const PAD_BOTTOM: float = 10.0
## Tap slop (ux-design §6): a finger that moves more than this before release cancels the long-press.
const SLOP: float = 10.0

@export var action_id: StringName = &"feed"

var is_open: bool = false:
	set(v):
		is_open = v
		_refresh_icon()
		queue_redraw()
var emphasized: bool = false:
	set(v):
		emphasized = v
		queue_redraw()
## B's raised Feed (ux §26.3). Off: a slot like the others.
var raised: bool = false:
	set(v):
		raised = v
		theme_type_variation = _wanted_type()
		_refresh_icon()
		queue_redraw()
## Non-empty while locked: the tr() key of the reason shown on tap.
var locked_reason_key: StringName = &"":
	set(v):
		locked_reason_key = v
		theme_type_variation = _wanted_type()
		_refresh_text()

var _label: String = ""
var _icon: Texture2D = null
var _hold_timer: Timer = null
var _popup: PanelContainer = null
var _popup_label: Label = null
var _long_pressed: bool = false
var _press_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	theme_type_variation = _wanted_type()
	custom_minimum_size = MIN_SIZE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	text = ""
	icon = null
	_refresh_icon()
	_refresh_text()
	_hold_timer = Timer.new()
	_hold_timer.one_shot = true
	_hold_timer.wait_time = UiMotion.LONG_PRESS
	_hold_timer.timeout.connect(_on_hold)
	add_child(_hold_timer)
	_build_popup()
	button_down.connect(_on_down)
	button_up.connect(_on_up)
	pressed.connect(_on_pressed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_refresh_text()


## The theme type for the state: a slot or B's raised disc (no pressed plate, an Extra Bold label), locked or not.
func _wanted_type() -> StringName:
	if raised:
		return &"ActionBarRaisedLocked" if locked_reason_key != &"" else &"ActionBarRaised"
	return &"ActionBarButtonLocked" if locked_reason_key != &"" else &"ActionBarButton"


func label_key() -> StringName:
	return StringName("ACTION_%s" % Keys.up(action_id))


func a11y_key() -> StringName:
	return StringName("ACTION_%s_A11Y" % Keys.up(action_id))


func is_popup_visible() -> bool:
	return _popup != null and _popup.visible


## The drawn label (the Button's own text stays empty).
func label_text() -> String:
	return _label


## Where the icon and the label's line box are drawn, in local coordinates.
func icon_rect() -> Rect2:
	if raised:
		var c: Vector2 = disc_center()
		return Rect2(c - Vector2(DISC_ICON, DISC_ICON) * 0.5, Vector2(DISC_ICON, DISC_ICON))
	return Rect2(Vector2((size.x - ICON) * 0.5, PAD_TOP), Vector2(ICON, ICON))


## The raised disc's center at rest, in local coordinates (above the slot's top while raised).
func disc_rest_center() -> Vector2:
	return Vector2(size.x * 0.5, -RISE + DISC * 0.5)


## The raised disc's center as drawn now.
func disc_center() -> Vector2:
	return disc_center_when(_is_down())


## The raised disc's center up or pressed: 3 pt lower while pressed, unless reduce motion is on.
func disc_center_when(down: bool) -> Vector2:
	var c: Vector2 = disc_rest_center()
	if down and not UiMotion.reduce:
		c.y += ThemeBuilder.STICKER_PRESS_MOVE
	return c


## The raised disc's bounds, drop edge included, in local coordinates.
func disc_rect() -> Rect2:
	var c: Vector2 = disc_rest_center()
	return Rect2(c - Vector2(DISC, DISC) * 0.5, Vector2(DISC, DISC + ThemeBuilder.STICKER_DROP))


## The raised disc takes taps too, above the dock.
func _has_point(point: Vector2) -> bool:
	if Rect2(Vector2.ZERO, size).has_point(point):
		return true
	return raised and point.distance_to(disc_rest_center()) <= DISC * 0.5 + 2.0


func label_rect() -> Rect2:
	var font: Font = get_theme_font(&"font")
	var fsize: int = get_theme_font_size(&"font_size")
	var w: float = font.get_string_size(_label, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	var h: float = font.get_height(fsize)
	var y: float = PAD_TOP + ICON + GAP
	if raised:
		y += clampf(size.y - PAD_BOTTOM - (y + h), 0.0, RAISED_LABEL_DROP)
	return Rect2(Vector2((size.x - w) * 0.5, y), Vector2(w, h))


func _refresh_icon() -> void:
	if is_node_ready():
		# B's raised disc carries the filled icon (b_home's action_feed_filled).
		_icon = UiIcon.action(action_id, is_open or raised)
		queue_redraw()


func _refresh_text() -> void:
	if not is_node_ready():
		return
	_label = tr(label_key())
	accessibility_name = tr(a11y_key())
	accessibility_description = tr(locked_reason_key) if locked_reason_key != &"" else ""
	if _popup_label != null:
		_popup_label.text = _label
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	# The press position comes from the press event, never from the mouse: on iOS there is no mouse, and
	# DisplayServer.mouse_get_position() logs an engine error there (first device run, 2026-11-27).
	var mb: InputEventMouseButton = event as InputEventMouseButton
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if mb != null and mb.pressed:
		_press_pos = mb.position
	elif touch != null and touch.pressed:
		_press_pos = touch.position
	var pos: Vector2 = Vector2.INF
	if drag != null:
		pos = drag.position
	elif motion != null and button_pressed:
		pos = motion.position
	if pos != Vector2.INF and _hold_timer != null and not _hold_timer.is_stopped():
		if pos.distance_to(_press_pos) > SLOP:
			_hold_timer.stop()


func _on_down() -> void:
	_long_pressed = false
	_hold_timer.start()
	# The raised disc presses like B's sticker buttons (the move is in _draw), so it never scales.
	if raised:
		queue_redraw()
	else:
		UiMotion.press(self, true)


func _on_up() -> void:
	_hold_timer.stop()
	_popup.hide()
	if raised:
		scale = Vector2.ONE
		queue_redraw()
	else:
		UiMotion.press(self, false)


func _on_hold() -> void:
	_long_pressed = true
	UiFeedback.send(self, &"tap")
	_popup_label.text = _label
	_popup.reset_size()
	_popup.show()
	var popup_size: Vector2 = _popup.get_combined_minimum_size()
	var rect: Rect2 = get_global_rect()
	var view: Rect2 = get_viewport_rect()
	var x: float = clampf(rect.get_center().x - popup_size.x * 0.5, 16.0, view.size.x - 16.0 - popup_size.x)
	var top: float = rect.position.y - (RISE if raised else 0.0)
	_popup.global_position = Vector2(x, top - popup_size.y - 12.0)


func _on_pressed() -> void:
	if _long_pressed:
		_long_pressed = false
		return
	UiFeedback.send(self, &"tap")
	if locked_reason_key != &"":
		locked_pressed.emit(action_id, locked_reason_key)
		return
	activated.emit(action_id)


func _build_popup() -> void:
	_popup = PanelContainer.new()
	_popup.name = "LabelPopup"
	_popup.theme_type_variation = &"PopupPlate"
	_popup.top_level = true
	_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup.visible = false
	_popup_label = Label.new()
	_popup_label.theme_type_variation = &"BarPopupLabel"
	_popup_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_popup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup.add_child(_popup_label)
	add_child(_popup)


func _is_down() -> bool:
	return is_pressed() and get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]


func _draw() -> void:
	var down: bool = _is_down()
	var ink: Color = get_theme_color(&"font_disabled_color" if disabled else (&"font_pressed_color" if down else &"font_color"))
	if raised:
		_draw_raised(down, ink)
		return
	var ir: Rect2 = icon_rect()
	if _icon != null:
		var tint: StringName = &"icon_disabled_color" if disabled else (&"icon_pressed_color" if down else &"icon_normal_color")
		draw_texture_rect(_icon, ir, false, get_theme_color(tint))
	var font: Font = get_theme_font(&"font")
	var fsize: int = get_theme_font_size(&"font_size")
	var lr: Rect2 = label_rect()
	draw_string(font, Vector2(lr.position.x, lr.position.y + font.get_ascent(fsize)), _label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, ink)
	var icon_center: Vector2 = ir.get_center()
	# The halo, its dot and the open bar are marks that must read as shapes (3:1), so they use select.
	var mark: Color = get_theme_color(&"select", ThemeBuilder.PALETTE_TYPE)
	if emphasized:
		draw_arc(icon_center, ICON * 0.5 + 4.0, 0.0, TAU, 48, UiPalette.faded(mark, 0.45), 3.0, true)
		draw_circle(icon_center + Vector2(ICON * 0.5 + 2.0, -ICON * 0.5 + 1.0), DOT * 0.5, mark)
	if is_open:
		var r := Rect2(Vector2(size.x * 0.5 - OPEN_PILL.x * 0.5, size.y - OPEN_PILL.y - 1.0), OPEN_PILL)
		draw_rect(r, mark)
	if locked_reason_key != &"":
		_draw_lock(icon_center + Vector2(ICON * 0.5, -ICON * 0.5 + 4.0))


## B's raised Feed: the drop edge, the disc with its 2 pt ink border, the filled icon, the label in the dock, then
## the marks (emphasis ring and dot, the open pill, the lock badge), all as shapes.
func _draw_raised(down: bool, ink: Color) -> void:
	var edge: Color = get_theme_color(&"ink", ThemeBuilder.PALETTE_TYPE)
	var locked: bool = locked_reason_key != &""
	var fill: Color = get_theme_color(&"surface_alt" if locked else &"accent", ThemeBuilder.PALETTE_TYPE)
	if down and UiMotion.reduce:
		fill = UiPalette.pressed(fill)
	var c: Vector2 = disc_center()
	var r: float = DISC * 0.5
	var drop: float = float(ThemeBuilder.STICKER_PRESS_DROP if down and not UiMotion.reduce else ThemeBuilder.STICKER_DROP)
	# The ink drop, the ink disc, then the fill inside the 2 pt edge: the disc's soft outer pixels are ink, never a
	# pale seam of fill over the drop.
	draw_circle(c + Vector2(0.0, drop), r, edge, true, -1.0, true)
	draw_circle(c, r, edge, true, -1.0, true)
	draw_circle(c, r - float(ThemeBuilder.OUTLINE_W), fill, true, -1.0, true)
	if _icon != null:
		var tint: Color = get_theme_color(&"ink_muted" if locked else &"on_accent", ThemeBuilder.PALETTE_TYPE)
		draw_texture_rect(_icon, icon_rect(), false, tint)
	var font: Font = get_theme_font(&"font")
	var fsize: int = get_theme_font_size(&"font_size")
	var lr: Rect2 = label_rect()
	draw_string(font, Vector2(lr.position.x, lr.position.y + font.get_ascent(fsize)), _label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, ink)
	var mark: Color = get_theme_color(&"select", ThemeBuilder.PALETTE_TYPE)
	if emphasized:
		draw_arc(c, r + 4.0, 0.0, TAU, 64, UiPalette.faded(mark, 0.45), 3.0, true)
		draw_circle(c + Vector2(r * 0.72, -r * 0.72), DOT * 0.5, mark)
	if is_open:
		draw_rect(Rect2(Vector2(size.x * 0.5 - OPEN_PILL.x * 0.5, size.y - OPEN_PILL.y - 1.0), OPEN_PILL), mark)
	if locked:
		_draw_lock(c + Vector2(r * 0.72, -r * 0.72))


## A 12 pt padlock badge: a filled disc with a shackle and a body cut in the surface color.
func _draw_lock(center: Vector2) -> void:
	draw_lock_badge(self, center)


## D-043's lock badge, shared with IconButton (Share while moldy, ux §26.4).
static func draw_lock_badge(ci: Control, center: Vector2) -> void:
	var disc: Color = ci.get_theme_color(&"ink_muted", ThemeBuilder.PALETTE_TYPE)
	var cut: Color = ci.get_theme_color(&"surface", ThemeBuilder.PALETTE_TYPE)
	ci.draw_circle(center, LOCK * 0.5 + 1.0, cut)
	ci.draw_circle(center, LOCK * 0.5, disc)
	ci.draw_arc(center + Vector2(0, -0.5), 2.2, PI, TAU, 12, cut, 1.2, true)
	ci.draw_rect(Rect2(center + Vector2(-3.0, -0.5), Vector2(6.0, 4.0)), cut)
