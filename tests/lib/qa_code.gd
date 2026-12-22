class_name QaCode
extends RefCounted
## Source-text helpers shared by the lints. Both strippers remove comments and keep string contents, so a
## banned name inside a string still counts (`ClassDB.instantiate("HTTPRequest")`, `Color("#2f193b")`) while a
## doc line that only names it does not. Line breaks are kept, so line numbers stay right.


## Removes GDScript `#` comments. Handles "..." and '...' with escapes, and triple-quoted strings across lines.
static func strip_gd_comments(source: String) -> String:
	var out: PackedStringArray = PackedStringArray()
	var quote: String = ""  # "", "\"", "'", "\"\"\"" or "'''"
	var i: int = 0
	var n: int = source.length()
	var start: int = 0
	while i < n:
		var c: String = source[i]
		if quote.is_empty():
			if c == "#":
				out.append(source.substr(start, i - start))
				while i < n and source[i] != "\n":
					i += 1
				start = i
				continue
			if c == "\"" or c == "'":
				quote = c.repeat(3) if source.substr(i, 3) == c.repeat(3) else c
				i += quote.length()
				continue
		else:
			if c == "\\":
				i += 2
				continue
			if source.substr(i, quote.length()) == quote:
				i += quote.length()
				quote = ""
				continue
			if c == "\n" and quote.length() == 1:
				quote = ""  # an unterminated one-line string ends at the line break
		i += 1
	out.append(source.substr(start))
	return "".join(out)


## Removes C, C++, Objective-C and Swift comments: `// ...` to the end of the line and `/* ... */` (newlines
## inside a block comment are kept). "..." strings and '.' character literals are kept, with escapes, so
## `@"Network/"` still counts. `#import` and `#include` are code here, not comments.
static func strip_c_comments(source: String) -> String:
	var out: PackedStringArray = PackedStringArray()
	var quote: String = ""
	var i: int = 0
	var n: int = source.length()
	var start: int = 0
	while i < n:
		var c: String = source[i]
		if quote.is_empty():
			if c == "/" and i + 1 < n and source[i + 1] == "/":
				out.append(source.substr(start, i - start))
				while i < n and source[i] != "\n":
					i += 1
				start = i
				continue
			if c == "/" and i + 1 < n and source[i + 1] == "*":
				out.append(source.substr(start, i - start))
				var end: int = source.find("*/", i + 2)
				var body: String = source.substr(i, (n if end < 0 else end + 2) - i)
				out.append("\n".repeat(body.count("\n")))
				i = n if end < 0 else end + 2
				start = i
				continue
			if c == "\"" or c == "'":
				quote = c
		else:
			if c == "\\":
				i += 2
				continue
			if c == quote or c == "\n":
				quote = ""
		i += 1
	out.append(source.substr(start))
	return "".join(out)


## Every file under `dir` (recursive) whose extension is in `exts`, as sorted paths. Unlike QaFiles.find it
## does not skip folders with a `.gdignore`: native source sits in one so the editor leaves it alone, and a
## lint must still read it. Hidden folders are skipped.
static func find_all(dir: String, exts: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if DirAccess.dir_exists_absolute(dir):
		_walk(dir.trim_suffix("/"), exts, out)
	out.sort()
	return out


static func _walk(dir: String, exts: PackedStringArray, out: PackedStringArray) -> void:
	if dir.get_file().begins_with("."):
		return
	for file: String in DirAccess.get_files_at(dir):
		if exts.has(file.get_extension().to_lower()):
			out.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		_walk(dir.path_join(sub), exts, out)


## "path:line labels: code" for each line of `text` where any of `rules` matches. `rules` holds
## [compiled RegEx, label] pairs; a line that matches several rules is reported once with every label.
static func hits(path: String, text: String, rules: Array[Array]) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var lines: PackedStringArray = text.split("\n")
	for n: int in lines.size():
		var labels: PackedStringArray = PackedStringArray()
		for rule: Array in rules:
			var re: RegEx = rule[0] as RegEx
			if re.search(lines[n]) != null:
				labels.append(String(rule[1]))
		if not labels.is_empty():
			out.append("%s:%d %s: %s" % [path, n + 1, ", ".join(labels), lines[n].strip_edges()])
	return out


## [[RegEx, label], ...] from [[pattern, label], ...].
static func compile(table: Array[Array]) -> Array[Array]:
	var out: Array[Array] = []
	for row: Array in table:
		var re: RegEx = RegEx.create_from_string(String(row[0]))
		assert(re != null and re.is_valid(), "bad pattern " + String(row[0]))
		out.append([re, String(row[1])])
	return out
