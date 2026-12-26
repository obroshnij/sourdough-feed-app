extends RefCounted
## Planted for LINT-COLOR: literals on lines 8, 9, 10 and 11. Color(1, 0, 0) and #2f193b in a comment don't count.

var ok_type: Color


static func tints() -> Array[Color]:
	var a: Color = Color(0.34, 0.18, 0.45)
	var b: Color = Color.WHITE
	var c: Color = Color8(146, 201, 214)
	var d: Color = Color.html("#572e72")
	return [a, b, c, d]
