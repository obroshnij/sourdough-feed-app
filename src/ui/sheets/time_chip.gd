class_name TimeChip
extends Chip
## One time on the share reminder's picker (ux §26.5): a Chip with a 12-hour label from Keys.format_time(). The
## chosen time has the chip's select fill and on_select label, and a 20 pt ✓ badge (an on_select disc with a select
## ✓) inside its top right corner, so the check never takes label width and the choice is never color alone.

const BADGE: float = 20.0
const BADGE_INSET: float = 4.0
const CHECK: float = 14.0

## The time of day in minutes (SettingsStore.share_time_min's units).
var minutes: int = 0


func _init(minute_of_day: int = 0) -> void:
	super(&"")
	minutes = minute_of_day
	# A toggle from the start, so the picker can mark the chosen time before the chip is in the tree.
	toggle_mode = true


func _ready() -> void:
	super()
	text = Keys.format_time(minutes * 60, 0)
	accessibility_name = text
	toggled.connect(func(_on: bool) -> void: queue_redraw())


## The plain label; the chip's own key is empty, so a translation change keeps it.
func _refresh_text() -> void:
	if not is_node_ready():
		return
	text = Keys.format_time(minutes * 60, 0)
	accessibility_name = text


## No icon: the ✓ is the corner badge.
func _refresh_icon() -> void:
	icon = null


## The badge's rect, inside the chip's top right corner.
func badge_rect() -> Rect2:
	return Rect2(Vector2(size.x - BADGE - BADGE_INSET, BADGE_INSET), Vector2(BADGE, BADGE))


func _draw() -> void:
	if not button_pressed:
		return
	var r: Rect2 = badge_rect()
	draw_circle(r.get_center(), BADGE * 0.5, get_theme_color(&"on_select", ThemeBuilder.PALETTE_TYPE))
	var tex: Texture2D = UiIcon.texture(&"ui_check")
	if tex != null:
		var c: Rect2 = Rect2(r.get_center() - Vector2(CHECK, CHECK) * 0.5, Vector2(CHECK, CHECK))
		draw_texture_rect(tex, c, false, get_theme_color(&"select", ThemeBuilder.PALETTE_TYPE))
