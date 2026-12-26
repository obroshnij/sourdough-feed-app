extends TestCase
## QA, Phase 8 (test-plan §7 PERF-P8-STREAM-mac, PERF-P8-BUBBLES-mac): PerfAb's verdicts on made-up tables, so the
## A/B in tools/qa/perf_6d_mac.sh can be trusted before T2's switches exist (wave 2). Headless and fast.

const FEED_HEADER: String = "t_ms,interval_ms,cpu_ms,gpu_ms,stream"
const HELD_HEADER: String = "unix_ms,scene,frame_ms,cpu_ms,gpu_ms,draw_calls"


## A feed_pace table: `idle` frames with no stream at 2.0 ms GPU, then `poured` frames with `stream` at the given
## GPU and CPU times. `with_col` false drops the stream column.
static func feed(poured: int, gpu: float, cpu: float, idle: int = 100, with_col: bool = true,
		stream: String = "water") -> Dictionary:
	var lines: PackedStringArray = [FEED_HEADER if with_col else FEED_HEADER.trim_suffix(",stream")]
	for i: int in idle:
		lines.append("%d,8.3,1.00,2.00%s" % [i, "," if with_col else ""])
	for i: int in poured:
		lines.append("%d,8.3,%.2f,%.2f%s" % [idle + i, cpu, gpu, ("," + stream) if with_col else ""])
	return PerfAb.parse_csv("\n".join(lines))


static func held(frames: int, gpu: float, draws: int) -> Dictionary:
	var lines: PackedStringArray = [HELD_HEADER]
	for i: int in 50:
		lines.append("%d,held_1x,5.0,1.0,9.0,40" % i)  # 1x rows never count
	for i: int in frames:
		lines.append("%d,held_3x,5.0,1.0,%.2f,%d" % [i, gpu, draws])
	return PerfAb.parse_csv("\n".join(lines))


func test_stream_counts_only_frames_with_a_stream() -> void:
	# The pour frames cost +0.4 ms GPU and +0.1 ms CPU: under both bars. The 100 idle frames would pull a
	# whole-run p50 to the idle value, so a diluted compare would hide even a big cost.
	var got: Dictionary = _stream(feed(60, 3.0, 1.2), feed(60, 3.4, 1.3))
	check_eq(got["status"], PerfAb.PASS, String(got["line"]))
	check(String(got["line"]).contains("frames off/on 60/60"), "only the 60 pour frames: " + String(got["line"]))
	got = _stream(feed(60, 3.0, 1.2), feed(60, 3.6, 1.2))
	check_eq(got["status"], PerfAb.FAIL, "GPU +0.6 ms is over +0.5: " + String(got["line"]))
	got = _stream(feed(60, 3.0, 1.2), feed(60, 3.0, 1.5))
	check_eq(got["status"], PerfAb.FAIL, "CPU +0.3 ms is over +0.2: " + String(got["line"]))
	got = _stream(feed(60, 3.0, 1.2), feed(60, 3.5, 1.4))
	check_eq(got["status"], PerfAb.PASS, "exactly on both bars passes: " + String(got["line"]))


func test_stream_without_the_column_or_the_gpu_is_no_verdict() -> void:
	var got: Dictionary = _stream(feed(60, 3.0, 1.2, 100, false), feed(60, 9.0, 1.2, 100, false))
	check_eq(got["status"], PerfAb.NOT_AVAILABLE, "no stream column, no verdict: " + String(got["line"]))
	check(String(got["line"]).contains("whole feed (diluted)"), "and the line says the numbers are diluted")
	got = _stream(feed(60, 0.0, 1.2), feed(60, 0.0, 1.2))
	check_eq(got["status"], PerfAb.ERROR, "GPU 0 in both arms (Metal): " + String(got["line"]))
	check(String(got["line"]).contains("--rendering-driver vulkan"), "and it names the fix")
	got = _stream(feed(10, 3.0, 1.2), feed(10, 3.0, 1.2))
	check_eq(got["status"], PerfAb.ERROR, "10 pour frames are too few: " + String(got["line"]))
	got = _stream({}, feed(60, 3.0, 1.2))
	check_eq(got["status"], PerfAb.ERROR, "a missing arm: " + String(got["line"]))


func test_close_bubbles_reads_held_3x_only_and_counts_draw_calls() -> void:
	var got: Dictionary = _bubbles(held(120, 4.0, 22), held(120, 4.7, 22))
	check_eq(got["status"], PerfAb.PASS, "+0.7 ms GPU and the same draw calls: " + String(got["line"]))
	check(String(got["line"]).contains("frames off/on 120/120"), "only the held_3x rows: " + String(got["line"]))
	got = _bubbles(held(120, 4.0, 22), held(120, 4.9, 22))
	check_eq(got["status"], PerfAb.FAIL, "+0.9 ms is over +0.8: " + String(got["line"]))
	got = _bubbles(held(120, 4.0, 22), held(120, 4.1, 23))
	check_eq(got["status"], PerfAb.FAIL, "one more draw call fails (shader only, §18.9): " + String(got["line"]))
	got = _bubbles(held(120, 0.0, 22), held(120, 0.0, 22))
	check_eq(got["status"], PerfAb.ERROR, "GPU not measured: " + String(got["line"]))


func test_pct_is_nearest_rank() -> void:
	check_eq(PerfAb.pct(PackedFloat64Array([5.0, 1.0, 3.0, 2.0, 4.0]), 0.5), 3.0, "p50 of 1..5")
	check_eq(PerfAb.pct(PackedFloat64Array([1.0, 2.0, 3.0, 4.0]), 0.5), 2.0, "p50 of 1..4, the lower middle")
	check_eq(PerfAb.pct(PackedFloat64Array(), 0.5), 0.0, "no values")
	check_eq(PerfAb.pct(PackedFloat64Array([7.0, 9.0]), 1.0), 9.0, "p100 is the max")


## One run per arm.
static func _stream(off: Dictionary, on: Dictionary) -> Dictionary:
	return PerfAb.compare_stream([off] as Array[Dictionary], [on] as Array[Dictionary])


static func _bubbles(off: Dictionary, on: Dictionary) -> Dictionary:
	return PerfAb.compare_bubbles([off] as Array[Dictionary], [on] as Array[Dictionary])


func test_several_runs_take_the_median_and_a_noisy_mac_gives_no_verdict() -> void:
	# Three runs an arm. Off: 3.0, 3.1, 3.2. On: 3.5, 3.6, 3.7. Medians 3.1 and 3.6: +0.5, on the bar, PASS.
	var offs: Array[Dictionary] = [feed(60, 3.0, 1.2), feed(60, 3.1, 1.2), feed(60, 3.2, 1.2)]
	var ons: Array[Dictionary] = [feed(60, 3.5, 1.2), feed(60, 3.6, 1.2), feed(60, 3.7, 1.2)]
	var got: Dictionary = PerfAb.compare_stream(offs, ons)
	check_eq(got["status"], PerfAb.PASS, String(got["line"]))
	check(String(got["line"]).contains("3+3 runs") and String(got["line"]).contains("off 3.00/3.10/3.20"),
		"the line shows every run's p50: " + String(got["line"]))
	# On: 3.2, 3.9, 4.0 (median 3.9, +0.8 over the bar) but its runs spread 0.8 ms: within the noise, no verdict.
	ons = [feed(60, 3.2, 1.2), feed(60, 3.9, 1.2), feed(60, 4.0, 1.2)]
	got = PerfAb.compare_stream(offs, ons)
	check_eq(got["status"], PerfAb.INCONCLUSIVE, "over the bar within the noise: " + String(got["line"]))
	# On: 4.0, 4.1, 4.2 (median 4.1, +1.0, spread 0.2): over the bar and over the noise, FAIL.
	ons = [feed(60, 4.0, 1.2), feed(60, 4.1, 1.2), feed(60, 4.2, 1.2)]
	got = PerfAb.compare_stream(offs, ons)
	check_eq(got["status"], PerfAb.FAIL, "over the bar and the noise: " + String(got["line"]))
	check_eq(PerfAb.median(PackedFloat64Array([4.0, 1.0, 3.0, 2.0])), 2.5, "an even count's median is the middle mean")
