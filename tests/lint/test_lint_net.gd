extends TestCase
## LINT-NET (test-plan §2.7 and §3D.9, architecture §18.1, D-128, CLAUDE.md hard rule 6): the game never touches
## the network. It replaces LINT-02, which the plan listed as automated but no test ever ran (QA-P8-1).
## - src/** (.gd .tscn .tres .cfg) and project.godot: none of Godot's network classes (§18.1's list, plus the
##   QA additions marked below, which are the same kind of API).
## - native/** (every source and config file, including folders with a .gdignore) and third_party's native source:
##   none of Apple's network APIs (§18.1's list, the module-import spellings of the same frameworks, and P8-Q3's
##   web views, openURL and ...WithContentsOfURL). One vendored line is allowed (THIRD_PARTY_ALLOW).
## - ios/plugins/*.gdip: no network framework in a plugin's linked frameworks.
## - The SourdoughIOS plugin's binary is never committed without its source: when ios/plugins/SourdoughIOS.gdip
##   exists, native/ios/ must hold source files for this lint to read.
## Comments are stripped and strings kept, so `ClassDB.instantiate("HTTPRequest")` counts and a doc line that
## names a class to forbid it does not.

const SRC_DIR := "res://src"
const PROJECT_FILE := "res://project.godot"
const NATIVE_DIR := "res://native"
const NATIVE_IOS_DIR := "res://native/ios"
const THIRD_PARTY_DIR := "res://third_party"
const PLUGIN_DIR := "res://ios/plugins"
const OUR_GDIP := "res://ios/plugins/SourdoughIOS.gdip"

const SRC_EXTS: PackedStringArray = ["gd", "tscn", "tres", "cfg"]
const NATIVE_SOURCE_EXTS: PackedStringArray = ["m", "mm", "h", "hh", "hpp", "c", "cc", "cpp", "swift"]
const NATIVE_OTHER_EXTS: PackedStringArray = ["sh", "py", "gdip", "plist", "xcconfig", "json", "modulemap",
	"txt", "cmake"]

## Godot network classes. The first eleven are §18.1's list; `PacketPeerDTLS`, `DTLSServer`, `UPNP` and the `IP`
## singleton (DNS lookups) are QA additions (test-plan §3D.9).
const SRC_RULES: Array[Array] = [
	["\\bHTTPRequest\\b", "HTTPRequest"],
	["\\bHTTPClient\\b", "HTTPClient"],
	["\\bStreamPeerTCP\\b", "StreamPeerTCP"],
	["\\bStreamPeerTLS\\b", "StreamPeerTLS"],
	["\\bPacketPeerUDP\\b", "PacketPeerUDP"],
	["\\bUDPServer\\b", "UDPServer"],
	["\\bTCPServer\\b", "TCPServer"],
	["\\bWebSocket\\w*", "WebSocket"],
	["\\bWebRTC\\w*", "WebRTC"],
	["\\bENet\\w*", "ENet"],
	["\\bJavaScriptBridge\\b", "JavaScriptBridge"],
	["\\bPacketPeerDTLS\\b", "PacketPeerDTLS"],
	["\\bDTLSServer\\b", "DTLSServer"],
	["\\bUPNP\\w*", "UPNP"],
	["(?<![\\w.])IP\\s*\\.", "IP singleton"],
]

## Apple network APIs. The first five are §18.1's list; the import spellings of the Network and CFNetwork
## frameworks (`@import Network;`, Swift's `import Network`) are QA additions, since `Network/` only catches
## `#import <Network/...>`. P8-Q3 (tech-architect's ruling, 2026-12-23, §18.1 "QA adds"): the web views, the
## browser and auth sessions, `openURL` and every `...WithContentsOfURL` reader (a local read uses
## `...WithContentsOfFile:`), plus Swift's `URLSession` beside `NSURLSession` (QA's call; no .swift files yet).
const NATIVE_RULES: Array[Array] = [
	["\\bNSURLSession\\w*", "NSURLSession"],
	["\\bNSURLConnection\\w*", "NSURLConnection"],
	["CFNetwork", "CFNetwork"],
	["Network/", "Network/"],
	["\\bnw_", "nw_"],
	["@import\\s+(Network|CFNetwork)\\b", "@import Network"],
	["^\\s*import\\s+(Network|CFNetwork)\\b", "import Network"],
	["\\bWKWebView\\w*", "WKWebView"],
	["\\bSFSafariViewController\\w*", "SFSafariViewController"],
	["\\bASWebAuthenticationSession\\w*", "ASWebAuthenticationSession"],
	["\\bopenURL\\b", "openURL"],
	["\\w*WithContentsOfURL\\b", "WithContentsOfURL"],
	["\\bURLSession\\w*", "URLSession"],
]

## The one vendored line allowed past NATIVE_RULES (tech-architect, 2026-12-23): the notification plugin opens iOS's
## own Settings page (`UIApplicationOpenNotificationSettingsURLString`, or `UIApplicationOpenSettingsURLString`
## before iOS 15.4) for Session's "Open iOS Settings". Not a network call. Keyed by file and the line's whole text,
## and it may hit only the `openURL` rule: any other openURL, or this line changing, fails.
## test_lint_net_third_party_allow_still_matches keeps it from going stale.
const THIRD_PARTY_ALLOW: Array[Array] = [
	["res://third_party/godot-notification-scheduler/ios/src/notification_scheduler_plugin.mm", "openURL",
		"[[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];"],
]

## A .gdip's linked frameworks must not include these.
const GDIP_RULES: Array[Array] = [
	["\\b(CF)?Network\\.framework", "network framework"],
]


func test_lint_net_src_has_no_network_classes() -> void:
	var files: PackedStringArray = QaCode.find_all(SRC_DIR, SRC_EXTS)
	check(files.size() > 100, "src scanned (%d files)" % files.size())
	files.append(PROJECT_FILE)
	var rules: Array[Array] = QaCode.compile(SRC_RULES)
	var found: PackedStringArray = PackedStringArray()
	for path: String in files:
		found.append_array(QaCode.hits(path, _code(path), rules))
	check(found.is_empty(), "the game is offline (CLAUDE.md rule 6, architecture §18.1), %d files scanned:\n%s"
			% [files.size(), "\n".join(found)])


func test_lint_net_native_has_no_network_apis() -> void:
	var exts: PackedStringArray = NATIVE_SOURCE_EXTS.duplicate()
	exts.append_array(NATIVE_OTHER_EXTS)
	var files: PackedStringArray = QaCode.find_all(NATIVE_DIR, exts)
	var rules: Array[Array] = QaCode.compile(NATIVE_RULES)
	var found: PackedStringArray = PackedStringArray()
	for path: String in files:
		found.append_array(QaCode.hits(path, _code(path), rules))
	print("    native/: %d files scanned%s" % [files.size(),
			"" if DirAccess.dir_exists_absolute(NATIVE_DIR) else " (native/ isn't in the repo yet)"])
	check(found.is_empty(), "native code imports only Foundation and UIKit (architecture §18.1), %d files:\n%s"
			% [files.size(), "\n".join(found)])
	# QA's addition: the vendored notification plugin's own source (D-072 reviewed it by hand) gets the same scan, so
	# an update of it can't bring a network call in unread. Its headers and Objective-C++ only, not Godot's.
	var vendored: PackedStringArray = QaCode.find_all(THIRD_PARTY_DIR, NATIVE_SOURCE_EXTS)
	var third: PackedStringArray = PackedStringArray()
	for path: String in vendored:
		for h: String in QaCode.hits(path, _code(path), rules):
			if not _allowed(h):
				third.append(h)
	print("    third_party/: %d native files scanned" % vendored.size())
	check(vendored.size() >= 1, "third_party/ holds the notification plugin's native source (%d files)" % vendored.size())
	check(third.is_empty(), "vendored native code makes no network call, %d files:\n%s" % [vendored.size(),
			"\n".join(third)])


## P8-Q3: each THIRD_PARTY_ALLOW entry still matches exactly one line of its file, and that line hits its rule and
## only that rule. An allow that matches nothing (the plugin updated, the line moved into a helper) fails here, so
## it can't sit unused and later wave a different line through.
func test_lint_net_third_party_allow_still_matches() -> void:
	var rules: Array[Array] = QaCode.compile(NATIVE_RULES)
	for entry: Array in THIRD_PARTY_ALLOW:
		var path: String = entry[0]
		if not check(FileAccess.file_exists(path), "the allowed file %s exists" % path):
			continue
		var matched: PackedStringArray = PackedStringArray()
		for h: String in QaCode.hits(path, _code(path), rules):
			if h.ends_with(": " + String(entry[2])):
				matched.append(h)
		check_eq(matched.size(), 1, "the allowed line is in %s once: %s" % [path.get_file(), str(matched)])
		check(matched.size() == 1 and _allowed(matched[0]), "and hits only the %s rule: %s" % [entry[1], str(matched)])


func test_lint_net_plugins_link_no_network_framework() -> void:
	var files: PackedStringArray = QaCode.find_all(PLUGIN_DIR, PackedStringArray(["gdip"]))
	check(files.size() >= 1, "ios/plugins has its .gdip files (%d found)" % files.size())
	var rules: Array[Array] = QaCode.compile(GDIP_RULES)
	var found: PackedStringArray = PackedStringArray()
	for path: String in files:
		found.append_array(QaCode.hits(path, FileAccess.get_file_as_string(path), rules))
	check(found.is_empty(), "no plugin links a network framework:\n" + "\n".join(found))


func test_lint_net_our_plugin_ships_with_its_source() -> void:
	if not FileAccess.file_exists(OUR_GDIP):
		print("    %s isn't in the repo yet, nothing to pair" % OUR_GDIP)
		check(true, "no SourdoughIOS plugin yet")
		return
	var sources: PackedStringArray = QaCode.find_all(NATIVE_IOS_DIR, NATIVE_SOURCE_EXTS)
	check(not sources.is_empty(), "%s is committed, so its source must be in %s for LINT-NET to read (found none)"
			% [OUR_GDIP, NATIVE_IOS_DIR])


## The scan catches each API in code and strings, and skips comments that only name it.
func test_lint_net_catches_planted_calls_and_skips_comments() -> void:
	var gd: String = "\n".join(PackedStringArray([
		"var req := HTTPRequest.new()",
		"var peer: StreamPeerTCP = null",
		"## Never use HTTPClient or WebSocketPeer here (D-128).",
		"var n: Node = ClassDB.instantiate(\"WebSocketPeer\")  # HTTPRequest in a comment",
		"var ip: Array = IP.resolve_hostname_addresses(\"example.com\")",
		"var mp := ENetMultiplayerPeer.new()",
		"var ok: String = TIP.text + SHIP.name",
		"var bridge := JavaScriptBridge",
	]))
	var got: PackedStringArray = QaCode.hits("s.gd", QaCode.strip_gd_comments(gd), QaCode.compile(SRC_RULES))
	check_eq(_where(got), ["s.gd:1 HTTPRequest", "s.gd:2 StreamPeerTCP", "s.gd:4 WebSocket", "s.gd:5 IP singleton",
		"s.gd:6 ENet", "s.gd:8 JavaScriptBridge"], "GDScript: code and strings count, comments don't")
	var mm: String = "\n".join(PackedStringArray([
		"#import <Foundation/Foundation.h>",
		"#import <Network/Network.h>",
		"// NSURLSession is banned (architecture §18.1)",
		"/* nw_connection_create",
		"   CFNetwork */ static int x = 0;",
		"NSURLSession *s = [NSURLSession sharedSession];",
		"@import CFNetwork;",
		"NSString *k = @\"nw_parameters\";",
		"import Network",
		"#import <UIKit/UIKit.h>",
	]))
	got = QaCode.hits("s.mm", QaCode.strip_c_comments(mm), QaCode.compile(NATIVE_RULES))
	check_eq(_where(got), ["s.mm:2 Network/", "s.mm:6 NSURLSession", "s.mm:7 CFNetwork, @import Network",
		"s.mm:8 nw_", "s.mm:9 import Network"], "native: block and line comments skipped, line numbers kept")
	# P8-Q3's names, and the allow entry: only its exact line in its exact file passes.
	var web: String = "\n".join(PackedStringArray([
		"WKWebView *w = [[WKWebView alloc] initWithFrame:CGRectZero];",
		"SFSafariViewController *s = nil;",
		"ASWebAuthenticationSession *a = nil;",
		"[[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];",
		"NSString *t = [NSString stringWithContentsOfURL:u encoding:NSUTF8StringEncoding error:nil];",
		"NSData *d = [[NSData alloc] initWithContentsOfURL:u];",
		"NSData *f = [NSData dataWithContentsOfFile:p];",
		"let task = URLSession.shared.dataTask(with: u)",
		"// openURL in a comment",
	]))
	got = QaCode.hits("w.mm", QaCode.strip_c_comments(web), QaCode.compile(NATIVE_RULES))
	check_eq(_where(got), ["w.mm:1 WKWebView", "w.mm:2 SFSafariViewController", "w.mm:3 ASWebAuthenticationSession",
		"w.mm:4 openURL", "w.mm:5 WithContentsOfURL", "w.mm:6 WithContentsOfURL", "w.mm:8 URLSession"],
		"the web views, openURL, every ...WithContentsOfURL and URLSession count; a file read and a comment don't")
	var allowed_path: String = THIRD_PARTY_ALLOW[0][0]
	var same_line: PackedStringArray = QaCode.hits(allowed_path, web, QaCode.compile(NATIVE_RULES))
	var passed: Array = []
	for h: String in same_line:
		if _allowed(h):
			var at: String = String(_where([h])[0])
			passed.append(at.get_slice(":", at.get_slice_count(":") - 1))
	check_eq(passed, ["4 openURL"], "in the allowed file only the allowed line passes: %s" % str(passed))
	for h: String in got:
		check(not _allowed(h), "the same line in another file is not allowed: %s" % h)
	var moved: String = "[[UIApplication sharedApplication] openURL:other options:@{} completionHandler:nil];"
	check(not _allowed(QaCode.hits(allowed_path, moved, QaCode.compile(NATIVE_RULES))[0]),
		"a changed line in the allowed file fails")
	var gdip: String = "system=[\"Foundation.framework\", \"UIKit.framework\", \"Network.framework\"]"
	check_eq(QaCode.hits("x.gdip", gdip, QaCode.compile(GDIP_RULES)).size(), 1, "a linked Network.framework counts")


## A third_party hit THIRD_PARTY_ALLOW lets through: its file, only its rule, and its whole line.
static func _allowed(hit: String) -> bool:
	for entry: Array in THIRD_PARTY_ALLOW:
		if hit.begins_with(String(entry[0]) + ":") and hit.ends_with(" %s: %s" % [entry[1], entry[2]]):
			return true
	return false


func _code(path: String) -> String:
	var text: String = FileAccess.get_file_as_string(path)
	match path.get_extension():
		"gd":
			return QaCode.strip_gd_comments(text)
		"m", "mm", "h", "hh", "hpp", "c", "cc", "cpp", "swift":
			return QaCode.strip_c_comments(text)
	return text


## "path:line labels" without the code, for comparing.
static func _where(hit_lines: PackedStringArray) -> Array:
	var out: Array = []
	for h: String in hit_lines:
		out.append(h.get_slice(": ", 0))
	return out
