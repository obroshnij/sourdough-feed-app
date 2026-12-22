class_name Milestones
extends RefCounted
## Which T1 pieces are real, not stubs. qa-engineer's suites SKIP with "waits for T1 <id>" until the id is here.
## T1 appends an id in the same commit that makes the piece real.
##   contracts     every class_name, Session API, Bus, project settings
##   m2_sim        Sim.step, Sim.feed, StateDeriver.derive, SmellModel, SimFixtures
##   m3_clock      Clock seam (FakeClock), TimePolicy
##   m4_save       SaveStore, SaveCodec, fault_point, load_from_path, quarantine
##   m5_catchup    CatchUp.run
##   p3_contracts  Phase 3 contracts: AdoptStarterAction, FeedPlanner and FeedPreview, event release and
##                 withdrawal, ReturnSummary lines and prompt, time-lapse keyframes, journal hooch and Day one
##                 entries, memorial stats, NightFade, settings haptics and keep_messages, debug time travel
##                 (event rules themselves arrive with T4 and milestone p3_rules)
##   p3_rules      EventRules.registry() is T4's RuleIndex, live in catch-up, live ticks and every action;
##                 launch and resume catch-ups of 2 h or more run on a WorkerThreadPool thread in the real app
##                 (boot_async, resume_async, wait_for_catch_up); D-048's strong-peak reference
##   p4_contracts  Phase 4 contracts: hydration presets (FeedAction.from_preset), unlocks, traits, the empty
##                 jar (DiscardStarterAction.to_empty_jar, StartAgainAction), the onboarding demo (begin_demo,
##                 play_demo, demo_start), the journal merge of quick moves (OD-22), Notifier, Haptics,
##                 sound settings, EventContext.prev_env, feed_ref_at_peak_s, the smell check
##   p6a_readings  D-086, D-090, D-091: StarterSnapshot.temperature_c, temperature_trend, mass_g, age_days and
##                 day_number, set by make() and Session.get_snapshot() (the demo pins age 0 and day 1), sent
##                 with every state_changed
##   p6a_amounts   D-087 and D-090: FeedAmount, FeedAmounts (data/feed_amounts.json with light, medium and
##                 hearty, builtin() fallback), Session.get_feed_amounts(), preview_amount(), amount_for()
##                 (the nearest amount), FeedPreview.amount_id, keep-all for a light jar (FeedAction's lower
##                 mass bound gone), the routine note never for the heartiest amount
##   p6b_contracts D-088, D-089, D-096 (architecture §14.4, §15.8): the six Bus signals jar_hold_requested,
##                 jar_hold_nudge, jar_hold_changed, jar_hold_allowed, lid_requested and lid_changed;
##                 SimConstants.TEMP_TREND_C (moved from StarterSnapshot); SettingsStore.hold_coach_seen
##                 D-099: SettingsStore.hold_invite_seen, Bus.jar_hold_zoom_changed, the lid_free and lid_snug
##                 moments in Haptics.PATTERNS; D-104: the jar_lift and jar_set_down moments
##   p6c_contracts D-088, D-094, D-107 (architecture §16.6, data-models §4.2): the Bus signals hand_feed_changed,
##                 hand_feed_input and hand_feed_ended; FeedDraft and FeedBounds with their fields, constants
##                 and method signatures (stub bodies); SimConstants.HOOCH_MASS_FRAC and HAND_*; VisualParams'
##                 feed_* fields (pending uniforms); VisualMapper.during_feed(), FeedAmounts.matches_any(),
##                 Session.begin_hand_feed() and feed_draft_visuals() (stubs); the six feed haptic moments
##   p6c_core      D-094, D-109, D-110 (architecture §16): FeedBounds (cap, check, notes) as the reference's
##                 cap_hand_feed(); FeedAction.validate() through FeedBounds.check(); FeedDraft in whole grams;
##                 survives_resume() grid to grid; VisualMapper.during_feed(); matches_any() with keep-all;
##                 Session.begin_hand_feed() with its refusals, the grams journal line, --qa-hand-feed
##   p6c_qa_child  QA-P6-32: --qa-save-loop keeps saving after a worker-thread boot catch-up (2 h or more);
##                 --qa-hand-feed reads and writes its own user://saves_qa_hand_feed/settings.cfg
##   p6d_contracts D-115, D-116 (architecture §17, data-models §4.3): the Bus signals feed_draft_changed, feed_op,
##                 feed_bag_picked, feed_manual, feed_tapped and feed_close_held; JarDraft's fields, constants and
##                 reads (ops, notes, next_hint and assist_ops are stubs); FeedLimits.check(), hooch_g(), jar_g()
##                 (notes() a stub); FeedRecipe and data/feed_recipe.json with repeat(); SimConstants' 6D limits;
##                 VisualParams.crumb and liquid (pending fields, 0); VisualMapper.during_jar() (a stub);
##                 Session.begin_feed(), repeat_feed_action(), get_feed_recipe(), jar_draft_visuals(); the
##                 debug flags --max-fps=<n> and --ignore-focus-loss
##   p6d_core      Spec v1.3 §22 in Sim (feed_strength(), the dry and wet ends with dry_k, the 0.001 g floor, the
##                 10,000% cap, an empty flour map; DIFF-01 replays all 31 traces); JarDraft's ops, landings,
##                 notes(), next_hint() and assist_ops(); FeedLimits.notes(); FeedAction.validate() through
##                 FeedLimits and is_feed(); VisualMapper's crumb and liquid (art §24.7.2) and during_jar();
##                 the free journal line (FeedAction.share_pcts()) and the `adjust` kind; D-117's readouts and
##                 STATUS_DORMANT_DRY_* (StateDeriver.copy_cause()), SmellReadout.crumb; all four flours with
##                 LESSON_* lines (Unlocks.LESSONS); Traits.feed_changed() and the 3.2 split; Session's
##                 feed_compare() at the commit's feed_u, routine_note_due(), counter_bags(), Bus.frame_cap_held
##                 with release_frame_caps(), and the lid-on save on the next frame (QA_HAND_FEED saved)
##   p6d_qa_child  QA-P6-39, QA-P6-40: --qa-hand-feed=<point> parses DevFlags.QA_HAND_FEED_POINTS (open, pour,
##                 flour, blend, water, stir, commit), and a debug build prints `QA_HAND_FEED saved` after the
##                 deferred lid-on save. Merge with T3's point driver and QA's rewritten HF-07b and HF-07c
##   p8_contracts  D-128 wave 0 (architecture §18, data-models §11, spec v1.4 §23): Bus jar_picture_requested,
##                 jar_picture_ready, share_finished, notification_opened and text_scale_changed; the share
##                 settings; ShareCardData and Session.share_card(); NativeBridge (stand-in) and share_file(); the
##                 buffered notification tap; TextSizeMap and check_text_size(); Sim.jar_g(), overflow_g() and the
##                 keep clamp and hooch_g on jar_g; JarFill; VisualParams surface_m, spill_g and hooch_m (pending
##                 uniforms); rose_over_top and the spill journal line; the retired discard and memorial; stubs
##                 for Notifier.plan_share() and can_start_over()
## 6D's wave 3 (architecture §17.9) deleted the 6A and 6C pieces above that nothing reads any more: FeedAmount,
## FeedAmounts and data/feed_amounts.json, get_feed_amounts(), read_feed_amounts(), preview_amount(),
## amount_for() and FeedPreview.amount_id; FeedDraft, FeedBounds, SimConstants.HAND_*, hand_feed_changed,
## hand_feed_input, VisualMapper.during_feed(), begin_hand_feed(), feed_draft_visuals(), the feed_target haptic
## and --qa-hand-feed's 6C step ids. Their ids stay listed, so a suite that requires one never starts skipping.

const LANDED: Array[StringName] = [
	&"contracts", &"m2_sim", &"m3_clock", &"m4_save", &"m5_catchup", &"p3_contracts", &"p3_rules",
	&"p4_contracts", &"p6a_readings", &"p6a_amounts", &"p6b_contracts", &"p6c_contracts",
	&"p6c_core", &"p6c_qa_child", &"p6d_contracts", &"p6d_core", &"p6d_qa_child", &"p8_contracts",
]


static func has(id: StringName) -> bool:
	return LANDED.has(id)
