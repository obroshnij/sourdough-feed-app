extends SliceCase
## AC-17.5, the link between the chip and the camera. T2's `t2/p4_final_rows` proves each camera move once World
## is told a target (the spoon at "top", the 40° orbit at "development"). T3's inspect sheet sends
## Bus.camera_focus_requested(readout.camera_target). This closes the gap between them: every chip, through
## Session.apply(InspectAction), yields the target T2's moves are built for, and each is a real close-up pose,
## never the home fallback.

const EXPECTED: Dictionary[StringName, StringName] = {
	&"height": &"height", &"bubbles": &"bubbles", &"surface": &"surface", &"consistency": &"top",
	&"development": &"development",
}


func test_ac_17_5_each_inspect_chip_asks_for_its_own_camera_move() -> void:
	if not (ready_for_integration() and require(&"p4_contracts")):
		return
	var h: SliceHarness = mature_phone("inspect_targets", 5)
	var rig := OrbitCamera.new()
	var home: OrbitCamera.Pose = rig.home_pose()
	for kind: StringName in SimConstants.INSPECT_KINDS:
		var r: ActionResult = h.apply(InspectAction.new(kind))
		var look: InspectionReadout = r.readout as InspectionReadout
		if not check(r.ok and look != null, "%s: inspect applies" % kind):
			continue
		check_eq(look.camera_target, EXPECTED.get(kind, &"?"), "%s: the camera target" % kind)
		var pose: OrbitCamera.Pose = rig.focus_pose(look.camera_target)
		var same: bool = is_equal_approx(pose.yaw, home.yaw) and is_equal_approx(pose.pitch, home.pitch) \
			and is_equal_approx(pose.zoom, home.zoom) and pose.target.is_equal_approx(home.target)
		check(not same, "%s: %s is a close-up pose, not the home fallback" % [kind, look.camera_target])
	rig.free()
