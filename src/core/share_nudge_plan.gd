class_name ShareNudgePlan
extends RefCounted
## Notifier.plan_share()'s answer (data-models §11.3, architecture §18.3).

## Real unix s to fire, 0 = none.
var fire_unix: int = 0
## The body line, NOTIF_SHARE_BODY_<VARIANT>: &"round_day" on Days 7, 30, 100 and 365 (OD-N6), else &"at_peak" when
## the forward run says at_peak or near_peak at fire time, else &"plain". Round day wins over at_peak.
var variant: StringName = &"plain"
## The Day at fire_unix by the forward run (StarterSnapshot.day_number_of()): the title's and round-day body's {day}.
## 0 when nothing is planned.
var day: int = 0
## Why nothing is planned (for tests and the F3 overlay, never shown), &"" when fire_unix is set.
var skip_reason: StringName = &""


static func none(reason: StringName) -> ShareNudgePlan:
	var p := ShareNudgePlan.new()
	p.skip_reason = reason
	return p
