class_name GameSession
extends Node
## Autoload `Session` (architecture.md §3.1). Owns the game state, the clock, the save store and sim_rng.
## The only mutator: UI builds a GameAction and calls apply(). Signatures are frozen from §3.3 and §4.
## Tests never use the autoload: `GameSession.new()` plus `setup(FakeClock.new(), SaveStore.new(dir))`,
## then `boot()`.
##
## Boot is started by Main (`Session.start()`), not by `_ready`, so a `-s` test run never touches
## user://saves, and World and UI have connected their signals before session_ready fires.
##
## Phase 3 call sequences for T3:
## - Launch: session_ready(result). If is_first_run(): M.'s note, then naming with name_suggestion_key(),
##   then apply(AdoptStarterAction.new(name, &"skip")), then the first feed (Day one goes to the journal).
##   Otherwise read get_return_summary(): when it shows, play the time-lapse (result.keyframes, if
##   result.play_time_lapse), then the summary card, then the prompt. resumed(result) works the same way.
## - Events: event_raised(event) fires once per run for each event when it is due. event.presentation() says
##   toast, card or sheet. Cards and sheets stay pending until apply(AckEventAction.new(uid, choice)).
##   Toasts need no acknowledgement. event_withdrawn(uid) means a raised card went stale: hide it.
## - Feed sheet: preview_feed(last_feed_action()), then apply(preview.action). Since Phase 6 (D-087) the sheet
##   offers fixed amounts: see the Phase 6 sequences below.
## - Mold: the mold_found sheet, confirm, then preview_memorial() and restart_preset() for the memorial and
##   restart pages, then naming, then apply(DiscardStarterAction.new(name)): memorial plus new starter at once.
##
## Phase 4 call sequences:
## - Mold (the D-047 follow-up): the mold_found sheet, confirm, then apply(DiscardStarterAction.to_empty_jar())
##   at "Discard": the memorial is written and saved, and the jar is empty (is_jar_empty(), snapshot.empty_jar).
##   Then the memorial page (get_memorials().back()), then the restart page (restart_preset() picks the body).
##   "Start again" goes to naming, then apply(StartAgainAction.new(name)). "Not today" leaves the empty jar;
##   its screen offers "Start again" later. A kill anywhere after "Discard" relaunches to the empty jar.
## - Onboarding tour (game-design B1 to B8, ux-design §14.4): on is_first_run(), call begin_demo() before M.'s
##   note. The jar, the HUD and get_snapshot() then show the tour starter, the just-mixed `demo_start` preset,
##   and apply(SmellAction) and apply(InspectAction) answer from it with no save, journal or history (B3, B5).
##   B6: play_demo() runs it to at_peak and emits demo_played(result); T2 plays result.keyframes over
##   result.time_lapse_duration_s() exactly like the away time-lapse (time_lapse_started, the skip pill,
##   time_lapse_finished). The HUD then shows the at-peak tour starter. EC-26: the nameless gifted starter
##   behind it raises no event, writes no journal line and gets no return flow; adoption starts clean.
##   B4: adopt_starter(state, name) or apply(AdoptStarterAction.new(name, &"tour")), which ends the demo.
##   "I know starters": apply(AdoptStarterAction.new(name, &"skip")) also opens every unlock (set
##   open_unlocks false for a mid-tour "Skip tour"). end_demo() leaves the demo without adopting.
## - Unlocks: is_unlocked(id) for flour chips, places, hydration presets and inspect kinds. Each new unlock
##   writes one milestone journal line (UNLOCK_<ID>_TOAST, data.body_key), sent with journal_appended.
## - Feedback: T3 emits Bus.feedback(moment); Session plays the pulse through Haptics when haptics are on.
## - Notifications: set_notifications_enabled(on) asks for permission, then saves the setting. Session plans
##   the one warning-signs notification when the app goes to the background and cancels it on return.
##
## Phase 5 call sequences:
## - Notifications (D-072, ux-design §21): notification_permission() is &"unavailable" (no iOS plugin: hide the
##   row), &"not_asked", &"asking" (the iOS prompt is up), &"granted" or &"denied". set_notifications_enabled(true)
##   (also request_notifications()) asks iOS: the first time with its prompt, after that silently. It returns
##   true when granted at once; otherwise the answer comes with notification_permission_changed(state), and a
##   grant then turns the setting on (Bus.settings_changed). A denial leaves the setting as it was. The setting
##   is the player's intent; a notification is planned only while it is on AND permission is granted.
##   open_notification_settings() turns the intent on and opens iOS Settings; every resume re-reads the answer
##   with no prompt. Nothing asks at launch.
## - Erase all data (D-062): erase_all_data() deletes the saves and settings, cancels every notification and
##   leaves the game at its first launch in the same run (is_first_run(), default settings, a new save). It
##   emits Bus.settings_changed, state_changed, then data_erased; restart the UI at B1 (begin_demo(), M.'s note).
##   session_ready does not fire again. On an error it returns it and emits nothing; a retry finishes the job.
## - Journal: a move within MOVE_MERGE_S of the previous move, with nothing journaled between, updates that
##   line instead of adding one (OD-22). journal_appended then carries a uid already seen: replace that row.
##
## Phase 6 call sequences:
## - The info line (D-086, D-090, D-091): read StarterSnapshot.location, temperature_c, temperature_trend,
##   mass_g and day_number from state_changed (or get_snapshot()). No other signal: every accepted apply()
##   emits it (a move, a feed, a discard, start again), tick() emits on each 60 s step (a new day shows within
##   a minute), and resume and erase_all_data emit it, so a trend that settles back to steady arrives on a tick
##   too. In the onboarding demo the age is 0 and the day 1. After a long absence the catch-up stops at 14 days
##   but the sim clock moves to now, so day_number counts the real calendar days.
##
## Phase 6D call sequences (free feeding, architecture §17; contracts commit, ops land in p6d_core):
## - Feed: draft = begin_feed(); if draft.is_refused(), show draft.reason_key. Otherwise HandFeedFlow (T3) holds
##   it, sends Bus.feed_draft_changed(draft, jar_draft_visuals(draft)) at the start, on every draft change (at
##   most once per frame) and on every state_changed, and runs each Bus.feed_op through draft.apply_op(). At the
##   lid's &"on": apply(draft.to_action()) once when draft.commit_kind() isn't &"none", then
##   Bus.hand_feed_ended(&"applied"). draft.plan is "Do it for me"'s targets (repeat_feed_action() when the
##   counter opened).
## - On resumed(summary): JarDraft.survives_resume(summary) decides (T2 and T3 both call it).
## - Frame cap (D-124): from the Feed tap until the props have left (UiRoot's `ui` hold, then World's `view` hold
##   until it lets go), the cap is feed_fps(), the screen's refresh rate when it reports 120 Hz or more, else 60.
##   Every other hold gets active_fps().
## - Debug only: --max-fps=<n> replaces ACTIVE_FPS and the feed's rate (active_fps(), feed_fps()); --ignore-focus-loss
##   makes focus out and in no background on desktop (ignores_focus_loss(), which T2's World and T3's HandFeedFlow
##   read too).
##
## Phase 7 (QA-P6-57, D-126): the commit frame runs no forecast. preview_feed()'s peak forecast and the feed's 22 C
## reference (PlayerHistory.feed_ref_at_peak_s) run on worker threads (OffFrameWork) and are handed back on a later
## frame. Anything that reads either value sooner takes it from the thread there (waiting for it if it must), so
## every reader sees what it saw before. The lid-on save waits for the reference, at most SAVE_WAIT_MAX_FRAMES
## frames after the commit's (D-116's "within 5 frames" holds), and any other save waits for its thread.

## After launch load and catch-up. `summary` may be empty. Read get_return_summary() in the handler.
signal session_ready(summary: CatchUpResult)
## After returning from the background. Read get_return_summary() in the handler.
signal resumed(summary: CatchUpResult)
## Every grid step that changes the state, and after every action.
signal state_changed(snapshot: StarterSnapshot, visuals: VisualParams)
## After apply(): ok, or rejected with a reason key.
signal action_applied(result: ActionResult)
## One event released for display: once per run, when due (quiet-hours nudges wait until 08:00).
signal event_raised(event: SimEvent)
## A raised event went stale before it was acknowledged (for example hungry_again after a feed). Hide it.
signal event_withdrawn(uid: int)
## After the journal grows.
signal journal_appended(entry: JournalEntry)
## A save failed; UI shows a calm notice. Fires once per run of failures.
signal save_failed(reason_key: StringName)
## Phase 4. play_demo() ran the onboarding demo to at_peak: T2 plays result.keyframes like the away time-lapse,
## over result.time_lapse_duration_s() (Demo.DURATION_S). state_changed with the at-peak demo state comes first.
signal demo_played(result: CatchUpResult)
## Phase 5: the notification permission changed, or iOS answered a request. `state` as notification_permission().
signal notification_permission_changed(state: StringName)
## Phase 5: erase_all_data() finished. The game is at its first launch: restart the UI at B1.
signal data_erased()

const SAVE_DIR: String = "user://saves"
const FIXTURE_SAVE_DIR: String = "user://fixture_saves"
## QA's kill-mid-save run (--qa-save-loop, debug builds only): its own folder, never the real save.
const QA_KILL_SAVE_DIR: String = "user://saves_qa_kill"
## QA's hand-feed kill runs (--qa-hand-feed=<step>, debug builds only, HF-07b and HF-07c): their own folder.
## Session loads it, catches up and autosaves as usual; it never erases or seeds it.
const QA_HAND_FEED_SAVE_DIR: String = "user://saves_qa_hand_feed"
## And their own settings in it, so QA can seed them (or leave them out) and the run never writes the
## developer's user://settings.cfg (QA-P6-32).
const QA_HAND_FEED_SETTINGS: String = QA_HAND_FEED_SAVE_DIR + "/settings.cfg"
## The QA save loop's work per frame, and how often it prints a count.
const QA_SAVE_BUDGET_US: int = 12000
const QA_SAVE_PRINT_EVERY: int = 50
## QA-P6-57: a lid-on save waits for the feed's reference run (on its worker thread) at most this many process
## frames after the commit's, then waits for the thread on that frame. QA's harness gives the save 5 frames (D-116,
## D-121). A run that never peaks (a crumb, a pinch) is about 35 ms on the Mac (estimate), longer than 4 frames at
## 120 Hz, so its last part may still land on the save's frame: the [timing] line says how long the main thread
## waited.
const SAVE_WAIT_MAX_FRAMES: int = 4
## Debug time travel saves go to `<save dir>` plus this suffix, never to the real save (see
## set_debug_time_scale()).
const TIME_TRAVEL_SUFFIX: String = "_time_travel"
const AUTOSAVE_INTERVAL_S: int = 600
## notification_permission() answers (Phase 5).
const NOTIFY_UNAVAILABLE: StringName = &"unavailable"
const NOTIFY_NOT_ASKED: StringName = &"not_asked"
const NOTIFY_ASKING: StringName = &"asking"
const NOTIFY_GRANTED: StringName = &"granted"
const NOTIFY_DENIED: StringName = &"denied"
## ux-design §21.5: `asking` that lasts this long while the app is active (iOS never answered) falls back to
## not_asked, so the settings row never hangs inert (expire_permission_request()).
const PERMISSION_ANSWER_TIMEOUT_S: float = 10.0
## alert_offer_pending() answers (D-074, ux-design §21.10).
const ALERT_OFFER_WARNING: StringName = &"warning"
const ALERT_OFFER_AWAY: StringName = &"away"
## The away trigger: a launch or resume that covers at least this much time away (the return summary's span).
const ALERT_OFFER_AWAY_MIN_S: int = 86400
## 6D (architecture §17.4): the first feed and the routine ratio, as data (FeedRecipe). read_feed_recipe() parses it.
const FEED_RECIPE_PATH: String = "res://data/feed_recipe.json"
const SAVE_FAILED_KEY: StringName = &"REASON_SAVE_FAILED"
const NOT_READY_KEY: StringName = &"REASON_NOT_READY"
## Frame cap (architecture.md §11): 60 while interacting, 30 after 3 s with no interaction, and during a feed the
## screen's rate when it reports 120 Hz or more (feed_fps(), D-124). A debug build's --max-fps=<n> replaces
## ACTIVE_FPS and the feed's rate (active_fps(), feed_fps(), architecture §17.7 point 4). The idle cap stays 30.
const ACTIVE_FPS: int = 60
const IDLE_FPS: int = 30
const IDLE_AFTER_S: float = 3.0
## D-124 (OD-65): a feed runs at the screen's refresh rate when the screen reports at least this (rounded Hz)...
const FEED_FAST_MIN_HZ: int = 120
## ...and never above this. The iPhone 13 Pro's 120 Hz is the rate measured on a device (D-124).
const FEED_FPS_MAX: int = 120
## screen_refresh_hz() before its one DisplayServer read.
const SCREEN_HZ_UNREAD: int = -2
## 6D: the interaction_started/_ended pair's source in the frame-cap set.
const LEGACY_CAP_SOURCE: StringName = &"legacy"
## D-124: UiRoot's (T3) source, held from the Feed tap until the feed's ending. Its hold starts the feed's rate.
const UI_CAP_SOURCE: StringName = &"ui"
## Phase 8 (ux §26.7): start_over_row()'s answers.
const START_OVER_HIDDEN: StringName = &"hidden"
const START_OVER_ROW: StringName = &"start_over"
const START_OVER_MOLD_FLOW: StringName = &"mold_flow"
## Phase 8 (architecture §18.2): the share card's folder under OS.get_cache_dir(). Erase all data and every discard
## (a start over or the mold discard, the coordinator's wave 2 ruling 3) delete it.
const SHARE_CACHE_FOLDER: String = "share"
## D-124: World's (T2) source, held while any view animation runs. After the ending, the feed's rate lasts until
## it lets go, which is when the props have left.
const VIEW_CAP_SOURCE: StringName = &"view"
const PAYLOAD_SECTIONS: Array[String] = [
	"environment", "events", "history", "journal", "memorials", "meta", "rng", "starter",
]
## D-042 fallback: in the real app, a launch or resume catch-up of at least this many steps (2 h) runs on a
## WorkerThreadPool thread. A 14-day catch-up with the 8 slice rules takes a median 229 to 230 ms on the Mac
## (estimate, D-050), inside the 250 ms budget, but a phone is slower (unmeasured, D-004), so the first jar
## frame never waits for it. Shorter catch-ups take a few milliseconds and stay on the main thread.
const ASYNC_MIN_STEPS: int = 120
## OD-22: a move within this many seconds of the previous move's journal line, with nothing journaled in
## between, updates that line instead of adding one. 5 minutes covers trying places out to compare them; a
## stay of 5 minutes or more is a real event in the starter's day (QA's AC-06.5 moves every 10 minutes and
## keeps one line per move).
const MOVE_MERGE_S: int = 300


## A launch or resume catch-up running on a worker thread. It works on copies of the starter, environment,
## history and ledger; the main thread swaps them in once the task completes (architecture §11). CatchUp is
## pure, so no locks are needed.
class CatchUpJob:
	var kind: StringName = &"boot"
	var first_launch: bool = false
	var starter: StarterState = null
	var env: EnvironmentState = null
	var history: PlayerHistory = null
	var ledger: EventLedger = null
	var catalog: SimCatalog = null
	var to_unix: int = 0
	var utc_offset_s: int = 0
	var mono_ms: int = 0
	## Built on the main thread (_step_rules): none for a nameless starter (EC-26).
	var rules: Array[EventRule] = []
	var result: CatchUpResult = null
	var elapsed_us: int = 0

	func run() -> void:
		var t0: int = Time.get_ticks_usec()
		result = CatchUp.run_with_rules(starter, env, history, ledger, catalog, to_unix, utc_offset_s, false, rules)
		elapsed_us = Time.get_ticks_usec() - t0


## The decoded payload, before it is applied.
class Parts:
	var starter: StarterState = null
	var env: EnvironmentState = null
	var history: PlayerHistory = PlayerHistory.new()
	var ledger: EventLedger = EventLedger.new()
	var journal: Array[JournalEntry] = []
	var memorials: Array[Memorial] = []
	var meta: SaveMeta = SaveMeta.new()
	var has_rng: bool = false
	var rng_seed: int = 0
	var rng_state: int = 0


var _clock: Clock = null
var _store: SaveStore = null
var _settings: SettingsStore = null
var _catalog: SimCatalog = SimCatalog.builtin()
## Read on the first get_feed_recipe() (FEED_RECIPE_PATH, builtin() if that fails).
var _feed_recipe: FeedRecipe = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _rng_seed: int = 0
var _starter: StarterState = StarterState.new()
var _env: EnvironmentState = EnvironmentState.new()
var _history: PlayerHistory = PlayerHistory.new()
var _ledger: EventLedger = EventLedger.new()
var _journal: Array[JournalEntry] = []
var _memorials: Array[Memorial] = []
var _meta: SaveMeta = SaveMeta.new()
var _derived: DerivedState = DerivedState.new()
var _visuals: VisualParams = VisualParams.new()
var _last_summary: CatchUpResult = CatchUpResult.new()
var _return: ReturnSummary = ReturnSummary.new()
var _journal_uid: int = 0
var _booted: bool = false
var _foreground: bool = true
var _session_now: int = 0
var _last_wall: int = 0
var _last_mono_ms: int = 0
var _last_save_wall: int = 0
var _save_failing: bool = false
var _time_travel: bool = false
var _recovered_this_launch: bool = false
## Event uids already raised this run (not saved: a relaunch raises pending cards and sheets again).
var _released: Dictionary[int, bool] = {}
var _to_raise: Array[SimEvent] = []
var _to_withdraw: Array[int] = []
var _job: CatchUpJob = null
var _job_id: int = -1
## The real app (start() and the resume notifications) catches up on a worker thread. Tests call boot() and
## on_resume(), which stay synchronous, or boot_async() plus wait_for_catch_up().
var async_catch_up: bool = true
## Phase 8: tests point the share card folder (share_cache_dir()) at a fresh folder ending in "/share".
var share_cache_dir_override: String = ""
var _timer: Timer = null
var _idle_timer: Timer = null
var _flags: DevFlags = DevFlags.new()
## 6D (architecture §17.7): the frame-cap sources holding the active rate (Bus.frame_cap_held; the legacy
## interaction_started/_ended pair is the source `legacy`). The idle timer starts only when it empties.
var _cap_held: Dictionary[StringName, bool] = {}
## D-124: true from UI_CAP_SOURCE's hold until neither UI_CAP_SOURCE nor VIEW_CAP_SOURCE holds (the props have
## left). While true, every hold gets feed_fps().
var _feed_cap: bool = false
## The screen's refresh rate in whole Hz, read once (screen_refresh_hz()), or SCREEN_HZ_UNREAD.
var _screen_hz: int = SCREEN_HZ_UNREAD
## 6D (D-116, QA-P6-40): a feed's save waits for the frame after the commit. True until _save() writes it.
var _save_pending: bool = false
var _save_pending_frame: int = 0
## QA-P6-57 (D-126): forecasts taken off the frame that asked for them, and the feed's reference run among them.
var _off_frame: OffFrameWork = OffFrameWork.new()
var _ref_run: OffFrameWork.Run = null
## 6D (mechanics §16.8): the last feed's comparison inputs, captured at the commit, computed on the first
## feed_compare() call after it. Empty when the last apply wasn't a feed that compares.
var _compare_in: Dictionary = {}
var _compare_out: Dictionary = {}
## 6D: the draft begin_feed() last returned. An adjust reads whether it was stirred (game-copy §11's pick rules).
var _open_draft: JarDraft = null
## Debug builds of the real app (start()) print one line per launch or resume catch-up and per notification
## forecast, with steps and milliseconds, so device numbers can be read from the log (QA, D-063). Tests never
## call start(), so their output stays quiet.
var _log_timings: bool = false
var _notifier: Notifier = Notifier.new()
## A request from the player waits for iOS: a grant turns the setting on.
var _asking_for_intent: bool = false
## Runs PERMISSION_ANSWER_TIMEOUT_S while a request is out and the app is active (made when first needed, in the
## tree only; tests call expire_permission_request() themselves).
var _ask_timer: Timer = null
## Debug: the dev overlay's test notification waits for a permission answer; its delay in seconds, 0 for none.
var _test_after_grant_s: int = 0
var _haptics: Haptics = Haptics.new()
## Phase 8 (architecture §18.2): the share sheet and the system text size. The stand-in until start() or a test
## gives another (use_native_bridge()).
var _native: NativeBridge = null
## Phase 8: the latest notification tap (Notifier's id) that came before session_ready or resumed, &"" none.
var _pending_open_kind: StringName = &""
## Phase 8 (mechanics §17.3): the share nudge's latest plan, made at background (for tests and the F3 overlay).
var _share_plan: ShareNudgePlan = ShareNudgePlan.none(&"not_planned")
## Phase 8 (architecture §18.4): the last text step sent on Bus.text_scale_changed (TextSizeMap.step_for()).
var _text_step: float = TextSizeMap.STEP_DEFAULT
## The latest launch's load report (QA's kill-mid-save line) and the save count it loaded.
var _last_load: SaveLoadReport = null
var _loaded_save_count: int = 0
var _loaded_ok: bool = false
## Debug: QA's kill-mid-save loop is running (--qa-save-loop).
var _qa_save_loop: bool = false
var _qa_saves: int = 0
## The onboarding demo's sandbox (begin_demo() to adoption or end_demo()). Never saved.
var _demo: StarterState = null
var _demo_env: EnvironmentState = null
var _demo_derived: DerivedState = null
var _demo_visuals: VisualParams = null


func _ready() -> void:
	_flags = DevFlags.parse()
	I18nLoader.load_all()
	_wire_bus()


## Polls the worker-thread catch-up while one runs, and the off-frame forecasts (QA-P6-57). With neither it switches
## itself off, so the order of _ready() and boot_async() doesn't matter.
func _process(_delta: float) -> void:
	if _off_frame.busy():
		_off_frame.poll()
	if _job != null:
		if WorkerThreadPool.is_task_completed(_job_id):
			_finish_job()
	elif _qa_save_loop:
		if _booted:
			_qa_save_burst()
	elif not _off_frame.busy():
		set_process(false)


# ------------------------------------------------------------------ lifecycle
## Injects the seams. Tests call this with a FakeClock and a temp SaveStore, and may pass stand-in backends to
## spy on notifications and haptics (the defaults are the recording stand-ins).
func setup(clock: Clock, store: SaveStore, settings: SettingsStore = null,
		notifier_backend: NotifierBackend = null, haptics_backend: HapticsBackend = null) -> void:
	_clock = clock
	_store = store
	_settings = settings if settings != null else SettingsStore.new()
	if _store.clock == null:
		_store.clock = clock
	_notifier = Notifier.new(notifier_backend)
	_notifier.backend.permission_changed.connect(_on_notification_permission)
	_asking_for_intent = false
	_test_after_grant_s = 0
	_haptics = Haptics.new(haptics_backend, _settings)
	use_native_bridge(NativeBridge.new())
	_pending_open_kind = &""
	_text_step = TextSizeMap.STEP_DEFAULT


## The game's entry point, called once by Main. Builds the real seams unless setup() already ran.
func start() -> void:
	if _booted:
		return
	_log_timings = OS.is_debug_build()
	if _clock == null:
		var clock: Clock = SystemClock.new()
		if OS.is_debug_build():
			clock = DebugClock.new(_flags.time_scale)
		# AC-35.5: each flag's use checks the build too, on top of DevFlags.parse()'s gate.
		var dir: String = FIXTURE_SAVE_DIR if OS.is_debug_build() and _flags.fixture != "" else SAVE_DIR
		var settings := SettingsStore.new()
		# A launch with --time-scale runs in the time-travel sandbox from the start, so scaled time never
		# reaches the real save (debug builds only; DevFlags is empty in release builds).
		if OS.is_debug_build() and _flags.qa_save_loop:
			dir = QA_KILL_SAVE_DIR
		elif OS.is_debug_build() and _flags.qa_hand_feed != &"":
			dir = QA_HAND_FEED_SAVE_DIR
			settings = SettingsStore.new(QA_HAND_FEED_SETTINGS)
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(QA_HAND_FEED_SAVE_DIR))
		elif OS.is_debug_build() and _flags.fixture == "" and not is_equal_approx(_flags.time_scale, 1.0):
			dir += TIME_TRAVEL_SUFFIX
			_time_travel = true
		# The iOS plugin's singleton when the export has it (D-072), the stand-in everywhere else. The native bridge
		# comes first (t1-ios, Phase 8 wave 1): the notification plugin's initialize() inside for_platform(clock)
		# emits a tap queued while Godot loaded, and the bridge must already be connected to catch it. setup()
		# resets to the stand-in, so the bridge is handed over after it; the tap is re-emitted deferred and waits
		# in _pending_open_kind until session_ready.
		var native := NativeBridge.new(DeviceNativeBridgeBackend.for_platform())
		setup(clock, SaveStore.new(dir), settings, NotifierBackends.for_platform(clock),
			DeviceHapticsBackend.new())
		use_native_bridge(native)
		_settings.load_settings()
	if OS.is_debug_build() and _flags.fixture != "":
		boot_from_fixture(_flags.fixture)
	elif async_catch_up:
		boot_async()
	else:
		boot()
	_start_timer()
	_start_idle_timer()
	if OS.is_debug_build():
		print_device_report()
	if OS.is_debug_build() and _flags.qa_save_loop:
		start_qa_save_loop()


## Debug builds of the real app (start()): the lines the iPhone checklist reads from the console log (Phase 5,
## tools/build/export_ios_device.sh prints them). Each starts with "[device] ". Per-install ids and the home
## folder in the save path are masked. Returns the lines (tests read them; only start() prints).
func print_device_report(print_lines: bool = true) -> PackedStringArray:
	var b: NotifierBackend = _notifier.backend
	var init: String = "none"
	if b is DeviceNotifierBackend:
		var d: DeviceNotifierBackend = b
		init = error_string(d.init_error)
	var lines: PackedStringArray = [
		"[device] notifications: singleton %s, backend %s, initialize %s, permission %s" % [
			Engine.has_singleton(DeviceNotifierBackend.SINGLETON_NAME),
			"plugin" if b is DeviceNotifierBackend else "stand-in", init, notification_permission()],
		"[device] licenses: license text %d chars, copyright entries %d, license entries %d" % [
			Engine.get_license_text().length(), Engine.get_copyright_info().size(), Engine.get_license_info().size()],
		"[device] user dir: %s" % masked_path(OS.get_user_data_dir()),
		"[device] native bridge: supported %s, text size category %s" % [
			get_native_bridge().supported, get_native_bridge().text_size_category()],
	]
	if OS.is_debug_build() and print_lines:
		for l: String in lines:
			print(l)
	return lines


## `path` with every UUID shown as <id> and a macOS home folder as ~ (no per-install or personal ids in logs).
static func masked_path(path: String) -> String:
	var uuid := RegEx.create_from_string("[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}")
	var home := RegEx.create_from_string("^/Users/[^/]+")
	return home.sub(uuid.sub(path, "<id>", true), "~")


## Debug builds only: QA's kill-mid-save run (AC-31.6, MAN-P5.4; tools/qa/ios_kill_mid_save.sh). Prints what the
## launch loaded from the QA folder, then saves through the real save path every frame, within
## QA_SAVE_BUDGET_US, until the app is killed. Per-frame, not one blocking loop, so iOS's launch watchdog
## never ends it first. start() calls it for --qa-save-loop. Returns false (and does nothing) in release
## builds or before a load.
func start_qa_save_loop() -> bool:
	if not OS.is_debug_build() or _last_load == null or _qa_save_loop:
		return false
	print(qa_loaded_line())
	_qa_save_loop = true
	_qa_saves = 0
	set_process(true)
	return true


## Debug builds only: the point of QA's --qa-hand-feed=<point> run (HF-07b, HF-07c), one of
## DevFlags.QA_HAND_FEED_POINTS (`commit` included); &"" without the flag and always in a release build.
## Read-only. T3's driver opens the counter on the assists, prints `QA_HAND_FEED at <point>` and idles there, or
## prints `QA_HAND_FEED commit` just before apply(). The applied feed saves on the next frame (D-116, D-121).
func qa_hand_feed_step() -> StringName:
	return _flags.qa_hand_feed if OS.is_debug_build() else &""


## The frame cap while interacting outside a feed (architecture §17.7 point 4): ACTIVE_FPS, or a debug build's
## --max-fps=<n>, for device test runs. Release builds always get ACTIVE_FPS. Lifting, turning and zooming the jar
## stay here: they weren't measured at 120 (D-124).
func active_fps() -> int:
	if OS.is_debug_build() and _flags.max_fps > 0:
		return _flags.max_fps
	return ACTIVE_FPS


## D-124 (OD-65): the frame cap from the Feed tap until the props have left. feed_fps_for(screen_refresh_hz()),
## or a debug build's --max-fps=<n>, which overrides it as it does active_fps().
func feed_fps() -> int:
	if OS.is_debug_build() and _flags.max_fps > 0:
		return _flags.max_fps
	return feed_fps_for(screen_refresh_hz())


## D-124's rule, pure: `refresh_hz` rounded, capped at FEED_FPS_MAX, when it is FEED_FAST_MIN_HZ or more; else
## ACTIVE_FPS. A display server's -1 or 0 (no screen, headless) gives ACTIVE_FPS. Tests call it directly.
static func feed_fps_for(refresh_hz: float) -> int:
	var hz: int = roundi(refresh_hz)
	if hz >= FEED_FAST_MIN_HZ:
		return mini(hz, FEED_FPS_MAX)
	return ACTIVE_FPS


## The screen's refresh rate in whole Hz, read from DisplayServer once and kept. -1 or 0 when the display server
## has no rate (headless reports -1).
func screen_refresh_hz() -> int:
	if _screen_hz == SCREEN_HZ_UNREAD:
		_screen_hz = roundi(DisplayServer.screen_get_refresh_rate())
	return _screen_hz


## Tests only: use `hz` in place of the screen's rate (screen_refresh_hz()). Applies from the next hold.
func set_screen_refresh_hz(hz: float) -> void:
	_screen_hz = roundi(hz)


## D-116 (a T1 ask): a debug build's --ignore-focus-loss, on desktop only. True means focus out and in are not a
## background or a resume, so a windowed QA run stays valid behind other windows. APPLICATION_PAUSED and a window
## close still are. T2's World and T3's HandFeedFlow read it to skip their own FOCUS_OUT handling. Always false
## in a release build and on mobile.
func ignores_focus_loss() -> bool:
	return OS.is_debug_build() and _flags.ignore_focus_loss and not OS.has_feature("mobile")


## Phase 8 (QA's P8-Q1, MAN-P8.5): seconds from the background to the share nudge with --share-nudge-in, else 0
## (the player's time). Always 0 in a release build.
func share_nudge_debug_in_s() -> int:
	return _flags.share_nudge_in_s if OS.is_debug_build() else 0


## `QA_KILL_SAVE loaded ok=<true|false> source=<file|none> count=<n> quarantined=<n>` for the latest load.
func qa_loaded_line() -> String:
	var r: SaveLoadReport = _last_load if _last_load != null else SaveLoadReport.new()
	return "QA_KILL_SAVE loaded ok=%s source=%s count=%d quarantined=%d" % [
		"true" if _loaded_ok else "false", r.source if _loaded_ok and r.source != "" else "none",
		_loaded_save_count, r.quarantined.size()]


func _qa_save_burst() -> void:
	if _qa_saves == 0:
		print("QA_KILL_SAVE saving")
	var t0: int = Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < QA_SAVE_BUDGET_US:
		if _save() != OK:
			return
		_qa_saves += 1
		if _qa_saves % QA_SAVE_PRINT_EVERY == 0:
			print("QA_KILL_SAVE saved %d" % _meta.save_count)


## Launch (architecture.md §6.1): load (or start new), clock rules, catch-up, save, session_ready.
## Synchronous: tests use it. The real app uses boot_async().
func boot() -> CatchUpResult:
	var first_launch: bool = _load_or_new()
	var summary: CatchUpResult = _sync_to_clock()
	_finish_boot(summary, first_launch)
	return summary


## The real app's launch (D-042): loads the save and shows it at once (state_changed with the saved state),
## then runs a long catch-up on a worker thread. Until it finishes, is_booted() is false and apply() refuses
## with REASON_NOT_READY; then everything continues exactly as boot() (same result, same signals, ending in
## session_ready). A short catch-up (under 2 h) just runs boot()'s way. wait_for_catch_up() blocks until done.
func boot_async() -> void:
	if _job != null:
		return
	var first_launch: bool = _load_or_new()
	if not _start_job(&"boot", first_launch):
		_finish_boot(_sync_to_clock(), first_launch)


## Coming back from the background in the real app: like on_resume(), with a long catch-up on a worker thread.
## While it runs, apply() refuses with REASON_NOT_READY and the jar keeps showing the state from before.
func resume_async() -> void:
	if not _booted or _job != null:
		return
	_foreground = true
	if not _start_job(&"resume", false):
		_finish_resume(_sync_to_clock())


## True while a worker-thread catch-up runs.
func is_catching_up() -> bool:
	return _job != null


## Blocks until a running worker-thread catch-up is done and applied (tests, and before a background save).
func wait_for_catch_up() -> void:
	if _job != null:
		_finish_job()


## Dev and test entry: a full save file or a bare payload, shown as of now (no catch-up). Falls back to
## boot() if the file can't be read.
func boot_from_fixture(path: String) -> CatchUpResult:
	var parts: Parts = _decode_payload(_store.load_from_path(path), true)
	if parts == null:
		push_warning("Fixture not loaded, booting normally: " + path)
		return boot()
	_apply_parts(parts)
	var now: int = _clock.now_unix()
	_starter.sim_time_unix = Sim.grid(now)
	_reset_session_clock(now)
	_refresh()
	var summary: CatchUpResult = CatchUpResult.empty(_starter.sim_time_unix)
	_last_summary = summary
	_finish_boot(summary, false)
	return summary


## One foreground grid tick (the 60 s timer calls it; tests call it directly).
func tick() -> void:
	if not _booted or _job != null:
		return
	var prev_state: StringName = _derived.state
	var res: CatchUpResult = _live_sync(true)
	_journal_transitions(res)
	var entries: Array[JournalEntry] = _record_events(res.events)
	var ledger_changed: bool = _collect_releases() or not res.events.is_empty()
	var now: int = _clock.now_unix()
	if _derived.state != prev_state or ledger_changed or now - _last_save_wall >= AUTOSAVE_INTERVAL_S:
		_save()
	if res.steps > 0:
		_emit_state()
	_emit_entries(entries)
	_emit_releases()


## Backgrounding (APPLICATION_PAUSED, FOCUS_OUT, close): advance to now and save. Idempotent.
## A worker-thread catch-up still running is finished first, so the save holds it.
func on_background() -> void:
	# iOS's permission prompt makes the app inactive: the no-answer clock only runs while the app is active.
	_stop_ask_timeout()
	wait_for_catch_up()
	# QA-P6-57: the off-frame forecasts finish here, so the save below and the rules have their values.
	_off_frame.finish_all()
	if not _booted:
		return
	var res: CatchUpResult = _live_sync(true)
	_journal_transitions(res)
	_record_events(res.events)
	_foreground = false
	var waited: bool = _save_pending
	_save()
	if waited:
		_print_qa_saved()
	_update_notification(&"background")
	_update_share_nudge()


## Returning (APPLICATION_RESUMED): clock rules, catch-up, save, resumed(summary). Synchronous: tests and
## debug_advance() use it. The real app uses resume_async().
func on_resume() -> CatchUpResult:
	wait_for_catch_up()
	if not _booted:
		return CatchUpResult.empty(0)
	_foreground = true
	var summary: CatchUpResult = _sync_to_clock()
	_finish_resume(summary)
	return summary


func _finish_resume(summary: CatchUpResult) -> void:
	# The player is back, so the warning-signs notification has nothing left to say (D-057).
	_notifier.cancel()
	_settle_share_nudge()
	# The player may have changed it in iOS Settings. Only once asked: iOS then answers with no prompt.
	if _settings != null and _settings.notifications_asked:
		_notifier.backend.recheck_permission()
	_start_ask_timeout()
	_journal_transitions(summary)
	var entries: Array[JournalEntry] = _record_events(summary.events)
	_prepare_return(summary, false)
	_arm_alert_offer_for_return(summary)
	_collect_releases()
	_save()
	_emit_state()
	resumed.emit(summary)
	_emit_entries(entries)
	_emit_releases()
	_flush_notification_open()


## Android back with no sheet open (T3 decides): save, then quit.
func save_and_quit() -> void:
	on_background()
	get_tree().quit()


## Debug builds only (tests and the dev overlay): saves, stops the timers and drops every seam and all game
## state, so setup() and start() (or boot()) can run again in the same process. Does nothing in release.
func shutdown() -> void:
	if not OS.is_debug_build():
		return
	wait_for_catch_up()
	_off_frame.finish_all()
	if _booted:
		on_background()
	for t: Timer in [_timer, _idle_timer]:
		if t != null:
			t.stop()
			if t.is_inside_tree():
				remove_child(t)
			t.free()
	_timer = null
	_idle_timer = null
	_clock = null
	_store = null
	_settings = null
	_booted = false
	_foreground = true
	_time_travel = false
	_recovered_this_launch = false
	_released.clear()
	_to_raise.clear()
	_to_withdraw.clear()
	_starter = StarterState.new()
	_env = EnvironmentState.new()
	_history = PlayerHistory.new()
	_ledger = EventLedger.new()
	_journal = []
	_memorials = []
	_meta = SaveMeta.new()
	_last_summary = CatchUpResult.new()
	_return = ReturnSummary.new()
	_journal_uid = 0
	_drop_demo()
	_notifier = Notifier.new()
	_haptics = Haptics.new()
	_asking_for_intent = false
	_test_after_grant_s = 0
	_last_load = null
	_loaded_save_count = 0
	_loaded_ok = false
	_qa_save_loop = false
	_qa_saves = 0
	_cap_held.clear()
	_save_pending = false
	_ref_run = null
	_compare_in = {}
	_compare_out = {}
	_open_draft = null
	_stop_ask_timeout()
	if _ask_timer != null:
		if _ask_timer.is_inside_tree():
			remove_child(_ask_timer)
		_ask_timer.free()
		_ask_timer = null
	_refresh()


func _notification(what: int) -> void:
	if (what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN) \
			and ignores_focus_loss():
		return
	match what:
		NOTIFICATION_PREDELETE:
			# A worker-thread forecast still running must be waited for before its Session goes (a kill in QA's
			# harness frees the Session right after a feed). Nothing is handed back: the Session is going.
			_off_frame.abandon()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST:
			on_background()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			if what == NOTIFICATION_APPLICATION_FOCUS_IN and _booted:
				check_text_size()
			if _booted and not _foreground:
				if async_catch_up:
					resume_async()
				else:
					on_resume()


# ------------------------------------------------------------------ the action pipeline (architecture §4)
func apply(action: GameAction) -> ActionResult:
	if not _booted or _job != null:
		var not_ready: ActionResult = ActionResult.rejected(action.kind, NOT_READY_KEY)
		action_applied.emit(not_ready)
		return not_ready
	if _demo != null:
		if action is AdoptStarterAction:
			_drop_demo()
		else:
			return _apply_sandboxed(action, _demo, _demo_env)

	# 1. sync to grid(now)
	var sync: CatchUpResult = _live_sync(true)
	_journal_transitions(sync)
	var sync_entries: Array[JournalEntry] = _record_events(sync.events)
	action.at_unix = _clock.now_unix()
	# 2. validate
	var reason: StringName = action.validate(_starter, _env, _catalog)
	if _starter.empty and not (action is StartAgainAction or action is DiscardStarterAction
			or action is AdoptStarterAction):
		reason = GameAction.REASON_EMPTY_JAR
	if reason == &"" and action is DiscardStarterAction:
		# Phase 8 (architecture §18.6): a start over is never before naming or mid-feed (the tour is sandboxed).
		var retire: DiscardStarterAction = action
		if retire.cause == DiscardStarterAction.CAUSE_RETIRED and (is_first_run() or is_feeding()):
			reason = NOT_READY_KEY
	if reason == &"" and action is AckEventAction:
		var ack_check: AckEventAction = action
		if _ledger.find_pending(ack_check.event_uid) == null:
			reason = GameAction.REASON_EVENT
	if reason != &"":
		var rejected: ActionResult = ActionResult.rejected(action.kind, reason)
		_collect_releases()
		if sync.steps > 0:
			_emit_state()
		_emit_entries(sync_entries)
		action_applied.emit(rejected)
		_emit_releases()
		return rejected
	# 3. mutate
	var before: StarterState = _starter.copy()
	var derived_before: DerivedState = _derived
	var env_before: EnvironmentState = _env
	var result: ActionResult = ActionResult.accepted(action.kind)
	var entries: Array[JournalEntry] = []
	var main_entry: JournalEntry = null
	if action.kind == &"feed":
		_compare_in = {}
		_compare_out = {}
	match action.kind:
		&"feed":
			var feed: FeedAction = action
			var spill: JournalEntry = _spill_entry(before)
			if spill != null:
				entries.append(spill)
			if not feed.is_feed():
				# 6D (architecture §17.6): an adjust. No RNG draw (Sim.apply_feed() draws only with flour), no feed
				# rule, and one `adjust` entry that already says what was poured out (hooch included).
				Sim.apply_feed(_starter, feed, _rng)
				main_entry = _adjust_entry(feed, before)
			else:
				var plan: FeedAction = repeat_feed_action()
				var had_last: bool = not _history.last_feed.is_empty()
				var last: FeedAction = FeedAction.from_dict(_history.last_feed) if had_last else null
				Sim.apply_feed(_starter, feed, _rng)
				if had_last and _env.location != &"fridge" and not Sim.is_crumb(_starter) \
						and Traits.feed_changed(last, feed):
					_compare_in = {"before": before, "env": _env.copy(), "feed": feed.copy(), "plan": plan,
						"feed_u": _starter.feed_u}
				if before.hooch >= CatchUp.HOOCH_VISIBLE:
					var poured: bool = feed.hooch_choice != &"stir_in"
					entries.append(_make_entry(&"hooch",
						&"JOURNAL_LOG_HOOCH_POURED" if poured else &"JOURNAL_LOG_HOOCH_STIRRED",
						{"hooch_choice": String(feed.hooch_choice), "hooch": before.hooch}))
				main_entry = _feed_entry(feed, before, derived_before)
			_open_draft = null
		&"environment":
			var move: SetEnvironmentAction = action
			var e: EnvironmentState = move.env.copy()
			var row: Array = SimConstants.LOCATIONS[e.location]
			e.humidity_pct = row[1]
			e.changed_unix = _starter.sim_time_unix
			_env = e
			# OD-47 (D-071): only the place and its temperature, plus the place a merged run started from
			# (OD-22). Older saves keep their lines with the whole environment record: nothing reads it.
			main_entry = _make_entry(&"environment", StringName("JOURNAL_LOG_MOVE_%s" % Keys.up(e.location)),
				{"location": String(e.location), "temperature_c": e.temperature_c,
					"from_location": String(env_before.location)})
		&"smell":
			var smell: SmellReadout = SmellModel.read(_starter, _env)
			result.readout = smell
			if smell.primary != &"" and not _seen_this_cycle(&"smell", "primary", String(smell.primary)):
				main_entry = _make_entry(&"smell", &"JOURNAL_LOG_SMELL", {"primary": String(smell.primary)})
				main_entry.args = {"smell": String(Keys.smell(smell.primary, "TITLE"))}
		&"inspect":
			var inspect: InspectAction = action
			var look: InspectionReadout = Inspection.read(_starter, _env, inspect.inspect_kind)
			result.readout = look
			if not _seen_this_cycle(&"inspect", "text_key", String(look.text_key)):
				main_entry = _make_entry(&"inspect", look.text_key,
					{"inspect_kind": String(look.inspect_kind), "text_key": String(look.text_key)})
		&"rename":
			var rename: RenameAction = action
			_starter.name = rename.new_name.strip_edges()
			main_entry = _make_entry(&"rename", &"JOURNAL_LOG_RENAME", rename.to_dict())
			main_entry.args = {"name": _starter.name}
		&"ack_event":
			var ack: AckEventAction = action
			var acked: SimEvent = _ledger.find_pending(ack.event_uid)
			if acked != null and acked.id == &"warning_signs":
				_arm_alert_offer(SettingsStore.ALERT_OFFER_ARMED_WARNING)
			_ledger.remove_pending(ack.event_uid)
		&"discard_starter":
			var discard: DiscardStarterAction = action
			var spilled: JournalEntry = _spill_entry(before)
			if spilled != null:
				entries.append(spilled)
			main_entry = _discard_starter(discard)
		&"start_again":
			var again: StartAgainAction = action
			_start_again(again)
		&"adopt":
			var adopt: AdoptStarterAction = action
			_adopt(StarterPresets.make(&"new_game", action.at_unix), adopt.starter_name, adopt.path)
			if adopt.open_unlocks:
				_history.open_all_unlocks(_starter.sim_time_unix)
	# 4. derive
	_refresh()
	# 5. history
	_history.record_action(action, before, derived_before, env_before, _starter, _clock.local_utc_offset_s())
	if result.readout is SmellReadout:
		var sm: SmellReadout = result.readout
		for d: StringName in [sm.primary] + sm.secondary:
			if d != &"":
				_history.smelled_descriptors[d] = true
		if sm.primary != &"":
			_history.record_seen(StringName("smell.%s" % sm.primary))
	elif result.readout is InspectionReadout:
		var ir: InspectionReadout = result.readout
		_history.record_seen(StringName("inspect.%s.level_%d" % [ir.inspect_kind, ir.level]))
	# 6. events
	var rules: Array[EventRule] = EventRules.registry()
	# Rules compare a starter with itself a moment ago. Not across a change of starter (adoption, a discard, a
	# start again: the "before" is another starter, EC-26) or an empty jar (Phase 4).
	var same_starter: bool = before.id == _starter.id and not action is AdoptStarterAction
	if not rules.is_empty() and same_starter and not before.empty and not _starter.empty:
		var ctx: EventContext = _context(before, derived_before, action)
		ctx.prev_env = env_before
		result.events = EventRules.process(ctx, rules)
	# A fridge move that fires off_to_nap is told by the event's own journal entry, with no separate move line
	# (game-copy §11, the director's ruling; QA's AC-06.1 and AC-06.5).
	if main_entry != null and main_entry.kind == &"environment":
		for e: SimEvent in result.events:
			if e.id == &"off_to_nap":
				main_entry = null
				break
	# 7. journal
	var merged: JournalEntry = null
	if main_entry != null and main_entry.kind == &"environment":
		merged = _merge_move(main_entry)
		if merged != null:
			result.journal_entry = merged
			main_entry = null
	if main_entry != null:
		entries.append(main_entry)
		result.journal_entry = main_entry
	if action.is_feed() and same_starter:
		entries.append_array(_stage_entries())
	if action.is_feed() and not _history.onboarding_path.is_empty():
		entries.append(_day_one_entry())
	for entry: JournalEntry in entries:
		_append_journal(entry)
	var event_entries: Array[JournalEntry] = _record_events(result.events)
	_collect_releases()
	# QA-P6-57 (D-126): a feed's 22 C reference (record_action() kept its input) runs on a worker thread, not here.
	_start_feed_ref_run()
	# 8. save. 6D (D-116, QA-P6-40): a feed or an adjust (the lid going on) saves on the next frame, off the commit
	# frame; anything else at once.
	if action.kind == &"feed":
		_defer_save()
	else:
		_save()
	# A pending warning-signs notification follows every change to its forecast (D-057).
	if _notifier.is_pending() and action.kind in [&"feed", &"environment", &"discard_starter", &"start_again"]:
		_update_notification(action.kind)
	# 9. signals
	action_applied.emit(result)
	_emit_state()
	if merged != null:
		journal_appended.emit(merged)
	_emit_entries(entries)
	_emit_entries(sync_entries)
	_emit_entries(event_entries)
	_emit_releases()
	return result


## After the B6 demo: names the gifted starter on the tour path. The same as
## apply(AdoptStarterAction.new(starter_name, &"tour")): the demo's at-peak end state equals the new_game
## preset field for field (Demo, tested), so the adopted starter is the one the player watched. `_state` is
## kept for the Phase 3 signature and not read.
func adopt_starter(_state: StarterState, starter_name: String) -> ActionResult:
	return apply(AdoptStarterAction.new(starter_name, &"tour"))


# ------------------------------------------------------------------ onboarding demo (Phase 4, architecture §5.5)
## Starts the sandboxed tour starter: the just-mixed `demo_start` preset, timestamped now (ux-design §14.4:
## freshly fed from B1). T3 calls it on is_first_run() before M.'s note. Only on a first run, when booted and
## not catching up. Emits state_changed with the demo's state. Never saves: a kill
## during the demo relaunches to M.'s note. Returns false when it can't start.
func begin_demo() -> bool:
	if not _booted or _job != null or not is_first_run():
		return false
	if _demo != null:
		return true
	_demo = Demo.start_state(_clock.now_unix())
	_demo_env = StarterPresets.environment_for(&"demo_start", _clock.now_unix())
	_refresh_demo()
	_emit_state()
	return true


func is_in_demo() -> bool:
	return _demo != null


## B6: runs the demo to at_peak, emits state_changed (the at-peak demo state), then demo_played(result) for T2
## to play. Calling it again replays the same frames' end state with an empty result. Null without a demo.
func play_demo() -> CatchUpResult:
	if _demo == null and not begin_demo():
		return null
	var res: CatchUpResult = Demo.playback(_demo, _demo_env)
	_refresh_demo()
	_emit_state()
	demo_played.emit(res)
	return res


## Leaves the demo without adopting (for example the player backs out to M.'s note). Shows the real state.
func end_demo() -> void:
	if _demo == null:
		return
	_drop_demo()
	_emit_state()


func _drop_demo() -> void:
	_demo = null
	_demo_env = null
	_demo_derived = null
	_demo_visuals = null


func _refresh_demo() -> void:
	_demo_derived = StateDeriver.derive(_demo, _demo_env)
	_demo_visuals = VisualMapper.from_derived(_demo, _demo_env, _demo_derived)


## In the demo (and on the nameless starter), smell and inspect read `state`: no save, journal, history or
## events. Anything else but adoption waits (REASON_NOT_READY).
func _apply_sandboxed(action: GameAction, state: StarterState, env: EnvironmentState) -> ActionResult:
	action.at_unix = _clock.now_unix()
	var result: ActionResult = ActionResult.accepted(action.kind)
	if action is SmellAction:
		result.readout = SmellModel.read(state, env)
	elif action is InspectAction:
		var look: InspectAction = action
		var reason: StringName = look.validate(state, env, _catalog)
		if reason == &"":
			result.readout = Inspection.read(state, env, look.inspect_kind)
		else:
			result = ActionResult.rejected(action.kind, reason)
	else:
		result = ActionResult.rejected(action.kind, NOT_READY_KEY)
	action_applied.emit(result)
	return result


# ------------------------------------------------------------------ getters (read-only copies)
func is_booted() -> bool:
	return _booted


## The new-game start is still to do: the gifted starter has no name yet (M.'s note, then naming, then
## AdoptStarterAction). True on the first launch, and again after a kill before naming finished.
## An empty jar is not a first run: its start is StartAgainAction, not the new-game note.
func is_first_run() -> bool:
	return not _starter.empty and _starter.name.strip_edges().is_empty()


## Phase 4: the jar holds no starter (after DiscardStarterAction.to_empty_jar(), until StartAgainAction).
func is_jar_empty() -> bool:
	return _starter.empty


## What the HUD reads. In the onboarding demo, the demo's starter (no name yet). The D-086 readings
## (temperature_c, mass_g, age_days, day_number) come with every state_changed: apply() emits it after a move,
## a feed or a discard, and tick() on every 60 s step, so a new day shows within a minute.
func get_snapshot() -> StarterSnapshot:
	if _demo != null:
		var demo: StarterSnapshot = StarterSnapshot.make(_demo, _demo_derived, _demo_env, local_utc_offset_s())
		# The tour's starter was just mixed: its sped-up B6 run (about 400 sim minutes) never ages it, even
		# across midnight.
		demo.age_days = 0
		demo.day_number = 1
		return demo
	var snap: StarterSnapshot = StarterSnapshot.make(_starter, _derived, _env, local_utc_offset_s())
	snap.trait_id = _history.dominant_trait
	return snap


## The shader uniforms now. In the onboarding demo, the demo's.
func get_visuals() -> VisualParams:
	return _demo_visuals.copy() if _demo != null else _visuals.copy()


## In the onboarding demo, the demo's derivation.
func get_derived() -> DerivedState:
	return _demo_derived if _demo != null else _derived


## Phase 4 unlocks (Unlocks, progression §3): flour ids, place ids, &"hydration" (the 60 and 125% presets)
## and the inspect kinds. Per player: a lost starter keeps them.
func is_unlocked(id: StringName) -> bool:
	return Unlocks.is_open(_history.unlocks, id)


## The revealed trait of the current starter (Traits.IDS), &"" before the reveal.
func get_trait() -> StringName:
	return _history.dominant_trait


func get_notifier() -> Notifier:
	return _notifier


func get_haptics() -> Haptics:
	return _haptics


## The settings sheet's notification switch (D-057). Off: saves it off and cancels. On: request_notifications().
## Returns true when it is on and allowed now. Saves the settings (Bus.settings_changed).
func set_notifications_enabled(on: bool) -> bool:
	if _settings == null:
		return false
	if not on:
		_asking_for_intent = false
		_settings.notifications = false
		save_settings()
		return false
	return request_notifications()


## Turns the warning alert on, asking iOS for permission (D-025: only here, never at launch). The first ask shows
## iOS's prompt; later ones are answered at once with no prompt. A grant sets the setting on and saves it; a
## denial leaves the setting as it was. Returns true when granted right now, else the answer arrives with
## notification_permission_changed.
func request_notifications() -> bool:
	if _settings == null:
		return false
	if not _settings.notifications_asked:
		_settings.notifications_asked = true
		_settings.save_settings()
	_asking_for_intent = true
	var granted: bool = _notifier.backend.request_permission()
	# Answered at once with no change of state (so no signal): finish here.
	if _asking_for_intent and granted:
		_asking_for_intent = false
		_settings.notifications = true
		save_settings()
	elif _asking_for_intent and _notifier.backend.permission_state() == NotifierBackend.PERMISSION_DENIED:
		_asking_for_intent = false
		save_settings()
	_start_ask_timeout()
	return granted and _settings.notifications


## Phase 8 (T3b's ask, wave 3 ruling 1): the share reminder toggle and the share offer's "Turn on reminder" ask iOS in
## context. Turns the share reminder on (set_share_reminder(true)), then the same ask as request_notifications():
## notifications_asked, the no-answer clock and notification_permission_changed. It never turns the warning alert
## on, now or when a late answer comes: that stays the player's own choice (D-025). Returns true when granted now.
func request_share_permission() -> bool:
	if _settings == null:
		return false
	set_share_reminder(true)
	if not _settings.notifications_asked:
		_settings.notifications_asked = true
		_settings.save_settings()
	var granted: bool = _notifier.backend.request_permission()
	_start_ask_timeout()
	return granted


## NOTIFY_UNAVAILABLE (no iOS plugin: desktop, headless, Android, or its init failed), NOTIFY_NOT_ASKED,
## NOTIFY_ASKING, NOTIFY_GRANTED or NOTIFY_DENIED.
func notification_permission() -> StringName:
	var b: NotifierBackend = _notifier.backend
	if not b.supported:
		return NOTIFY_UNAVAILABLE
	match b.permission_state():
		NotifierBackend.PERMISSION_GRANTED:
			return NOTIFY_GRANTED
		NotifierBackend.PERMISSION_DENIED:
			return NOTIFY_DENIED
		NotifierBackend.PERMISSION_ASKING:
			return NOTIFY_ASKING
	var asked: bool = _settings != null and _settings.notifications_asked
	return NOTIFY_DENIED if asked else NOTIFY_NOT_ASKED


## The denied state's way out: turns the intent on (saved) and opens this app's page in iOS Settings. The next
## resume re-reads the permission. Returns false when nothing could be opened (desktop).
func open_notification_settings() -> bool:
	if _settings != null and not _settings.notifications:
		_settings.notifications = true
		save_settings()
	return _notifier.backend.open_settings()


## Debug builds only (the dev overlay, MAN-D6, D-068): sends the real warning-signs title and body about
## `delay_s` seconds out on the wall clock, under its own id, so the planned warning stays. Asks for permission
## first when it isn't granted (debug only), and then sends it on the grant. Returns the fire time, or 0 when it
## waits for an answer or can't send.
func debug_send_test_notification(delay_s: int = Notifier.TEST_DELAY_S) -> int:
	if not OS.is_debug_build() or _clock == null:
		return 0
	var b: NotifierBackend = _notifier.backend
	if b.permission_state() != NotifierBackend.PERMISSION_GRANTED:
		if _settings != null and not _settings.notifications_asked:
			_settings.notifications_asked = true
			_settings.save_settings()
		_test_after_grant_s = delay_s
		if not b.request_permission():
			_start_ask_timeout()
			return 0
		_test_after_grant_s = 0
	return _send_test_notification(delay_s)


## ux-design §21.5's fallback: iOS never answered a request within PERMISSION_ANSWER_TIMEOUT_S of the app being
## active. Clears notifications_asked (saved) so the row reads not_asked again and a tap asks again, then the
## backend forgets the request (notification_permission_changed(&"not_asked")). A late answer still counts,
## but doesn't turn the setting on: the player's request timed out. Returns true when it fell back. The timer
## calls it; tests call it directly.
func expire_permission_request() -> bool:
	_stop_ask_timeout()
	if _notifier.backend.permission_state() != NotifierBackend.PERMISSION_ASKING:
		return false
	_asking_for_intent = false
	_test_after_grant_s = 0
	if _settings != null and _settings.notifications_asked:
		_settings.notifications_asked = false
		save_settings()
	_notifier.backend.forget_request()
	return true


## The one-time warning-alert offer (D-074, ux-design §21.10): ALERT_OFFER_WARNING or ALERT_OFFER_AWAY when a
## trigger has armed it and the card may show now, else &"". It's &"" once done, when the player or iOS has
## already decided (notification_permission() isn't not_asked, or the setting is on), and while the starter is
## moldy, the jar is empty or the starter has no name. The tour hold and the one-card rule are the UI's.
func alert_offer_pending() -> StringName:
	if not _booted or _settings == null or _starter.empty or is_first_run():
		return &""
	if _derived.state == &"moldy" or _settings.notifications or notification_permission() != NOTIFY_NOT_ASKED:
		return &""
	match _settings.alert_offer:
		SettingsStore.ALERT_OFFER_ARMED_WARNING:
			return ALERT_OFFER_WARNING
		SettingsStore.ALERT_OFFER_ARMED_AWAY:
			return ALERT_OFFER_AWAY
	return &""


## The offer card has appeared: it's done for good, whatever the answer (a kill counts too). Saves the settings
## (Bus.settings_changed). Only "Erase all data" brings it back.
func mark_alert_offered() -> void:
	if _settings == null or _settings.alert_offer == SettingsStore.ALERT_OFFER_DONE:
		return
	_settings.alert_offer = SettingsStore.ALERT_OFFER_DONE
	save_settings()


func get_starter() -> StarterState:
	return _starter.copy()


func get_environment() -> EnvironmentState:
	return _env.copy()


func get_history() -> PlayerHistory:
	return _history.copy()


## The journal in uid order, which is the order things were written. Show it in this order: at_unix can run
## backwards across a clock hold or re-anchor (architecture §5.3), so never sort by it.
func get_journal() -> Array[JournalEntry]:
	return _journal.duplicate()


## AC-08.7: true while the status pill should show the "new" dot for `state_id`, that is until
## mark_state_seen() records it. Per player, not per starter: a discard and restart never brings the dot back.
## False for anything that isn't one of the 11 canonical state ids, and before boot.
func is_state_new(state_id: StringName) -> bool:
	return _booted and SimConstants.STATES.has(state_id) and not _history.seen_states.has(state_id)


## AC-08.7: the player tapped the pill (or its explainer) for `state_id`, so its "new" dot goes for good.
## Records it and saves. Never touches the sim, the events or the journal, and doesn't step time. Idempotent;
## ignores ids that aren't canonical states. Returns true when it recorded something new.
func mark_state_seen(state_id: StringName) -> bool:
	if not is_state_new(state_id):
		return false
	_history.seen_states[state_id] = true
	_save()
	return true


## This launch found saves but none could be read, so a new game began (D-024 quarantine). The UI shows a
## calm notice once; is_first_run() is also true, so the new-game start names the new starter.
func recovered_this_launch() -> bool:
	return _recovered_this_launch


func get_memorials() -> Array[Memorial]:
	return _memorials.duplicate()


## Every event still waiting (cards and sheets until acknowledged, deferred nudges), oldest first.
func get_pending_events() -> Array[SimEvent]:
	return _ledger.pending.duplicate()


func get_catalog() -> SimCatalog:
	return _catalog


func get_settings() -> SettingsStore:
	return _settings


## UI changes get_settings()'s fields, then calls this: writes settings.cfg and emits Bus.settings_changed.
func save_settings() -> Error:
	if _settings == null:
		return ERR_UNCONFIGURED
	var err: Error = _settings.save_settings()
	if not _settings.notifications:
		_notifier.cancel()
	_emit_settings_changed()
	return err


func _emit_settings_changed() -> void:
	var bus: Node = get_node_or_null("/root/Bus") if is_inside_tree() else null
	if bus != null:
		bus.emit_signal(&"settings_changed")


func get_last_catch_up() -> CatchUpResult:
	return _last_summary


## The "while you were away" selection for the latest launch or resume. Built before session_ready and
## resumed fire. `first_launch` is true on the very first launch.
func get_return_summary() -> ReturnSummary:
	return _return


## The current cycle's forecast (status tap during a rise phase).
func get_forecast() -> PeakForecast:
	return Forecast.peak_window(_starter, _env)


## WINDOW_* for the status tap's FORECAST_LINE, or &"" when there is no forecast (hungry, dormant...).
func get_forecast_window_key() -> StringName:
	return ForecastWindow.for_forecast(get_forecast(), _starter.sim_time_unix, now_unix(), local_utc_offset_s())


## What a feed would do: its peak forecast. Changes nothing.
func forecast_feed(feed: FeedAction) -> PeakForecast:
	return Forecast.peak_window(_starter, _env, feed)


## A feed's preview (FeedPlanner.preview()): grams, discard, forecast words, notes and the hooch step. Changes
## nothing. One forecast, so call it once per feed (the counter's result line), not every frame.
## QA-P6-57 (D-126): the counter calls it on the commit frame, so its forecast runs on a worker thread and fills in
## forecast, window_key and routine_hint on a later frame. A read before then waits for the thread, same answer.
## Outside the tree (unit tests) nothing runs on a thread, and the first read runs the forecast.
func preview_feed(feed: FeedAction) -> FeedPreview:
	var p: FeedPreview = FeedPlanner.preview(_starter, _env, _history, feed, now_unix(), local_utc_offset_s())
	var inputs: Array = p.forecast_inputs()
	if inputs.is_empty() or not is_inside_tree():
		return p
	var state: StarterState = inputs[0]
	var env: EnvironmentState = inputs[1]
	var action: FeedAction = inputs[2]
	var run: OffFrameWork.Run = _off_frame.start("feed preview forecast",
		Forecast.peak_window.bind(state.copy(), env.copy(), action.copy()), _on_preview_run.bind(p, state))
	# A read before the thread is done waits for it rather than running the forecast twice.
	p.wait_with(_off_frame.finish.bind(run))
	set_process(true)
	return p


## "Feed like last time" (AC-05.3): a new FeedAction equal to the last accepted feed field by field, or
## 1:1:1 white_bread with Pour off before the first feed. Apply it as is for the 2-tap path.
func last_feed_action() -> FeedAction:
	var last: FeedAction = FeedAction.from_dict(_history.last_feed) if not _history.last_feed.is_empty() else null
	return last if last != null else FeedAction.from_ratio(1.0, 1.0, &"white_bread")


## 6D (architecture §17.6): a fresh JarDraft from the live state, read-only. Nothing to pick: jar_g,
## culture_hydration_pct, the visible hooch (on_top), kept_g (the whole jar), bags (counter_bags(): all four
## flours in canonical order, D-116), plan (repeat_feed_action()), bag (the plan's main flour,
## else the first bag) and a copy of the state. When refused, only reason_key is set, checked in this order:
## REASON_NOT_READY (not booted, catching up, in the demo), MOLD_FEED_BLOCKED, REASON_EMPTY_JAR. Mold comes before
## the empty jar so the safety message is never hidden (hard rule 5). Writes nothing; nothing saves the draft.
func begin_feed() -> JarDraft:
	var draft := JarDraft.new()
	if not _booted or _job != null or _demo != null:
		draft.reason_key = NOT_READY_KEY
	elif _starter.moldy:
		draft.reason_key = GameAction.REASON_MOLDY
	elif _starter.empty:
		draft.reason_key = GameAction.REASON_EMPTY_JAR
	if draft.is_refused():
		return draft
	draft.jar_g = Sim.jar_g(_starter)
	draft.culture_hydration_pct = _starter.culture_hydration
	if _starter.hooch >= CatchUp.HOOCH_VISIBLE:
		draft.hooch_g = FeedLimits.hooch_g(_starter)
		draft.hooch_state = JarDraft.HOOCH_ON_TOP
	draft.kept_g = draft.jar_g
	draft.bags = counter_bags()
	draft.plan = repeat_feed_action()
	var main: StringName = draft.plan.main_flour()
	if draft.bags.has(main):
		draft.bag = main
	elif not draft.bags.is_empty():
		draft.bag = draft.bags[0]
	draft.state_at_open = _starter.copy()
	_open_draft = draft
	return draft


## The flours on the counter when it opens, in SimConstants.FLOUR_IDS order: all four from the first feed (D-116,
## QA-P6-38). Their lessons come later (Unlocks.LESSONS).
func counter_bags() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(SimConstants.FLOUR_IDS)
	return out


## 6D (architecture §17.6, mechanics §2.2): whether the counter's routine note (COUNTER_NOTE_ROUTINE) shows as
## the counter opens. All of: the last feed's flour / kept under the recipe's routine_big_ratio; the last 3 feeds
## each at least 20 h apart; the last feed's peak under 10 h (its 22 C reference, PlayerHistory.feed_ref_at_peak_s,
## so no forecast runs here); and SettingsStore.routine_note_unix 7 days ago or more, never, or later than now
## (stale, QA-P6-36). T3 sets routine_note_unix when the note shows. Read-only.
func routine_note_due() -> bool:
	if not _booted or _job != null or _demo != null or _starter.empty or _history.last_feed.is_empty():
		return false
	_finish_feed_ref_run()
	var last: FeedAction = FeedAction.from_dict(_history.last_feed)
	if last == null or not last.is_feed():
		return false
	if last.flour_total_g() / maxf(last.kept_g, SimConstants.KEPT_MIN_G) >= get_feed_recipe().routine_big_ratio:
		return false
	var recent: Array[int] = _history.recent_feed_unix
	if recent.size() < PlayerHistory.RECENT_FEEDS_CAP:
		return false
	for i: int in range(1, recent.size()):
		if recent[i] - recent[i - 1] < FeedPlanner.ROUTINE_GAP_S:
			return false
	var ref: int = _history.feed_ref_at_peak_s
	if ref < 0 or float(ref) >= FeedPlanner.ROUTINE_PEAK_S:
		return false
	var shown: int = _settings.routine_note_unix if _settings != null else 0
	var now: int = _clock.now_unix()
	return shown <= 0 or shown > now or now - shown >= FeedPlanner.ROUTINE_EVERY_S


## 6D (mechanics §16.8, E2): the result card's timing comparison for the last applied feed. {"key":
## FEED_COMPARE_SAME, _LATER, _SOONER or &"" (no line), "hours": int}. No line on the first feed ever, in the
## fridge, for a crumb, or when the feed didn't change by progression §5's rule (Traits.feed_changed()).
## Otherwise this feed's peak against "Do it for me"'s plan (repeat_feed_action() as it stood at the commit),
## both from the state before the commit with the feed_u the commit drew (Forecast.compare()). The two forecast
## runs happen on the first call after the commit, never inside apply(), and the answer is kept until the next
## feed. T3 calls it once the props leave.
func feed_compare() -> Dictionary:
	if _compare_in.is_empty():
		return {"key": &"", "hours": 0}
	if _compare_out.is_empty():
		var before: StarterState = _compare_in["before"]
		var env: EnvironmentState = _compare_in["env"]
		var feed: FeedAction = _compare_in["feed"]
		var plan: FeedAction = _compare_in["plan"]
		var u: float = _compare_in["feed_u"]
		_compare_out = Forecast.compare(before, env, feed, plan, u)
	return _compare_out.duplicate()


## 6D (architecture §17.4, mechanics §16.3): "Do it for me"'s plan for the jar now. FeedRecipe.repeat() from
## PlayerHistory.last_feed (the recipe's first_feed before any feed with flour), with the jar after the plan's
## hooch choice: Sim.jar_g(), less the hooch when it is visible and the plan pours it off (FeedLimits.jar_g()), up
## to BRIM_G (Phase 8 wave 1). Read-only.
func repeat_feed_action() -> FeedAction:
	var recipe: FeedRecipe = get_feed_recipe()
	var last: FeedAction = FeedAction.from_dict(_history.last_feed) if not _history.last_feed.is_empty() else null
	var choice: StringName = last.hooch_choice if last != null else recipe.first_feed.hooch_choice
	var avail: float = FeedLimits.jar_g(_starter, choice)
	return recipe.repeat(last, avail, SimConstants.BRIM_G, SimConstants.SCRAPE_G)


## 6D (architecture §17.4): the first feed and the routine ratio. Read once from FEED_RECIPE_PATH; if the file is
## missing or invalid, FeedRecipe.builtin() with an error in the log.
func get_feed_recipe() -> FeedRecipe:
	if _feed_recipe == null:
		_feed_recipe = read_feed_recipe(FEED_RECIPE_PATH)
		if _feed_recipe == null:
			push_error("Feed recipe not read from %s; using the built-in recipe." % FEED_RECIPE_PATH)
			_feed_recipe = FeedRecipe.builtin()
	return _feed_recipe


## Parses a feed recipe file (FeedRecipe.from_dict). Null when it can't be read, isn't JSON or is invalid. Logs
## nothing, so tests can try bad files.
static func read_feed_recipe(path: String) -> FeedRecipe:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return null
	var d: Dictionary = json.data
	return FeedRecipe.from_dict(d)


## 6D (architecture §17.5): what the jar shows while the counter is open, VisualMapper.during_jar() on the live
## state and environment. Read-only. Without a draft, or on a refused one, the live visuals (get_visuals()).
func jar_draft_visuals(draft: JarDraft) -> VisualParams:
	if draft == null or draft.is_refused():
		return get_visuals()
	return VisualMapper.during_jar(_starter, _env, draft)


## The memorial page before the discard is committed (the starter must be moldy, else null). The same
## numbers DiscardStarterAction will record.
func preview_memorial() -> Memorial:
	if not _starter.moldy:
		return null
	return _build_memorial(_clock.now_unix())


## Phase 8: true from the Feed tap until the props have left (feed_cap_on(), D-124). The share card and a start over
## wait for it.
func is_feeding() -> bool:
	return _feed_cap


## Phase 8 start over (architecture §18.6, mechanics §17.5, ux §26.7): true when apply() would accept
## DiscardStarterAction.to_empty_jar(&"retired") now. False before boot and during a catch-up, in the tour (the
## demo), before naming, on the empty jar, during a feed (is_feeding()) and while moldy (the mold is dealt with the
## usual way). start_over_row() says what Settings shows.
func can_start_over() -> bool:
	return start_over_row() == START_OVER_ROW


## Phase 8 (ux §26.7): what the Settings row does now. START_OVER_HIDDEN before boot, during a catch-up, in the
## tour, before naming, on the empty jar (it has "Start again" already) and during a feed. START_OVER_MOLD_FLOW while
## moldy: the row shows and opens today's mold discard flow instead. Else START_OVER_ROW: the confirm page, then
## apply(DiscardStarterAction.to_empty_jar(&"retired")), then naming, then StartAgainAction.
func start_over_row() -> StringName:
	if not _booted or _job != null or _demo != null or _starter.empty or is_first_run() or is_feeding():
		return START_OVER_HIDDEN
	if _starter.moldy or _derived.state == &"moldy":
		return START_OVER_MOLD_FLOW
	return START_OVER_ROW


## Phase 8 (data-models §11.2, architecture §18.1): the share card for the jar now, or null while moldy, on the
## empty jar, in the tour, before naming, during a feed, before boot and during a catch-up. Read-only: never touches
## the save. The words come from the same state as the picture (`visuals`, rule 2), and the day, place and
## temperature are the info line's (get_snapshot()), so the two always agree.
func share_card() -> ShareCardData:
	if not _booted or _job != null or _demo != null or _starter.empty or _starter.moldy or is_first_run() \
			or is_feeding() or _derived.state == &"moldy":
		return null
	var snap: StarterSnapshot = get_snapshot()
	var card := ShareCardData.new()
	card.starter_id = _starter.id
	card.name = _starter.name
	card.day_number = snap.day_number
	card.born_unix = _starter.born_unix
	card.state_id = _derived.state
	card.dormant_cause = snap.dormant_cause
	card.honest = RuleFacts.shows_danger(_derived) or _starter.mold_risk >= SimConstants.MOLD_WATCH
	# The honest card shows the warning word and icon, never a proud stat (rule 5): no stage, no Best rise.
	card.maturity_stage = &"" if card.honest else SimConstants.maturity_stage(_starter.maturity)
	# Never below the rise the picture shows: PlayerHistory records a step's rise only when the step runs, so right
	# after a load or a new starter (before the first tick) its best_rise can trail the jar (the coordinator's check).
	card.best_rise = 0.0 if card.honest else maxf(_history.best_rise, _starter.rise)
	var last: FeedAction = _last_feed_of(_starter.id)
	if last != null:
		card.last_ratio_text = last.ratio_text_free()
		for row: Array in FeedAction.share_pcts(last.flour_g):
			card.last_flours.append(row[1])
	card.location = _env.location
	card.temperature_c = _env.temperature_c
	card.round_day = ShareCardData.is_round_day(card.day_number, card.honest)
	card.visuals = get_visuals()
	card.made_unix = _clock.real_now_unix()
	return card


## This starter's newest feed with flour, from its own journal chapter (never PlayerHistory.last_feed, which carries
## over to the next starter). Null before its first feed, or when the entry predates journal_facts().
func _last_feed_of(starter_id: String) -> FeedAction:
	for i: int in range(_journal.size() - 1, -1, -1):
		var e: JournalEntry = _journal[i]
		if e.starter_id != starter_id or e.kind != &"feed":
			continue
		var feed: FeedAction = FeedAction.from_dict(e.data)
		if feed != null and feed.is_feed():
			return feed
	return null


## Phase 8: the native bridge (share sheet, system text size).
func get_native_bridge() -> NativeBridge:
	if _native == null:
		use_native_bridge(NativeBridge.new())
	return _native


## Swaps the native bridge (start() on the device; tests inject one with a fake backend).
func use_native_bridge(bridge: NativeBridge) -> void:
	if _native != null:
		if _native.share_finished.is_connected(_on_native_share_finished):
			_native.share_finished.disconnect(_on_native_share_finished)
		if _native.notification_opened.is_connected(_on_native_notification_opened):
			_native.notification_opened.disconnect(_on_native_notification_opened)
	_native = bridge
	_native.share_finished.connect(_on_native_share_finished)
	_native.notification_opened.connect(_on_native_notification_opened)


## Phase 8: hands the card image at `path` (under OS.get_cache_dir()) to the share sheet. True when the sheet opened;
## Bus.share_finished follows. False on the stand-in, while a sheet is open, or for any other path. No caption
## (D-128).
func share_file(path: String) -> bool:
	return get_native_bridge().share_image(path) == OK


## The sheet closed. A completed share stores last_share_unix (real time) and clears the backoff
## (share_unanswered and share_pause_until_unix), then saves the settings. Either way Bus.share_finished(completed).
func _on_native_share_finished(completed: bool) -> void:
	if completed and _settings != null and _clock != null:
		_settings.last_share_unix = _clock.real_now_unix()
		_settings.share_unanswered = 0
		_settings.share_pause_until_unix = 0
		save_settings()
	_bus_emit(&"share_finished", [completed])


## A notification tap. Sent at once when the session is up and in the foreground; else the latest is kept and sent
## right after session_ready or resumed (a cold start's tap can come before either).
func _on_native_notification_opened(kind: StringName) -> void:
	if kind == &"":
		return
	_pending_open_kind = kind
	if _booted and _foreground and _job == null:
		_flush_notification_open()


func _flush_notification_open() -> void:
	if _pending_open_kind == &"":
		return
	var kind: StringName = _pending_open_kind
	_pending_open_kind = &""
	_bus_emit(&"notification_opened", [kind])


## The waiting notification tap, &"" none. Read-only, for tests.
func pending_notification_open() -> StringName:
	return _pending_open_kind


## Phase 8 (architecture §18.4): reads the system text size (NativeBridge.text_size_category()), maps it with
## TextSizeMap.step_for(), and sends Bus.text_scale_changed(step) only when the step changed. At boot and on
## FOCUS_IN. Returns the step now.
func check_text_size() -> float:
	var step: float = TextSizeMap.step_for(get_native_bridge().text_size_category())
	if not is_equal_approx(step, _text_step):
		_text_step = step
		_bus_emit(&"text_scale_changed", [step])
	return _text_step


## The text step now (1.0, 1.25 or 1.5).
func text_size_step() -> float:
	return _text_step


## The settings sheet's share reminder row (ux §26.5): saves the intent, and marks the offer card as seen, so the
## offer never shows after the player has chosen here.
func set_share_reminder(on: bool) -> void:
	if _settings == null:
		return
	_settings.share_reminder = on
	_settings.share_offer_seen = true
	save_settings()


## Emits a Bus signal by name when the Session is in the tree with the Bus autoload (never in unit tests).
func _bus_emit(signal_name: StringName, args: Array) -> void:
	var bus: Node = get_node_or_null("/root/Bus") if is_inside_tree() else null
	if bus == null or not bus.has_signal(signal_name):
		return
	bus.callv(&"emit_signal", [signal_name] + args)


## Which start the next discard gives: &"first_restart" (M.'s spare, RESTART_BODY_FIRST) or &"restart"
## (a friend's starter, freshly fed: 150 g at its peak, RESTART_BODY_LATER). Read it before applying DiscardStarterAction.
## On an empty jar (Phase 4) the discard is already in the memorials, so the first loss is one memorial.
## Phase 8 (architecture §18.6): only mold memorials count, so M.'s spare stays the first loss's rescue, and the
## empty jar after a start over (a retired memorial) always gives &"restart".
func restart_preset() -> StringName:
	if _starter.empty and not _memorials.is_empty() and _memorials[-1].cause == DiscardStarterAction.CAUSE_RETIRED:
		return &"restart"
	var mold: int = 0
	for m: Memorial in _memorials:
		if m.cause == DiscardStarterAction.CAUSE_MOLD:
			mold += 1
	var earlier: int = mold - (1 if _starter.empty else 0)
	return &"first_restart" if earlier <= 0 else &"restart"


## The current starter's `starter_seed` (game-copy §1.4).
func starter_seed() -> int:
	return StarterState.seed_of(_starter.id)


## The name field's suggestion after `presses` taps on "Suggest another" (narrative §6.1): NAME_SUGGEST_NN.
func name_suggestion_key(presses: int) -> StringName:
	return Keys.name_suggestion(starter_seed(), presses)


## The shared night fade (D-043) for the session's "now": 0 day, 1 night. Follows the debug time scale.
func get_night_factor() -> float:
	return NightFade.at_unix(float(now_unix()), local_utc_offset_s())


## Keys.format() with the device's UTC offset, so {time} and dates read in local time.
func format_text(text_key: StringName, args: Dictionary = {}) -> String:
	return Keys.format(text_key, args, local_utc_offset_s())


func now_unix() -> int:
	return _clock.now_unix() if _clock != null else 0


func local_utc_offset_s() -> int:
	return _clock.local_utc_offset_s() if _clock != null else 0


# ------------------------------------------------------------------ debug time (dev overlay, debug builds)
## Debug builds only: runs sim time `scale` times faster, so mold_found and the memorial are reachable in one
## sitting. Returns false (and does nothing) in release builds, where no DebugClock exists.
## The first time travel saves the real state one last time at real time, then moves every later save to a
## sandbox (`<save dir>_time_travel`) for the rest of the run, so a scaled timestamp never reaches the real
## save. The next normal launch loads the real save and catches up as usual.
func set_debug_time_scale(scale: float) -> bool:
	wait_for_catch_up()
	if not _booted or not (_clock is DebugClock):
		return false
	var dc: DebugClock = _clock
	if not is_equal_approx(scale, 1.0):
		_enter_time_travel()
	dc.set_time_scale(scale)
	if _timer != null and _timer.is_inside_tree():
		_schedule_timer()
	return true


func get_debug_time_scale() -> float:
	if _clock is DebugClock:
		var dc: DebugClock = _clock
		return dc.get_time_scale()
	return 1.0


## Debug builds only: jumps `seconds` ahead as if the app had been closed that long (background, then
## resume), so the return flow plays. Uses the time-travel sandbox like set_debug_time_scale().
func debug_advance(seconds: int) -> CatchUpResult:
	if not _booted or not (_clock is DebugClock) or seconds <= 0:
		return CatchUpResult.empty(_starter.sim_time_unix)
	_enter_time_travel()
	on_background()
	var dc: DebugClock = _clock
	dc.advance(float(seconds))
	return on_resume()


## True once this run's saves go to the time-travel sandbox.
func is_time_traveling() -> bool:
	return _time_travel


# ------------------------------------------------------------------ erase all data (D-062, Phase 5)
## "Erase all data": cancels every notification (the planned one, the dev test, and anything an earlier run
## left), deletes the save files (save.json, save.tmp, save.prev, the quarantine) in the save folder and its
## time-travel sandbox, then settings.cfg. The game is then at its first launch in this same run: a new
## gifted starter (is_first_run()), default settings, no journal, memorials, unlocks or events, and one new
## save, as a fresh install's first launch writes. settings.cfg is not written again until a setting changes.
## The iOS notification permission is the OS's and stays. Emits Bus.settings_changed, state_changed, then
## data_erased. Returns OK, or the first error: what's deleted stays deleted, nothing is emitted, and a retry
## deletes the rest. A kill part way relaunches as the old game or a first run (SaveStore.erase_all()).
func erase_all_data() -> Error:
	wait_for_catch_up()
	if _store == null or _settings == null or _clock == null:
		return ERR_UNCONFIGURED
	_notifier.cancel()
	_notifier.cancel_all()
	_stop_ask_timeout()
	_asking_for_intent = false
	_test_after_grant_s = 0
	_pending_open_kind = &""
	# Phase 8 wave 1 (architect's pass): a draft open at the erase is the old starter's. Start over clears it too.
	_open_draft = null
	# cancel_all() above took the share nudge too; the settings erase below resets its backoff fields.
	_share_plan = ShareNudgePlan.none(&"not_planned")
	var err: Error = _store.erase_all()
	if err != OK:
		return err
	# Phase 8 (architecture §18.2): the share card goes with everything else.
	err = delete_share_cache()
	if err != OK:
		return err
	var real_dir: String = _store.base_dir.trim_suffix(TIME_TRAVEL_SUFFIX)
	for d: String in [real_dir, real_dir + TIME_TRAVEL_SUFFIX]:
		if d != _store.base_dir:
			err = SaveStore.new(d).erase_all()
			if err != OK:
				return err
	err = _settings.erase()
	if err != OK:
		return err
	_drop_demo()
	for e: SimEvent in _ledger.pending:
		if _released.has(e.uid):
			_to_withdraw.append(e.uid)
	_released.clear()
	_to_raise.clear()
	_recovered_this_launch = false
	var now: int = _clock.now_unix()
	_begin_new_game(now, &"new_game")
	_booted = true
	_foreground = true
	var summary: CatchUpResult = CatchUpResult.empty(_starter.sim_time_unix)
	_last_summary = summary
	_prepare_return(summary, true)
	_save()
	_emit_settings_changed()
	_emit_state()
	_emit_releases()
	data_erased.emit()
	return OK


## Writes the payload as pretty JSON, for fixtures and bug reports (debug).
func dump_state(path: String) -> Error:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(build_payload(), "\t", true, true))
	f.close()
	return OK


func build_payload() -> Dictionary:
	# The history's last feed reference comes from its thread, not a second run (QA-P6-57).
	_finish_feed_ref_run()
	var journal: Array = []
	for e: JournalEntry in _journal:
		journal.append(e.to_dict())
	var memorials: Array = []
	for m: Memorial in _memorials:
		memorials.append(m.to_dict())
	return {
		"environment": _env.to_dict(),
		"events": _ledger.to_dict(),
		"history": _history.to_dict(),
		"journal": journal,
		"memorials": memorials,
		"meta": _meta.to_dict(),
		"rng": {"sim_seed": str(_rng_seed), "sim_state": str(_rng.state)},
		"starter": _starter.to_dict(),
	}


# ------------------------------------------------------------------ internals
func _finish_boot(summary: CatchUpResult, first_launch: bool) -> void:
	_booted = true
	_foreground = true
	_notifier.cancel()
	_settle_share_nudge()
	_journal_transitions(summary)
	var entries: Array[JournalEntry] = _record_events(summary.events)
	_prepare_return(summary, first_launch)
	if not first_launch:
		_arm_alert_offer_for_return(summary)
	_collect_releases()
	_save()
	_emit_state()
	session_ready.emit(summary)
	_emit_entries(entries)
	_emit_releases()
	check_text_size()
	_flush_notification_open()


## Builds the return summary for a launch or resume. When it shows, the events it covers are told there (and
## in the journal), so they never come back as toasts or cards: only the prompt is still raised.
func _prepare_return(summary: CatchUpResult, first_launch: bool) -> void:
	if _starter.empty or (is_first_run() and not first_launch):
		# An empty jar (ux-design §14.5) or a nameless starter (EC-26, §14.4) has nothing to summarize: no
		# time-lapse, no away card.
		_return = ReturnSummary.new()
		summary.play_time_lapse = false
		return
	if first_launch:
		_return = ReturnSummary.for_first_launch(summary.to_unix)
	else:
		_return = ReturnSummary.build(summary, _derived)
	summary.play_time_lapse = _return.show and not summary.keyframes.is_empty() \
		and (_settings == null or _settings.show_time_lapse)
	if not _return.show:
		return
	for e: SimEvent in summary.events:
		if e == _return.prompt:
			continue
		_released[e.uid] = true
		_ledger.remove_pending(e.uid)


## Loads the latest save, or starts a new game when there is none (or none could be read). Returns true on
## the very first launch.
func _load_or_new() -> bool:
	var now: int = _clock.now_unix()
	var report: SaveLoadReport = _store.load_latest(_is_payload_valid)
	_last_load = report
	_loaded_save_count = 0
	_loaded_ok = false
	var parts: Parts = _decode_payload(report.payload, false) if report.ok else null
	if parts != null:
		_apply_parts(parts)
		_loaded_save_count = _meta.save_count
		_loaded_ok = true
		return false
	_begin_new_game(now, &"new_game")
	if not report.first_run:
		_meta.recovered_from = "quarantine"
		_recovered_this_launch = true
	return report.first_run


## Starts a worker-thread catch-up when the clock rules call for one of ASYNC_MIN_STEPS or more. Returns false
## (and does nothing) otherwise, so the caller runs the synchronous path.
func _start_job(kind: StringName, first_launch: bool) -> bool:
	var now: int = _clock.now_unix()
	var decision: TimeResolution = TimePolicy.resolve(_starter.sim_time_unix, now)
	@warning_ignore("integer_division")
	var steps: int = (Sim.grid(now) - _starter.sim_time_unix) / SimConstants.GRID_S
	if decision.action != &"catch_up" or steps < ASYNC_MIN_STEPS:
		return false
	# The shared rule lists are built here, on the main thread, never lazily on the worker.
	EventRules.registry()
	EventRules.step_registry(false)
	_refresh()
	_emit_state()
	var job := CatchUpJob.new()
	job.kind = kind
	job.first_launch = first_launch
	job.starter = _starter.copy()
	job.env = _env.copy()
	# D-129: a feed's 22 C reference still running on its worker thread settles first, so the job's history copy
	# carries its feed_ref_at_peak_s.
	_finish_feed_ref_run()
	job.history = _history.copy()
	job.ledger = _ledger.copy()
	job.catalog = _catalog
	job.to_unix = now
	job.utc_offset_s = _clock.local_utc_offset_s()
	job.mono_ms = _clock.monotonic_msec()
	job.rules = _step_rules(false)
	_job = job
	_job_id = WorkerThreadPool.add_task(job.run, true, "Sourdough catch-up")
	set_process(true)
	return true


## Swaps a finished worker-thread catch-up in, then continues exactly as boot() or on_resume() do.
func _finish_job() -> void:
	WorkerThreadPool.wait_for_task_completion(_job_id)
	var job: CatchUpJob = _job
	_job = null
	_job_id = -1
	# QA's save loop (start() starts it while this boot's catch-up runs) keeps _process on (QA-P6-32), and so does
	# an off-frame forecast still running (QA-P6-57).
	set_process(_qa_save_loop or _off_frame.busy())
	_starter = job.starter
	_env = job.env
	_history = job.history
	_ledger = job.ledger
	# The session clock resumes from where the catch-up stopped; the next tick covers the time it took.
	_session_now = job.to_unix
	_last_wall = job.to_unix
	_last_mono_ms = job.mono_ms
	_refresh()
	_last_summary = job.result
	_log_timing("catch-up (%s, worker thread)" % job.kind, job.result.steps, job.elapsed_us)
	if job.kind == &"boot":
		_finish_boot(job.result, job.first_launch)
	else:
		_finish_resume(job.result)


## Launch and resume: TimePolicy, then catch-up (app in the background for the whole window).
func _sync_to_clock() -> CatchUpResult:
	var now: int = _clock.now_unix()
	var decision: TimeResolution = TimePolicy.resolve(_starter.sim_time_unix, now)
	var summary: CatchUpResult
	if decision.action == &"reanchor":
		summary = CatchUpResult.empty(_starter.sim_time_unix)
		_starter.sim_time_unix = decision.target_unix
		summary.to_unix = decision.target_unix
		summary.reanchored = true
		_meta.clock_reanchors += 1
	elif decision.action == &"hold":
		summary = CatchUpResult.empty(_starter.sim_time_unix)
	else:
		# A rule may read the last feed's reference: take it from its thread, not a second run (QA-P6-57).
		_finish_feed_ref_run()
		var t0: int = Time.get_ticks_usec()
		summary = CatchUp.run_with_rules(_starter, _env, _history, _ledger, _catalog, now,
			_clock.local_utc_offset_s(), false, _step_rules(false))
		_log_timing("catch-up (main thread)", summary.steps, Time.get_ticks_usec() - t0)
	_reset_session_clock(now)
	_refresh()
	_last_summary = summary
	return summary


## In session: advance by the guarded elapsed time (architecture §5.3, last row).
func _live_sync(foreground: bool) -> CatchUpResult:
	var now: int = _clock.now_unix()
	var mono: int = _clock.monotonic_msec()
	@warning_ignore("integer_division")
	var mono_delta_s: int = (mono - _last_mono_ms) / 1000
	var elapsed: int = TimePolicy.foreground_elapsed_s(now - _last_wall, mono_delta_s)
	_session_now += maxi(elapsed, 0)
	_last_wall = now
	_last_mono_ms += mono_delta_s * 1000
	# A rule may read the last feed's reference: take it from its thread, not a second run (QA-P6-57).
	_finish_feed_ref_run()
	var res: CatchUpResult = CatchUp.run_with_rules(_starter, _env, _history, _ledger, _catalog, _session_now,
		_clock.local_utc_offset_s(), foreground, _step_rules(foreground))
	_refresh()
	return res


## The rules a catch-up evaluates (D-061's step registry). None for the nameless gifted starter (EC-26,
## ux-design §14.4): its time passes and its clock rules apply, but it raises no event, its state changes
## write no journal line (_journal_transitions) and it gets no return flow. Adoption builds a fresh starter.
func _step_rules(foreground: bool) -> Array[EventRule]:
	if is_first_run():
		var none: Array[EventRule] = []
		return none
	return EventRules.step_registry(foreground)


func _reset_session_clock(now: int) -> void:
	_session_now = now
	_last_wall = now
	_last_mono_ms = _clock.monotonic_msec()


func _refresh() -> void:
	if _starter.empty:
		_derived = DerivedState.new()
		_visuals = VisualMapper.empty_jar(_env)
		return
	_derived = StateDeriver.derive(_starter, _env)
	_visuals = VisualMapper.from_derived(_starter, _env, _derived)


func _emit_state() -> void:
	state_changed.emit(get_snapshot(), get_visuals())


## Journals newly admitted events (once, when admitted). Returns the entries; the caller emits
## journal_appended after its other signals. Display is _collect_releases()'s job.
func _record_events(events: Array[SimEvent]) -> Array[JournalEntry]:
	var out: Array[JournalEntry] = []
	for e: SimEvent in events:
		if SimEvent.STAGE_TOAST_IDS.has(e.id):
			# D-073: the stage line written on the same feed is the record.
			continue
		if SimEvent.JOURNAL_AT_NEXT_ACTION_IDS.has(e.id):
			# Phase 8 (mechanics §17.4): rose_over_top's line is _spill_entry(), written at the next action.
			continue
		var key: StringName = e.key_for("JOURNAL_TITLE")
		var data: Dictionary = {"event_id": String(e.id), "event_uid": e.uid}
		if e.id == &"trait_revealed":
			# narrative §7.3: the trait's own page on a reveal, events-catalog §4.8's drift lines on a drift.
			var trait_id: String = str(e.payload.get("trait", ""))
			if bool(e.payload.get("drift", false)) or trait_id.is_empty():
				data["body_key"] = "EVENT_TRAIT_DRIFT_JOURNAL_BODY"
				key = &"EVENT_TRAIT_DRIFT_JOURNAL_TITLE"
			else:
				data["body_key"] = "TRAIT_%s_JOURNAL_BODY" % trait_id.to_upper()
				key = StringName("TRAIT_%s_JOURNAL_TITLE" % trait_id.to_upper())
		if e.id == &"peaked_while_away":
			# events-catalog §3.2: the _AWAY_ peak lines double as the journal's peak log lines.
			var word: String = str(e.payload.get("rise_word", ""))
			if word.is_empty():
				word = String(Inspection.peak_word(DictReader.float_of(e.payload.get("peak_rise", 0.0))))
			key = StringName("EVENT_PEAKED_WHILE_AWAY_AWAY_%s" % word)
		var entry: JournalEntry = _make_entry(&"event", key, data)
		entry.at_unix = e.created_unix
		# Rules put the copy's placeholder values in the payload (events-catalog.md).
		entry.args = DictReader.canonical_dict(e.payload)
		_append_journal(entry)
		out.append(entry)
	out.append_array(_journal_unlocks())
	return out


## D-073, progression §4.1: the stage lines due after an accepted feed of this starter, in stage order. A line for
## each stage the starter has reached (steady, mature, seasoned) that its journal doesn't hold yet, unless the
## post-feed state shows danger (CLAUDE.md rule 5). Normally one line on the crossing feed: a feed crosses at
## most one threshold. An older save already past a threshold gets its missing lines on its next clean feed.
func _stage_entries() -> Array[JournalEntry]:
	var out: Array[JournalEntry] = []
	if _starter.empty or RuleFacts.shows_danger(_derived):
		return out
	var reached: int = SimConstants.MATURITY_STAGES.find(SimConstants.maturity_stage(_starter.maturity))
	for i: int in range(1, reached + 1):
		var stage: String = String(SimConstants.MATURITY_STAGES[i])
		if _has_stage_line(stage):
			continue
		var up: String = stage.to_upper()
		out.append(_make_entry(&"milestone", StringName("MILESTONE_STAGE_%s_TITLE" % up),
			{"milestone": "stage", "stage": stage, "body_key": "MILESTONE_STAGE_%s_BODY" % up}))
	return out


## This starter's journal already has the `stage` line (milestone lines are never trimmed).
func _has_stage_line(stage: String) -> bool:
	for e: JournalEntry in _journal:
		if e.kind == &"milestone" and e.starter_id == _starter.id and str(e.data.get("milestone", "")) == "stage" \
				and str(e.data.get("stage", "")) == stage:
			return true
	return false


## One milestone line per new unlock (progression §3: "a one-time narrator intro and a journal line"):
## UNLOCK_<ID>_TOAST, with UNLOCK_<ID>_BODY as data.body_key. T3 may show the line as a toast.
func _journal_unlocks() -> Array[JournalEntry]:
	var out: Array[JournalEntry] = []
	for id: StringName in _history.take_new_unlocks():
		var data: Dictionary = {
			"milestone": "unlock", "unlock": String(id), "body_key": String(Unlocks.body_key(id)),
		}
		if Unlocks.is_lesson(id):
			# progression §3 (D-117): the same shape as an unlock line, with the lesson's keys.
			data = {"milestone": "lesson", "lesson": String(id), "body_key": String(Unlocks.body_key(id))}
		var entry: JournalEntry = _make_entry(&"milestone", Unlocks.toast_key(id), data)
		_append_journal(entry)
		out.append(entry)
	return out


## Decides which pending events to drop as stale and which to release now, and updates the ledger (so the
## next save already has it). Returns true when the ledger changed. _emit_releases() sends the signals.
func _collect_releases() -> bool:
	var changed: bool = false
	var now: int = _starter.sim_time_unix
	for e: SimEvent in _ledger.pending.duplicate():
		if EventScheduler.is_stale(e, _derived, now):
			_ledger.remove_pending(e.uid)
			changed = true
			if _released.has(e.uid):
				_to_withdraw.append(e.uid)
	for e: SimEvent in _ledger.pending.duplicate():
		if _released.has(e.uid) or e.not_before_unix > now:
			continue
		_released[e.uid] = true
		_to_raise.append(e)
		if e.tier == &"info":
			_ledger.remove_pending(e.uid)
			changed = true
	return changed


func _emit_releases() -> void:
	var withdraw: Array[int] = _to_withdraw.duplicate()
	var raise: Array[SimEvent] = _to_raise.duplicate()
	_to_withdraw.clear()
	_to_raise.clear()
	for uid: int in withdraw:
		event_withdrawn.emit(uid)
	for e: SimEvent in raise:
		event_raised.emit(e)


func _emit_entries(entries: Array[JournalEntry]) -> void:
	for e: JournalEntry in entries:
		journal_appended.emit(e)


func _context(prev: StarterState, prev_derived: DerivedState, action: GameAction) -> EventContext:
	var ctx := EventContext.new()
	ctx.prev_state = prev
	ctx.prev_derived = prev_derived
	ctx.state = _starter
	ctx.derived = _derived
	ctx.env = _env
	ctx.history = _history
	ctx.ledger = _ledger
	ctx.now_unix = _starter.sim_time_unix
	ctx.utc_offset_s = _clock.local_utc_offset_s()
	ctx.local_minute_of_day = LocalDay.minute_of_day(_starter.sim_time_unix, ctx.utc_offset_s)
	ctx.app_foreground = _foreground
	ctx.last_action = action
	ctx.catalog = _catalog
	return ctx


## D-116 (QA-P6-40): the lid-on save waits for the next process frame, so the commit frame draws without it. Any
## _save() before then (a background, another action) writes it and clears the wait. Outside the tree (unit tests)
## it saves at once. A debug build run with --qa-hand-feed prints `QA_HAND_FEED saved` after the write.
func _defer_save() -> void:
	if not is_inside_tree():
		_save()
		_print_qa_saved()
		return
	_save_pending = true
	_save_pending_frame = Engine.get_process_frames()
	if not get_tree().process_frame.is_connected(_on_save_frame):
		get_tree().process_frame.connect(_on_save_frame)


func _on_save_frame() -> void:
	if _save_pending and Engine.get_process_frames() <= _save_pending_frame:
		return
	# QA-P6-57: the save holds the feed's reference, still on its worker thread. It waits for it, at most
	# SAVE_WAIT_MAX_FRAMES frames after the commit's; after that _save() waits for the thread.
	if _save_pending and Engine.get_process_frames() - _save_pending_frame < SAVE_WAIT_MAX_FRAMES:
		_off_frame.poll()
		if _off_frame.is_running(_ref_run):
			return
	get_tree().process_frame.disconnect(_on_save_frame)
	flush_pending_save()


## Writes a deferred save now, if one waits. True when it wrote. Tests and on_background() call it.
func flush_pending_save() -> bool:
	if not _save_pending:
		return false
	_save()
	_print_qa_saved()
	return true


## True while a lid-on save waits for its frame.
func has_pending_save() -> bool:
	return _save_pending


func _print_qa_saved() -> void:
	if qa_hand_feed_step() != &"":
		print("QA_HAND_FEED saved")


func _save() -> Error:
	_save_pending = false
	if _store == null:
		return ERR_UNCONFIGURED
	# The payload holds the last feed's reference: take it from its thread rather than run it again (QA-P6-57).
	_finish_feed_ref_run()
	var t0: int = Time.get_ticks_usec()
	var now: int = _clock.now_unix()
	_meta.save_count += 1
	_meta.saved_unix = now
	_meta.app_version = SaveMeta.current_version()
	var err: Error = _store.save(build_payload())
	# Every save but QA's save loop (thousands a second): from the payload's build to the rename.
	if not _qa_save_loop:
		_log_timing("save write (%s, %.1f KB)" % [error_string(err), _store.last_bytes / 1024.0], -1,
			Time.get_ticks_usec() - t0)
	if err != OK:
		_meta.save_count -= 1
		if not _save_failing:
			save_failed.emit(SAVE_FAILED_KEY)
		_save_failing = true
	else:
		_save_failing = false
		_last_save_wall = now
	return err


## The real save gets one last write at real time; every later save of this run goes to the sandbox.
func _enter_time_travel() -> void:
	if _time_travel:
		return
	var res: CatchUpResult = _live_sync(true)
	_journal_transitions(res)
	_record_events(res.events)
	_save()
	_time_travel = true
	var sandbox := SaveStore.new(_store.base_dir + TIME_TRAVEL_SUFFIX)
	sandbox.clock = _clock
	_store = sandbox
	_save()


## The gifted, still unnamed starter of a brand-new game (and the fallback when every save failed). Private:
## T3 reaches a new game through boot() (no save) and names it with AdoptStarterAction.
func _begin_new_game(now: int, preset: StringName) -> void:
	_starter = StarterPresets.make(preset, now)
	_starter.id = _new_id()
	_env = StarterPresets.environment_for(preset, now)
	_history = PlayerHistory.new()
	_ledger = EventLedger.new()
	_journal.clear()
	_memorials.clear()
	_journal_uid = 0
	_meta = SaveMeta.new()
	_meta.created_unix = now
	_meta.app_version = SaveMeta.current_version()
	var bytes: PackedByteArray = Crypto.new().generate_random_bytes(8)
	_rng_seed = bytes.decode_s64(0)
	_rng = RandomNumberGenerator.new()
	_rng.seed = _rng_seed
	_reset_session_clock(now)
	_refresh()


## Makes `state` the player's named starter, timestamped now (architecture §5.5). Keeps the gifted starter's
## id, so the journal and seed stay with it.
func _adopt(state: StarterState, starter_name: String, path: StringName) -> void:
	var now: int = _clock.now_unix()
	var id: String = _starter.id
	_starter = state.copy()
	_starter.id = id if not id.is_empty() else _new_id()
	_starter.name = starter_name.strip_edges()
	_starter.rebase_to(now)
	_env = StarterPresets.environment_for(&"new_game", now)
	_history.reset_for_new_starter()
	_history.onboarding_path = path
	# EC-26: nothing from the nameless days carries over. Its catch-ups never stepped, but an older save may
	# still hold events, so the adopted starter starts with none pending.
	for e: SimEvent in _ledger.pending.duplicate():
		_ledger.remove_pending(e.uid)
		if _released.has(e.uid):
			_to_withdraw.append(e.uid)
	_reset_session_clock(now)


func _build_memorial(now: int, cause: StringName = DiscardStarterAction.CAUSE_MOLD) -> Memorial:
	var m := Memorial.new()
	m.starter_id = _starter.id
	m.name = _starter.name
	m.born_unix = _starter.born_unix
	m.ended_unix = now
	m.cause = cause
	var journal_feeds: int = 0
	for e: JournalEntry in _journal:
		if e.starter_id == _starter.id and e.kind == &"feed":
			journal_feeds += 1
	# real_feeds is new in Phase 3; a Phase 2 save only has the journal count.
	m.feeds_count = maxi(_history.real_feeds, journal_feeds)
	m.peaks_count = _history.peaks
	m.best_rise = _history.best_rise
	@warning_ignore("integer_division")
	m.unfed_days = _history.warm_unfed_s / 86400
	m.trait_id = _history.dominant_trait
	return m


func _discard_starter(action: DiscardStarterAction) -> JournalEntry:
	var now: int = action.at_unix
	var m: Memorial = _build_memorial(now, action.cause)
	var entry: JournalEntry = _make_entry(&"memorial", &"MEMORIAL_TITLE", m.to_dict())
	entry.args = {"name": m.name}
	# The old starter's waiting events (the mold_found sheet, a warning card) go with it, so none comes back on
	# the next launch. Raised ones are withdrawn (event_withdrawn). Ack them first if the UI needs the ack.
	for e: SimEvent in _ledger.pending.duplicate():
		_ledger.remove_pending(e.uid)
		if _released.has(e.uid):
			_to_withdraw.append(e.uid)
	var preset: StringName = restart_preset()
	if action.cause == DiscardStarterAction.CAUSE_RETIRED:
		# Phase 8: a start over always restarts from a friend's starter at its peak (the restart preset).
		preset = &"restart"
		_start_over_cleanup()
	# The coordinator's wave 2 ruling 3: a finished starter's card has no reason to stay, whatever the cause.
	delete_share_cache()
	_memorials.append(m)
	if action.keep_empty:
		# Phase 4: committed at "Discard". The jar is washed and stays empty until StartAgainAction.
		_starter = StarterState.make_empty(now)
		_history.reset_for_new_starter()
		return entry
	_new_starter_from(preset, action.new_name, now)
	return entry


## Phase 8 start over (architecture §18.6, mechanics §17.5): what goes with the old starter besides the memorial and
## its waiting events. A waiting notification tap and an open draft are the old starter's. The share nudge is
## canceled and its plan dropped; a nudge that never fired doesn't count toward the backoff, so share_planned_unix
## goes to 0 uncounted, and the rest of the reminder's state stays (settings are kept). The card in cache/share/ goes
## in _discard_starter(), for every cause. The warning alert follows the empty jar through apply()'s re-plan.
func _start_over_cleanup() -> void:
	_pending_open_kind = &""
	_open_draft = null
	_notifier.cancel_share()
	_share_plan = ShareNudgePlan.none(&"not_planned")
	if _settings != null and _settings.share_planned_unix != 0:
		_settings.share_planned_unix = 0
		_settings.save_settings()


## Phase 8 (architecture §18.2): the folder the share card is written to, OS.get_cache_dir() + "/share", or
## share_cache_dir_override when set (tests).
func share_cache_dir() -> String:
	if not share_cache_dir_override.is_empty():
		return share_cache_dir_override
	return OS.get_cache_dir().path_join(SHARE_CACHE_FOLDER)


## Phase 8 (architecture §18.2): deletes the share card folder and what is in it. Erase all data and every discard
## call it. OK when the folder is gone or never existed; else the first error, and what was deleted stays deleted.
func delete_share_cache() -> Error:
	var dir: String = share_cache_dir()
	if dir.is_empty() or not dir.trim_suffix("/").ends_with("/" + SHARE_CACHE_FOLDER) \
			or not DirAccess.dir_exists_absolute(dir):
		return OK
	return _delete_tree(dir)


static func _delete_tree(dir: String) -> Error:
	var da: DirAccess = DirAccess.open(dir)
	if da == null:
		return DirAccess.get_open_error()
	da.include_hidden = true
	for f: String in da.get_files():
		var err: Error = DirAccess.remove_absolute(dir.path_join(f))
		if err != OK:
			return err
	for sub: String in da.get_directories():
		var err: Error = _delete_tree(dir.path_join(sub))
		if err != OK:
			return err
	return DirAccess.remove_absolute(dir)


## "Start again" from the empty jar: a new starter from restart_preset(), named.
func _start_again(action: StartAgainAction) -> void:
	_new_starter_from(restart_preset(), action.starter_name, action.at_unix)


func _new_starter_from(preset: StringName, starter_name: String, now: int) -> void:
	_starter = StarterPresets.make(preset, now)
	_starter.id = _new_id()
	_starter.name = starter_name.strip_edges()
	_env = StarterPresets.environment_for(preset, now)
	_history.reset_for_new_starter()
	if preset == &"first_restart":
		# M.'s spare comes out of the fridge cold: a fridge wake, so waking_up can fire (mechanics §8.2, T4).
		_history.fridge_left_unix = Sim.grid(_starter.born_unix)


## OD-22: folds a move into the previous move's line when that line is the newest journal entry, belongs to
## this starter and was written less than MOVE_MERGE_S ago. The line then names the latest place and keeps the
## place the run started from (data.from_location). Returns the updated entry, or null to append normally.
func _merge_move(entry: JournalEntry) -> JournalEntry:
	if _journal.is_empty():
		return null
	var last: JournalEntry = _journal[_journal.size() - 1]
	if last.kind != &"environment" or last.starter_id != entry.starter_id:
		return null
	if entry.at_unix - last.at_unix > MOVE_MERGE_S or entry.at_unix < last.at_unix:
		return null
	var data: Dictionary = entry.data.duplicate()
	data["from_location"] = str(last.data.get("from_location", entry.data.get("from_location", "")))
	data["merged_moves"] = roundi(DictReader.float_of(last.data.get("merged_moves", 1))) + 1
	last.text_key = entry.text_key
	last.at_unix = entry.at_unix
	last.state_id = entry.state_id
	last.data = DictReader.saved_form(data)
	last.args = DictReader.saved_form(entry.args)
	last.invalidate_size()
	# The line grew, so the caps apply again (AC-25.5).
	JournalEntry.trim_capped(_journal)
	return last


## Plans the warning-signs notification from the current state (D-057). Not for an unnamed gifted starter.
## Always on the wall clock, never on a debug time scale (D-068): real_now_unix() ignores the scale and jumps.
## `why` names the caller in the [timing] line: &"background" (AC-20.9's forecast on background) or an action kind.
func _update_notification(why: StringName = &"background") -> void:
	var enabled: bool = _settings != null and _settings.notifications and not is_first_run() \
		and _notifier.backend.permission_state() == NotifierBackend.PERMISSION_GRANTED
	var t0: int = Time.get_ticks_usec()
	var fire: int = _notifier.update(_starter, _env, _clock.now_unix(), _clock.local_utc_offset_s(), enabled,
		_starter.name, _clock.real_now_unix())
	if enabled:
		_log_timing("notification forecast (%s, fires at %d)" % [why, fire], -1, Time.get_ticks_usec() - t0)
	elif why == &"background":
		# AC-20.9 on the phone: say why no forecast ran, rather than print nothing.
		_log_timing("notification forecast (background, not run: notifications %s, permission %s)" % [
			"on" if _settings != null and _settings.notifications else "off", notification_permission()], -1, -1)


## Phase 8 (mechanics §17.3, architecture §18.3): plans the share nudge at background, after the warning alert (so
## its day is known). The cheap rules first (Notifier.share_gate()), so the 48 h forward run only steps for a player
## who opted in. Stores the fire time in share_planned_unix (0 none) for the backoff, and saves the settings when it
## changed. Real time only, as the warning's.
func _update_share_nudge() -> void:
	if _settings == null or _clock == null:
		return
	var real_now: int = _clock.real_now_unix()
	var offset: int = _clock.local_utc_offset_s()
	var granted: bool = _notifier.backend.permission_state() == NotifierBackend.PERMISSION_GRANTED
	var prefs: ShareNudgePrefs = ShareNudgePrefs.from_settings(_settings, granted, real_now)
	var gate: StringName = Notifier.share_gate(_starter, _env, prefs)
	var t0: int = Time.get_ticks_usec()
	if gate != &"":
		_share_plan = ShareNudgePlan.none(gate)
		# The coordinator's ruling 6 (wave 1): the iPhone session reads this line, so it says why nothing ran.
		_log_timing(share_timing_text(_share_plan, false), -1, -1)
	else:
		var at: PackedInt64Array = Notifier.share_candidates(real_now, offset, prefs.time_min)
		var debug_in: int = share_nudge_debug_in_s()
		if debug_in > 0:
			# P8-Q1: one candidate, debug_in seconds from now; every other rule still applies.
			at = PackedInt64Array([real_now + debug_in])
		var forward: ForwardRun = ForwardRun.run(_starter, _env, at, real_now, offset)
		_share_plan = Notifier.plan_share(_starter, _env, forward, prefs, real_now, offset, _notifier.scheduled_unix,
			at if debug_in > 0 else PackedInt64Array())
		_log_timing(share_timing_text(_share_plan, true, debug_in), forward.steps, Time.get_ticks_usec() - t0)
	var fire: int = _notifier.update_share(_share_plan, _starter.name)
	if fire != _settings.share_planned_unix:
		_settings.share_planned_unix = fire
		_settings.save_settings()


## Phase 8: the share plan's [timing] line text at background (architecture §18.3's cost probe, wave 1 ruling 6).
## `ran` is false when Notifier.share_gate() stopped it before the forward run. No name, no device data.
## `debug_in_s` > 0 marks a --share-nudge-in run (P8-Q1).
static func share_timing_text(plan: ShareNudgePlan, ran: bool, debug_in_s: int = 0) -> String:
	if not ran:
		return "share nudge plan (background, not run: %s)" % plan.skip_reason
	var debug: String = ", debug fire in %d s" % debug_in_s if debug_in_s > 0 else ""
	if plan.fire_unix > 0:
		return "share nudge plan (background%s, fires at %d, %s)" % [debug, plan.fire_unix, plan.variant]
	return "share nudge plan (background%s, none: %s)" % [debug, plan.skip_reason]


## Phase 8 (mechanics §17.3): at launch and on resume the pending share nudge is canceled. One whose time passed
## (share_planned_unix at or before now) was delivered: share_unanswered counts it, and the third in a row starts the
## SHARE_PAUSE_S pause from its fire time (the count starts again after it). A completed share resets both
## (_on_native_share_finished()).
func _settle_share_nudge() -> void:
	_notifier.cancel_share()
	if _settings == null or _clock == null or _settings.share_planned_unix <= 0:
		return
	var planned: int = _settings.share_planned_unix
	if planned <= _clock.real_now_unix():
		_settings.share_unanswered += 1
		if _settings.share_unanswered >= SettingsStore.SHARE_UNANSWERED_MAX:
			_settings.share_pause_until_unix = planned + Notifier.SHARE_PAUSE_S
			_settings.share_unanswered = 0
	_settings.share_planned_unix = 0
	_settings.save_settings()


## Phase 8: the share nudge's latest plan (made at background), for tests and the F3 overlay.
func share_nudge_plan() -> ShareNudgePlan:
	return _share_plan


## The backend's permission changed or iOS answered. A pending request from the player turns the setting on
## when granted; a denial leaves it. Then tells the UI.
func _on_notification_permission(raw: StringName) -> void:
	var answered: bool = raw == NotifierBackend.PERMISSION_GRANTED or raw == NotifierBackend.PERMISSION_DENIED
	if answered:
		_stop_ask_timeout()
		# A late answer after the fallback: iOS has decided after all.
		if _settings != null and not _settings.notifications_asked:
			_settings.notifications_asked = true
			_settings.save_settings()
	if answered and _asking_for_intent:
		_asking_for_intent = false
		if raw == NotifierBackend.PERMISSION_GRANTED and _settings != null and not _settings.notifications:
			_settings.notifications = true
			save_settings()
	if answered and _test_after_grant_s > 0:
		var delay_s: int = _test_after_grant_s
		_test_after_grant_s = 0
		if raw == NotifierBackend.PERMISSION_GRANTED:
			_send_test_notification(delay_s)
	notification_permission_changed.emit(notification_permission())


## Starts (or restarts) the no-answer clock while a request is out. Only in the tree (the real app).
func _start_ask_timeout() -> void:
	if _notifier.backend.permission_state() != NotifierBackend.PERMISSION_ASKING or not is_inside_tree():
		return
	if _ask_timer == null:
		_ask_timer = Timer.new()
		_ask_timer.one_shot = true
		_ask_timer.timeout.connect(func() -> void: expire_permission_request())
		add_child(_ask_timer)
	_ask_timer.start(PERMISSION_ANSWER_TIMEOUT_S)


func _stop_ask_timeout() -> void:
	if _ask_timer != null and _ask_timer.is_inside_tree():
		_ask_timer.stop()


## Arms the offer (D-074): `state` is ALERT_OFFER_ARMED_WARNING or _ARMED_AWAY. Never once done, never for a
## nameless starter, and an away trigger never replaces a warning one. Saves settings.cfg quietly (no
## Bus.settings_changed: nothing on screen changes).
func _arm_alert_offer(state: StringName) -> void:
	if _settings == null or is_first_run():
		return
	var now_state: StringName = _settings.alert_offer
	if now_state == SettingsStore.ALERT_OFFER_DONE or now_state == state:
		return
	if state == SettingsStore.ALERT_OFFER_ARMED_AWAY and now_state == SettingsStore.ALERT_OFFER_ARMED_WARNING:
		return
	_settings.alert_offer = state
	_settings.save_settings()


## The away trigger: a launch or resume covering ALERT_OFFER_AWAY_MIN_S or more (the return summary's span).
func _arm_alert_offer_for_return(summary: CatchUpResult) -> void:
	if summary.simulated_s >= ALERT_OFFER_AWAY_MIN_S:
		_arm_alert_offer(SettingsStore.ALERT_OFFER_ARMED_AWAY)


func _send_test_notification(delay_s: int) -> int:
	var starter_name: String = _starter.name if not _starter.name.strip_edges().is_empty() else "Test"
	return _notifier.schedule_test(starter_name, _clock.real_now_unix(), delay_s)


## One debug line for device timings (Mac numbers are estimates, D-004). Silent in tests and release builds.
## `elapsed_us` below 0 prints the line with no time.
func _log_timing(what: String, steps: int, elapsed_us: int) -> void:
	if not _log_timings or not OS.is_debug_build():
		return
	var step_text: String = "" if steps < 0 else " %d steps," % steps
	var line: String = "[timing] %s" % what
	if elapsed_us >= 0 or steps >= 0:
		line += ":%s" % step_text
	if elapsed_us >= 0:
		line += " %.1f ms" % (float(elapsed_us) / 1000.0)
	print(line)


# ------------------------------------------------------------------ off-frame forecasts (QA-P6-57, D-126)
## Starts the last feed's reference run (PlayerHistory.feed_ref_pending()) on a worker thread. Outside the tree
## (unit tests) nothing polls, so the first read runs it instead, as it does on any read before the thread is done.
func _start_feed_ref_run() -> void:
	var input: StarterState = _history.feed_ref_pending()
	if input == null or not is_inside_tree():
		return
	_finish_feed_ref_run()
	_ref_run = _off_frame.start("feed reference", Forecast.reference_at_peak_s.bind(input.copy()),
		_on_feed_ref_run.bind(input))
	set_process(true)


## Takes the reference run back now, waiting for its thread if it is still running. Nothing without one.
func _finish_feed_ref_run() -> void:
	if _ref_run != null:
		_off_frame.finish(_ref_run)


func _on_feed_ref_run(run: OffFrameWork.Run, input: StarterState) -> void:
	if _ref_run == run:
		_ref_run = null
	var value: int = run.result
	var kept: bool = _history.settle_feed_ref(input, value)
	_log_timing("feed reference (worker thread, %s, main thread waited %.1f ms)" % [
		"kept" if kept else "already read", float(run.waited_us) / 1000.0], -1, run.elapsed_us)


func _on_preview_run(run: OffFrameWork.Run, preview: FeedPreview, input: StarterState) -> void:
	var forecast: PeakForecast = run.result
	var kept: bool = preview.settle_forecast(input, forecast)
	_log_timing("feed preview forecast (worker thread, %s, main thread waited %.1f ms)" % [
		"kept" if kept else "already read", float(run.waited_us) / 1000.0], -1, run.elapsed_us)


func _feed_entry(feed: FeedAction, before: StarterState, derived_before: DerivedState) -> JournalEntry:
	var timing: StringName = PlayerHistory.feed_timing_class(derived_before)
	# 6D (mechanics §16.11, game-copy §11): one line for every feed, any grams. Rescue first (no placeholders).
	var key: StringName = &"JOURNAL_LOG_FEED_FREE"
	if timing == &"rescue":
		key = &"JOURNAL_LOG_FEED_RESCUE"
	elif timing == &"on_time":
		key = &"JOURNAL_LOG_FEED_FREE_AT_PEAK"
	var data: Dictionary = feed.journal_facts()
	data["timing"] = String(timing)
	data["had_hooch"] = before.hooch >= CatchUp.HOOCH_VISIBLE
	data["feed_u"] = _starter.feed_u
	var entry: JournalEntry = _make_entry(&"feed", key, data)
	if timing != &"rescue":
		entry.args = DictReader.saved_form(feed_line_args(feed, _starter.culture_hydration))
	return entry


## game-copy §11's args for JOURNAL_LOG_FEED_FREE(_AT_PEAK): {ratio} (mechanics §16.4's rounding, no spaces),
## {pct} (the jar's hydration after the feed, whole percent: the culture_hydration Sim.feed() stored), {flours}
## (one flour's FLOUR_<ID> key, or a share list [[pct, "FLOUR_<ID>"], ...] largest first that Keys.format joins
## with JOURNAL_FLOUR_SHARE) and {keep_g} (whole grams). Static so tests and T3's toast build the same line.
static func feed_line_args(feed: FeedAction, hydration_after: float) -> Dictionary:
	var flours: Variant = String(Keys.flour(feed.main_flour()))
	var shares: Array[Array] = FeedAction.share_pcts(feed.flour_g)
	if shares.size() > 1:
		var list: Array = []
		for row: Array in shares:
			list.append([row[0], String(Keys.flour(row[1]))])
		flours = list
	return {
		"ratio": feed.ratio_text_free(),
		"pct": roundi(hydration_after),
		"flours": flours,
		"keep_g": roundi(feed.kept_g),
	}


## Phase 8 (mechanics §17.4, spec §23.3): one line for everything that ran over since the last action, from the
## state before the action (Sim.overflow_g()), or null under SimConstants.SPILL_LINE_G. From 10 g up,
## JOURNAL_LOG_SPILL with {grams} rounded to 10 g (half up); from 5 g to under 10 g, JOURNAL_LOG_SPILL_LITTLE. Both
## carry body JOURNAL_LOG_SPILL_BODY, the wipe-up line, and the exact total in data.spilled_g.
func _spill_entry(before: StarterState) -> JournalEntry:
	if before == null or before.empty:
		return null
	var spilled: float = Sim.overflow_g(before)
	if spilled < SimConstants.SPILL_LINE_G:
		return null
	var key: StringName = &"JOURNAL_LOG_SPILL" if spilled >= 10.0 else &"JOURNAL_LOG_SPILL_LITTLE"
	var entry: JournalEntry = _make_entry(&"spill", key,
		{"spilled_g": spilled, "body_key": "JOURNAL_LOG_SPILL_BODY"})
	if key == &"JOURNAL_LOG_SPILL":
		entry.args = {"grams": spill_grams(spilled)}
	return entry


## The spill line's {grams}: the total rounded to 10 g, half up (narrative's rule).
static func spill_grams(spilled_g: float) -> int:
	return int(floor(spilled_g / 10.0 + 0.5)) * 10


## 6D (architecture §17.6, game-copy §11): an adjust's one entry, kind `adjust`. {grams} is everything poured out,
## hooch included (Sim.jar_g() before less the keep: a spill has its own line), {water_g} the water added, both
## whole grams. Pick: out and water
## _OUT_WATER, water _WATER, out and stirred _OUT_STIR, out _OUT, else _STIR.
func _adjust_entry(feed: FeedAction, before: StarterState) -> JournalEntry:
	var grams: int = maxi(0, roundi(Sim.jar_g(before) - feed.kept_g))
	var water: int = roundi(feed.water_g)
	var stirred: bool = _open_draft != null and _open_draft.stirred
	var key: StringName = &"JOURNAL_LOG_ADJUST_STIR"
	if water > 0:
		key = &"JOURNAL_LOG_ADJUST_OUT_WATER" if grams > 0 else &"JOURNAL_LOG_ADJUST_WATER"
	elif grams > 0:
		key = &"JOURNAL_LOG_ADJUST_OUT_STIR" if stirred else &"JOURNAL_LOG_ADJUST_OUT"
	var data: Dictionary = feed.journal_facts()
	data["had_hooch"] = before.hooch >= CatchUp.HOOCH_VISIBLE
	data["stirred"] = stirred
	var entry: JournalEntry = _make_entry(&"adjust", key, data)
	entry.args = DictReader.saved_form({"grams": grams, "water_g": water})
	return entry


## The first feed after adoption closes the new-game start (narrative §8.2, B8): the Day one page.
## JOURNAL_DAY_ONE_BODY says it was fed right at its peak, so it needs the tour and an on-time first feed
## (ux-design §14.4); anything else gets the _SKIP_BODY.
func _day_one_entry() -> JournalEntry:
	var skip: bool = _history.onboarding_path != &"tour" or _history.last_feed_timing != &"on_time"
	var entry: JournalEntry = _make_entry(&"milestone", &"JOURNAL_DAY_ONE_TITLE", {
		"milestone": "day_one", "path": String(_history.onboarding_path),
		"body_key": "JOURNAL_DAY_ONE_SKIP_BODY" if skip else "JOURNAL_DAY_ONE_BODY",
	})
	entry.args = {"name": _starter.name}
	_history.onboarding_path = &""
	return entry


func _make_entry(kind: StringName, key: StringName, data: Dictionary) -> JournalEntry:
	var e := JournalEntry.new()
	_journal_uid += 1
	e.uid = _journal_uid
	e.starter_id = _starter.id
	e.at_unix = _clock.now_unix()
	e.kind = kind
	e.state_id = _derived.state
	e.text_key = key
	e.data = data
	return e


## Every entry goes through here. data and args are stored in their saved form (DictReader.saved_form), so an
## entry is the same before and after a save (QA's PROP-02 finding).
func _append_journal(entry: JournalEntry) -> void:
	entry.data = DictReader.saved_form(entry.data)
	entry.args = DictReader.saved_form(entry.args)
	JournalEntry.append_capped(_journal, entry)


func _journal_transitions(res: CatchUpResult) -> void:
	if is_first_run():
		return
	for t: Dictionary in res.transitions:
		var to_state: String = t.get("to", "")
		var cause: String = t.get("cause", "")
		var at: int = t.get("at_unix", 0)
		var e: JournalEntry = _make_entry(&"state_change", Keys.status_word(StringName(to_state), StringName(cause)),
			t.duplicate())
		e.at_unix = at
		e.state_id = StringName(to_state)
		_append_journal(e)


## Smell and inspect journal at most once per value per rise cycle (game-mechanics §4).
func _seen_this_cycle(kind: StringName, field: String, value: String) -> bool:
	for i: int in range(_journal.size() - 1, -1, -1):
		var e: JournalEntry = _journal[i]
		if e.starter_id != _starter.id or e.kind == &"feed":
			return false
		if e.kind == kind and str(e.data.get(field, "")) == value:
			return true
	return false


func _new_id() -> String:
	return Crypto.new().generate_random_bytes(8).hex_encode()


func _is_payload_valid(payload: Dictionary) -> bool:
	return _decode_payload(payload, false) != null


## Strict for saves (every section required). Lenient for fixtures: only starter and environment are
## required, the rest default.
func _decode_payload(p: Dictionary, lenient: bool) -> Parts:
	if p.is_empty():
		return null
	var r := DictReader.new(p)
	if not lenient:
		for section: String in PAYLOAD_SECTIONS:
			if not p.has(section):
				return null
	var parts := Parts.new()
	parts.starter = StarterState.from_dict(r.dict("starter"))
	parts.env = EnvironmentState.from_dict(r.dict("environment"))
	if parts.starter == null or parts.env == null or not r.ok:
		return null
	if p.has("history"):
		parts.history = PlayerHistory.from_dict(r.dict("history"))
	if p.has("events"):
		parts.ledger = EventLedger.from_dict(r.dict("events"))
	if p.has("meta"):
		parts.meta = SaveMeta.from_dict(r.dict("meta"))
	if parts.history == null or parts.ledger == null or parts.meta == null:
		return null
	if p.has("journal"):
		for item: Variant in r.list("journal"):
			if typeof(item) != TYPE_DICTIONARY:
				return null
			var e: JournalEntry = JournalEntry.from_dict(item)
			if e == null:
				return null
			parts.journal.append(e)
	if p.has("memorials"):
		for item: Variant in r.list("memorials"):
			if typeof(item) != TYPE_DICTIONARY:
				return null
			var m: Memorial = Memorial.from_dict(item)
			if m == null:
				return null
			parts.memorials.append(m)
	if p.has("rng"):
		var rr := DictReader.new(r.dict("rng"))
		var seed_text: String = rr.text("sim_seed")
		var state_text: String = rr.text("sim_state")
		if not rr.ok or not seed_text.is_valid_int() or not state_text.is_valid_int():
			return null
		parts.has_rng = true
		parts.rng_seed = seed_text.to_int()
		parts.rng_state = state_text.to_int()
	if not r.ok:
		return null
	return parts


func _apply_parts(parts: Parts) -> void:
	_starter = parts.starter
	_env = parts.env
	_history = parts.history
	if not _history.had_unlocks:
		_history.grant_legacy_unlocks(_starter)
	_ledger = parts.ledger
	_journal = parts.journal
	_memorials = parts.memorials
	_meta = parts.meta
	_journal_uid = 0
	for e: JournalEntry in _journal:
		_journal_uid = maxi(_journal_uid, e.uid)
	_rng = RandomNumberGenerator.new()
	if parts.has_rng:
		_rng_seed = parts.rng_seed
		_rng.seed = parts.rng_seed
		# Never set seed after state: that resets the stream (architecture §6.1).
		_rng.state = parts.rng_state
	else:
		var bytes: PackedByteArray = Crypto.new().generate_random_bytes(8)
		_rng_seed = bytes.decode_s64(0)
		_rng.seed = _rng_seed
	_refresh()


func _start_timer() -> void:
	if _timer != null:
		return
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_on_timer)
	add_child(_timer)
	_schedule_timer()


func _schedule_timer() -> void:
	var secs: float = float(SimConstants.GRID_S - posmod(_clock.now_unix(), SimConstants.GRID_S))
	if _clock is DebugClock:
		var dc: DebugClock = _clock
		secs /= maxf(dc.get_time_scale(), 0.001)
	_timer.start(maxf(secs + 0.05, 0.05))


func _on_timer() -> void:
	tick()
	_schedule_timer()


## The autoload listens to Bus for the frame cap. A poke (starter_tapped) never changes the sim.
func _wire_bus() -> void:
	var bus: Node = get_node_or_null("/root/Bus")
	if bus == null:
		return
	bus.connect(&"interaction_started", _on_interaction_started)
	bus.connect(&"interaction_ended", _on_interaction_ended)
	bus.connect(&"frame_cap_held", on_frame_cap_held)
	bus.connect(&"feedback", on_feedback)


## Bus.feedback(moment): the moment's haptic pulse, when haptics are on (D-059). T2 plays the sound itself.
## Returns true when a pulse played. Tests call it directly.
func on_feedback(moment: StringName) -> bool:
	return _haptics.play(moment)


func _on_interaction_started() -> void:
	on_frame_cap_held(LEGACY_CAP_SOURCE, true)


func _on_interaction_ended() -> void:
	on_frame_cap_held(LEGACY_CAP_SOURCE, false)


## Bus.frame_cap_held (architecture §17.7): `source` holds the active rate while `held`. The 3 s idle timer starts
## only when no source holds it. D-124: a UI_CAP_SOURCE hold starts the feed's rate (feed_fps()), and it lasts
## until neither UI_CAP_SOURCE nor VIEW_CAP_SOURCE holds, then the cap goes back to active_fps() and idles as
## before. Any hold during that window, the legacy pair's too, keeps the feed's rate. Tests call it directly.
func on_frame_cap_held(source: StringName, held: bool) -> void:
	if held:
		_cap_held[source] = true
		if source == UI_CAP_SOURCE:
			_feed_cap = true
		Engine.max_fps = feed_fps() if _feed_cap else active_fps()
		if _idle_timer != null:
			_idle_timer.stop()
		return
	_cap_held.erase(source)
	if _feed_cap and not _cap_held.has(UI_CAP_SOURCE) and not _cap_held.has(VIEW_CAP_SOURCE):
		_end_feed_cap()
	if _cap_held.is_empty():
		_start_idle_timer()


## Every source lets go at once (the end of a feed, a scene change): the feed's rate ends and the idle timer starts.
func release_frame_caps() -> void:
	_cap_held.clear()
	if _feed_cap:
		_end_feed_cap()
	_start_idle_timer()


## True from the Feed tap until the props have left (D-124): the holds get feed_fps(). Read-only, for tests and
## the dev overlay.
func feed_cap_on() -> bool:
	return _feed_cap


func _end_feed_cap() -> void:
	_feed_cap = false
	Engine.max_fps = active_fps()


## The sources holding the active rate now, sorted. Read-only, for tests and the dev overlay.
func frame_cap_sources() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_cap_held.keys())
	out.sort()
	return out


func _start_idle_timer() -> void:
	if _idle_timer == null:
		_idle_timer = Timer.new()
		_idle_timer.one_shot = true
		_idle_timer.timeout.connect(_on_idle)
		add_child(_idle_timer)
	if _idle_timer.is_inside_tree():
		_idle_timer.start(IDLE_AFTER_S)


func _on_idle() -> void:
	Engine.max_fps = IDLE_FPS
