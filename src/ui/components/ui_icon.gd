class_name UiIcon
extends RefCounted
## Art's icons (art-direction.md §11, D-034): white on transparent, tinted with modulate or the Button icon
## colors. Status, action and inspection icons come in outline and filled variants; the utility icons have
## one. Imported at svg/scale 4 with mipmaps (96 px for a 24 pt icon), so they stay sharp at 3x.

const DIR: String = "res://assets/icons/"
const UTILITY: Array[StringName] = [&"ui_settings", &"ui_close", &"ui_back", &"ui_check", &"ui_chevron_right",
	&"info_warming", &"info_cooling", &"hold_turn_left", &"hold_turn_right", &"hold_farther", &"hold_closer",
	&"hold_put_back", &"hold_pick_up", &"counter_pour_out", &"counter_water", &"counter_stir", &"bag_white_bread",
	&"bag_whole_wheat", &"bag_rye", &"bag_spelt", &"ui_chevron_up", &"ui_share", &"info_thermo", &"info_calendar",
	&"info_weight"]
## The hold_* icons are 6B's (ux §23.2, §23.4): the hold bar's five and the Inspect sheet's "Pick it up" chip.
## The counter_*, bag_* and ui_chevron_up icons are 6D's counter (ux §25.6, art §11), read through optional().
## ui_share is Phase 8's Share button (ux §26.4). info_thermo, info_calendar and info_weight are B's info chips
## (ux §26.3, U5).

static var _cache: Dictionary[String, Texture2D] = {}


## `id` is a full icon id: &"status_at_peak", &"action_feed", &"inspect_surface" or &"ui_settings".
static func path(id: StringName, filled: bool = false) -> String:
	if UTILITY.has(id):
		return DIR + String(id) + ".svg"
	return DIR + "%s_%s.svg" % [id, "filled" if filled else "outline"]


static func texture(id: StringName, filled: bool = false) -> Texture2D:
	var p: String = path(id, filled)
	if _cache.has(p):
		return _cache[p]
	var tex: Texture2D = null
	if ResourceLoader.exists(p):
		tex = load(p) as Texture2D
	if tex == null:
		push_error("UiIcon: missing icon " + p)
	_cache[p] = tex
	return tex


## Like texture(), but null with no error when the file isn't there yet (6D's counter icons land from art's
## branch; until then the counter's buttons show their label only).
static func optional(id: StringName, filled: bool = false) -> Texture2D:
	return texture(id, filled) if ResourceLoader.exists(path(id, filled)) else null


static func status(state_id: StringName, filled: bool = false) -> Texture2D:
	return texture(StringName("status_%s" % state_id), filled)


static func action(action_id: StringName, filled: bool = false) -> Texture2D:
	return texture(StringName("action_%s" % action_id), filled)
