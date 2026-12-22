extends Node
## QA, Phase 8 (test-plan §7, architecture §18.9): one arm of tools/qa/perf_6d_mac.sh's A/B. Sets QualityTier's
## debug switches from the command line, then opens the scene that measures (T2's feed_pace or QA's
## held_capture), which reads its own arguments from the same command line. Lives under tests/, so the iOS export
## leaves it out. Not a test file; the gate only parses it.
##
##   Godot --path . res://tests/perf/perf_switch.tscn -- --switch=dbg_streams_off=true
##       --then=res://src/view/dev/feed_pace.tscn  (then that scene's own arguments)
##
## A switch QualityTier doesn't have prints "PERF_SWITCH missing <name>" and quits with 2, so an arm never runs
## silently with the feature on. T2 adds the static vars in wave 2 (agreed with t2-p8): dbg_streams_off and
## dbg_close_bubbles_off, read live by the view, ignored in release builds.

const TIER_SCRIPT: String = "res://src/view/quality_tier.gd"


func _ready() -> void:
	var then: String = ""
	var sets: Dictionary[String, bool] = {}
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--then="):
			then = a.trim_prefix("--then=")
		elif a.begins_with("--switch="):
			var kv: PackedStringArray = a.trim_prefix("--switch=").split("=")
			sets[kv[0]] = kv.size() < 2 or kv[1] == "true"
	var tier: Script = load(TIER_SCRIPT) as Script
	for name: String in sets:
		if tier == null or not (StringName(name) in tier):
			print("PERF_SWITCH missing %s in %s" % [name, TIER_SCRIPT])
			get_tree().quit(2)
			return
		tier.set(StringName(name), sets[name])
		print("PERF_SWITCH %s=%s (read back %s)" % [name, str(sets[name]), str(tier.get(StringName(name)))])
	if then == "" or not ResourceLoader.exists(then):
		print("PERF_SWITCH no scene to open (--then=%s)" % then)
		get_tree().quit(2)
		return
	get_tree().change_scene_to_file.call_deferred(then)
