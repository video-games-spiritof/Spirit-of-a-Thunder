## Light drawn over the 3D board: beams, arcs, particles, rings, the sky and the
## cursor. Board marks are in canvas pixels, the rest in screen pixels.
class_name Marks
extends RefCounted

const T := float(World.TILE)
const INK := Color("031414")


# --- Laser beams ----------------------------------------------------------------
## The laser beams of a stage, in canvas pixels: [board end, far end, inward].
## Travel always runs across the board, never up or down: each linked port
## fires straight out from the front edge (right-front, x = W, toward +x;
## left-front, y = H, toward +y), and on a lower stage the beam from the stage
## before comes in level through the back edge (y = 0) onto the power pad.
static func beams(world: World) -> Array:
	var lift := Vector2(0, 5)
	var out := []
	for f in world.sites:
		if f.kind != World.FALL or f.progress() <= 0.0:
			continue
		var edge: Vector2
		var dir: Vector2
		if f.x + f.w == World.W:
			edge = Vector2(World.W * T, (f.y + f.h / 2.0) * T)
			dir = Vector2(1, 0)
		else:
			edge = Vector2((f.x + f.w / 2.0) * T, World.H * T)
			dir = Vector2(0, 1)
		out.append([Gfx.iso(edge) - lift, Gfx.iso(edge + dir * 900.0 * minf(f.progress(), 1.0)) - lift, false])
	if world.source == World.Source.POOL:
		var pad := Vector2(World.cx(world.spring) * T + 8.0, World.cy(world.spring) * T + 8.0)
		out.append([Gfx.iso(pad) - lift, Gfx.iso(pad - Vector2(0, 900)) - lift, true])
	return out


## A laser beam in screen pixels, from its board end `a` out to `b` (`scale`:
## screen pixels per canvas pixel): a white-hot core in a gold glow, fading
## toward `b`, with pulses racing out along it (or in toward the board, when `inward`).
static func draw_beam(ci: CanvasItem, a: Vector2, b: Vector2, time: float, inward: bool, scale: float) -> void:
	var d := b - a
	var steps := ceili(maxf(d.length(), 1.0) / (4.0 * scale))
	var flicker := 0.85 + 0.15 * sin(time * 37.0)
	for k in steps:
		var u0 := float(k) / steps
		var p0 := a + d * u0
		var p1 := a + d * (float(k + 1) / steps)
		var fall := (1.0 - u0) * flicker
		ci.draw_line(p0, p1, Color(0.91, 0.71, 0.19, 0.18 * fall), 7.0 * scale)
		ci.draw_line(p0, p1, Color(0.96, 0.84, 0.36, 0.75 * fall), 3.0 * scale)
		ci.draw_line(p0, p1, Color(1.0, 1.0, 0.95, fall), scale)
	# Pulses racing along the beam.
	for k in 3:
		var u := pow(fmod(time * 2.5 + k / 3.0, 1.0), 0.8)
		if inward:
			u = 1.0 - u
		ci.draw_circle(a + d * u, 2.0 * scale, Color(0.66, 0.97, 1.0, 0.9 * (1.0 - u)))
	# The glow where it meets the board.
	ci.draw_circle(a, 3.0 * scale, Color(1.0, 0.97, 0.85, 0.6 * flicker))


# --- Over the board ---------------------------------------------------------------
static func draw(ci: CanvasItem, stage: Valley.Stage, time: float, show_exits: bool) -> void:
	var world := stage.world
	var accent := Parts.accent(world.biome)
	for s in world.sites:
		if s.kind == World.OLD_TREE and s.progress() > 0.85:
			_arcs(ci, Gfx.iso(s.center() * T) - Vector2(0, 2.36 * 9.8), time, accent)

	for p in stage.fx.particles:
		var a: float = 1.0 - p.life / p.max_life
		var q := Gfx.iso(Vector2(p.x, p.y))
		match p.kind:
			Effects.P.JET:
				q.y -= p.height() + 3.0
				ci.draw_line(q, q + Vector2(0, 1.8), Color(1.0, 0.95, 0.77, 0.95), 0.7)
			Effects.P.RIPPLE:
				var r: float = 1.0 + p.life / p.max_life * 4.0
				Gfx.ellipse_lines(ci, q.x, q.y, r, r * 0.5, Color(1.0, 0.95, 0.77, a * 0.5))
			Effects.P.SPARK: _spark(ci, q, 1.0, Color(accent if p.variant == 0 else Parts.WHITE, minf(a, 0.9)))
			Effects.P.SPARKLE: _spark(ci, q, 0.4 + 1.2 * a, Color(1.0, 0.92, 0.55, a))
			Effects.P.BUBBLE: _spark(ci, q, 0.7, Color(1.0, 0.93, 0.70, a * 0.9))
			Effects.P.DUST: _spark(ci, q, 1.1, Color(accent.lerp(Color.WHITE, 0.4), a * 0.7))

	# A soft line along the traces where a new branch can start.
	var pulse := 0.5 + 0.5 * sin(time * 1.6)
	if show_exits:
		for e in stage.river.exits(world):
			var c := Vector2(World.cx(e[0]) + 0.5, World.cy(e[0]) + 0.5)
			var m := Vector2(World.cx(e[1]) + 0.5, World.cy(e[1]) + 0.5)
			var side := (m - c).orthogonal() * 0.5
			var a := Gfx.iso(((c + m) / 2.0 - side) * T)
			var b := Gfx.iso(((c + m) / 2.0 + side) * T)
			ci.draw_line(a, b, Color(1, 1, 1, 0.07 + 0.08 * pulse), 2.8, true)
			ci.draw_line(a, b, Color(1, 1, 1, 0.35 + 0.3 * pulse), 0.7, true)
	_rings(ci, world, time)


static func _spark(ci: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([p - Vector2(0, r), p + Vector2(r * 0.7, 0), p + Vector2(0, r), p - Vector2(r * 0.7, 0)]), col)


## Plasma crackling around the top of the Tesla coil.
static func _arcs(ci: CanvasItem, o: Vector2, time: float, accent: Color) -> void:
	var beat := int(time * 9.0)
	for i in 6:
		var dir := TAU * i / 6.0 + Rng.hashf(beat, i, 5) * 0.8
		var pts := PackedVector2Array([o])
		for j in range(1, 7):
			var u := j / 6.0
			var p := o + Vector2(cos(dir) * 13.0 * u, sin(dir) * 6.0 * u - 6.0 * sin(u * 2.4))
			pts.append(p + Vector2(Rng.hashf(beat + j, i, 6) - 0.5, Rng.hashf(beat + j, i, 7) - 0.5) * 3.2)
		ci.draw_polyline(pts, Color(accent, 0.3), 1.8, true)
		ci.draw_polyline(pts, Color(Parts.WHITE, 0.9), 0.6, true)


## Rings over places: white while asleep, gold as they fill. Transistors carry
## their number: white when it's their turn, red while locked, gold when held.
static func _rings(ci: CanvasItem, world: World, time: float) -> void:
	for s in world.sites:
		if s.kind == World.FALL:
			continue
		var q := Gfx.iso(s.center() * T)
		var lift := 17.0
		var r := 6.5
		match s.kind:
			World.OLD_TREE: lift = 40.0
			World.GROVE: lift = 25.0
			World.MARSH: lift = 23.0
			World.TEMPLE: lift = 25.0; r = 11.0
			World.SHRINE: lift = 34.0; r = 7.0
		var num := World.puzzle_num(s.kind)
		if num > 0:
			lift = 27.0
			r = 10.0
		q.y -= lift
		var glow := 0.75 + 0.25 * sin(time * 1.8 + q.x * 0.05)
		if s.state == World.ALIVE:
			if s.t < 1.6:
				var f: float = s.t / 1.6
				ci.draw_arc(q, r + f * 8.0, 0, TAU, 48, Color(Icons.GOLD, 1.0 - f), 1.4 * (1.0 - f) + 0.4, true)
				if num > 0:
					Icons.numeral(ci, num, q, Color(Icons.GOLD, 1.0 - f))
			continue
		if s.state == World.DORMANT and (s.kind == World.SHRINE or (s.kind == World.TIGRIS and not world.tigris_open)):
			# Waiting for the puzzle or the rest of the valley: a faint ring.
			ci.draw_arc(q, r, 0, TAU, 48, Color(1, 1, 1, 0.32 * glow), 1.1, true)
			continue
		var col := Color(1, 1, 1, glow if s.state == World.DORMANT else 0.3)
		if num > 0:
			if s.state == World.HELD:
				col = Icons.GOLD
			elif not world.puzzle_ready(num):
				col = Color(Icons.RED, 0.65 + 0.3 * glow)
			ci.draw_circle(q, r, Color(INK, 0.8), true, -1.0, true)
			Icons.numeral(ci, num, q, Color(col, 1.0))
		ci.draw_arc(q, r, 0, TAU, 48, Color(INK, 0.75), 3.2, true)
		ci.draw_arc(q, r, 0, TAU, 48, Color(col, col.a * 0.25), 2.8, true)
		ci.draw_arc(q, r, 0, TAU, 48, col, 1.3, true)
		if s.state == World.FILLING:
			ci.draw_arc(q, r, -PI / 2.0, -PI / 2.0 + TAU * s.progress(), 48, Icons.GOLD, 1.9, true)


# --- Around it ----------------------------------------------------------------------
## The dark around the board: a faint tint of the region, scan lines, and a slow sweep.
static func draw_sky(ci: CanvasItem, scr: Vector2, time: float, accent: Color) -> void:
	var top := accent * 0.025
	var bottom := accent * 0.17
	top.a = 1.0
	bottom.a = 1.0
	ci.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(scr.x, 0), scr, Vector2(0, scr.y)]), PackedColorArray([top, top, bottom, bottom]))
	var step := maxf(roundf(scr.y / 180.0), 3.0)
	var lines := PackedVector2Array()
	var y := step
	while y < scr.y:
		lines.append(Vector2(0, y))
		lines.append(Vector2(scr.x, y))
		y += step
	ci.draw_multiline(lines, Color(accent, 0.045), 1.0)
	var sweep := fmod(time * 0.05, 1.3) * scr.y
	var clear := Color(accent, 0.0)
	var soft := Color(accent, 0.05)
	var h := scr.y * 0.16
	for d in [-h, h]:
		ci.draw_polygon(PackedVector2Array([Vector2(0, sweep + d), Vector2(scr.x, sweep + d), Vector2(scr.x, sweep), Vector2(0, sweep)]), PackedColorArray([clear, clear, soft, soft]))


## The spirit: a spark of current following the cursor.
static func draw_wisp(ci: CanvasItem, at: Vector2, s: float, time: float) -> void:
	var r := 1.0 + sin(time * 4.0) * 0.5
	ci.draw_circle(at, (5.5 + r) * s, Color(1.0, 0.8, 0.25, 0.12), true, -1.0, true)
	ci.draw_circle(at, (3.0 + r * 0.4) * s, Color(1.0, 0.86, 0.4, 0.35), true, -1.0, true)
	ci.draw_circle(at, 1.4 * s, Color.WHITE, true, -1.0, true)
