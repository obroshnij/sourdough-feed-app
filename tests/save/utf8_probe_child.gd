extends SceneTree
## Child process for test_save_engine_facts.gd (SAVE-05, SAVE-20). Not a test file.
## Decoding invalid UTF-8 in Godot 4.7.2 prints "Unicode parsing error" lines through
## Logger._log_message (about 300 for this corpus), never through _log_error. Those lines are real
## but they are noise in the gate log, so the decoding runs here, in its own process, and the test reads
## this one summary line instead:
##   UTF8_PROBE errors=<logged errors> unicode=<Unicode lines> cases=<decodes run>


class Spy extends Logger:
	var errors: int = 0
	var unicode: int = 0
	var _mutex: Mutex = Mutex.new()

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_mutex.lock()
		errors += 1
		_mutex.unlock()

	func _log_message(message: String, _error: bool) -> void:
		if message.contains("Unicode parsing error"):
			_mutex.lock()
			unicode += 1
			_mutex.unlock()


func _initialize() -> void:
	var spy := Spy.new()
	OS.add_logger(spy)
	var cases: int = 0
	var corpus: Dictionary = QaSaveFormat.corrupt_corpus(QaSaveFormat.sample_payload("u"))
	# 1. Raw decodes of 512 random bytes, alone and after a valid header line.
	for name: String in ["binary_garbage", "garbage_after_valid_header"]:
		var bytes: PackedByteArray = corpus[name]
		var text: String = bytes.get_string_from_utf8()
		cases += 1 if text.length() > 0 else 0
	# 2. The real codec on a header line that starts with "{" (so it is decoded) and holds garbage.
	var garbage: PackedByteArray = corpus["binary_garbage"]
	var crafted: PackedByteArray = PackedByteArray([123]) + garbage.slice(1, 200) + PackedByteArray([10, 123, 125])
	for allow_bare: bool in [false, true]:
		var dec: SaveDecoded = SaveCodec.decode(crafted, allow_bare)
		cases += 1 if not dec.ok else 0
	# 3. A NUL character, built at run time (an escape in a source file makes every import print the line).
	var nul: String = String.chr(0) + String.chr(1)
	cases += 1 if JSON.new().parse(nul) != OK else 0
	print("UTF8_PROBE errors=%d unicode=%d cases=%d" % [spy.errors, spy.unicode, cases])
	quit(0)
