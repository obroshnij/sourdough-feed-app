class_name DevFlags
extends RefCounted
## Debug-build command-line flags (architecture.md §6.1, LINT-10). Pass them after `--`:
##   --fixture=<path>    load a save or bare payload instead of user://saves (state shown as of now)
##   --time-scale=<x>    DebugClock time scale
##   --perf-log=<csv>    PerfLog output (Phase 2 later)
##   --capture=<png>     capture a frame and quit (T2)
##   --qa-save-loop      QA's kill-mid-save run (AC-31.6, MAN-P5.4): saves in a loop to user://saves_qa_kill,
##                       never the real save, until the app is killed (Session.start())
##   --qa-hand-feed=<step>  QA's hand-feed kill runs (HF-07b, HF-07c): one of FeedDraft.STEPS, or `commit`. The
##                       game runs on user://saves_qa_hand_feed, never the real save; T3's driver reads the step
##                       through Session.qa_hand_feed_step(). Any other value is ignored.
## In release builds every field stays empty: parse_args() ignores every flag unless `debug` is true.

var fixture: String = ""
var time_scale: float = 1.0
var perf_log: String = ""
var capture: String = ""
var qa_save_loop: bool = false
## &"" or one of FeedDraft.STEPS or QA_HAND_FEED_COMMIT.
var qa_hand_feed: StringName = &""

const QA_HAND_FEED_COMMIT: StringName = &"commit"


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
			var step: StringName = StringName(arg.trim_prefix("--qa-hand-feed="))
			if FeedDraft.STEPS.has(step) or step == QA_HAND_FEED_COMMIT:
				f.qa_hand_feed = step
	return f
