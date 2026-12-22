class_name UiPalette
extends RefCounted
## The UI color roles (art-direction.md §2.2, ux-design.md §16.1) with the night variant.
## `night` is Session.get_night_factor() (NightFade, D-043): 0 by day, 1 at night. Only the surfaces change at night:
## sheets and cards use surface_night, and the HUD plates use it at alpha 0.94 instead of 0.88.
##
## U0 (architecture §18.10): this file and the rest of src/ui/theme/ are the only places in src/ui that hold color
## values (LINT-COLOR). ThemeBuilder reads every color through role() and writes each role into the Theme as a
## color of type Palette, under the same name, and components read them from there:
## get_theme_color(&"ink", ThemeBuilder.PALETTE_TYPE). A component that needs a role at another alpha uses faded().
## Names in architecture §18.10 map to these roles: raised is surface_alt, accent-ink is on_accent, status is the
## tone_* roles.

const SURFACE := Color("#FBF6EC")
const SURFACE_NIGHT := Color("#EDE3D2")
const SURFACE_ALT := Color("#F1E7D6")
const INK := Color("#33241A")
const INK_MUTED := Color("#6A5444")
## The primary action's fill (PrimaryButton) and its label.
const ACCENT := Color("#4F6B47")
const ON_ACCENT := Color("#FFFCF5")
## Selection and the small marks that must read as shapes (3:1): a toggle that is on, a chosen chip or option,
## the open action, the new dot, the feed halo. Today it is the accent; direction B splits them (ux §26.2.1).
const SELECT := Color("#4F6B47")
const ON_SELECT := Color("#FFFCF5")
const OUTLINE := Color("#8A7461")
const DISABLED := Color("#8F7D6E")
## launch_bg (art-direction §2.2, §23.2): the launch screen, the boot splash and the launch and erase cover
## (ux-design §21.2, §21.11). A warm oat, the mean of the day's first frame.
const LAUNCH_BG := Color("#C2B79E")
## The `unhealthy` pill fill (ux-design §11 and §16.1).
const CARE_FILL := Color("#F4E4BE")
## A word or icon on a filled tone (the moldy pill).
const ON_TONE := Color("#FFFCF5")

const TONE_GOOD := Color("#4F7A45")
const TONE_REST := Color("#4E6A80")
const TONE_WATCH := Color("#8A6414")
const TONE_CARE := Color("#6E4F12")
const TONE_STOP := Color("#8E2B22")
const TONES: Dictionary[StringName, Color] = {
	&"good": TONE_GOOD, &"rest": TONE_REST, &"watch": TONE_WATCH, &"care": TONE_CARE, &"stop": TONE_STOP,
}

## Not roles: no fill at all, and the modulate that tints nothing.
const CLEAR := Color(0, 0, 0, 0)
const NO_TINT := Color(1, 1, 1, 1)

## Plates over the 3D scene never go below 0.88 (ux-design §16.1: ink_muted fails at 0.80 at night).
const PLATE_ALPHA_DAY: float = 0.88
const PLATE_ALPHA_NIGHT: float = 0.94
const SCRIM_ALPHA: float = 0.30
const SHADOW_ALPHA: float = 0.18

## The roles ThemeBuilder writes into the Theme (type Palette), in this order. role() answers each of them.
const ROLES: Array[StringName] = [
	&"surface", &"surface_alt", &"plate", &"ink", &"ink_muted", &"accent", &"on_accent", &"select", &"on_select",
	&"outline", &"disabled", &"care_fill", &"on_tone", &"scrim", &"shadow",
	&"tone_good", &"tone_rest", &"tone_watch", &"tone_care", &"tone_stop",
]
## The roles that are the same by day and night.
const FIXED: Dictionary[StringName, Color] = {
	&"surface_alt": SURFACE_ALT, &"ink": INK, &"ink_muted": INK_MUTED, &"accent": ACCENT, &"on_accent": ON_ACCENT,
	&"select": SELECT, &"on_select": ON_SELECT, &"outline": OUTLINE, &"disabled": DISABLED, &"care_fill": CARE_FILL,
	&"on_tone": ON_TONE,
}

var night: float = 0.0


func _init(night_blend: float = 0.0) -> void:
	night = clampf(night_blend, 0.0, 1.0)


## The color of one role at this palette's night blend. An unknown role is a bug: it fails loudly in debug
## builds and draws in ink elsewhere.
func role(role_id: StringName) -> Color:
	match role_id:
		&"surface":
			return surface()
		&"plate":
			return plate()
		&"scrim":
			return scrim()
		&"shadow":
			return shadow()
	if FIXED.has(role_id):
		return FIXED[role_id]
	var tone_id: StringName = StringName(String(role_id).trim_prefix("tone_"))
	if String(role_id).begins_with("tone_") and TONES.has(tone_id):
		return TONES[tone_id]
	assert(false, "UiPalette: no role %s" % role_id)
	return INK


## Sheets, cards and the base of the plates.
func surface() -> Color:
	return SURFACE.lerp(SURFACE_NIGHT, night)


## The HUD and action bar plates over the 3D scene.
func plate() -> Color:
	return faded(surface(), lerpf(PLATE_ALPHA_DAY, PLATE_ALPHA_NIGHT, night))


func scrim() -> Color:
	return faded(INK, SCRIM_ALPHA)


func shadow() -> Color:
	return faded(INK, SHADOW_ALPHA)


static func tone(tone_id: StringName) -> Color:
	return TONES.get(tone_id, INK)


## `c` at another alpha. Components use it on roles they read from the Theme (a fade, a press, a pulse).
static func faded(c: Color, alpha: float) -> Color:
	var out: Color = c
	out.a = alpha
	return out


## Pressed fills: 8% lower lightness (ux-design §17, PrimaryButton pressed).
static func pressed(c: Color) -> Color:
	var out: Color = Color.from_ok_hsl(c.ok_hsl_h, c.ok_hsl_s, maxf(c.ok_hsl_l - 0.08, 0.0), c.a)
	return out
