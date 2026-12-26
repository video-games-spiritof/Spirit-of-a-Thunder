## HUD icons and signs, drawn as glowing outlines so they stay sharp at any size.
class_name Icons
extends RefCounted

const INK := Color("031414")
const PAPER := Color("eafff6")
const GOLD := Color("ffcf3f")
const RED := Color("ff4a4a")


static func _shape(ci: CanvasItem, at: Vector2, s: float, pts: Array, col: Color, fill := 0.3) -> void:
	var out := PackedVector2Array()
	for p in pts:
		out.append(at + Vector2(p[0], p[1]) * s)
	ci.draw_colored_polygon(out, Color(col, col.a * fill))
	out.append(out[0])
	ci.draw_polyline(out, col, maxf(s * 0.07, 1.0), true)


## Draw icon `name` centred at `at`, about `s` wide.
static func draw(ci: CanvasItem, name: String, at: Vector2, s: float, col: Color, lit := true) -> void:
	var fill := 0.55 if lit else 0.08
	match name:
		"Bolt":
			_shape(ci, at, s, [[0.12, -0.5], [-0.32, 0.08], [-0.02, 0.08], [-0.14, 0.5], [0.32, -0.12], [0.02, -0.12]], col, fill)
		"Led":
			_shape(ci, at, s, [[-0.26, 0.12], [-0.26, -0.18], [-0.12, -0.42], [0.12, -0.42], [0.26, -0.18], [0.26, 0.12]], col, fill)
			for x in [-0.12, 0.12]:
				ci.draw_line(at + Vector2(x, 0.12) * s, at + Vector2(x, 0.46) * s, col, maxf(s * 0.07, 1.0), true)
		"Home":
			_shape(ci, at, s, [[-0.46, -0.24], [-0.16, -0.38], [-0.16, 0.26], [-0.46, 0.4]], col, 0.12)
			_shape(ci, at, s, [[-0.16, -0.38], [0.16, -0.24], [0.16, 0.4], [-0.16, 0.26]], col, 0.28)
			_shape(ci, at, s, [[0.16, -0.24], [0.46, -0.38], [0.46, 0.26], [0.16, 0.4]], col, 0.12)
		"Undo":
			ci.draw_arc(at + Vector2(0.04, 0.08) * s, s * 0.3, -PI * 0.75, PI * 0.6, 24, col, s * 0.09, true)
			_shape(ci, at, s, [[-0.46, -0.1], [-0.08, -0.4], [-0.04, 0.02]], col, 0.8)


## The Ethernet sign over a port: a socket whose eight pins light up from left to right.
static func ethernet(ci: CanvasItem, cx: float, top: float, progress: float, time: float, accent: Color) -> void:
	var glow := 0.5 + 0.5 * sin(time * 2.0)
	var c := Vector2(cx, top + 5.0)
	_shape(ci, c, 1.0, [[-8, -9], [8, -9], [10, -7], [10, 7], [8, 9], [-8, 9], [-10, 7], [-10, -7]], Color(accent * 0.06, 0.92), 1.0)
	var rim := PackedVector2Array()
	for p in [[-8, -9], [8, -9], [10, -7], [10, 7], [8, 9], [-8, 9], [-10, 7], [-10, -7], [-8, -9]]:
		rim.append(c + Vector2(p[0], p[1]))
	ci.draw_polyline(rim, Color(accent, 0.55 + 0.45 * glow), 0.8, true)
	var socket := PackedVector2Array()
	for p in [[-6, -5], [6, -5], [6, 2.5], [3, 2.5], [3, 5.5], [-3, 5.5], [-3, 2.5], [-6, 2.5], [-6, -5]]:
		socket.append(c + Vector2(p[0], p[1]))
	ci.draw_polyline(socket, PAPER, 0.8, true)
	var lit := floori(progress * 8.0 + 0.001)
	for k in 8:
		var x := c.x - 4.55 + k * 1.3
		ci.draw_line(Vector2(x, c.y - 3.6), Vector2(x, c.y - 0.8), GOLD if k < lit else Color(accent, 0.45), 0.75, true)


## A roman numeral (I to IV) centred at `c`.
static func numeral(ci: CanvasItem, n: int, c: Vector2, col: Color) -> void:
	var h := 4.2
	var x := -(minf(n, 3) - 1.0) * 1.8 if n < 4 else -2.8
	for k in (n if n < 4 else 1):
		var p := c + Vector2(x + k * 3.6, 0)
		ci.draw_line(p - Vector2(0, h), p + Vector2(0, h), col, 1.5, true)
		for s in [-1.0, 1.0]:
			ci.draw_line(p + Vector2(-1.4, h * s), p + Vector2(1.4, h * s), col, 1.0, true)
	if n == 4:
		ci.draw_polyline(PackedVector2Array([c + Vector2(-0.6, -h), c + Vector2(2.0, h), c + Vector2(4.6, -h)]), col, 1.4, true)
