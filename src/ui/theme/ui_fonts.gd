class_name UiFonts
extends RefCounted
## Font faces (D-029). Figtree for all UI text, Fraunces for the starter's name and the sheet titles only.
## Both files are variable fonts, so every face sets its axes explicitly: Figtree's default instance is
## Light (wght 300), not Regular.
##
## U2 (architecture §18.10), direction B "Cobalt Morning" (ux §26.2, docs/mockups/p8/b.css): buttons, rows and the
## action bar labels go bold (700), the status word extra bold (800), and Fraunces goes black (900) at the
## round, friendly SOFT 100 with the display cut (opsz 72). The display cut runs narrower than the text cut, so
## B's Fraunces is as wide on names as the old SemiBold at opsz 20 (0.518 against 0.519 em, test_font_metrics).

const FIGTREE_PATH: String = "res://assets/fonts/figtree/Figtree-Variable.ttf"
const FRAUNCES_PATH: String = "res://assets/fonts/fraunces/Fraunces-Variable.ttf"

const WEIGHT_REGULAR: int = 400
## B's info chips (ux §26.3, b_home: 500 16).
const WEIGHT_MEDIUM: int = 500
const WEIGHT_SEMIBOLD: int = 600
const WEIGHT_BOLD: int = 700
const WEIGHT_EXTRABOLD: int = 800
const WEIGHT_BLACK: int = 900
## Fraunces in B: SOFT 100 (round), WONK off. Godot doesn't set the optical size from the font size, so it is
## pinned, as b.css pins it ("opsz" 72).
const FRAUNCES_SOFT: int = 100
const FRAUNCES_OPSZ: int = 72


static func figtree(weight: int) -> FontVariation:
	var base: FontFile = load(FIGTREE_PATH)
	var v := FontVariation.new()
	v.base_font = base
	v.variation_opentype = {_tag("weight"): weight}
	return v


static func fraunces(weight: int) -> FontVariation:
	var base: FontFile = load(FRAUNCES_PATH)
	var v := FontVariation.new()
	v.base_font = base
	v.variation_opentype = {
		_tag("weight"): weight, _tag("optical_size"): FRAUNCES_OPSZ, _tag("custom_SOFT"): FRAUNCES_SOFT,
		_tag("custom_WONK"): 0,
	}
	return v


static func _tag(axis: String) -> int:
	return TextServerManager.get_primary_interface().name_to_tag(axis)
