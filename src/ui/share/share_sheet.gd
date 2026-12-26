class_name ShareSheet
extends Sheet
## The share preview (ux §26.4, architecture §18.2, D-128): a fit sheet titled "Share {name}" with the exact card that
## will be shared, 4:5, and a pinned Share PrimaryButton. Live state only: each open builds the card from
## Session.share_card() and asks for a fresh jar picture; nothing is cached between opens.
## 1. Open: the card frame shows at once in the backdrop color. Bus.jar_picture_requested goes out (T2's ShareCapture
##    answers with jar_picture_ready, the same id; an answer for an older id is dropped). The card is laid out over the
##    picture (ShareCardView), read back, and fades in over 180 ms. Share stays disabled until then; a small ring
##    shows in the card after 600 ms.
## 2. Share: the card is written as a JPEG (quality 0.9, on a WorkerThreadPool task) to Session.share_cache_dir(),
##    then Session.share_file(path) hands it to iOS's share sheet.
## 3a. Bus.share_finished(true): the preview closes, a tap haptic, and UiRoot's toast says SHARE_DONE_TOAST.
## 3b. false (canceled): back on the preview, nothing else.
## 3c. share_file() false, or the file couldn't be written: SHARE_FAILED above Share (ink 16 semibold, words, never
##     color alone). Share stays enabled as the retry; the line goes on the next tap. Desktop and tests land here.
## 3d. No picture 5 s after the request: the ring stops and SHARE_FAILED shows; Share asks for a new picture.
## The honest card (ShareCardData.honest) adds a quiet note under the card, with the care icon.
## A state change while open builds the card again when its words change; a card that becomes null (mold) closes it.
## Frame cap (architecture §18.2): held as Bus.frame_cap_held(&"share") from the request until the card is ready or
## the picture failed, so the capture and the card's readback get full-rate frames.

## Completed: the player sent or saved the card. UiRoot shows the toast.
signal shared()

enum Phase { IDLE, WAITING, COMPOSING, READY, NO_PICTURE, ENCODING, SHARING }

const SHARE_ICON: String = "res://assets/icons/ui_share.svg"
const SHARE_ICON_PT: int = 24
const PICTURE_TIMEOUT_S: float = 5.0
const RING_AFTER_S: float = 0.6
const FADE_S: float = 0.18
## The card is 4:5.
const CARD_RATIO: float = 1.25
const CARD_RADIUS: int = 24
const JPEG_QUALITY: float = 0.9
const CARD_FILE: String = "card.jpg"
const CAP_SOURCE: StringName = &"share"
const NOTE_ICON: float = 24.0

## The card being shown: Session.share_card() at each open (live state only), or the one a test set with no Session.
var card: ShareCardData = null
var card_view: ShareCardView = null
var frame: Panel = null
var preview: TextureRect = null
var ring: ActivityRing = null
var honest_row: HBoxContainer = null
var honest_label: Label = null
var honest_icon: TextureRect = null
var failed_label: Label = null
## The rendered card, the exact image Share sends.
var card_image: Image = null
var phase: Phase = Phase.IDLE
## The latest picture request; an answer with another id is dropped.
var request_id: int = 0
## The last file written (tests read it).
var last_path: String = ""

var _requested_ms: int = -1
var _cap_held: bool = false
var _card_fade: Tween = null
var _words: String = ""
var _fit_queued: bool = false


func _init() -> void:
	sheet_id = &"share"
	height_kind = Sheet.Height.FIT
	done_key = &"SHARE_BTN"
	done_primary = true


func _ready() -> void:
	super()
	card_view = ShareCardView.new()
	card_view.name = "CardView"
	add_child(card_view)
	if ResourceLoader.exists(SHARE_ICON):
		done_button.icon = load(SHARE_ICON) as Texture2D
		done_button.add_theme_constant_override(&"icon_max_width", SHARE_ICON_PT)
	done_button.a11y_key = &"SHARE_A11Y"
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null and bus.has_signal(&"jar_picture_ready"):
		bus.connect(&"jar_picture_ready", _on_picture_ready)
		bus.connect(&"share_finished", _on_share_finished)
	resized.connect(_queue_fit)
	title_label.minimum_size_changed.connect(_queue_fit)
	footer_box.minimum_size_changed.connect(_queue_fit)
	honest_row.minimum_size_changed.connect(_queue_fit)
	set_process(false)


func _build_content(box: VBoxContainer) -> void:
	box.add_theme_constant_override(&"separation", 12)
	frame = Panel.new()
	frame.name = "Frame"
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box_style := StyleBoxFlat.new()
	box_style.bg_color = ShareCapture.CARD_COLOR
	box_style.set_corner_radius_all(CARD_RADIUS)
	box_style.anti_aliasing = true
	frame.add_theme_stylebox_override(&"panel", box_style)
	box.add_child(frame)
	preview = TextureRect.new()
	preview.name = "Card"
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_SCALE
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.modulate.a = 0.0
	frame.add_child(preview)
	ring = ActivityRing.new()
	ring.name = "Ring"
	ring.visible = false
	frame.add_child(ring)
	honest_row = HBoxContainer.new()
	honest_row.name = "HonestNote"
	honest_row.add_theme_constant_override(&"separation", 12)
	honest_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	honest_row.visible = false
	box.add_child(honest_row)
	honest_icon = TextureRect.new()
	honest_icon.name = "Icon"
	honest_icon.texture = UiIcon.status(&"unhealthy")
	honest_icon.custom_minimum_size = Vector2(NOTE_ICON, NOTE_ICON)
	honest_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	honest_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	honest_icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	honest_row.add_child(honest_icon)
	honest_label = Label.new()
	honest_label.name = "Text"
	honest_label.theme_type_variation = &"HintLabel"
	honest_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	honest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	honest_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	honest_row.add_child(honest_label)
	failed_label = Label.new()
	failed_label.name = "Failed"
	failed_label.theme_type_variation = &"SectionLabel"
	failed_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	failed_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer_box.add_child(failed_label)


func _refresh_text() -> void:
	if title_label != null:
		title_label.text = _format(&"SHARE_TITLE", {"name": card.name}) if card != null else ""
	if honest_label != null and card != null:
		honest_label.text = _format(&"SHARE_NOTE_HONEST", {"name": card.name})
	if failed_label != null:
		failed_label.text = tr(&"SHARE_FAILED")


func _format(key: StringName, args: Dictionary) -> String:
	return session.format_text(key, args) if session != null else Keys.format(key, args)


func _on_open() -> void:
	ShareTrace.begin()
	var u: int = ShareTrace.now()
	if session != null:
		card = session.share_card()
	SessionSeam.listen(session, &"state_changed", _on_state_changed)
	card_image = null
	preview.texture = null
	preview.modulate.a = 0.0
	_show_failed(false)
	_show_card_words()
	ShareTrace.part("card data", u)
	_request_picture()
	set_process(true)


func close() -> void:
	var was_open: bool = is_open()
	super()
	if was_open:
		_end_flow()


## Drops every pending answer and lets the frame cap go.
func _end_flow() -> void:
	ShareTrace.end("closed")
	request_id += 1
	phase = Phase.IDLE
	ring.visible = false
	set_process(false)
	_hold_cap(false)


func _show_card_words() -> void:
	_words = words_of(card)
	honest_row.visible = card != null and card.honest
	honest_icon.modulate = get_theme_color(&"tone_care", ThemeBuilder.PALETTE_TYPE)
	_refresh_text()
	_queue_fit()


## What the card says, as one string: a state change rebuilds the card only when this changes.
static func words_of(c: ShareCardData) -> String:
	if c == null:
		return ""
	return "|".join(PackedStringArray([c.name, str(c.day_number), c.maturity_stage, c.state_id, c.dormant_cause,
		str(c.honest), "%.1f" % c.best_rise, c.last_ratio_text, str(c.last_flours), c.location,
		str(roundi(c.temperature_c)), str(c.round_day)]))


## Fits the frame after this frame's layout: a wrapping title or note reports its true height only once it has its
## width, so a fit measured before that would shrink the card for nothing.
func _queue_fit() -> void:
	if _fit_queued:
		return
	_fit_queued = true
	_fit_frame.call_deferred()


## The card's frame: as wide as the content, 4:5, shrunk so the fit sheet never has to scroll (the SE 3 at 150%).
func _fit_frame() -> void:
	_fit_queued = false
	if frame == null or not is_node_ready():
		return
	var w: float = floorf(content_width())
	var chrome: float = fit_height() - frame.custom_minimum_size.y
	var room: float = max_height() - chrome
	if room > 0.0 and w * CARD_RATIO > room:
		w = floorf(room / CARD_RATIO)
	w = maxf(w, 0.0)
	frame.custom_minimum_size = Vector2(w, roundf(w * CARD_RATIO))


# ------------------------------------------------------------------ the picture and the card
func _request_picture() -> void:
	if card == null:
		return
	request_id += 1
	phase = Phase.WAITING
	_requested_ms = Time.get_ticks_msec()
	done_button.disabled = true
	ring.visible = false
	_hold_cap(true)
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus != null and bus.has_signal(&"jar_picture_requested"):
		bus.emit_signal(&"jar_picture_requested", request_id, ShareCardView.PX, card.visuals)


func _process(_delta: float) -> void:
	if phase != Phase.WAITING and phase != Phase.COMPOSING:
		ring.visible = false
		return
	var waited_s: float = float(Time.get_ticks_msec() - _requested_ms) / 1000.0
	ring.visible = waited_s >= RING_AFTER_S
	if phase == Phase.WAITING and waited_s >= PICTURE_TIMEOUT_S:
		_picture_failed()


func _on_picture_ready(id: int, image: Image) -> void:
	if id != request_id or not is_open() or phase != Phase.WAITING or card == null:
		return
	phase = Phase.COMPOSING
	var u: int = ShareTrace.now()
	card_view.show_card(card, image)
	ShareTrace.part("card words", u)
	var img: Image = await card_view.card_image(image)
	if id != request_id or not is_open():
		return
	if img == null or img.is_empty():
		_picture_failed()
		return
	card_image = img
	u = ShareTrace.now()
	preview.texture = ImageTexture.create_from_image(img)
	ShareTrace.part("card texture", u)
	_fade_card_in()
	phase = Phase.READY
	ring.visible = false
	done_button.disabled = false
	_hold_cap(false)
	ShareTrace.end("ready")


## ux §26.4 3d: no picture in 5 s. Share asks for a new one.
func _picture_failed() -> void:
	ShareTrace.end("no picture")
	phase = Phase.NO_PICTURE
	ring.visible = false
	done_button.disabled = false
	_show_failed(true)
	_hold_cap(false)


func _fade_card_in() -> void:
	if _card_fade != null and _card_fade.is_valid():
		_card_fade.kill()
	if UiMotion.reduce:
		preview.modulate.a = 1.0
		return
	preview.modulate.a = 0.0
	_card_fade = create_tween()
	_card_fade.tween_property(preview, "modulate:a", 1.0, FADE_S * UiMotion.time_scale)


func _show_failed(on: bool) -> void:
	failed_label.text = tr(&"SHARE_FAILED")
	failed_label.visible = on
	footer_box.visible = on
	_queue_fit()


# ------------------------------------------------------------------ sharing
## The Share button.
func _on_done() -> void:
	match phase:
		Phase.NO_PICTURE:
			_show_failed(false)
			_request_picture()
		Phase.READY:
			_share()


func _share() -> void:
	if card_image == null or session == null:
		return
	_show_failed(false)
	phase = Phase.ENCODING
	done_button.disabled = true
	var id: int = request_id
	var path: String = await write_card(card_image, session.share_cache_dir())
	if id != request_id or not is_open():
		return
	last_path = path
	if path == "" or not session.share_file(path):
		_share_failed()
		return
	phase = Phase.SHARING


## ux §26.4 3c: the hand-off failed. Share stays enabled as the retry.
func _share_failed() -> void:
	phase = Phase.READY
	done_button.disabled = false
	_show_failed(true)


func _on_share_finished(completed: bool) -> void:
	if phase != Phase.SHARING or not is_open():
		return
	phase = Phase.READY
	done_button.disabled = false
	if completed:
		UiFeedback.send(self, &"tap")
		close()
		shared.emit()


## Writes `image` as `dir`/card.jpg (overwritten each time) on a WorkerThreadPool task, the frames running meanwhile.
## The path, or "" when the folder or the file couldn't be written.
func write_card(image: Image, dir: String) -> String:
	if dir == "":
		return ""
	if not DirAccess.dir_exists_absolute(dir) and DirAccess.make_dir_recursive_absolute(dir) != OK:
		return ""
	var path: String = dir.path_join(CARD_FILE)
	var result: Array[int] = [ERR_BUSY]
	var task: int = WorkerThreadPool.add_task(func() -> void: result[0] = image.save_jpg(path, JPEG_QUALITY))
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	return path if result[0] == OK else ""


# ------------------------------------------------------------------ live state
## A state change while open: a null card (mold, the empty jar) closes the preview; new words build the card again.
## A hand-off in progress is left alone.
func _on_state_changed(_snapshot: StarterSnapshot, _visuals: VisualParams) -> void:
	if not is_open() or session == null or phase == Phase.ENCODING or phase == Phase.SHARING:
		return
	var now: ShareCardData = session.share_card()
	if now == null:
		close()
		return
	if words_of(now) == _words:
		return
	card = now
	_show_failed(false)
	_show_card_words()
	_request_picture()


func _hold_cap(held: bool) -> void:
	if _cap_held == held:
		return
	var bus: Node = get_node_or_null(^"/root/Bus")
	if bus == null or not bus.has_signal(&"frame_cap_held"):
		return
	_cap_held = held
	bus.emit_signal(&"frame_cap_held", CAP_SOURCE, held)


func _exit_tree() -> void:
	_hold_cap(false)


## The waiting ring (ux §26.4: only after 600 ms): a 270° arc turning once a second, on_select over the backdrop.
class ActivityRing:
	extends Control

	const RADIUS: float = 14.0
	const WIDTH: float = 3.0
	const TURN_S: float = 1.0

	var _angle: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(RADIUS, RADIUS) * 2.0 + Vector2(WIDTH, WIDTH)
		size = custom_minimum_size
		set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
		visibility_changed.connect(func() -> void: set_process(visible))
		set_process(visible)

	func _process(delta: float) -> void:
		_angle = fposmod(_angle + TAU * delta / TURN_S, TAU)
		queue_redraw()

	func _draw() -> void:
		var c: Color = get_theme_color(&"on_select", ThemeBuilder.PALETTE_TYPE)
		draw_arc(size * 0.5, RADIUS, _angle, _angle + TAU * 0.75, 32, c, WIDTH, true)
