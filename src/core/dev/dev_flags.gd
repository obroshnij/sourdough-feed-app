class_name DevFlags
extends RefCounted
## Debug-build command-line flags (architecture.md §6.1, LINT-10). Pass them after `--`:
##   --fixture=<path>    load a save or bare payload instead of user://saves (state shown as of now)
##   --time-scale=<x>    DebugClock time scale
##   --perf-log=<csv>    PerfLog output (Phase 2 later)
##   --capture=<png>     capture a frame and quit (T2)
##   --qa-save-loop      QA's kill-mid-save run (AC-31.6, MAN-P5.4): saves in a loop to user://saves_qa_kill,
##                       never the real save, until the app is killed (Session.start())
##   --qa-hand-feed=<point>  QA's hand-feed kill runs (HF-07b, HF-07c): one of QA_HAND_FEED_POINTS (6D,
##                       QA-P6-39), `commit` included. The game runs on user://saves_qa_hand_feed, never the real
##                       save; T3's driver reads the point through Session.qa_hand_feed_step(). Any other value,
##                       6C's step ids included, is ignored.
##   --max-fps=<n>       6D (architecture §17.7 point 4): the frame cap while interacting and during a feed, in
##                       place of GameSession.ACTIVE_FPS and the feed's screen rate (Session.active_fps(),
##                       Session.feed_fps(), D-124), for device test runs. A whole number from 1 to MAX_FPS_LIMIT;
##                       anything else is ignored. The idle cap stays IDLE_FPS.
##   --ignore-focus-loss  D-116: on desktop, focus out and in are not a background or a resume
##                       (Session.ignores_focus_loss()), so a windowed QA run behind other windows stays valid.
##   --share-nudge-in=<s>  Phase 8 (QA's P8-Q1, MAN-P8.5): the share nudge planned at background fires <s> seconds
##                       later instead of at the player's time (Session.share_nudge_debug_in_s()). Every other
##                       rule still applies, and the [timing] line says why when none is planned. A whole number
##                       from 1 to SHARE_NUDGE_IN_MAX_S; anything else is ignored.
## In release builds every field stays empty: parse_args() ignores every flag unless `debug` is true.

var fixture: String = ""
var time_scale: float = 1.0
var perf_log: String = ""
var capture: String = ""
var qa_save_loop: bool = false
## &"" or one of QA_HAND_FEED_POINTS (QA_HAND_FEED_COMMIT is one).
var qa_hand_feed: StringName = &""
## 0 = no override, else the active and the feed's frame cap.
var max_fps: int = 0
var ignore_focus_loss: bool = false
## 0 = the player's time, else seconds from the background to the share nudge.
var share_nudge_in_s: int = 0

const QA_HAND_FEED_COMMIT: StringName = &"commit"
## 6D (QA-P6-39, a T3 ask): the points T3's driver stops at, in a feed's usual order. `blend` is a second flour.
const QA_HAND_FEED_POINTS: Array[StringName] = [
	&"open", &"pour", &"flour", &"blend", &"water", &"stir", QA_HAND_FEED_COMMIT,
]
## The highest --max-fps accepted: twice the 13 Pro's 120 Hz display link.
const MAX_FPS_LIMIT: int = 240
## The latest --share-nudge-in accepted: the share plan's forward run reaches 48 h at most.
const SHARE_NUDGE_IN_MAX_S: int = 48 * 3600


static func parse() -> DevFlags:
	if not OS.is_debug_build():
		return DevFlags.new()
	return parse_args(OS.get_cmdline_user_args(), true)


## The parse itself, with the arguments and the build kind passed in (tests prove a release build ignores them).
static func parse_args(args: PackedStringArray, debug: bool) -> DevFlags:
	var f := DevFlags.new()
	if not debug:
		return f
	for arg: String in args:
		if arg.begins_with("--fixture="):
			f.fixture = arg.trim_prefix("--fixture=")
		elif arg.begins_with("--time-scale="):
			var v: String = arg.trim_prefix("--time-scale=")
			if v.is_valid_float():
				f.time_scale = maxf(v.to_float(), 0.0)
		elif arg.begins_with("--perf-log="):
			f.perf_log = arg.trim_prefix("--perf-log=")
		elif arg.begins_with("--capture="):
			f.capture = arg.trim_prefix("--capture=")
		elif arg == "--qa-save-loop":
			f.qa_save_loop = true
		elif arg.begins_with("--qa-hand-feed="):
			var point: StringName = StringName(arg.trim_prefix("--qa-hand-feed="))
			if QA_HAND_FEED_POINTS.has(point):
				f.qa_hand_feed = point
		elif arg.begins_with("--max-fps="):
			var n: String = arg.trim_prefix("--max-fps=")
			if n.is_valid_int() and n.to_int() >= 1 and n.to_int() <= MAX_FPS_LIMIT:
				f.max_fps = n.to_int()
		elif arg == "--ignore-focus-loss":
			f.ignore_focus_loss = true
		elif arg.begins_with("--share-nudge-in="):
			var s: String = arg.trim_prefix("--share-nudge-in=")
			if s.is_valid_int() and s.to_int() >= 1 and s.to_int() <= SHARE_NUDGE_IN_MAX_S:
				f.share_nudge_in_s = s.to_int()
	return f
