extends SceneTree
## Headless test runner. Contract: docs/test-plan.md §1 (R-1 to R-7), architecture.md §12.
## Run it through tests/run.sh, which imports first (R-0) and applies the outer timeout (R-6).
## Holds no test logic, and uses preload paths only, so it parses without the class cache.
##
## User args after `--`: --filter=<substring of "file::test">, --seeds=<n> (default 100),
## --update-golden (refused when CI=1), --shard=<i>/<n> (OD-57: run.sh runs tests/perf/ alone first, then n shards
## at once, each in its own process and user:// folder; shard i of n runs every non-perf file whose place in the
## sorted list is i - 1 modulo n, so every file runs in exactly one shard).
## Output: one PASS, SKIP or FAIL line per test (a FAIL may add indented detail lines; a PASS ends with its time,
## "(<n> checks) in <ms> ms"), then the SLOW lines (OD-57: the slowest tests and files, each with its wall time),
## then exactly `RESULT: <n> passed, <m> failed, <k> skipped` as the last line.

const LoggerScript := preload("res://tests/lib/error_logger.gd")
const CaseScript := preload("res://tests/lib/case_base.gd")
const Files := preload("res://tests/lib/qa_files.gd")
const TEST_ROOT := "res://tests"
## Timing tests run first, in a fresh process. Measured 2026-11-27: the 14-day catch-up took a median of
## about 228 ms alone but 256 to 283 ms after the ~300 other tests in the same process.
const RUN_FIRST_DIR := "res://tests/perf/"
## OD-57: how many of the slowest tests and files the SLOW lines name.
const SLOW_SHOWN := 20

var _logger: LoggerScript
var _passed: int = 0
var _failed: int = 0
var _skipped: int = 0
var _filter: String = ""
var _config: Dictionary = {"seeds": 100, "update_golden": false}
## OD-57: 0 when not sharded, else this process's shard (1 to _shards).
var _shard: int = 0
var _shards: int = 0
## OD-57: [ms, "path::name"] per test run (before_each to after_each), and [ms, path] per file (load to last test).
var _test_ms: Array[Array] = []
var _file_ms: Array[Array] = []


func _initialize() -> void:
	_logger = LoggerScript.new()
	OS.add_logger(_logger)
	_run_all()


func _run_all() -> void:
	var started_ms: int = Time.get_ticks_msec()
	var arg_error: String = _parse_args(OS.get_cmdline_user_args())
	if not arg_error.is_empty():
		_record_fail("<runner>", "<args>", PackedStringArray([arg_error]))
	else:
		_logger.take()
		var paths: PackedStringArray = Files.find(TEST_ROOT, ".gd", "test_")
		var ordered: PackedStringArray = PackedStringArray()
		for path: String in paths:
			if path.begins_with(RUN_FIRST_DIR):
				ordered.append(path)
		for path: String in paths:
			if not path.begins_with(RUN_FIRST_DIR):
				ordered.append(path)
		if _shards > 0:
			ordered = _shard_files(ordered)
		for path: String in ordered:
			await _run_file(path)
		var stray: PackedStringArray = _logger.take()
		if not stray.is_empty():
			_record_fail("<runner>", "<outside any test>", stray)
		_print_slowest()
	print("Ran %d tests in %.1f s" % [_passed + _failed + _skipped,
			(Time.get_ticks_msec() - started_ms) / 1000.0])
	print("RESULT: %d passed, %d failed, %d skipped" % [_passed, _failed, _skipped])
	OS.remove_logger(_logger)
	quit(1 if _failed > 0 else 0)


func _parse_args(args: PackedStringArray) -> String:
	for arg: String in args:
		if arg.begins_with("--filter="):
			_filter = arg.trim_prefix("--filter=")
		elif arg.begins_with("--seeds="):
			var value: String = arg.trim_prefix("--seeds=")
			if not value.is_valid_int() or value.to_int() < 1:
				return "--seeds needs a positive integer, got \"%s\"" % value
			_config["seeds"] = value.to_int()
		elif arg.begins_with("--shard="):
			var parts: PackedStringArray = arg.trim_prefix("--shard=").split("/")
			if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int() \
					or parts[1].to_int() < 1 or parts[0].to_int() < 1 or parts[0].to_int() > parts[1].to_int():
				return "--shard needs <i>/<n> with 1 <= i <= n, got \"%s\"" % arg.trim_prefix("--shard=")
			_shard = parts[0].to_int()
			_shards = parts[1].to_int()
		elif arg == "--update-golden":
			if OS.get_environment("CI") == "1":
				return "--update-golden is refused when CI=1"
			_config["update_golden"] = true
		else:
			return "unknown argument \"%s\" (known: --filter=, --seeds=, --update-golden, --shard=)" % arg
	return ""


## OD-57: this shard's files. tests/perf/ never runs in a shard (run.sh runs it alone first, R-2); every other file
## goes to exactly one shard, by its place in the sorted list modulo the shard count.
func _shard_files(ordered: PackedStringArray) -> PackedStringArray:
	var mine: PackedStringArray = PackedStringArray()
	var i: int = 0
	for path: String in ordered:
		if path.begins_with(RUN_FIRST_DIR):
			continue
		if i % _shards == _shard - 1:
			mine.append(path)
		i += 1
	return mine


func _run_file(path: String) -> void:
	var started_us: int = Time.get_ticks_usec()
	await _run_file_tests(path)
	var ms: float = (Time.get_ticks_usec() - started_us) / 1000.0
	if ms >= 1.0:
		_file_ms.append([ms, path])


func _run_file_tests(path: String) -> void:
	var script: GDScript = load(path) as GDScript
	var load_errors: PackedStringArray = _logger.take()
	if script == null or not script.can_instantiate():
		var why: PackedStringArray = PackedStringArray(["cannot load or instantiate: parse or type error"])
		why.append_array(load_errors)
		_record_fail(path, "<load>", why)
		return
	if not _extends_case(script):
		_record_fail(path, "<load>", PackedStringArray(["must extend TestCase (res://tests/lib/case_base.gd)"]))
		return
	var names: PackedStringArray = PackedStringArray()
	for method: Dictionary in script.get_script_method_list():
		var name: String = method.get("name", "")
		if not name.begins_with("test_") or names.has(name):
			continue
		if (method.get("args", []) as Array).size() > 0:
			_record_fail(path, name, PackedStringArray(["test methods take no arguments"]))
			continue
		names.append(name)
	if names.is_empty():
		_record_fail(path, "<suite>", PackedStringArray(["no test_ methods: an empty suite is a failure"]))
		return
	var selected: PackedStringArray = PackedStringArray()
	for name: String in names:
		if _filter.is_empty() or ("%s::%s" % [path, name]).contains(_filter):
			selected.append(name)
	if selected.is_empty():
		return
	var instance: CaseScript = script.new()
	var init_errors: PackedStringArray = _logger.take()
	if not load_errors.is_empty() or not init_errors.is_empty():
		var why: PackedStringArray = load_errors.duplicate()
		why.append_array(init_errors)
		_record_fail(path, "<init>", why)
		return
	for name: String in selected:
		await _run_test(path, instance, name)


func _run_test(path: String, instance: CaseScript, name: String) -> void:
	var started_us: int = Time.get_ticks_usec()
	instance._begin_test(_config.duplicate())
	await instance.before_each()
	await instance.call(name)
	await instance.after_each()
	var ms: float = (Time.get_ticks_usec() - started_us) / 1000.0
	_test_ms.append([ms, "%s::%s" % [path, name]])
	var outcome: Dictionary = instance._end_test(_logger.take())
	var failures: PackedStringArray = outcome["failures"]
	var skip_reason: String = outcome["skip"]
	var checks: int = outcome["checks"]
	if not failures.is_empty():
		_record_fail(path, name, failures)
	elif not skip_reason.is_empty():
		_skipped += 1
		print("SKIP %s::%s %s" % [path, name, skip_reason])
	elif checks == 0:
		_record_fail(path, name, PackedStringArray(["no checks: a test must assert through check*()"]))
	else:
		_passed += 1
		print("PASS %s::%s (%d checks) in %d ms" % [path, name, checks, roundi(ms)])


func _record_fail(path: String, test: String, messages: PackedStringArray) -> void:
	_failed += 1
	var first: String = messages[0] if not messages.is_empty() else "failed"
	print("FAIL %s::%s %s" % [path, test, first.replace("\n", "\n    ")])
	for i: int in range(1, mini(messages.size(), 20)):
		print("    " + messages[i].replace("\n", "\n    "))
	if messages.size() > 20:
		print("    ... and %d more" % (messages.size() - 20))


## OD-57: the slowest tests and files, before the Ran and RESULT lines. A file's time includes loading it.
func _print_slowest() -> void:
	var total: float = 0.0
	for row: Array in _file_ms:
		total += float(row[0])
	if total <= 0.0:
		return
	_test_ms.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	_file_ms.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	print("SLOW tests, the %d slowest of %d (%.1f s in all files):" % [mini(SLOW_SHOWN, _test_ms.size()),
			_test_ms.size(), total / 1000.0])
	for i: int in mini(SLOW_SHOWN, _test_ms.size()):
		print("SLOW test %8.0f ms %4.1f%% %s" % [_test_ms[i][0], 100.0 * float(_test_ms[i][0]) / total, _test_ms[i][1]])
	print("SLOW files, the %d slowest of %d:" % [mini(SLOW_SHOWN, _file_ms.size()), _file_ms.size()])
	for i: int in mini(SLOW_SHOWN, _file_ms.size()):
		print("SLOW file %8.0f ms %4.1f%% %s" % [_file_ms[i][0], 100.0 * float(_file_ms[i][0]) / total, _file_ms[i][1]])


func _extends_case(script: Script) -> bool:
	var current: Script = script
	while current != null:
		if current == CaseScript:
			return true
		current = current.get_base_script()
	return false
