extends SceneTree
## QA, Phase 8 (test-plan §7, architecture §18.9): the A/B verdict for tools/qa/perf_6d_mac.sh's stream and
## close_bubbles modes. Headless, no game: it reads the two arms' CSVs and prints one PERF_P8 line and one
## PERF_6D_RESULT line through PerfAb. Every number is a Mac estimate.
##
##   Godot --headless --path . -s res://tests/perf/perf_ab_gate.gd -- --kind=stream|close_bubbles
##       --off=<csvs, comma-separated, of the runs with the switch on, the feature off> --on=<csvs as shipped>
##
## Exit 0 on PASS, 1 on FAIL, 2 on ERROR, 3 on NOT_AVAILABLE (no stream column yet) and 4 on INCONCLUSIVE (over the
## bar but within the runs' noise). The numbers are always printed.

const EXIT: Dictionary = {"PASS": 0, "FAIL": 1, "ERROR": 2, "NOT_AVAILABLE": 3, "INCONCLUSIVE": 4}


func _initialize() -> void:
	var args: Dictionary[String, String] = {}
	for a: String in OS.get_cmdline_user_args():
		var clean: String = a.trim_prefix("--")
		var eq: int = clean.find("=")
		if eq > 0:
			args[clean.substr(0, eq)] = clean.substr(eq + 1)
	var kind: String = args.get("kind", "")
	var off: Array[Dictionary] = _tables(args.get("off", ""))
	var on: Array[Dictionary] = _tables(args.get("on", ""))
	var got: Dictionary
	match kind:
		"stream":
			got = PerfAb.compare_stream(off, on)
		"close_bubbles":
			got = PerfAb.compare_bubbles(off, on)
		_:
			got = {"status": PerfAb.ERROR, "line": "PERF_P8 unknown --kind=%s (stream or close_bubbles)" % kind}
	var status: String = String(got["status"])
	print(String(got["line"]) + " (Mac estimate)")
	var word: String = "NOT AVAILABLE YET" if status == PerfAb.NOT_AVAILABLE else status
	print("PERF_6D_RESULT %s %s (Mac estimate)" % [word, kind])
	quit(int(EXIT.get(status, 2)))


func _tables(paths: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p: String in paths.split(",", false):
		out.append(PerfAb.read_csv(p))
	return out
