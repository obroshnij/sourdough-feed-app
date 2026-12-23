extends TestCase
## LINT-MASS (test-plan §2.7 and AC-46.3, architecture §18.5, spec v1.4 §23.2, BT-35; QA's P8-Q6, D-132): the jar
## shows what is in it. Every read of the jar's mass for capacity, room, weight or height goes through Sim.jar_g()
## or a reader built on it (StarterSnapshot.mass_g, FeedLimits.jar_g() and hooch_g(), JarDraft.jar_g and room_g(),
## VisualMapper's heights through JarFill), never the stored grams, the 6D capacity or a linear height.
## In src/**/*.gd, comments stripped and strings kept:
## - `.mass_g` read on anything but a StarterSnapshot (its mass_g is Sim.jar_g(), D-132), outside the files that own
##   the stored grams (STORED_GRAMS_FILES). A plain write (`x.mass_g = ...`) isn't a read; `+=` and `==` are.
## - `mass_g` read by name (`get("mass_g")`, `["mass_g"]`), outside the same files.
## - `JAR_CAPACITY_G` (the 6D name, an alias of BRIM_G through Phase 8) and `LEVEL_M_PER_G` (a linear height) on any
##   line but their own definitions.
## - A literal 200 (the 6D capacity) on a line that names grams: an identifier ending in `_g`, or mass, capacity,
##   brim, room, weight or gram.
## A receiver's type is read from the enclosing function (its parameters and the declarations above the read), then
## from the class's own `var` lines. A receiver whose type can't be read counts as a raw read.

const SRC_DIR := "res://src"
const MIN_FILES := 150
const FIX := "read Sim.jar_g() or a reader built on it (StarterSnapshot.mass_g, FeedLimits.jar_g(), JarDraft.room_g(), " \
		+ "SimConstants.BRIM_G, JarFill for heights)"

## The files that own the stored grams (`StarterState.mass_g`, the grams after the last action). Only they read it.
const STORED_GRAMS_FILES: Dictionary = {
	"res://src/sim/sim.gd": "jar_g() and overflow_g() themselves; the step and the feed set mass_g",
	"res://src/sim/starter_state.gd": "the field, its copy and its save keys",
	"res://src/sim/forecast.gd": "copies the stored state into the forecast's start",
	"res://src/sim/peak_forecast.gd": "its own mass_g, the grams after the feed, for spill_g()",
}
## A receiver of these types already holds Sim.jar_g().
const JAR_G_TYPES: PackedStringArray = ["StarterSnapshot"]
## [name, the one file whose `const` line may name it, why it is retired].
const RETIRED: Array[Array] = [
	["JAR_CAPACITY_G", "res://src/sim/sim_constants.gd", "the 6D name: read SimConstants.BRIM_G or JarDraft.room_g()"],
	["LEVEL_M_PER_G", "res://src/sim/visual_mapper.gd", "a linear height: heights go through JarFill"],
]
## The merged readers (BT-35, architecture §18.5) and what each must name, so a rename can't leave the scan passing
## on nothing: [file, code it must contain, what it reads].
const READERS: Array[Array] = [
	["res://src/sim/starter_snapshot.gd", "Sim.jar_g(", "the info line's weight and the card's snapshot"],
	["res://src/sim/feed_limits.gd", "Sim.jar_g(", "hooch_g(), jar_g() and the keep check"],
	["res://src/sim/visual_mapper.gd", "Sim.jar_g(", "the level, the risen top and the hooch"],
	["res://src/sim/visual_mapper.gd", "JarFill.", "every height through the fill table"],
	["res://src/sim/jar_draft.gd", "JarFill.", "the draft's level"],
	["res://src/sim/jar_draft.gd", "SimConstants.BRIM_G", "room_g()"],
	["res://src/core/game_session.gd", "Sim.jar_g(", "JarDraft's starting contents"],
	["res://src/core/game_session.gd", "SimConstants.BRIM_G", "the repeat's capacity"],
]

const MEMBER := "\\.\\s*mass_g\\b"
const WRITE_AFTER := "^\\s*=(?!=)"
const CALL_BEFORE := "(\\w+)\\s*\\((?:[^()]|\\([^()]*\\))*\\)\\s*$"
const IDENT_BEFORE := "(?<![\\w.])([A-Za-z_]\\w*)\\s*$"
const BY_NAME := "\\bget(?:_indexed)?\\s*\\(\\s*&?[\"']mass_g[\"']|\\[\\s*&?[\"']mass_g[\"']\\s*\\]"
const LIT_200 := "(?<![\\w.])200(?:\\.0*)?(?![\\w.])"
const GRAMS_WORD := "(?i)\\w*_g\\b|mass|capacity|brim|room|weight|gram"
const FUNC_LINE := "^\\s*(?:static\\s+)?func\\s+\\w+"
const SNAPSHOT_FUNC := "func\\s+(\\w+)\\s*\\((?:[^()]|\\([^()]*\\))*\\)\\s*->\\s*(\\w+)"


func test_lint_mass_src_reads_the_jar_through_jar_g() -> void:
	var files: PackedStringArray = QaCode.find_all(SRC_DIR, PackedStringArray(["gd"]))
	check(files.size() >= MIN_FILES, "src scanned (%d .gd files)" % files.size())
	var sources: Array = []
	for path: String in files:
		sources.append(FileAccess.get_file_as_string(path))
	var calls: PackedStringArray = snapshot_calls(sources)
	var found: PackedStringArray = PackedStringArray()
	for i: int in files.size():
		found.append_array(scan(files[i], String(sources[i]), calls))
	check(found.is_empty(), "the jar shows what is in it (spec §23.2, BT-35); %s. %d files scanned:\n%s"
			% [FIX, files.size(), "\n".join(found)])


func test_lint_mass_merged_readers_call_jar_g() -> void:
	var missing: PackedStringArray = PackedStringArray()
	for r: Array in READERS:
		var path: String = String(r[0])
		var code: String = QaCode.strip_gd_comments(FileAccess.get_file_as_string(path)) \
				if FileAccess.file_exists(path) else ""
		if not code.contains(String(r[1])):
			missing.append("%s doesn't name %s (%s)" % [path, r[1], r[2]])
	check(missing.is_empty(), "the merged jar_g readers moved; update LINT-MASS's READERS:\n%s" % "\n".join(missing))


## The scan flags each raw form once per line, and leaves the snapshot, writes, comments, the stored-grams files,
## the definition lines and 200s that aren't grams alone.
func test_lint_mass_catches_raw_reads_and_skips_the_allowed_ones() -> void:
	var gd: String = "\n".join(PackedStringArray([
		"const ROOM_G: float = 200.0",
		"const HYDRATION_MAX: float = 200.0",
		"var snapshot: StarterSnapshot = null",
		"func shown(snap: StarterSnapshot, s: StarterState) -> float:",
		"\tvar a: float = snap.mass_g",
		"\tvar b: float = s.mass_g",
		"\ts.mass_g = 5.0",
		"\ts.mass_g += 1.0",
		"\tvar c: float = float(s.get(\"mass_g\"))",
		"\tvar d: float = Session.get_snapshot().mass_g",
		"\tvar e := Session.get_snapshot()",
		"\tvar f: float = e.mass_g + snapshot.mass_g",
		"\tvar g: float = states[0].mass_g",
		"\t# s.mass_g and 200 g only in a comment, JAR_CAPACITY_G too",
		"\tif a + b > SimConstants.JAR_CAPACITY_G:",
		"\t\treturn a * VisualMapper.LEVEL_M_PER_G",
		"\tfor y: int in range(20, 200, 2):",
		"\t\tpass",
		"\tvar total_g: float = minf(b, 200)",
		"\tvar x: float = 1200.0 + 200.5 + c + d + f + g",
		"\treturn snap.mass_g if snap.mass_g < s.mass_g else x",
		"",
		"func other(snap: StarterState) -> float:",
		"\treturn snap.mass_g",
		"func same_name(s: StarterSnapshot) -> bool:",
		"\treturn s.mass_g == 0.0",
	]))
	var calls: PackedStringArray = snapshot_calls(["func get_snapshot() -> StarterSnapshot:\n\treturn null"])
	check_eq(calls, PackedStringArray(["get_snapshot"]), "a function typed -> StarterSnapshot is a snapshot read")
	check_eq(_where(scan("res://src/ui/s.gd", gd, calls)), [
		"res://src/ui/s.gd:1 200 literal",
		"res://src/ui/s.gd:6 raw mass_g",
		"res://src/ui/s.gd:8 raw mass_g",
		"res://src/ui/s.gd:9 mass_g by name",
		"res://src/ui/s.gd:13 raw mass_g",
		"res://src/ui/s.gd:15 JAR_CAPACITY_G",
		"res://src/ui/s.gd:16 LEVEL_M_PER_G",
		"res://src/ui/s.gd:19 200 literal",
		"res://src/ui/s.gd:21 raw mass_g",
		"res://src/ui/s.gd:24 raw mass_g",
	], "every raw form counts once per line; the snapshot, writes, comments and other 200s don't")
	check_eq(scan("res://src/sim/starter_state.gd", "func copy(o: StarterState) -> void:\n\tmass_g = o.mass_g", calls),
			PackedStringArray(), "a stored-grams file reads mass_g")
	var consts: String = "const BRIM_G: float = 776.5\nconst JAR_CAPACITY_G: float = BRIM_G\nconst Y: float = JAR_CAPACITY_G"
	check_eq(_where(scan("res://src/sim/sim_constants.gd", consts, calls)),
			["res://src/sim/sim_constants.gd:3 JAR_CAPACITY_G"], "only the definition line may name it")
	check_eq(_where(scan("res://src/sim/feed_limits.gd", consts, calls)),
			["res://src/sim/feed_limits.gd:2 JAR_CAPACITY_G", "res://src/sim/feed_limits.gd:3 JAR_CAPACITY_G"],
			"a definition in another file counts")


## "path:line labels: code" for each line with a raw read of the jar's mass.
static func scan(path: String, source: String, calls: PackedStringArray) -> PackedStringArray:
	var re: Dictionary = {}
	for p: String in [MEMBER, WRITE_AFTER, CALL_BEFORE, IDENT_BEFORE, BY_NAME, LIT_200, GRAMS_WORD, FUNC_LINE]:
		re[p] = RegEx.create_from_string(p)
	var stored: bool = STORED_GRAMS_FILES.has(path)
	var lines: PackedStringArray = QaCode.strip_gd_comments(source).split("\n")
	var out: PackedStringArray = PackedStringArray()
	for n: int in lines.size():
		var line: String = lines[n]
		var labels: PackedStringArray = PackedStringArray()
		if not stored and _raw_read(lines, n, calls, re):
			labels.append("raw mass_g")
		if not stored and (re[BY_NAME] as RegEx).search(line) != null:
			labels.append("mass_g by name")
		for r: Array in RETIRED:
			var retired: String = String(r[0])
			if not line.contains(retired):
				continue
			var own: bool = path == String(r[1]) and line.strip_edges().begins_with("const " + retired)
			if not own:
				labels.append(retired)
		if (re[LIT_200] as RegEx).search(line) != null and (re[GRAMS_WORD] as RegEx).search(line) != null:
			labels.append("200 literal")
		if not labels.is_empty():
			out.append("%s:%d %s: %s" % [path, n + 1, ", ".join(labels), line.strip_edges()])
	return out


## The names of every function typed `-> StarterSnapshot` (or another JAR_G_TYPES type) in `sources`.
static func snapshot_calls(sources: Array) -> PackedStringArray:
	var re: RegEx = RegEx.create_from_string(SNAPSHOT_FUNC)
	var out: PackedStringArray = PackedStringArray()
	for text: Variant in sources:
		for m: RegExMatch in re.search_all(QaCode.strip_gd_comments(String(text))):
			if JAR_G_TYPES.has(m.get_string(2)) and not out.has(m.get_string(1)):
				out.append(m.get_string(1))
	return out


## True when line `n` reads `.mass_g` on a receiver that isn't a JAR_G_TYPES value. Plain writes are skipped.
static func _raw_read(lines: PackedStringArray, n: int, calls: PackedStringArray, re: Dictionary) -> bool:
	var line: String = lines[n]
	for m: RegExMatch in (re[MEMBER] as RegEx).search_all(line):
		if (re[WRITE_AFTER] as RegEx).search(line.substr(m.get_end())) != null:
			continue
		var before: String = line.substr(0, m.get_start())
		var call: RegExMatch = (re[CALL_BEFORE] as RegEx).search(before)
		if call != null:
			if calls.has(call.get_string(1)):
				continue
			return true
		var ident: RegExMatch = (re[IDENT_BEFORE] as RegEx).search(before)
		if ident == null or not JAR_G_TYPES.has(_declared_type(lines, n, ident.get_string(1), calls, re)):
			return true
	return false


## The type of `ident` at line `n`: the closest declaration from the enclosing function's first line down to `n`,
## else a class-level `var`. "" when none is found.
static func _declared_type(lines: PackedStringArray, n: int, ident: String, calls: PackedStringArray,
		re: Dictionary) -> String:
	var start: int = n
	while start > 0 and (re[FUNC_LINE] as RegEx).search(lines[start]) == null:
		start -= 1
	for i: int in range(n, start - 1, -1):
		var t: String = _type_in(lines[i], ident, calls)
		if t != "":
			return t
	for line: String in lines:
		if line.begins_with("var ") or line.begins_with("static var ") or line.begins_with("@"):
			var t: String = _type_in(line, ident, calls)
			if t != "":
				return t
	return ""


## `ident: Type` (a variable, a parameter, a typed for), or `var ident := <call>()` / `... as Type` / `Type.new()`.
## An inferred call names JAR_G_TYPES[0] when the call is in `calls`, else "?".
static func _type_in(line: String, ident: String, calls: PackedStringArray) -> String:
	var typed: RegExMatch = RegEx.create_from_string("(?<![\\w.])%s\\s*:\\s*([A-Za-z_]\\w*)" % ident).search(line)
	if typed != null:
		return typed.get_string(1)
	var inferred: RegExMatch = RegEx.create_from_string("\\bvar\\s+%s\\s*:?=\\s*(.*)$" % ident).search(line)
	if inferred == null:
		return ""
	var expr: String = inferred.get_string(1).strip_edges()
	var cast: RegExMatch = RegEx.create_from_string("\\bas\\s+(\\w+)$").search(expr)
	if cast != null:
		return cast.get_string(1)
	var made: RegExMatch = RegEx.create_from_string("^(\\w+)\\.new\\s*\\(").search(expr)
	if made != null:
		return made.get_string(1)
	var call: RegExMatch = RegEx.create_from_string("^(?:[\\w.]+\\.)?(\\w+)\\s*\\(").search(expr)
	if call != null and calls.has(call.get_string(1)):
		return JAR_G_TYPES[0]
	return "?"


static func _where(hit_lines: PackedStringArray) -> Array:
	var out: Array = []
	for h: String in hit_lines:
		out.append(h.get_slice(": ", 0))
	return out
