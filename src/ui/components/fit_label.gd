class_name FitLabel
extends Label
## A one-line label that shrinks its font down to 85% to fit its width, then ellipsizes (ux-design §17,
## the starter's name row). Text is set by the owner (a player-typed name is not a tr() key).
## A shrunk name keeps the full size's line height (U4), so a rename never moves the plate's edge or the jar.
## `floor_pt` (U5, the HUD's name beside Share and ⚙): at larger text a long name may shrink further, down to this
## size (85% of the 100% name size), so a 16-character name still fits whole at 125% and 150%.

const MIN_FIT: float = 0.85

## 0: the floor is 85% of the current size. Above 0: the floor is the smaller of that and this size.
var floor_pt: int = 0:
	set(v):
		floor_pt = v
		_fit()

var _base_size: int = 0
var _fitting: bool = false


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	autowrap_mode = TextServer.AUTOWRAP_OFF
	clip_text = true
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	resized.connect(_fit)
	_fit()


func set_fit_text(value: String) -> void:
	text = value
	_fit()


## The font size in use after fitting.
func fitted_font_size() -> int:
	return get_theme_font_size(&"font_size")


## The smallest size a long name shrinks to before it trims.
func min_fit_size() -> int:
	var own: int = ceili(_base_size * MIN_FIT)
	return mini(own, floor_pt) if floor_pt > 0 else own


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and not _fitting:
		_fit()


func _fit() -> void:
	if not is_node_ready() or _fitting:
		return
	_fitting = true
	remove_theme_font_size_override(&"font_size")
	_base_size = get_theme_font_size(&"font_size")
	var font: Font = get_theme_font(&"font")
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _base_size).x
	var shrink: bool = size.x > 0.0 and width > size.x
	# The full size's line box, whatever size is drawn (the Label's own minimum, measured before any override).
	custom_minimum_size.y = get_minimum_size().y if shrink else 0.0
	if shrink:
		var target: int = maxi(floori(_base_size * size.x / width), min_fit_size())
		add_theme_font_size_override(&"font_size", mini(target, _base_size))
	_fitting = false
