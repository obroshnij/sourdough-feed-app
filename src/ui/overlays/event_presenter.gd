class_name EventPresenter
extends Node
## Decides when a raised event shows (architecture §9.1, ux-design §12). The Session's scheduler decides
## whether it exists (caps, quiet hours); this only holds and orders what was raised:
## - Nothing interrupts an open sheet, the feed sequence, the smell moment or the return flow.
## - The queue releases 600 ms after the main screen goes idle: attention, then nudge, then info.
## - One tier at a time, except a toast may show while a card is up. Toasts keep a 1.2 s gap.
## - event_withdrawn hides a queued or shown card (for example hungry_again after a feed).
## - The one-time warning-alert offer (ux §21.10) is a UI-only card ranked after attention and before nudge.
## - 6B, a held jar (architecture §15.6, ux §23.5): `info` and `nudge` wait, as for an open sheet. An `attention`
##   event asks for the jar to be put back (hold_release_needed), waits for it to be on the counter, then the
##   usual 600 ms. `waits` holds back one event by itself: mold_found while the lid is off (UiRoot).
## Toasts need no acknowledgement. Cards and sheets are acknowledged through Session.apply(AckEventAction).

signal present_sheet(event: SimEvent)
signal present_card(event: SimEvent)
signal present_toast(event: SimEvent)
signal withdraw_shown(uid: int)
## The one-time warning-alert offer (ux §21.10): a UI-only item, not a SimEvent. `kind` is &"warning" or &"away".
signal present_offer(kind: StringName)
## 6B: an attention event is queued while the jar is off the counter. Emitted every frame until it's back;
## UiRoot sends Bus.jar_hold_requested(false) once.
signal hold_release_needed()

const IDLE_DELAY_S: float = 0.6
const TOAST_GAP_S: float = 1.2
const TOAST_QUEUE_MAX: int = 3
const OFFER_POLL_S: float = 0.5
const PRIORITY: Dictionary[StringName, int] = {
	SimEvent.PRESENT_SHEET: 0, SimEvent.PRESENT_CARD: 1, SimEvent.PRESENT_TOAST: 2,
}

## Returns true while something holds the screen (UiRoot.is_idle() negated, plus the return flow).
var is_busy: Callable = func() -> bool: return false
## True while a card or a sheet from this presenter is up.
var card_up: Callable = func() -> bool: return false
var sheet_up: Callable = func() -> bool: return false
var toast_up: Callable = func() -> bool: return false
## Session.alert_offer_pending(): &"warning", &"away" or &"" (ux §21.10). Asked at most every OFFER_POLL_S.
var offer_pending: Callable = func() -> StringName: return &""
## 6B: true while the jar isn't on the counter (lifting, held or being set down).
var jar_away: Callable = func() -> bool: return false
## True while this event must not show yet even on an idle screen (mold_found until the lid is on, ux §23.6).
var waits: Callable = func(_e: SimEvent) -> bool: return false

var queue: Array[SimEvent] = []
var shown_uid: int = 0

var _idle_since_ms: int = -1
var _last_toast_ms: int = -1000000
var _offer_idle_since_ms: int = -1
var _offer_checked_ms: int = -1000000


func bind(session: GameSession) -> void:
	session.event_raised.connect(enqueue)
	session.event_withdrawn.connect(withdraw)


func enqueue(e: SimEvent) -> void:
	for q: SimEvent in queue:
		if q.uid == e.uid:
			return
	queue.append(e)
	var toasts: Array[SimEvent] = []
	for q: SimEvent in queue:
		if q.presentation() == SimEvent.PRESENT_TOAST:
			toasts.append(q)
	if toasts.size() > TOAST_QUEUE_MAX:
		# The oldest info drops to the journal only (Session already wrote it).
		queue.erase(toasts[0])


func withdraw(uid: int) -> void:
	for i: int in range(queue.size() - 1, -1, -1):
		if queue[i].uid == uid:
			queue.remove_at(i)
	if shown_uid == uid:
		shown_uid = 0
		withdraw_shown.emit(uid)


func _process(_delta: float) -> void:
	if queue.is_empty():
		_offer_when_idle()
		return
	_offer_idle_since_ms = -1
	var now: int = Time.get_ticks_msec()
	if jar_away.call():
		_idle_since_ms = -1
		if has_attention():
			hold_release_needed.emit()
		return
	if is_busy.call():
		_idle_since_ms = -1
		return
	if _idle_since_ms < 0:
		_idle_since_ms = now
	if now - _idle_since_ms < int(IDLE_DELAY_S * 1000.0 * UiMotion.time_scale):
		return
	queue.sort_custom(func(a: SimEvent, b: SimEvent) -> bool:
		var pa: int = PRIORITY.get(a.presentation(), 2)
		var pb: int = PRIORITY.get(b.presentation(), 2)
		return pa < pb if pa != pb else a.uid < b.uid)
	var next: SimEvent = queue[0]
	if waits.call(next):
		return
	match next.presentation():
		SimEvent.PRESENT_SHEET:
			if sheet_up.call():
				return
			queue.pop_front()
			shown_uid = next.uid
			present_sheet.emit(next)
		SimEvent.PRESENT_CARD:
			if card_up.call() or sheet_up.call() or _try_offer():
				return
			queue.pop_front()
			shown_uid = next.uid
			present_card.emit(next)
		_:
			if _try_offer():
				return
			if toast_up.call() or now - _last_toast_ms < int(TOAST_GAP_S * 1000.0 * UiMotion.time_scale):
				return
			queue.pop_front()
			_last_toast_ms = now
			present_toast.emit(next)


## An attention event (shown as a sheet) is queued.
func has_attention() -> bool:
	for q: SimEvent in queue:
		if q.presentation() == SimEvent.PRESENT_SHEET:
			return true
	return false


## Nothing queued: the offer still waits for 600 ms of idle main screen.
func _offer_when_idle() -> void:
	if is_busy.call() or jar_away.call():
		_offer_idle_since_ms = -1
		return
	var now: int = Time.get_ticks_msec()
	if _offer_idle_since_ms < 0:
		_offer_idle_since_ms = now
	if now - _offer_idle_since_ms >= int(IDLE_DELAY_S * 1000.0 * UiMotion.time_scale):
		_try_offer()


## The offer ranks after attention and before nudge (ux §21.10): one card at a time, outside every cap.
func _try_offer() -> bool:
	if card_up.call() or sheet_up.call():
		return false
	var now: int = Time.get_ticks_msec()
	if now - _offer_checked_ms < int(OFFER_POLL_S * 1000.0 * UiMotion.time_scale):
		return false
	_offer_checked_ms = now
	var kind: StringName = offer_pending.call()
	if kind == &"":
		return false
	present_offer.emit(kind)
	return true
