extends Node
## Autoload `Bus`: the ui and view contract (architecture.md §3.3). Signals only, no state.
## ui and view never reference each other; they talk only through these signals.
## Owner: T1. Additions by request, so T2 and T3 both see them.

## ui to view. Camera stops inertia, VFX dim.
@warning_ignore("unused_signal")
signal sheet_opened(sheet_id: StringName)
@warning_ignore("unused_signal")
signal sheet_closed(sheet_id: StringName)

## ui to view. target is one of &"bubbles", &"surface", &"height", &"top", &"development", &"home", &"mold".
## &"mold" is the close-up of the colony (D-023, ux-design §12): T3 emits it when the mold_found sheet opens
## (SimEvent.id == &"mold_found"), and camera_focus_released() when the sheet closes.
@warning_ignore("unused_signal")
signal camera_focus_requested(target: StringName)
@warning_ignore("unused_signal")
signal camera_focus_released()

## ui to view. Camera nudge and wisps.
@warning_ignore("unused_signal")
signal smell_moment_started()
@warning_ignore("unused_signal")
signal smell_moment_finished()

## ui to view. A feed's beat. 6D sends only &"settle" (D-083, D-116), the band-snap beat that lowers the lid, at
## most once per applied feed. The quick feed's other beats and its Skip signal (feed_skipped) went in 6D's wave 3.
@warning_ignore("unused_signal")
signal feed_moment(step: StringName)

## Phase 4 (D-056, D-059). ui to view and core: a feedback moment, such as &"tap" (buttons, the status pill,
## a long-press popup), &"tick" (chips, steppers, the zoom limit), &"toggle_on", &"toggle_off", &"mix" (the
## Mix tap), &"discard" (the mold discard ceremony), &"name" (the naming confirm), &"status" (each status
## change in the B6 demo), &"poke" (a poke's pulse, no sound) or &"settle" (the band snap's firm pulse, once
## per feed, D-083; no sound here, band_snap comes from feed_moment(&"settle")). T2 plays its sound (whatever the
## haptics setting says); Session plays its pulse through Haptics (Haptics.PATTERNS, only when
## SettingsStore.haptics is on). Nothing else vibrates.
## Phase 6B (D-099, D-104): T2's JarLid sends &"tick" for each 45° thread click and for the locked rattle
## (twice), plus &"lid_free" (the lid comes free at one turn) and &"lid_snug" (screwed on). T2's JarHold sends
## &"jar_lift" (the lift starts) and &"jar_set_down" (the jar lands). Those four are pulse only here: T2 plays
## their sounds from the lid's and the hold's own state changes, not from this signal.
@warning_ignore("unused_signal")
signal feedback(moment: StringName)

## Phase 4. ui to view: an event's toast, card or sheet is actually on screen now (not when Session raised it),
## so the chime matches what the player sees and never plays during catch-up or behind an open sheet.
@warning_ignore("unused_signal")
signal event_presented(event_id: StringName, tier: StringName)

## ui to view. The free space between the HUD plate and the action bar, in UI units (pt), emitted on every
## layout change (text size, safe areas, rotation). The camera frames the jar to it (ux-design §2, §19.5).
@warning_ignore("unused_signal")
signal jar_region_changed(region: Rect2)

## core to view. Player settings changed (reduce_effects swaps the glass tier, reduce_motion stops camera
## inertia). Emitted by Session.save_settings(); read the values from Session.get_settings().
@warning_ignore("unused_signal")
signal settings_changed()

## view to ui. The "while you were away" time-lapse (game-mechanics §8 step 1) began playing CatchUpResult.
## keyframes. T2 starts playback itself on Session.session_ready or resumed when result.play_time_lapse is
## true, and emits this; T3 reads the same flag to know a time-lapse is coming.
@warning_ignore("unused_signal")
signal time_lapse_started()
## ui to view. The player tapped the SkipPill, or anywhere, during the time-lapse (ux-design §12). T2 jumps to
## the last keyframe, then emits time_lapse_finished() as usual.
@warning_ignore("unused_signal")
signal time_lapse_skip_requested()
## view to ui. The time-lapse ended, by itself or after a skip. T3 then shows the away summary card. When
## there is no time-lapse (the setting is off, or play_time_lapse is false), T3 shows the summary at once and
## no time-lapse signal fires.
@warning_ignore("unused_signal")
signal time_lapse_finished()

## view to ui. where is &"starter" or &"glass". A poke never changes the sim.
@warning_ignore("unused_signal")
signal starter_tapped(where: StringName)

## Both directions. Drives the frame cap (architecture.md §11). Session counts them as one held source, `legacy`.
@warning_ignore("unused_signal")
signal interaction_started()
@warning_ignore("unused_signal")
signal interaction_ended()
## 6D (architecture §17.7, with t2-smooth): a source (`view`, `ui`, `camera`) holds the active frame cap while
## `held` is true. Session keeps the set of held sources and starts the 3 s idle timer only when it empties, so one
## source letting go never drops another's frames. Send held=false on exit (World's _exit_tree).
@warning_ignore("unused_signal")
signal frame_cap_held(source: StringName, held: bool)

## Phase 5 (ux-design §21.2 and §21.11, D-076). ui to view: T3's full-screen cover, at launch and on "Erase all
## data". covered is true when it goes up, with secs its fade in (0 for the launch cover, which is up from the
## first frame). covered is false when it starts to lift, with secs the reveal (0.5 s, or 0.2 s with reduce
## motion). Things on the launch path (the time-lapse, B1's camera ease) start at covered false.
@warning_ignore("unused_signal")
signal screen_cover(covered: bool, secs: float)

## Phase 6B, hold the jar and the screw lid (D-088, D-089, D-096, D-099; architecture §15.6 to §15.8).
## ui to view. Lift the jar (true) or put it back (false): the hold bar's Put back, the Inspect sheet's
## "Pick it up" (sent after sheet_closed), and the attention rule. World refuses a lift by itself where
## §15.6 says, and puts the jar back first for any other screen request.
@warning_ignore("unused_signal")
signal jar_hold_requested(held: bool)
## ui to view. The hold bar's buttons: &"turn_left", &"turn_right", &"zoom_in", &"zoom_out".
@warning_ignore("unused_signal")
signal jar_hold_nudge(action: StringName)
## view to ui. &"on_counter", &"lifting", &"held" or &"setting_down". T3 swaps the bars on &"lifting" and
## on &"on_counter"; an attention event waits for &"on_counter", then 600 ms.
@warning_ignore("unused_signal")
signal jar_hold_changed(state: StringName)
## ui to view. False while the tour, a card moment, a sheet, smell, inspect or a feed sequence owns the
## screen; true when it ends.
@warning_ignore("unused_signal")
signal jar_hold_allowed(allowed: bool)
## view to ui (D-099, ux-design §23.4). Whether the hold bar's Closer and Farther can step: World emits it on
## &"held" and on each change while held. can_zoom_in is false at 3× or where CLOSE_M stops the camera first;
## can_zoom_out is false at 1×, the held framing. A bool pair, not a zoom number, because CLOSE_M can stop
## Closer before 3×. T3 dims a button that can't step.
@warning_ignore("unused_signal")
signal jar_hold_zoom_changed(can_zoom_in: bool, can_zoom_out: bool)
## ui to view. The lid's assist from a button: "Put lid on" (false), or a 6C "do it for me" (true or false).
@warning_ignore("unused_signal")
signal lid_requested(open: bool)
## view to ui. state is &"on", &"opening", &"off" or &"closing"; cause is &"player" (a twist or a carry),
## &"assist" (a tap or lid_requested), &"auto" (a holder's trip, the mold close, the place close, a canceled
## feed) or &"snap" (the background, a dropped feed). T3 shows "Put lid on" while it isn't &"on". A hand feed
## commits only on &"on" with cause &"player" or &"assist" (§16.5).
@warning_ignore("unused_signal")
signal lid_changed(state: StringName, cause: StringName)

## Phase 6C's feed ending, kept for 6D (D-088, D-107; architecture §16.5, §17.7).
## ui to view. &"applied" (sent after apply()), &"canceled", &"refused", &"mold" or &"expired" (JarDraft.ENDINGS,
## §16.5). World goes back to the state_changed visuals the way the ending says, and the props leave.
@warning_ignore("unused_signal")
signal hand_feed_ended(ending: StringName)

## Phase 6D, free feeding (D-115, ADR-020; architecture §17.7). 6C's hand_feed_changed and hand_feed_input went in
## 6D's wave 3.
## ui to view. At the start, on every draft change (at most once per frame), and on every state_changed during the
## feed. World shows only these visuals (Session.jar_draft_visuals(draft)) from the first one until
## hand_feed_ended. The draft is T3's one JarDraft: read it, never change it.
@warning_ignore("unused_signal")
signal feed_draft_changed(draft: JarDraft, visuals: VisualParams)
## view to ui. A gesture's proposal (JarDraft.OPS): grams for &"pour_out", &"pour_flour" (into the selected bag)
## and &"pour_water", circles for &"stir", the level 0..1 for &"band". T3 runs it through JarDraft.apply_op() and
## answers with feed_draft_changed. &"stir_to" is T3's own, never sent by T2.
@warning_ignore("unused_signal")
signal feed_op(op: StringName, amount: float)
## view to ui. A hold on a bag started, before that hold's first feed_op. T3 calls JarDraft.pick_bag(). A tap on
## a bag never selects it.
@warning_ignore("unused_signal")
signal feed_bag_picked(flour_id: StringName)
## view to ui. True once, when a press becomes manual (ux §25.4), before that gesture's first feed_op; false when
## it ends. T3 hides the controls on true.
@warning_ignore("unused_signal")
signal feed_manual(active: bool)
## view to ui. A press that made no gesture (a short release, or a still 500 ms hold on the jar or the lid). target
## is &"jar", &"lid", &"counter" or a prop id from art's 6D props contract; at is the screen point. T3 shows the
## controls and that target's tooltip.
@warning_ignore("unused_signal")
signal feed_tapped(target: StringName, at: Vector2)
## view to ui. The carried lid reached the mouth with something loose. T2 holds it 20 mm above, and T3 runs the
## close stir (architecture §17.5).
@warning_ignore("unused_signal")
signal feed_close_held()

## Phase 8 "Share and refresh" (D-128, architecture §18.11 wave 0). jar_turned is not here: it stays OrbitCamera's
## own signal inside the view (tech-architect's correction to D-128's list).
## ui to view. Render the share card's jar picture at `size` pixels from `visuals` (ShareCardData.visuals, so the
## picture and the words come from one state, rule 2), in the view's own World3D with art's card rig (art §25.4),
## lid on, at the current turn. Never touches the live jar. Answered by jar_picture_ready with the same id.
@warning_ignore("unused_signal")
signal jar_picture_requested(request_id: int, size: Vector2i, visuals: VisualParams)
## view to ui. The picture for request `request_id`. The UI drops an answer whose id isn't its latest request (the
## preview was reopened).
@warning_ignore("unused_signal")
signal jar_picture_ready(request_id: int, image: Image)
## core to ui. The system share sheet closed: `completed` is true when the player sent or saved the image. Only the
## boolean, never an app name or activity type. Session stores last_share_unix on true before emitting it.
@warning_ignore("unused_signal")
signal share_finished(completed: bool)
## core to ui. The player opened the app from one of our notifications: `kind` is Notifier's id (&"share_nudge",
## &"warning_signs"). For share_nudge, T3 opens the share preview once session_ready has fired.
@warning_ignore("unused_signal")
signal notification_opened(kind: StringName)
## core to ui. The system text size changed (read at boot and on focus-in): `step` is TextSizeMap.step_for() of the
## new category, 1.0, 1.25 or 1.5 (architecture §18.4).
@warning_ignore("unused_signal")
signal text_scale_changed(step: float)
