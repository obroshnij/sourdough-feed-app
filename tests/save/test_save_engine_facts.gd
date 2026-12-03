extends TestCase
## Engine behavior the save design (ADR-005, data-models §9) depends on. No T1 code involved.
## These run on every commit so an engine upgrade (4.8 is planned for Phase 4) that changes
## any of them fails here first, not as a corrupt or unloadable player save.

var _dir: String = ""


func before_each() -> void:
	_dir = QaTemp.make("engine_facts")


func after_each() -> void:
	QaTemp.remove(_dir)


## data-models §9.2: the payload is written with full precision so floats round-trip exactly.
func test_full_precision_json_round_trips_floats_exactly() -> void:
	var values: Array[float] = [1.0 / 3.0, 0.1, 2.0 / 3.0, 1e-300, 5e-324, 1.7976931348623157e308,
			0.30000000000000004, 1.9300000000000002, -0.0001234567890123456]
	for value: float in values:
		var text: String = JSON.stringify({"v": value}, "", true, true)
		var parser: JSON = JSON.new()
		check_eq(parser.parse(text), OK, "parse " + text)
		var back: float = float((parser.data as Dictionary)["v"])
		check(back == value, "%s came back as %s" % [show(value), show(back)])


## OD-18, decided (a): 4.7.2's JSON number parser keeps at most 17 digits after the decimal
## point, so plain JSON floats come back 1 ulp off about a third of the time. Saves store every
## float as the hex of its IEEE-754 bytes (data-models §1). These pin that encoding: the doc's
## examples, and an exact round trip (bit for bit, so -0.0 stays -0.0) through JSON as a string.
func test_float_hex_matches_the_documented_examples() -> void:
	var examples: Dictionary = {0.25: "000000000000d03f", 150.0: "0000000000c06240", 0.18: "0ad7a3703d0ac73f"}
	for x: float in examples:
		check_eq(QaSaveFormat.float_hex(x), examples[x], "hex of %s" % show(x))
		check(QaSaveFormat.hex_float(examples[x]) == x, "decode %s" % examples[x])


func test_float_hex_round_trips_every_double_exactly() -> void:
	var values: Array[float] = [0.0, -0.0, 5e-324, 2.2250738585072014e-308, 1.7976931348623157e308,
			1.0 / 3.0, 0.1, 22.0, -40.0]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for i: int in 100000:
		values.append(rng.randf() * pow(10.0, rng.randi_range(-6, 3)))
	var inexact: int = 0
	var example: String = ""
	for x: float in values:
		var parser: JSON = JSON.new()
		parser.parse(JSON.stringify({"v": QaSaveFormat.float_hex(x)}, "", true, true))
		var back: float = QaSaveFormat.hex_float(String((parser.data as Dictionary)["v"]))
		if QaSaveFormat.float_hex(back) != QaSaveFormat.float_hex(x):
			inexact += 1
			if example.is_empty():
				example = "%s came back as %s" % [show(x), show(back)]
	check_eq(inexact, 0, "doubles not bit-identical after hex through JSON (first: %s)" % example)


## data-models §1: RNG seeds and states are saved as decimal strings, and restored with
## `state` only (SAVE-14). Values near 2^63 must survive, and the stream must continue.
func test_rng_state_survives_as_a_decimal_string() -> void:
	for start_state: int in [9223372036854775807, -9223372036854775807 - 1, 9007199254740993, 0, 1]:
		var a: RandomNumberGenerator = RandomNumberGenerator.new()
		a.seed = 987654321
		a.state = start_state
		var saved: String = str(a.state)
		var b: RandomNumberGenerator = RandomNumberGenerator.new()
		b.state = saved.to_int()
		check_eq(b.state, a.state, "state %s via \"%s\"" % [start_state, saved])
		for i: int in 3:
			check_eq(b.randf(), a.randf(), "draw %d after restoring state %s" % [i + 1, start_state])


## architect [ran]: setting `seed` after `state` resets the stream. The restore path must set
## `state` only. This pins the trap so a "harmless" reorder in the loader is caught.
func test_setting_seed_after_state_resets_the_stream() -> void:
	var a: RandomNumberGenerator = RandomNumberGenerator.new()
	a.seed = 42
	a.randf()
	var mid: int = a.state
	var expected: float = a.randf()
	var b: RandomNumberGenerator = RandomNumberGenerator.new()
	b.state = mid
	b.seed = 42
	check_ne(b.randf(), expected, "seed after state should restart the stream")


## data-models §9.4: the writer hashes text with sha256_text(), the loader hashes raw bytes
## with HashingContext. They must agree, including for non-ASCII text (the starter's name).
func test_sha256_of_text_equals_sha256_of_its_utf8_bytes() -> void:
	for text: String in ["{}", "{\"name\":\"Dough “Nut” éè \U0001F35E\"}",
			QaSaveFormat.payload_text(QaSaveFormat.sample_payload("x"))]:
		var ctx: HashingContext = HashingContext.new()
		ctx.start(HashingContext.HASH_SHA256)
		ctx.update(text.to_utf8_buffer())
		check_eq(ctx.finish().hex_encode(), text.sha256_text(), "sha256 of " + text.left(40))


## SAVE-20: the loader's read and parse steps must be silent on bad input, or every corrupt-file
## test fails under the Logger. Any logged error fails this test.
## The NUL case moved to utf8_probe_child.gd (Phase 5): even built at run time it printed one
## "Unicode parsing error ... Unexpected NUL character" line into the gate log.
func test_missing_file_and_bad_json_load_silently() -> void:
	var missing: PackedByteArray = FileAccess.get_file_as_bytes(_dir.path_join("nope.json"))
	check_eq(missing.size(), 0, "get_file_as_bytes on a missing file")
	for text: String in ["", "{", "not json", "{\"rise\":NaN}", "[1,2"]:
		check_ne(JSON.new().parse(text), OK, "JSON.new().parse(%s) should fail" % show(text))


## SAVE-05, SAVE-20: binary garbage decoded as UTF-8 must not log an *error*. The codec decodes a
## header line that starts with "{" before any checksum check, so this has to hold for any bytes.
## Measured in 4.7.2: it is not silent. Each bad sequence prints a "Unicode parsing error" line
## through Logger._log_message, never through _log_error. That was 306 of the gate's 307 such lines
## (Phase 4). Engine.print_error_messages = false would hide them, but it also hides real errors
## from the runner's Logger (QA probe, 2026-12-03), so the decodes run in a child process instead
## (utf8_probe_child.gd): its output is captured here, and the gate log stays clean.
## The child also runs the real SaveCodec on a "{" header line full of garbage, and the NUL case.
func test_invalid_utf8_decodes_without_logging_an_error() -> void:
	var r: Dictionary = QaChild.run("res://tests/save/utf8_probe_child.gd", [])
	check_eq(r["exit"], 0, "child exit")
	var m: RegExMatch = RegEx.create_from_string("UTF8_PROBE errors=(\\d+) unicode=(\\d+) cases=(\\d+)").search(r["text"])
	if not check(m != null, "the child printed its summary line:\n" + str(r["text"]).right(400)):
		return
	check_eq(m.get_string(1).to_int(), 0, "errors logged while decoding invalid UTF-8")
	# The probe is live: the engine still reports the bad bytes, so a silent decode here would mean the
	# child didn't decode anything, not that the noise is gone.
	check(m.get_string(2).to_int() >= 100, "Unicode lines in the child: %s" % m.get_string(2))
	check_eq(m.get_string(3).to_int(), 5, "cases run: 2 raw decodes, 2 codec decodes, the NUL parse")


## ADR-005: rotation renames over an existing file with an instance DirAccess (POSIX rename).
## Overwrite must succeed and replace the content. Verified on macOS. Android is SAVE-19.
func test_instance_rename_overwrites_the_destination() -> void:
	QaTemp.write(_dir.path_join("save.tmp"), "new".to_utf8_buffer())
	QaTemp.write(_dir.path_join("save.json"), "old".to_utf8_buffer())
	var d: DirAccess = DirAccess.open(_dir)
	check_eq(d.rename("save.tmp", "save.json"), OK, "rename over an existing save.json")
	check_eq(QaTemp.read(_dir.path_join("save.json")).get_string_from_utf8(), "new", "content")
	check(not FileAccess.file_exists(_dir.path_join("save.tmp")), "save.tmp is gone")
