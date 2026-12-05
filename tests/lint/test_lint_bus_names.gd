extends TestCase
## LINT-BUS (test-plan §3B.11, QA-P5-7): every Bus signal named in src/ is declared in src/core/bus.gd, and
## every emit passes the declared number of arguments. The code reaches the Bus by name
## (`bus.connect(&"x")`, `bus.emit_signal(&"x")`, `_bus_emit(&"x")`), mostly behind `has_signal`, so a typo or a
## rename on one side fails silently: the UI emits into nothing, or the view never connects. QA-P5-7 was this
## kind of break (each side passed its own test while the feed's settle beat never crossed). Static and fast.

const BUS_SCRIPT := "res://src/core/bus.gd"
const SRC_DIR := "res://src"
## LINT-01 strips comments and keeps strings, which is what this scan needs.
const Purity := preload("res://tests/lint/test_lint_01_sim_purity.gd")

## A Bus use: the receiver is a variable named `bus`, or one of the two `_bus_emit` helpers
## (ui_root.gd: `_bus_emit(name, arg = null)` and `_bus_emit2(name, a, b)`; world.gd: `_bus_emit(name)`).
const USE_RE := "(\\bbus\\.(connect|emit_signal|has_signal)|\\b_bus_emit2?)\\(\\s*&\"([A-Za-z0-9_]+)\""


func test_every_bus_name_in_src_is_declared_with_its_arg_count() -> void:
	var signals: Dictionary = declared_signals()
	check(signals.size() >= 10, "bus.gd declares its signals (%d found)" % signals.size())
	var sources: Dictionary = {}
	for path: String in QaFiles.find(SRC_DIR, ".gd"):
		sources[path] = Purity.strip_comments(FileAccess.get_file_as_string(path))
	var report: Dictionary = bus_misuses(sources, signals)
	var uses: int = int(report["uses"])
	var problems: PackedStringArray = report["problems"]
	print("    %d Bus uses by name in %d files, %d signals declared" % [uses, sources.size(), signals.size()])
	check(uses >= 40, "the scan finds the Bus uses (%d)" % uses)
	check(problems.is_empty(), "every Bus name is declared with its arg count:\n" + "\n".join(problems))


## Proves the check catches what it is for (R-9 style): a misspelled name, a wrong arg count on each emit
## form, and an undeclared name behind has_signal. A correct use and a non-Bus receiver stay quiet.
func test_the_bus_name_check_catches_typos_and_wrong_arg_counts() -> void:
	var signals: Dictionary = {"feed_moment": 1, "feed_skipped": 0, "feedback": 1}
	var bad: Dictionary = {
		"res://a.gd": "\t_bus_emit(&\"feed_momen\", &\"settle\")\n",
		"res://b.gd": "\tbus.emit_signal(&\"feed_skipped\", 1)\n",
		"res://c.gd": "\t_bus_emit(&\"feedback\")\n",
		"res://d.gd": "\tif bus.has_signal(&\"feed_settled\"):\n",
		"res://e.gd": "\t_bus_emit2(&\"feed_moment\", a, b)\n",
	}
	var good: Dictionary = {
		"res://f.gd": "\t_bus_emit(&\"feed_moment\", &\"settle\")\n\tbus.emit_signal(&\"feedback\", f(1, 2))\n"
			+ "\tplugin.connect(&\"not_a_bus_signal\", cb)\n\tbus.connect(&\"feed_skipped\", g)\n",
	}
	var caught: PackedStringArray = bus_misuses(bad, signals)["problems"]
	check_eq(caught.size(), 5, "each of the 5 mutants is reported:\n" + "\n".join(caught))
	var quiet: Dictionary = bus_misuses(good, signals)
	check_eq((quiet["problems"] as PackedStringArray).size(), 0, "correct uses pass: %s" % str(quiet["problems"]))
	check_eq(int(quiet["uses"]), 3, "the plugin's connect isn't a Bus use")


## {signal name: arg count} from bus.gd's own declarations.
static func declared_signals() -> Dictionary:
	var out: Dictionary = {}
	var script: GDScript = load(BUS_SCRIPT) as GDScript
	if script == null:
		return out
	for s: Dictionary in script.get_script_signal_list():
		out[String(s["name"])] = (s["args"] as Array).size()
	return out


## Scans comment-free sources for Bus uses. Returns {"uses": int, "problems": PackedStringArray}.
static func bus_misuses(sources: Dictionary, signals: Dictionary) -> Dictionary:
	var re: RegEx = RegEx.create_from_string(USE_RE)
	var problems: PackedStringArray = PackedStringArray()
	var uses: int = 0
	for path: String in sources:
		var text: String = sources[path]
		for m: RegExMatch in re.search_all(text):
			uses += 1
			var call: String = m.get_string(1)
			var name: String = m.get_string(3)
			var line: int = text.substr(0, m.get_start()).count("\n") + 1
			var where: String = "%s:%d %s(&\"%s\")" % [path, line, call, name]
			if not signals.has(name):
				problems.append("%s: no signal \"%s\" on the Bus" % [where, name])
				continue
			if call.ends_with("connect") or call.ends_with("has_signal"):
				continue
			# In all three emit forms the arguments after the name are the ones the signal receives.
			var passed: int = _args_after_name(text, m.get_end())
			if passed != int(signals[name]):
				problems.append("%s: passes %d args, the Bus declares %d" % [where, passed, int(signals[name])])
	return {"uses": uses, "problems": problems}


## Counts the arguments after the signal name up to the call's closing parenthesis: top-level commas only,
## skipping nested brackets and string contents.
static func _args_after_name(text: String, from: int) -> int:
	var depth: int = 0
	var count: int = 0
	var quote: String = ""
	var i: int = from
	while i < text.length():
		var c: String = text[i]
		if not quote.is_empty():
			if c == "\\":
				i += 2
				continue
			if c == quote:
				quote = ""
		elif c == "\"" or c == "'":
			quote = c
		elif c == "(" or c == "[" or c == "{":
			depth += 1
		elif c == ")" or c == "]" or c == "}":
			if depth == 0:
				return count
			depth -= 1
		elif c == "," and depth == 0:
			count += 1
		i += 1
	return count
