extends SliceUiCase
## Phase 9: words every player can read. The Warmth row showed the raw "{temp} °C" with the proofing box chosen, and
## the share card cut its middle stat ("1:2:2 · br…"). The row's text; every last-feed text whole on the card; and a
## sweep over the main screen, every sheet and its pages, the counter, the cards and the tour, for any text that still
## has a { or } in it. The license pages are left out: they show license texts word for word (D-074). Last, the policy's address on the Privacy page. Owner: T3b.

const SE: String = "iphone_se_375x667"
const PRO_MAX: String = "iphone_17_pro_max_440x956"
## Beside `text`: the words the choice cards, tiles, rows and bar buttons draw themselves.
const DRAWN_TEXTS: Array[StringName] = [&"title_text", &"sub_text", &"detail_text", &"_label"]

const POLICY_ADDRESS: String = "obroshnij.github.io/sourdough-feed-app"

## Texts read by the sweep so far, and the ones with a brace ("view: node 'text'").
var _read: int = 0
var _raw: PackedStringArray = []


func before_each() -> void:
	await super.before_each()
	_read = 0
	_raw.clear()


## Every place, flour and inspect kind open, as after the skip path.
func _boot_unlocked(device: String = "iphone_17e_390x844") -> void:
	await boot_new(device)
	await wait(0.3)
	ui.onboarding.finish()
	ui.flow_sheet.close()
	check(session.apply(AdoptStarterAction.new("Bramble", &"skip")).ok, "adopted on the skip path")
	await H.settle(tree, 3)


func _open(sheet_id: StringName) -> Sheet:
	ui.open_sheet(sheet_id)
	await wait(0.4)
	check_eq(ui.sheets.current_id(), sheet_id, "%s opened" % sheet_id)
	return ui.sheets.sheet(sheet_id)


func _close() -> void:
	ui.sheets.close_current()
	await wait(0.4)


func _drop() -> void:
	ui.get_parent().queue_free()
	ui = null
	session.queue_free()
	session = null
	await tree.process_frame


# ------------------------------------------------------------------ the Warmth row
func test_the_warmth_row_shows_the_proofing_boxs_temperature() -> void:
	await _boot_unlocked()
	var place: PlaceSheet = await _open(&"environment") as PlaceSheet
	place.choose(&"proofing_box")
	await H.settle(tree)
	check(place.dial.is_visible_in_tree(), "the Warmth row shows with the proofing box chosen")
	var expect: String = tr(&"PLACE_TEMP_C").format({"temp": str(place.dial.value)})
	check_eq(place.dial.value_label.text, expect, "the dial shows its temperature")
	check_eq(place.cards[&"proofing_box"].detail_text, expect, "the same as the place's card")
	place.dial.step(-1)
	expect = tr(&"PLACE_TEMP_C").format({"temp": str(place.dial.value)})
	check_eq(place.dial.value_label.text, expect, "and follows a step")
	check_eq(place.dial.value_label.text.count("{"), 0, "no placeholder left (%s)" % place.dial.value_label.text)


# ------------------------------------------------------------------ the share card's stats
## The widest ratio texts a feed can end with: everyday ones, both parts "<0.1", and a jar scraped and filled again
## and again, where the keep reaches the sim's KEPT_MIN_G floor. Each comes from a real JarDraft's action.
func _long_ratios() -> PackedStringArray:
	var out := PackedStringArray(["1:2:2"])
	for amounts: Vector2 in [Vector2(0.5, 0.5), Vector2(9.9, 9.9), Vector2(0.04, 0.04)] as Array[Vector2]:
		var d: JarDraft = _draft()
		d.pour_flour(d.kept_g * amounts.x)
		d.pour_water(d.kept_g * amounts.y)
		out.append(d.to_action().ratio_text_free())
	var scraped: JarDraft = _draft()
	for i: int in 5:
		scraped.pour_out(SimConstants.BRIM_G)
		scraped.pour_flour(scraped.room_g() * 0.5)
		scraped.pour_water(SimConstants.BRIM_G)
		out.append(scraped.to_action().ratio_text_free())
	return out


func _draft() -> JarDraft:
	var d := JarDraft.new()
	d.jar_g = 30.0
	d.kept_g = 30.0
	d.lid_off = true
	return d


func test_the_long_ratios_are_the_longest_a_feed_can_end_with() -> void:
	var texts: PackedStringArray = _long_ratios()
	check(texts.has("1:0.5:0.5") and texts.has("1:9.9:9.9") and texts.has("1:<0.1:<0.1"), "the everyday ones (%s)" % texts)
	var longest: int = 0
	for t: String in texts:
		longest = maxi(longest, t.length())
	# Flour and water share BRIM_G over a keep of at least KEPT_MIN_G, so the two parts add up to this at most.
	var most: int = roundi(SimConstants.BRIM_G / SimConstants.KEPT_MIN_G)
	check_eq(longest, "1::".length() + 2 * str(roundi(most * 0.5)).length(), "the longest has both parts at 6 digits")


func test_every_last_feed_text_is_whole_on_the_card_at_375_and_440() -> void:
	for device: String in [SE, PRO_MAX]:
		await boot("at_peak", device)
		session.share_cache_dir_override = "%s/share_cache_%d/share" % [TMP, Time.get_ticks_usec()]
		check(ui.open_share(), "%s: the preview opens" % device)
		await wait(0.45)
		var view: ShareCardView = ui.share_sheet.card_view
		var c: ShareCardData = ui.share_sheet.card
		c.best_rise = SimConstants.RISE_MAX
		c.location = &"proofing_box"
		c.temperature_c = 30.0
		var smallest: int = ShareCardView.VALUE_PT
		for ratio: String in _long_ratios():
			for flours: Array[StringName] in [[&"white_bread"], [&"whole_wheat"], [&"rye"], [&"spelt"],
					[&"white_bread", &"rye"]] as Array[Array]:
				c.last_ratio_text = ratio
				c.last_flours.assign(flours)
				view.show_card(c, null)
				await tree.process_frame
				await tree.process_frame
				smallest = mini(smallest, _check_tiles(view, ShareCardView.tile_texts(c), "%s %s %s" % [device, ratio, flours]))
		check(smallest > ShareCardView.VALUE_MIN_PT, "even the longest keeps off the smallest size (%d pt)" % smallest)
		await _drop()


## All three tiles whole, on one size, inside the panel. Returns that size.
func _check_tiles(view: ShareCardView, rows: Array[PackedStringArray], tag: String) -> int:
	var sizes: Array[int] = []
	var i: int = 0
	var inside: Rect2 = view.panel.get_global_rect().grow(-float(ShareCardView.PANEL_EDGE))
	for child: Node in view.tiles.get_children():
		var tile: VBoxContainer = child as VBoxContainer
		if tile == null:
			continue
		for part: int in 2:
			var l: Label = tile.get_child(part) as Label
			var pt: int = l.get_theme_font_size(&"font_size")
			var w: float = l.get_theme_font(&"font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
			check_eq(l.text, rows[i][part], "%s: tile %d says it all" % [tag, i])
			check(w <= l.size.x, "%s: '%s' is whole (%.1f pt of text in %.1f)" % [tag, l.text, w, l.size.x])
			check(inside.encloses(l.get_global_rect()), "%s: '%s' stays in the panel" % [tag, l.text])
			if part == 0:
				sizes.append(pt)
		i += 1
	check_eq(i, 3, "%s: three tiles" % tag)
	check(sizes.count(sizes[0]) == sizes.size(), "%s: one size for all the values (%s)" % [tag, sizes])
	return sizes[0]


func test_an_everyday_card_keeps_its_full_size() -> void:
	await boot("at_peak")
	var view: ShareCardView = ui.share_sheet.card_view
	var c: ShareCardData = session.share_card()
	c.best_rise = 2.4
	c.last_ratio_text = "1:2:2"
	c.last_flours.assign([&"white_bread"])
	view.show_card(c, null)
	await tree.process_frame
	await tree.process_frame
	check_eq(_check_tiles(view, ShareCardView.tile_texts(c), "1:2:2 of bread flour"), ShareCardView.VALUE_PT,
		"a 1:2:2 of bread flour needs no shrinking")


# ------------------------------------------------------------------ the Privacy page's address
func test_the_policy_address_is_whole_on_the_se_at_100_and_150() -> void:
	await boot("at_peak", SE)
	var sheet: SettingsSheet = await _open(&"settings") as SettingsSheet
	sheet.open_privacy()
	await wait(0.4)
	# 100% again last: the address follows the text size while the page is open.
	for text_scale: float in [1.0, 1.5, 1.0] as Array[float]:
		var tag: String = "%d%%" % roundi(text_scale * 100.0)
		ui.set_text_scale(text_scale)
		await H.settle(tree, 4)
		var page: Control = sheet.page_node()
		var line: VBoxContainer = page.get_child(page.get_child_count() - 1) as VBoxContainer
		if not check(line != null and line.name == &"Policy", "%s: the policy line comes last" % tag):
			return
		var lead: Label = line.get_child(0) as Label
		var address: Label = line.get_node(^"Address") as Label
		check_eq(lead.text + " " + address.text, tr(&"PRIVACY_BODY_7"), "%s: the catalog's words" % tag)
		check_eq(address.text, POLICY_ADDRESS, "%s: the address alone on its line" % tag)
		var pt: int = address.get_theme_font_size(&"font_size")
		var w: float = address.get_theme_font(&"font").get_string_size(address.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
		check(w <= address.size.x, "%s: whole (%.1f pt of text in %.1f, at %d pt)" % [tag, w, address.size.x, pt])
		check_eq(address.get_line_count(), 1, "%s: on one line" % tag)
		check(pt >= TypeScale.size(TypeScale.Role.BODY, 1.0), "%s: never smaller than the 100%% text (%d pt)" % [tag, pt])
		sheet.scroll.scroll_vertical = 100000
		await H.settle(tree, 2)
		check(sheet.scroll.get_global_rect().grow(0.5).encloses(address.get_global_rect()),
			"%s: scrolls fully into view (%s in %s)" % [tag, address.get_global_rect(), sheet.scroll.get_global_rect()])


# ------------------------------------------------------------------ no placeholder on any screen
func _sweep(view: String) -> void:
	await H.settle(tree, 2)
	var before: int = _read
	for n: Node in ui.find_children("*", "Control", true, false):
		var c: Control = n as Control
		if not c.is_visible_in_tree():
			continue
		for prop: StringName in [&"text"] + DRAWN_TEXTS:
			var v: Variant = c.get(prop)
			if not v is String or String(v).is_empty():
				continue
			_read += 1
			var text: String = v
			if text.contains("{") or text.contains("}"):
				_raw.append("%s: %s '%s'" % [view, ui.get_path_to(c), text])
	check(_read > before, "%s: some text was read" % view)


func _check_no_raw(what: String) -> void:
	check(_raw.is_empty(), "%s: no { or } in %d texts%s" % [what, _read, "" if _raw.is_empty() else ". Raw: " + "; ".join(_raw)])


func test_no_placeholder_on_the_main_screen_or_the_share_card_in_any_state() -> void:
	for f: String in DirAccess.get_files_at(FIXTURES):
		if f.get_extension() != "json":
			continue
		await boot(f.get_basename())
		await _sweep("main " + f.get_basename())
		if ui.open_share():
			await wait(0.4)
			var sheet: ShareSheet = ui.share_sheet
			sheet.card.last_ratio_text = "1:2:2"
			sheet.card.last_flours.assign([&"rye"])
			sheet.card_view.show_card(sheet.card, null)
			await _sweep("share " + f.get_basename())
			await _close()
		ui.show_empty_card()
		await _sweep("empty jar card " + f.get_basename())
		await _drop()
	_check_no_raw("the main screen and the share card")


func test_no_placeholder_in_any_sheet() -> void:
	await _boot_unlocked()
	check(session.apply(session.last_feed_action()).ok, "a feed, so the journal and the card have lines")
	await _sweep("main")
	var place: PlaceSheet = await _open(&"environment") as PlaceSheet
	for p: StringName in place.cards:
		check(place.cards[p].visible, "%s is open" % p)
		place.choose(p)
		await _sweep("place, " + p)
	await _close()
	var inspect: InspectSheet = await _open(&"inspect") as InspectSheet
	await _sweep("inspect")
	for k: StringName in SimConstants.INSPECT_KINDS:
		inspect.show_kind(k)
		await wait(0.1)
		check_eq(inspect.current_kind, k, "looked at %s" % k)
		await _sweep("inspect, " + k)
		inspect.show_grid()
	await _close()
	var journal: JournalSheet = await _open(&"journal") as JournalSheet
	await _sweep("journal")
	journal.show_rename()
	await _sweep("rename")
	await _close()
	var settings: SettingsSheet = await _open(&"settings") as SettingsSheet
	session.set_share_reminder(true)
	await _sweep("settings")
	settings.open_share_time()
	await wait(0.2)
	await _sweep("settings, the reminder time")
	for open_page: Callable in [settings.open_privacy, settings.open_credits, settings.open_parts, settings.open_start_over,
			settings.open_erase] as Array[Callable]:
		settings.go_root()
		await wait(0.2)
		open_page.call()
		await wait(0.4)
		await _sweep("settings, " + open_page.get_method())
	await _close()
	await _open(&"share")
	await _sweep("share")
	await _close()
	await tap_action(&"smell")
	check(ui.card.is_shown(), "the smell card shows")
	await _sweep("smell")
	check_eq(ui.open_counter(), &"", "the counter opens")
	tree.root.get_node(^"Bus").emit_signal(&"lid_changed", &"off", &"player")
	for s: Dictionary in ui.hand_feed_flow().draft.assist_ops():
		ui.hand_feed_flow().land(s)
	await _sweep("counter")
	_check_no_raw("every sheet")


func test_no_placeholder_on_the_tour_or_the_flow_pages() -> void:
	await boot_new()
	await wait(0.4)
	var flow: FlowSheet = ui.flow_sheet
	flow.handoff_window = &"WINDOW_THIS_EVENING"
	for page: StringName in [&"note", &"naming", &"timelapse", &"handoff"] as Array[StringName]:
		flow.reshow(page)
		await _sweep("tour, " + page)
	await _drop()
	await boot("moldy")
	await wait(0.4)
	flow = ui.flow_sheet
	for id: StringName in [&"mold_found", &"warning_signs"] as Array[StringName]:
		flow.show_event(event(id, &"attention", 9000))
		await _sweep("event, " + id)
	for page: StringName in [&"confirm", &"memorial", &"restart", &"naming"] as Array[StringName]:
		flow.reshow(page)
		await _sweep("flow, " + page)
	_check_no_raw("the tour and the flow pages")
