class_name ShareCardData
extends RefCounted
## What the share card shows (data-models §11.2 as corrected by tech-architect for wave 0; mechanics §17.2, ux
## §26.4.1, art §25.4, spec §23.7). Built by Session.share_card(), a pure read of the state and the clock that never
## touches the save. Null while moldy, on the empty jar, in the tour, before naming and during a feed.
## Rules:
## - The status is a word and an icon, never color alone (rule 7): the UI's StatusPill.set_status(state_id,
##   dormant_cause), the same winner as the HUD.
## - The picture renders from `visuals`, VisualMapper's output for the same state the words came from, so the
##   picture and the words can't disagree (rule 2).
## - `honest` (RuleFacts.shows_danger() or mold_risk at SimConstants.MOLD_WATCH or more): the card leads with the
##   warning word and icon, and hides the stage word, Best rise and the round-day ribbon, so a starter at risk is
##   never shown as fine (rule 5, spec §23.7).
## - Never on any card: "safe", "healthy", "ready to bake" or "ready to eat", health or probiotic claims, pH or any
##   hidden value, smell lines, or "older is better" (spec §23.7, SCI §14.3, §14.4). Nothing here carries them.

## The days that get the round-day ribbon (mechanics §17.2), never on the honest card.
const ROUND_DAYS: Array[int] = [7, 30, 100, 365]
## The card's stage word for each maturity_stage id (game-copy §3.9.2). A table, never "CARD_STAGE_" + id: the
## card shows seasoned as Mature (director's ruling).
const STAGE_KEYS: Dictionary[StringName, StringName] = {
	&"young": &"CARD_STAGE_YOUNG",
	&"steady": &"CARD_STAGE_STEADY",
	&"mature": &"CARD_STAGE_MATURE",
	&"seasoned": &"CARD_STAGE_MATURE",
}

var starter_id: String = ""
## 1 to 24 characters.
var name: String = ""
## "Day N" (D-090): StarterSnapshot.day_number, the info line's count, so the two always agree. Up to 4 digits.
var day_number: int = 0
## The adoption time, for the "since {date}" line. The UI formats it with Keys.format_date().
var born_unix: int = 0
## SimConstants.maturity_stage(): &"young", &"steady", &"mature" or &"seasoned". Hidden on the honest card.
var maturity_stage: StringName = &""
## The derived state, any canonical state but moldy.
var state_id: StringName = &""
## StateDeriver.copy_cause() when dormant (&"cold", &"dry", &"starved"), else &"".
var dormant_cause: StringName = &""
var honest: bool = false
## PlayerHistory.best_rise for this starter, as a ratio such as 2.3. 0.0 = no tile (also on the honest card).
var best_rise: float = 0.0
## This starter's last feed from its own journal chapter (never PlayerHistory.last_feed, which carries over to a new
## starter): FeedAction.ratio_text_free(), "1:2:2". "" = no tile.
var last_ratio_text: String = ""
## The same feed's flours, largest first. [] = no tile. The UI shows "· blend" for 2 or more.
var last_flours: Array[StringName] = []
## The "Lives in" tile: the place id and its set temperature (the info line's values).
var location: StringName = &""
var temperature_c: float = 22.0
## day_number is in ROUND_DAYS and the card isn't honest.
var round_day: bool = false
## A copy of the jar's look for the same state (VisualMapper), for the card's picture.
var visuals: VisualParams = null
## Real time when the card was built.
var made_unix: int = 0


## The stage word's key, or &"" for none (the honest card, whose UI shows INFO_AGE in its place).
func stage_key() -> StringName:
	return STAGE_KEYS.get(maturity_stage, &"")


static func is_round_day(day: int, is_honest: bool) -> bool:
	return not is_honest and ROUND_DAYS.has(day)
