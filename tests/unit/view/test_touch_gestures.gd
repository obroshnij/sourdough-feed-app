extends TestCase
## Finger tracking (ux-design.md §6 and §23.2 thresholds, architecture §15.2): taps, double taps, our own
## pinch with its midpoint, the two-finger pan, cancel.

var g: TouchGestures
var taps: int = 0
var doubles: int = 0
var double_pts: Array[Vector2] = []
var pinches: Array[float] = []
var pinch_centers: Array[Vector2] = []
var pans: Array[Vector2] = []
var orbits: Array[Vector2] = []


func before_each() -> void:
	g = TouchGestures.new()
	taps = 0
	doubles = 0
	double_pts = []
	pinches = []
	pinch_centers = []
	pans = []
	orbits = []
	g.tapped.connect(func(_p: Vector2) -> void: taps += 1)
	g.double_tapped.connect(func(a: Vector2, b: Vector2) -> void:
		doubles += 1
		double_pts.append(a)
		double_pts.append(b))
	g.pinched.connect(func(s: float, c: Vector2) -> void:
		pinches.append(s)
		pinch_centers.append(c))
	g.panned.connect(func(d: Vector2) -> void: pans.append(d))
	g.orbited.connect(func(d: Vector2) -> void: orbits.append(d))


## Breaks a reference cycle: g's signals hold lambdas that capture this test, and this test holds g. Without
## it, the run ended with "6 ObjectDB instances were leaked at exit" (QA, OD-34).
func after_each() -> void:
	g = null


func test_tap_within_slop_and_time() -> void:
	g.press(0, Vector2(10, 10), 0)
	g.move(0, Vector2(16, 10), 50)
	g.release(0, Vector2(16, 10), 120)
	check_eq(taps, 1, "a 6 pt wiggle is still a tap")
	g.press(0, Vector2(10, 10), 1000)
	g.move(0, Vector2(25, 10), 1050)
	g.release(0, Vector2(25, 10), 1100)
	check_eq(taps, 1, "15 pt of travel is a drag")


func test_double_tap_window_and_distance() -> void:
	g.press(0, Vector2(100, 100), 0)
	g.release(0, Vector2(100, 100), 50)
	g.press(0, Vector2(110, 110), 300)
	g.release(0, Vector2(110, 110), 340)
	check_eq(doubles, 1, "two taps, the second press 250 ms after the first release and 14 pt away")
	check_eq(taps, 1, "the first tap pokes at once, and the second sends only double_tapped (§15.2)")
	check_eq(double_pts, [Vector2(100, 100), Vector2(110, 110)] as Array[Vector2], "both presses' positions")
	g.press(0, Vector2(100, 100), 2000)
	g.release(0, Vector2(100, 100), 2050)
	g.press(0, Vector2(140, 100), 2200)
	g.release(0, Vector2(140, 100), 2250)
	check_eq(doubles, 1, "40 pt apart is not a double tap")


func test_pinch_reports_span_ratio() -> void:
	g.press(0, Vector2(100, 100), 0)
	g.press(1, Vector2(200, 100), 0)
	g.move(1, Vector2(300, 100), 10)
	check_eq(pinches.size(), 1, "one pinch step")
	check_close(pinches[0], 2.0, 0.0, 1e-6, "span 100 to 200 pt")
	check_eq(pinch_centers[0], Vector2(200, 100), "the pinch reports the fingers' midpoint")
	check_eq(pans, [Vector2(50, 0)] as Array[Vector2], "the midpoint moved 50 pt: a pan")
	check_eq(orbits.size(), 0, "no orbit while two fingers are down")
	g.release(1, Vector2(300, 100), 20)
	g.release(0, Vector2(100, 100), 20)
	check_eq(taps, 0, "a pinch is never a tap")


func test_unclaimed_finger_is_ignored() -> void:
	g.press(0, Vector2(100, 100), 0)
	g.move(5, Vector2(300, 300), 10)
	g.release(5, Vector2(300, 300), 20)
	check(g.is_claimed(0), "the claimed finger stays")
	check_eq(g.fingers.size(), 1, "finger 5 never joined")


func test_cancel_never_taps_and_frees_every_finger() -> void:
	g.press(0, Vector2(100, 100), 0)
	g.release(0, Vector2(100, 100), 40, true)
	check_eq(taps, 0, "a canceled touch is not a tap")
	g.press(0, Vector2(100, 100), 100)
	g.press(1, Vector2(150, 100), 100)
	g.cancel_all()
	check(not g.active(), "no finger left claimed")


func test_two_fingers_moving_together_pan_without_zoom() -> void:
	g.press(0, Vector2(100, 100), 0)
	g.press(1, Vector2(200, 100), 0)
	g.move(0, Vector2(100, 130), 10)
	g.move(1, Vector2(200, 130), 10)
	check_eq(pans.size(), 2, "each finger's move pans")
	check_close(pans[0].y + pans[1].y, 30.0, 0.0, 1e-4, "the midpoint went 30 pt down in all")
	var total: float = 1.0
	for s: float in pinches:
		total *= s
	check_close(total, 1.0, 0.0, 1e-6, "the span ends where it started, so the zoom nets to 1")


func test_second_tap_too_late_or_after_a_drag_is_two_taps() -> void:
	g.press(0, Vector2(100, 100), 0)
	g.release(0, Vector2(100, 100), 50)
	g.press(0, Vector2(100, 100), 351)
	g.release(0, Vector2(100, 100), 400)
	check_eq(doubles, 0, "301 ms after the first release is too late")
	check_eq(taps, 2, "two single taps")
	g.press(0, Vector2(100, 100), 2000)
	g.release(0, Vector2(100, 100), 2050)
	g.press(0, Vector2(100, 100), 2100)
	g.move(0, Vector2(130, 100), 2150)
	g.release(0, Vector2(130, 100), 2200)
	check_eq(doubles, 0, "a tap then a drag is a tap and a drag (HOLD-04's rule)")
	g.press(0, Vector2(100, 100), 2300)
	g.release(0, Vector2(100, 100), 2340)
	check_eq(doubles, 0, "the drag broke the pair, so the next tap starts a new one")


func test_could_double_and_break_pair() -> void:
	check(not g.could_double(0), "no tap yet")
	g.press(0, Vector2(100, 100), 0)
	g.release(0, Vector2(100, 100), 50)
	check(g.could_double(300), "inside the window after a tap")
	check(not g.could_double(351), "past the window")
	g.press(0, Vector2(105, 100), 200)
	check(g.could_double(250), "a second press that is still a tap")
	g.move(0, Vector2(125, 100), 260)
	check(g.is_drag(), "past the 10 pt slop it is a drag")
	check(not g.could_double(270), "a drag can't finish a double tap")
	g.release(0, Vector2(125, 100), 280)
	g.press(0, Vector2(100, 100), 1000)
	g.release(0, Vector2(100, 100), 1040)
	g.break_pair()
	check(not g.could_double(1100), "a press a Control took breaks the pair")
	g.press(0, Vector2(100, 100), 1100)
	g.release(0, Vector2(100, 100), 1140)
	check_eq(doubles, 0, "so the next tap is a single tap")
