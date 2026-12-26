extends SliceUiCase
## Phase 8 bag names (ux §26.10, b_feed, D-128): a tag on each flour bag and on the jug with the prop's icon and name,
## placed from WorldView.prop_rect (faked here with b_feed's layout), above the prop or below it when above covers
## more of another prop, never over another tag or the live plate, inside the free region, not a button, and shown
## and hidden with the counter's controls. Owner: T3b.

const SE: String = "iphone_se_375x667"
const MAX: String = "iphone_17_pro_max_440x956"


func _bus() -> Node:
	return tree.root.get_node(^"Bus")


## b_feed's counter, in pt on a 390 x 844 screen (the mockup is 2x): the back bags, the jug in front of rye, the
## jar on the scale, and bread flour in front of the jug.
static func b_feed_rects() -> Dictionary[StringName, Rect2]:
	return {
		&"bag_spelt": Rect2(48, 295, 58, 45), &"bag_rye": Rect2(255, 290, 66, 50),
		&"bag_whole_wheat": Rect2(30, 375, 75, 85), &"jug": Rect2(262, 365, 78, 60),
		&"bag_white_bread": Rect2(282, 422, 76, 125), &"jar": Rect2(157, 343, 76, 160),
		&"bowl": Rect2(8, 455, 112, 80), &"spoon": Rect2(165, 545, 170, 70),
	}


func _open_counter(device: String = "iphone_17e_390x844", rects: Dictionary[StringName, Rect2] = b_feed_rects()) -> CounterControls:
	await boot("active", device)
	ui.lid_state = &"on"
	await tap_action(&"feed")
	# UiRoot hands the counter WorldView.prop_rect at open (null in this harness); b_feed's layout stands in.
	ui.counter.prop_rect = func(id: StringName) -> Rect2: return rects.get(id, Rect2())
	await H.settle(tree, 3)
	return ui.counter


func test_each_bag_and_the_jug_has_its_name_and_icon() -> void:
	var c: CounterControls = await _open_counter()
	var tags: BagTags = c.bag_tags
	check(tags.get_parent() == c.box, "the tags live in the controls box")
	var shown: Dictionary[StringName, Rect2] = tags.shown_rects()
	check_eq(shown.size(), 5, "four bags and the jug")
	for id: StringName in BagTags.PROPS:
		var want: String = tr(&"COUNTER_BTN_WATER") if id == &"jug" else tr(Keys.flour(StringName(String(id).trim_prefix("bag_"))))
		check_eq(tags.labels[id].text, want, "%s's name" % id)
		var icon: TextureRect = tags.tags[id].get_node(^"Row/Icon") as TextureRect
		check(icon.texture != null and icon.visible, "%s's icon" % id)
		check(absf(icon.custom_minimum_size.x - 18.0) < 0.01, "an 18 pt icon")
		check(tags.tags[id].size.y >= 30.0 - 0.01, "%s's plate is at least 30 tall" % id)
		check_eq(tags.tags[id].mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s's tag takes no touch" % id)
	check_eq(tags.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the layer takes no touch")
	check_eq(tags.labels[&"bag_rye"].get_theme_font_size(&"font_size"), 16, "16 pt at 100%")


func test_placement_follows_b_feed() -> void:
	var c: CounterControls = await _open_counter()
	var r: Dictionary[StringName, Rect2] = b_feed_rects()
	var shown: Dictionary[StringName, Rect2] = c.bag_tags.shown_rects()
	for id: StringName in [&"bag_spelt", &"bag_rye", &"bag_whole_wheat", &"jug"] as Array[StringName]:
		check(shown[id].end.y <= r[id].position.y + 0.5, "%s's tag sits above it (%s over %s)" % [id, shown[id], r[id]])
	check(shown[&"bag_white_bread"].position.y >= r[&"bag_white_bread"].end.y - 0.5,
		"bread flour's tag sits below it, as above would cover the jug (%s)" % shown[&"bag_white_bread"])
	var ids: Array[StringName] = shown.keys()
	for i: int in ids.size():
		for j: int in range(i + 1, ids.size()):
			check(not shown[ids[i]].intersects(shown[ids[j]]), "%s and %s don't overlap" % [ids[i], ids[j]])
	var region: Rect2 = c.free_region()
	var plate: Rect2 = c.plate.get_rect()
	for id: StringName in ids:
		check(region.grow(0.5).encloses(shown[id]), "%s's tag stays in the free region" % id)
		check(not shown[id].intersects(plate), "%s's tag clears the live plate" % id)


func test_a_hidden_prop_hides_its_tag() -> void:
	var rects: Dictionary[StringName, Rect2] = b_feed_rects()
	rects.erase(&"bag_spelt")
	var c: CounterControls = await _open_counter("iphone_17e_390x844", rects)
	check(not c.bag_tags.tags[&"bag_spelt"].visible, "no prop, no tag")
	check(c.bag_tags.tags[&"bag_rye"].visible, "the others stay")


func test_crowded_tags_move_apart() -> void:
	var sz := Vector2(100, 30)
	var bounds := Rect2(0, 100, 390, 500)
	var prop := Rect2(150, 300, 80, 80)
	var placed: Array[Rect2] = [Rect2(140, 260, 120, 30)]
	var r: Rect2 = BagTags.pick_rect(prop, sz, bounds, [] as Array[Rect2], placed)
	check(r.position.y >= prop.end.y, "above is taken, so below (%s)" % r)
	placed.append(Rect2(140, 384, 120, 30))
	r = BagTags.pick_rect(prop, sz, bounds, [] as Array[Rect2], placed)
	check(r.has_area(), "pushed until clear")
	for p: Rect2 in placed:
		check(not r.intersects(p), "clear of %s (%s)" % [p, r])
	check(bounds.encloses(r), "still inside the bounds")
	var top: Rect2 = BagTags.pick_rect(Rect2(150, 90, 80, 40), sz, bounds, [] as Array[Rect2], [] as Array[Rect2])
	check(top.position.y >= bounds.position.y, "clamped into the bounds at the top")


func test_tags_hide_and_show_with_the_controls() -> void:
	var c: CounterControls = await _open_counter()
	check(c.bag_tags.is_visible_in_tree(), "shown on entry")
	_bus().emit_signal(&"feed_manual", true)
	await wait(0.4)
	check(not c.box.visible and not c.bag_tags.is_visible_in_tree(), "a manual press hides them with the controls")
	ui.hand_feed_flow().show_controls()
	await wait(0.4)
	check(c.bag_tags.is_visible_in_tree(), "back with the controls")


## b_feed's layout scaled to the screen: all five tags show, on screen and apart.
func _check_fit(device: String, w: float, h: float) -> void:
	var rects: Dictionary[StringName, Rect2] = {}
	var src: Dictionary[StringName, Rect2] = b_feed_rects()
	for id: StringName in src:
		var s: Rect2 = src[id]
		rects[id] = Rect2(s.position.x * w / 390.0, s.position.y * h / 844.0, s.size.x * w / 390.0, s.size.y * h / 844.0)
	var c: CounterControls = await _open_counter(device, rects)
	var shown: Dictionary[StringName, Rect2] = c.bag_tags.shown_rects()
	check_eq(shown.size(), 5, "%s: all five tags" % device)
	var ids: Array[StringName] = shown.keys()
	for i: int in ids.size():
		check(Rect2(Vector2.ZERO, Vector2(w, h)).encloses(shown[ids[i]]), "%s: %s on screen" % [device, ids[i]])
		for j: int in range(i + 1, ids.size()):
			check(not shown[ids[i]].intersects(shown[ids[j]]), "%s: %s and %s apart" % [device, ids[i], ids[j]])


func test_tags_fit_on_the_se() -> void:
	await _check_fit(SE, 375.0, 667.0)


func test_tags_fit_on_the_pro_max() -> void:
	await _check_fit(MAX, 440.0, 956.0)
