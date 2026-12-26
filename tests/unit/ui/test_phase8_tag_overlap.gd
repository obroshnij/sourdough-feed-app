extends SliceUiCase
## QA-P8-14 (S3): a button pour's tag must never sit over a bag's name tag, and neither may the 3D tap's tooltip
## (ux §26.10: "Tags never overlap each other or the live plate"). The counter opens with b_feed's prop layout
## scaled to the screen (WorldView.prop_rect is faked, as in test_phase8_bag_tags.gd). A finger holds the real
## Water or Flour button (a screen touch: headless, a pushed mouse click never presses a Button, QA-P8-12), the
## view's lid answer is played on the Bus, and the flow runs on a scripted clock. Each case first shows it is real:
## placed the old way (the plate the only keep-out), some name sits under the tag. Checked on the SE 3 and the
## 17 Pro Max (D-109). Owner: T3b.

const SE: String = "iphone_se_375x667"
const MAX: String = "iphone_17_pro_max_440x956"
const BagTagsCase := preload("res://tests/unit/ui/test_phase8_bag_tags.gd")

## The scripted clock the flow and its hold read (ms).
var _ms: int = 0
## The props' screen rects the fake prop_rect reads; a test moves one to play the view lifting it.
var _rects: Dictionary[StringName, Rect2] = {}


func _bus() -> Node:
	return tree.root.get_node(^"Bus")


func _flow() -> HandFeedFlow:
	return ui.hand_feed_flow()


## b_feed's layout scaled from 390 x 844 to the screen, as test_phase8_bag_tags.gd's fit check does.
static func _scaled(w: float, h: float) -> Dictionary[StringName, Rect2]:
	var out: Dictionary[StringName, Rect2] = {}
	var src: Dictionary[StringName, Rect2] = BagTagsCase.b_feed_rects()
	for id: StringName in src:
		var s: Rect2 = src[id]
		out[id] = Rect2(s.position.x * w / 390.0, s.position.y * h / 844.0, s.size.x * w / 390.0, s.size.y * h / 844.0)
	return out


## A rect from b_feed's 390 x 844 pt, scaled to the screen.
static func _at(r: Rect2, w: float, h: float) -> Rect2:
	return Rect2(r.position.x * w / 390.0, r.position.y * h / 844.0, r.size.x * w / 390.0, r.size.y * h / 844.0)


func _open(device: String, w: float, h: float) -> CounterControls:
	await boot("active", device)
	_ms = 1000
	_flow().now_ms = func() -> int: return _ms
	_rects = _scaled(w, h)
	ui.lid_state = &"on"
	await tap_action(&"feed")
	# UiRoot hands the counter WorldView.prop_rect at open (null in this harness); b_feed's layout stands in.
	ui.counter.prop_rect = func(id: StringName) -> Rect2: return _rects.get(id, Rect2())
	await H.settle(tree, 3)
	check_eq(ui.counter.bag_tags.shown_rects().size(), 5, "%s: all five names show on entry" % device)
	return ui.counter


func _advance(ms: int) -> void:
	_ms += ms
	_flow().tick()


## A finger on `c`'s center goes down or up (InputEventScreenTouch, QA-P8-12).
func _finger(c: Control, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = c.get_global_rect().get_center()
	e.pressed = down
	tree.root.push_input(e)
	await tree.process_frame


## Holds a counter button with a finger: the lid-off assist runs first and the view answers it, then 1.5 s of pour.
func _hold(c: CounterControls, button: StringName) -> void:
	var b: CounterBarButton = c.bar.button(button)
	check(b.is_visible_in_tree() and not b.dimmed, "%s takes the finger" % button)
	await _finger(b, true)
	check(_flow().hold.held, "the finger pressed %s (the flow holds it)" % button)
	check(heard(&"lid_requested").has(true), "with the lid on, the lid-off assist runs first")
	_bus().emit_signal(&"lid_changed", &"off", &"assist")
	for i: int in 30:
		_advance(50)
	await H.settle(tree, 2)


## The tag is up, and no shown name lies under it. The rects are global: what the screen shows.
func _check_clear(c: CounterControls, tag: PropTag, what: String) -> void:
	check(tag.visible and tag.get_global_rect().has_area(), "%s: the tag shows" % what)
	var t: Rect2 = tag.get_global_rect()
	for id: StringName in BagTags.PROPS:
		var name_tag: PanelContainer = c.bag_tags.tags[id]
		if name_tag.is_visible_in_tree():
			var r: Rect2 = name_tag.get_global_rect()
			check(not r.intersects(t), "%s: %s's name %s clear of the tag %s" % [what, id, r, t])


## The case is real: placed the old way (the plate the only keep-out), the names under the tag. Then placed again
## the counter's way, so the check after it sees the live placement.
func _old_hits(c: CounterControls, tag: PropTag) -> Array[StringName]:
	var t: Rect2 = tag.get_global_rect()
	c.bag_tags.place(c.free_region(), [c.plate.get_rect()] as Array[Rect2], c.box.position)
	var out: Array[StringName] = []
	for id: StringName in BagTags.PROPS:
		var name_tag: PanelContainer = c.bag_tags.tags[id]
		if name_tag.visible and name_tag.get_global_rect().intersects(t):
			out.append(id)
	c.place_bag_tags()
	return out


# ------------------------------------------------------------------ water: the jug at rest, then lifted
func _water(device: String, w: float, h: float) -> void:
	var c: CounterControls = await _open(device, w, h)
	await _hold(c, &"water")
	check(_flow().draft.water_g > 1.0, "%s: water pours (%.1f g)" % [device, _flow().draft.water_g])
	check(c.pour_tag.label.text.begins_with(tr(&"COUNTER_BTN_WATER")), "%s: the water tag (%s)" % [device, c.pour_tag.label.text])
	check(not _old_hits(c, c.pour_tag).is_empty(), "%s: placed the old way, a name sits under the water tag" % device)
	_check_clear(c, c.pour_tag, "%s, the jug at rest" % device)
	# The view lifts the jug over the jar's mouth: its tag now sweeps over the back bags' names.
	_rects[&"jug"] = _at(Rect2(205, 285, 78, 60), w, h)
	await H.settle(tree, 2)
	var hits: Array[StringName] = _old_hits(c, c.pour_tag)
	check(hits.any(func(id: StringName) -> bool: return id != &"jug"),
		"%s: placed the old way, another prop's name sits under the lifted jug's tag (%s)" % [device, hits])
	_check_clear(c, c.pour_tag, "%s, the jug lifted" % device)
	# The finger lifts: the tag stays a moment, fades, and every name is back.
	_rects = _scaled(w, h)
	await _finger(c.bar.button(&"water"), false)
	await wait(0.3)
	check(not c.pour_tag.visible, "%s: the pour tag goes after the pour" % device)
	check_eq(c.bag_tags.shown_rects().size(), 5, "%s: all five names are back" % device)


func test_a_water_pour_tag_never_covers_a_name_on_the_se() -> void:
	await _water(SE, 375.0, 667.0)


func test_a_water_pour_tag_never_covers_a_name_on_the_pro_max() -> void:
	await _water(MAX, 440.0, 956.0)


# ------------------------------------------------------------------ flour: bread flour lifted (QA's sweep)
func _flour(device: String, w: float, h: float) -> void:
	var c: CounterControls = await _open(device, w, h)
	_flow().pick_bag(&"white_bread")
	# The view lifts bread flour toward the jar for the pour.
	_rects[&"bag_white_bread"] = _at(Rect2(215, 300, 76, 125), w, h)
	await _hold(c, &"flour")
	check(float(_flow().draft.flours_g.get(&"white_bread", 0.0)) > 1.0, "%s: bread flour pours" % device)
	check(c.pour_tag.label.text.begins_with(tr(Keys.flour(&"white_bread"))), "%s: the flour tag (%s)" % [device, c.pour_tag.label.text])
	check(not _old_hits(c, c.pour_tag).is_empty(), "%s: placed the old way, a name sits under the flour tag" % device)
	_check_clear(c, c.pour_tag, "%s, bread flour lifted" % device)
	await _finger(c.bar.button(&"flour"), false)


func test_a_flour_pour_tag_never_covers_a_name_on_the_se() -> void:
	await _flour(SE, 375.0, 667.0)


func test_a_flour_pour_tag_never_covers_a_name_on_the_pro_max() -> void:
	await _flour(MAX, 440.0, 956.0)


# ------------------------------------------------------------------ the 3D tap's tooltip (ux §25.5)
func _tooltip(device: String, w: float, h: float) -> void:
	var c: CounterControls = await _open(device, w, h)
	# Real seconds here: at the harness's 5% a tooltip lasts 75 ms, shorter than a few headless frames.
	UiMotion.time_scale = 1.0
	for target: StringName in [&"jar", &"bag_rye"] as Array[StringName]:
		_bus().emit_signal(&"feed_tapped", target, _rects[target].get_center())
		check(c.tip_tag.visible and c.tip_tag.label.text == c.tip_text(target), "%s: %s's tooltip shows" % [device, target])
		check(not _old_hits(c, c.tip_tag).is_empty(), "%s: placed the old way, a name sits under %s's tooltip" % [device, target])
		_check_clear(c, c.tip_tag, "%s, %s's tooltip, at once" % [device, target])
		await H.settle(tree, 2)
		_check_clear(c, c.tip_tag, "%s, %s's tooltip, frames later" % [device, target])
	await wait(CounterControls.TOOLTIP_S + PropTag.OUT_S + 0.3)
	check(not c.tip_tag.visible, "%s: the tooltip goes after %.1f s" % [device, CounterControls.TOOLTIP_S])
	check_eq(c.bag_tags.shown_rects().size(), 5, "%s: all five names are back" % device)


func test_the_tooltip_never_covers_a_name_on_the_se() -> void:
	await _tooltip(SE, 375.0, 667.0)


func test_the_tooltip_never_covers_a_name_on_the_pro_max() -> void:
	await _tooltip(MAX, 440.0, 956.0)
