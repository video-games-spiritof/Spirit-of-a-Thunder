## Drawing a stage: the circuit board's edge, its top (a GPU shader fed with
## per-cell data), and y-sorted component sprites, all in iso canvas pixels.
## The laser beams are drawn over the screen (see `beams`, `draw_beam`).
class_name Render
extends RefCounted

const T := float(World.TILE)
const SHADE := Color(0.13, 0.12, 0.2, 0.28)
const CREAM := Color(1.0, 0.97, 0.88, 1.0)
const GOLD := Color(1.0, 0.9, 0.35, 1.0)
const CYAN_RING := Color(0.55, 0.97, 1.0, 1.0)

## Link bits between a cell and its neighbours (a trace crossing the border).
const LINK_N := 1
const LINK_E := 2
const LINK_S := 4
const LINK_W := 8


## Colours of each region's board: the bare board, its dark patches, and the
## neon its traces light up with once powered (accent and highlight).
static func board(biome: int) -> Dictionary:
	match biome:
		World.Biome.MARSHES: # teal board, green light
			return {"base": Color8(0x14, 0x2c, 0x31), "dark": Color8(0x10, 0x24, 0x28), "accent": Color8(0x3d, 0xf5, 0x8a), "hi": Color8(0xb8, 0xff, 0xd2)}
		World.Biome.DESERT: # purple board, magenta light
			return {"base": Color8(0x2a, 0x1c, 0x3e), "dark": Color8(0x22, 0x16, 0x33), "accent": Color8(0xff, 0x2a, 0x9d), "hi": Color8(0xff, 0xa6, 0xdc)}
		World.Biome.MOUNTAINS: # charcoal board, violet light
			return {"base": Color8(0x22, 0x22, 0x2a), "dark": Color8(0x1b, 0x1b, 0x22), "accent": Color8(0x9a, 0x5c, 0xff), "hi": Color8(0xd4, 0xbc, 0xff)}
	# Plains: navy board, cyan light.
	return {"base": Color8(0x22, 0x29, 0x4a), "dark": Color8(0x1c, 0x22, 0x3f), "accent": Color8(0x2d, 0xe2, 0xe6), "hi": Color8(0xa8, 0xf8, 0xff)}


static func _shaded(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, 1.0)


# --- Board edge ---------------------------------------------------------------
## The board's two visible edges, layered like a real PCB (solder mask, copper,
## core), with status LEDs blinking along powered stretches.
static func draw_island(ci: CanvasItem, world: World, life: Life, time: float) -> void:
	var wn := World.W
	var hn := World.H
	var seed := world.seed & 0xFFFFFFFF
	var bd := board(world.biome)
	var depth := Gfx.ISO_DEPTH * 0.5
	var segs := [] # [edge, a, b, cell, shade, k]
	for y in hn:
		var a := Vector2(wn * T, y * T)
		segs.append([1, a, a + Vector2(0, T), World.idx(wn - 1, y), 0.78, y])
	for x in wn:
		var a := Vector2(x * T, hn * T)
		segs.append([2, a, a + Vector2(T, 0), World.idx(x, hn - 1), 1.0, x])
	var layers := [
		[0.0, 0.14, bd.base],
		[0.14, 0.24, Gfx.c("l")],
		[0.24, 0.62, bd.dark.lerp(Gfx.c("u"), 0.4)],
		[0.62, 0.70, Gfx.c("n")],
		[0.70, 1.0, Gfx.c("u")],
	]
	for sg in segs:
		var edge: int = sg[0]
		var pa := Gfx.iso(sg[1])
		var pb := Gfx.iso(sg[2])
		var cell: int = sg[3]
		var k: int = sg[5]
		var powered := life.green[cell] > 0.5
		for n in layers.size():
			var col: Color = layers[n][2]
			if n == 0 and powered:
				col = bd.base.lerp(bd.accent, 0.35)
			Gfx.quad(ci, pa + Vector2(0, depth * layers[n][0]), pb + Vector2(0, depth * layers[n][0]), pb + Vector2(0, depth * layers[n][1]), pa + Vector2(0, depth * layers[n][1]), _shaded(col, sg[4]))
		# A bright rim along the top edge, and a dark line under the board.
		var rim: Color = bd.hi if powered else Color(0.75, 0.78, 0.9)
		ci.draw_line(pa, pb, Color(rim, 0.6 if powered else 0.25), 1.0)
		ci.draw_line(pa + Vector2(0, depth), pb + Vector2(0, depth), Color(0.05, 0.04, 0.1, 0.8), 1.0)
		# Status LEDs blinking along powered stretches.
		if powered and Rng.hashf(k, edge, seed + 93) < 0.35:
			var r := pa.lerp(pb, 0.5)
			var on := sin(time * 2.0 + k * 1.7) > -0.2
			Gfx.rect(ci, roundf(r.x), roundf(r.y + depth * 0.4), 1, 1, bd.hi if on else Color(bd.accent, 0.5))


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


# --- Board top ------------------------------------------------------------------
## The board's top face, drawn with the ground shader (UV 0..1 over the grid).
static func draw_ground(ci: CanvasItem) -> void:
	var wn := World.W * T
	var hn := World.H * T
	var pts := PackedVector2Array([Gfx.iso(Vector2.ZERO), Gfx.iso(Vector2(wn, 0)), Gfx.iso(Vector2(wn, hn)), Gfx.iso(Vector2(0, hn))])
	var uvs := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	ci.draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs)


## Which neighbours each cell's trace runs to, from the branches' paths.
static func stream_links(river: River) -> PackedByteArray:
	var links := PackedByteArray()
	links.resize(World.n())
	for b in river.branches:
		var prev: int = b.origin
		for c in b.cells:
			var dx := World.cx(c) - World.cx(prev)
			var dy := World.cy(c) - World.cy(prev)
			var da := 0
			var db := 0
			if dx == 1 and dy == 0: da = LINK_E; db = LINK_W
			elif dx == -1 and dy == 0: da = LINK_W; db = LINK_E
			elif dx == 0 and dy == 1: da = LINK_S; db = LINK_N
			elif dx == 0 and dy == -1: da = LINK_N; db = LINK_S
			if da != 0:
				links[prev] |= da
				links[c] |= db
			prev = c
	return links


## Feed the ground shader: per-cell power and traces, and the places' geometry.
## `img` (filtered): R power, B faint current, A trace. `link_img` (exact):
## R the trace's link bits / 15, G 1 on the power pad.
static func ground_params(mat: ShaderMaterial, img: Image, cells: ImageTexture, link_img: Image, links_tex: ImageTexture, world: World, river: River, life: Life, time: float) -> void:
	var links := stream_links(river)
	for i in World.n():
		var x := World.cx(i)
		var y := World.cy(i)
		img.set_pixel(x, y, Color(clampf(life.green[i], 0, 1), 0.0, clampf(life.meadow[i], 0, 1), float(river.water[i])))
		link_img.set_pixel(x, y, Color(links[i] / 15.0, 1.0 if i == world.spring else 0.0, 0.0, 1.0))
	cells.update(img)
	links_tex.update(link_img)
	var geom := []
	var info := []
	for s in world.sites:
		var p: float = s.progress()
		var alive := 1.0 if s.is_alive() else 0.0
		match s.kind:
			World.FALL:
				var right: bool = s.x + s.w == World.W
				if right:
					geom.append(Vector4(s.x * T + 3.0, s.y * T + 2.0, (s.x + s.w) * T - 1.0, (s.y + s.h) * T - 2.0))
				else:
					geom.append(Vector4(s.x * T + 2.0, s.y * T + 3.0, (s.x + s.w) * T - 2.0, (s.y + s.h) * T - 1.0))
				info.append(Vector4(s.kind, p, alive, 1.0 if right else 0.0))
			World.TIGRIS:
				geom.append(Vector4(s.x * T, s.y * T, (s.x + s.w) * T, (s.y + s.h) * T))
				info.append(Vector4(s.kind, p, alive, 0.0))
			_:
				var g := Effects.site_geom(s)
				geom.append(Vector4(g.position.x, g.position.y, g.size.x, g.size.y))
				info.append(Vector4(s.kind, p, alive, 0.0))
	while geom.size() < 12:
		geom.append(Vector4.ZERO)
		info.append(Vector4(-1, 0, 0, 0))
	var bd := board(world.biome)
	mat.set_shader_parameter("cells", cells)
	mat.set_shader_parameter("links", links_tex)
	mat.set_shader_parameter("grid", Vector2(World.W, World.H))
	mat.set_shader_parameter("seed", world.seed & 0x7FFFFFFF)
	mat.set_shader_parameter("board_base", bd.base)
	mat.set_shader_parameter("board_dark", bd.dark)
	mat.set_shader_parameter("accent", bd.accent)
	mat.set_shader_parameter("hi", bd.hi)
	mat.set_shader_parameter("time_s", time)
	mat.set_shader_parameter("site_count", mini(world.sites.size(), 12))
	mat.set_shader_parameter("site_geom", geom.slice(0, 12))
	mat.set_shader_parameter("site_info", info.slice(0, 12))


# --- Scene ----------------------------------------------------------------------
## One thing to draw, sorted by its foot y: [y, sprite, x, foot_y, flip, color, shadow, CPU site or -1].
static func _push(items: Array, spr: String, x: float, y: float, flip := false, col := Color.WHITE, shadow := 0.0) -> void:
	var p := Gfx.iso(Vector2(x, y))
	items.append([p.y, spr, p.x, p.y, flip, col, shadow, -1])


static func _tint(a: float) -> Color:
	return Color(1, 1, 1, a)


## Where the core stands (world pixels): down the diagonal from the site's
## centre, so it stays centred on screen and sorts in front of its plaza.
static func monument_foot(s: World.Site) -> Vector2:
	var g := Effects.site_geom(s)
	var a := s.w * T * 0.32
	return Vector2(g.position.x + a, g.position.y + a)


static func draw_scene(ci: CanvasItem, world: World, river: River, _life: Life, fx: Effects, time: float, show_exits: bool) -> void:
	var items := []

	# The power pad: a ring of screws.
	var scx := World.cx(world.spring) * T + 8.0
	var scy := World.cy(world.spring) * T + 8.0
	var ring := [[-11, 2], [11, 1], [-8, 10], [8, 11], [-12, -6], [12, -7]] if world.source == World.Source.POOL else [[-9, -5], [9, -6], [-8, 9], [8, 9]]
	for k in ring.size():
		_push(items, "LitScrew" if k % 2 == 0 else "Screw", scx + ring[k][0], scy + ring[k][1], k % 3 == 1)

	# Places.
	for s in world.sites:
		var gm := Effects.site_geom(s)
		var cx := gm.position.x
		var cy := gm.position.y
		var rx := gm.size.x
		var ry := gm.size.y
		var p: float = s.progress()
		var alive: bool = s.is_alive()
		var footy: float = (s.y + s.h) * T
		if World.is_puzzle(s.kind):
			# Down the diagonal from the centre, so the ring sits right above it.
			_push(items, "Transistor", cx + 5.0, cy + 5.0, false, Color.WHITE, 4.0)
			continue
		match s.kind:
			World.POND: # CPU socket: screws at its corners
				var spots := [[-0.95, -0.3], [0.9, 0.45], [0.2, 1.0], [-0.5, -0.95]]
				for n in spots.size():
					_push(items, "LitScrew" if alive else "Screw", cx + spots[n][0] * rx, cy + spots[n][1] * ry + 4.0, n % 2 == 0)
			World.BASIN: # power regulator: a ring of screws
				for n in 9:
					var a := n / 9.0 * TAU + 0.3
					_push(items, "LitScrew" if alive and n % 3 != 1 else "Screw", cx + cos(a) * 14.0, cy + sin(a) * 12.0 + 3.0, n % 2 == 0)
			World.GROVE: # capacitor bank: dead capacitors, then live ones
				var spots := [[-12, -6], [12, -3], [0, 12]]
				for n in 3:
					var grown := p > (n + 1.0) / 4.0
					var spr := ("Inductor" if n == 1 else "Capacitor") if grown else "DeadCap"
					_push(items, spr, cx + spots[n][0], cy + spots[n][1] + 8.0, n == 2, Color.WHITE, 6.0 if grown else 4.0)
			World.MEADOW: # LED matrix: bent pins, then LED bars
				var spots := [[-14, -10], [6, -12], [14, 2], [-6, 4], [2, 16], [-16, 14]]
				for n in spots.size():
					var grown := p > (n + 1.0) / 7.0
					_push(items, "LedBar" if grown else "BentPins", cx + spots[n][0], cy + spots[n][1] + 6.0, n % 2 == 0)
			World.OLD_TREE:
				_push(items, "Coil", cx + 1.0, footy - 2.0, false, Color.WHITE, 10.0)
			World.TIGRIS: # the main bus: header pins along its edge, lit as it fills
				var bank: float = (s.y + s.h) * T + 2.0
				var k := 0
				var x: float = s.x * T + 10.0
				while x < (s.x + s.w) * T - 6.0:
					var h := Rng.hashf(k, 3, 977)
					if h < 0.6:
						var grown: bool = p * (s.w * T) > x
						var spr := "BentPins" if not grown else ("Pins" if h < 0.25 else "TallPins")
						_push(items, spr, x, bank + h * 6.0, k % 2 == 0)
					x += 14.0 + h * 10.0
					k += 1
			World.MARSH: # memory bank: header pins around its slots
				var spots := [[-0.7, -0.5], [-0.2, -0.85], [0.5, -0.6], [0.85, 0.1], [0.35, 0.55], [-0.4, 0.45], [-0.9, 0.2], [0.05, -0.05], [0.6, 0.85], [-0.6, 0.9]]
				for n in spots.size():
					var grown := p > (n + 1.0) / (spots.size() + 1.0)
					var spr := "BentPins" if not grown else ("Pins" if n % 3 == 0 else "TallPins")
					_push(items, spr, cx + spots[n][0] * (rx + 2.0), cy + spots[n][1] * (ry + 2.0) + 4.0, n % 2 == 0)
			World.SHRINE:
				var f := monument_foot(s)
				_push(items, "Core", f.x, f.y, false, Color.WHITE, 10.0)
			World.FALL:
				# An Ethernet port at the board's edge; its LEDs blink once data flows.
				var blink := p > 0.0 and int(time * 7.0 + cx * 0.1) % 2 == 0
				var lit := blink or (alive and int(time * 3.0) % 3 != 0)
				_push(items, "EthPortLit" if lit else "EthPort", cx, footy - 2.0, false, Color.WHITE, 6.0)

	# The CPU is drawn in isometric blocks, sorted by its front corner.
	for k in world.sites.size():
		var s: World.Site = world.sites[k]
		if s.kind == World.TEMPLE:
			var front := Gfx.iso(Vector2((s.x + s.w) * T, (s.y + s.h) * T))
			items.append([front.y - 6.0, "", 0.0, 0.0, false, Color.WHITE, 0.0, k])

	items.sort_custom(func(a, b): return a[0] < b[0])
	for it in items:
		if it[6] > 0.0:
			Gfx.ellipse(ci, roundf(it[2]), roundf(it[0]) - 1.0, it[6], it[6] * 0.45, SHADE)
	# Long soft shadows: a dark silhouette cast down-right (light from the top-left).
	for it in items:
		if it[6] > 0.0:
			Gfx.foot(ci, it[1], it[2] + 3.0, it[3] + 1.0, it[4], Color(0.08, 0.06, 0.16, 0.22 * it[5].a))
	for it in items:
		if it[7] >= 0:
			draw_cpu(ci, world.sites[it[7]], time)
		else:
			Gfx.foot(ci, it[1], it[2], it[3], it[4], it[5])

	# Plasma arcs crackle above the Tesla coil as it powers up.
	for s in world.sites:
		if s.kind == World.OLD_TREE and s.progress() > 0.0:
			var gm := Effects.site_geom(s)
			var ft := Gfx.iso(Vector2(gm.position.x + 1.0, (s.y + s.h) * T - 2.0))
			var coil := Gfx.size("Coil")
			var arcs := Gfx.size("Plasma")
			var flicker := 0.7 + 0.3 * absf(sin(time * 23.0))
			Gfx.spr(ci, "Plasma", roundf(ft.x - floorf(arcs.x / 2.0)), roundf(ft.y - coil.y - arcs.y + 4.0), int(time * 9.0) % 2 == 0, _tint(s.progress() * flicker))

	# Light fades in over the core; spark sockets around it.
	for s in world.sites:
		if s.kind != World.SHRINE:
			continue
		var p: float = s.progress()
		if p > 0.0:
			var ft := Gfx.iso(monument_foot(s))
			var sz := Gfx.size("Core")
			Gfx.spr(ci, "CoreGlow", roundf(ft.x - floorf(sz.x / 2.0)), roundf(ft.y - sz.y), false, _tint(p))
		for f in Effects.fountains(s):
			var q := Gfx.iso(f)
			var qx := roundf(q.x)
			var qy := roundf(q.y)
			Gfx.ellipse(ci, qx, qy + 1.0, 8.0, 4.0, Gfx.c("k"))
			Gfx.ellipse(ci, qx, qy, 7.0, 3.5, Gfx.c("Z"))
			Gfx.ellipse(ci, qx, qy, 5.0, 2.5, Gfx.c("h"))
			var wet := clampf((p - 0.75) / 0.1, 0.0, 1.0)
			if wet > 0.0:
				Gfx.ellipse(ci, qx, qy, 5.0, 2.5, Color(Gfx.c("W"), wet))
				Gfx.ellipse(ci, qx - 1.0, qy - 1.0, 2.0, 1.0, Color(Gfx.c("f"), wet))

	# Particles.
	for p in fx.particles:
		var a: float = 1.0 - p.life / p.max_life
		var q := Gfx.iso(Vector2(p.x, p.y))
		match p.kind:
			Effects.P.JET:
				var col := Gfx.c("f") if p.life < 0.15 else Color(1.0, 0.95, 0.77, 0.95)
				Gfx.rect(ci, roundf(q.x), roundf(q.y - p.height()), 1, 2, col)
				continue
			Effects.P.RIPPLE:
				var r := roundf(1.5 + p.life / p.max_life * 5.0)
				Gfx.ellipse_lines(ci, roundf(q.x), roundf(q.y), r, maxf(r * 0.5, 1.0), Color(1.0, 0.95, 0.77, a * 0.55))
				continue
		var col := Color.WHITE
		match p.kind:
			Effects.P.SPARK:
				col = Color8(0xff, 0x2a, 0x9d) if p.variant == 0 else Color8(0xa8, 0xf8, 0xff)
				col.a = minf(a, 0.9)
			Effects.P.SPARKLE: col = Color(1.0, 0.98, 0.8, a)
			Effects.P.BUBBLE: col = Color(1.0, 0.93, 0.70, a * 0.9)
			Effects.P.DUST: col = Color(0.6, 0.62, 0.7, a * 0.7)
		var sz := 2.0 if p.kind == Effects.P.SPARKLE and a > 0.6 else 1.0
		Gfx.rect(ci, roundf(q.x), roundf(q.y), sz, maxf(1.0, sz - 1.0), col)

	# The power pad's glow.
	var sp := Gfx.iso(Vector2(scx, scy))
	var pulse := 0.5 + 0.5 * sin(time * 1.6)
	Gfx.ellipse(ci, sp.x, sp.y, 9.0 + pulse * 2.0, 5.0 + pulse, Color(1.0, 0.94, 0.70, 0.12))
	Gfx.ellipse(ci, sp.x, sp.y, 4.0, 2.5, Color(1.0, 0.97, 0.80, 0.35 + 0.2 * pulse))
	if world.source == World.Source.POOL:
		# (The beam from the stage before comes in through the back edge: see `beams`.)
		for k in 3:
			var an := time * 2.0 + k * 2.1
			ci.draw_circle(Vector2(sp.x + cos(an) * 5.0, sp.y - 2.0 + sin(an * 1.3) * 1.5), 2.0, Color(0.66, 0.97, 1.0, 0.25))

	# A soft glowing line along the traces where a new branch can start:
	# the shared edge between the trace and each free cell next to it.
	if show_exits:
		var halo := Color(1.0, 1.0, 0.95, 0.14 + 0.10 * pulse)
		var core := Color(1.0, 1.0, 1.0, 0.55 + 0.30 * pulse)
		for e in river.exits(world):
			var c0: int = e[0]
			var m: int = e[1]
			var p0: Vector2
			var p1: Vector2
			if World.cx(c0) != World.cx(m):
				var x := float(maxi(World.cx(c0), World.cx(m)))
				p0 = Vector2(x, World.cy(c0))
				p1 = Vector2(x, World.cy(c0) + 1)
			else:
				var y := float(maxi(World.cy(c0), World.cy(m)))
				p0 = Vector2(World.cx(c0), y)
				p1 = Vector2(World.cx(c0) + 1, y)
			var a := Gfx.iso(p0 * T)
			var b := Gfx.iso(p1 * T)
			ci.draw_line(a, b, halo, 4.0)
			ci.draw_line(a, b, core, 1.0)

	_draw_rings(ci, world, time)


## Rings over places: faint while asleep, filling while they power up. Puzzle
## points: white when it's their turn, red while locked, gold when held.
static func _draw_rings(ci: CanvasItem, world: World, time: float) -> void:
	var shade := Color(0.13, 0.12, 0.2, 0.45)
	for s in world.sites:
		if s.kind == World.FALL:
			continue
		var gm := Effects.site_geom(s)
		var base := Gfx.iso(gm.position)
		var lift := 16.0
		var r := 6.0
		var thick := 2.0
		match s.kind:
			World.OLD_TREE: lift = 44.0
			World.GROVE: lift = 22.0
			World.MARSH: lift = 20.0
			World.TEMPLE: lift = 24.0; r = 12.0; thick = 3.0
			World.SHRINE: lift = 30.0; r = 7.0
		if World.is_puzzle(s.kind):
			lift = 25.0
			r = 11.0
		var cx := base.x
		var y := base.y - lift
		var pulse := 0.5 + 0.5 * sin(time * 1.8 + cx * 0.05)
		var slow := 0.5 + 0.5 * sin(time * 1.1 + cx * 0.05)
		var numeral := Color.TRANSPARENT
		var puzzle := World.is_puzzle(s.kind)
		if s.state == World.DORMANT and puzzle:
			var n := World.puzzle_num(s.kind)
			var col := Color(1.0, 0.97, 0.88, 0.55 + 0.45 * slow) if world.puzzle_ready(n) else Color(0.85, 0.25, 0.25, 0.45 + 0.4 * slow)
			Gfx.arc(ci, cx, y + 0.5, r + 0.5, thick + 1.0, shade)
			Gfx.arc(ci, cx, y, r, thick, col)
			numeral = col
		elif s.state == World.HELD:
			Gfx.arc(ci, cx, y + 0.5, r + 0.5, thick + 1.0, shade)
			Gfx.arc(ci, cx, y, r, thick, GOLD)
			numeral = GOLD
		elif s.state == World.DORMANT and ((s.kind == World.TIGRIS and not world.tigris_open) or s.kind == World.SHRINE):
			# Waiting for the rest of the valley or for the puzzle: a faint ring.
			Gfx.arc(ci, cx, y, r, thick, Color(1.0, 0.97, 0.88, 0.2 + 0.1 * slow))
		elif s.state == World.DORMANT:
			Gfx.arc(ci, cx, y + 0.5, r + 0.5, thick + 1.0, shade)
			Gfx.arc(ci, cx, y, r, thick, Color(1.0, 0.97, 0.88, 0.75 + 0.25 * pulse))
		elif s.state == World.FILLING:
			Gfx.arc(ci, cx, y + 0.5, r + 0.5, thick + 1.0, shade)
			Gfx.arc(ci, cx, y, r, thick, Color(CREAM, 0.5))
			Gfx.arc(ci, cx, y, r, thick, GOLD, -90.0, 360.0 * s.progress())
		elif s.state == World.ALIVE and s.t < 1.6:
			var f: float = s.t / 1.6
			Gfx.arc(ci, cx, y, r + f * r, thick * (1.0 - f) + 0.5, Color(CYAN_RING, 1.0 - f))
			if puzzle:
				numeral = Color(CYAN_RING, 1.0 - f)
		if puzzle and numeral.a > 0.0:
			draw_numeral(ci, World.puzzle_num(s.kind), cx, y, shade, 1.0)
			draw_numeral(ci, World.puzzle_num(s.kind), cx, y, Color(numeral, 1.0), 0.0)


## The temple: a huge CPU chip lying on the board. Gold pads run along its
## edges, traces lead in to the heat spreader, and as it charges the traces
## light up one by one and an engraved bolt glows on the spreader.
static func draw_cpu(ci: CanvasItem, s: World.Site, time: float) -> void:
	var cx := s.center().x * T
	var cy := s.center().y * T
	var half := s.w * T / 2.0
	var p := s.progress()
	var alive := s.is_alive()
	var pulse := 0.5 + 0.5 * sin(time * 2.0)
	var at := func(x: float, y: float, z: float) -> Vector2:
		var q := Gfx.iso(Vector2(x, y))
		return Vector2(roundf(q.x), roundf(q.y - z))
	# A box: top face, plus the two faces toward the viewer.
	var block := func(r: float, z0: float, z1: float, top: Color, left: Color, right: Color) -> void:
		var x0 := cx - r
		var x1 := cx + r
		var y0 := cy - r
		var y1 := cy + r
		Gfx.quad(ci, at.call(x0, y1, z0), at.call(x1, y1, z0), at.call(x1, y1, z1), at.call(x0, y1, z1), left)
		Gfx.quad(ci, at.call(x1, y1, z0), at.call(x1, y0, z0), at.call(x1, y0, z1), at.call(x1, y1, z1), right)
		Gfx.quad(ci, at.call(x0, y0, z1), at.call(x1, y0, z1), at.call(x1, y1, z1), at.call(x0, y1, z1), top)
	# Shadow, then the substrate.
	var base := Gfx.iso(Vector2(cx, cy))
	Gfx.ellipse(ci, base.x + 4.0, base.y + 3.0, half * 1.05, half * 0.55, Color(0.05, 0.04, 0.1, 0.35))
	var rs := half * 0.98
	var zs := 3.0
	block.call(rs, 0.0, zs, Gfx.c("h").lerp(Gfx.c("U"), 0.7), Gfx.c("h"), Gfx.c("u"))
	# Gold pads along the four edges, and traces from each pad in to the spreader.
	var ri := half * 0.6
	var n := 12
	for k in n:
		var u := (k + 0.5) / n * 2.0 - 1.0
		var lit := p * 1.05 >= (k + 1.0) / n
		var pad := Gfx.c("w") if lit else Gfx.c("l")
		var trace: Color
		if lit:
			trace = Color(Gfx.c("W"), 0.6 + 0.4 * pulse) if alive else Gfx.c("W")
		else:
			trace = Gfx.c("n").lerp(Gfx.c("h"), 0.3)
		for e in [[cx + u * rs, cy - rs + 2.0, cx + u * ri, cy - ri], [cx + u * rs, cy + rs - 2.0, cx + u * ri, cy + ri],
				[cx - rs + 2.0, cy + u * rs, cx - ri, cy + u * ri], [cx + rs - 2.0, cy + u * rs, cx + ri, cy + u * ri]]:
			ci.draw_line(at.call(e[0], e[1], zs), at.call(e[2], e[3], zs), trace, 1.0)
			var q: Vector2 = at.call(e[0], e[1], zs)
			Gfx.rect(ci, q.x - 1.0, q.y - 1.0, 2, 2, pad)
	# Pin-one marker.
	var m: Vector2 = at.call(cx - rs + 4.0, cy - rs + 4.0, zs)
	Gfx.rect(ci, m.x - 1.0, m.y - 1.0, 3, 2, Gfx.c("y"))
	# The heat spreader.
	var z1 := zs + 5.0
	block.call(ri, zs, z1, Gfx.c("Z"), Gfx.c("j"), Gfx.c("H"))
	var x0 := cx - ri
	var x1 := cx + ri
	var y0 := cy - ri
	var y1 := cy + ri
	ci.draw_line(at.call(x0, y0, z1), at.call(x1, y0, z1), Gfx.c("z"), 1.0)
	ci.draw_line(at.call(x0, y0, z1), at.call(x0, y1, z1), Gfx.c("z"), 1.0)
	# Its outline glows cyan as it charges.
	if p > 0.0:
		var glow := Color(Gfx.c("C"), p * (0.5 + 0.5 * pulse if alive else 0.8))
		for e in [[x0, y0, x1, y0], [x1, y0, x1, y1], [x1, y1, x0, y1], [x0, y1, x0, y0]]:
			ci.draw_line(at.call(e[0], e[1], z1), at.call(e[2], e[3], z1), glow, 1.0)
	# An engraved lightning bolt, gold once it is charged.
	var k2 := ri * 0.55
	var bolt := [Vector2(0.25, -1.0), Vector2(-0.35, 0.1), Vector2(0.25, 0.1), Vector2(-0.25, 1.0)]
	var col: Color
	if p >= 1.0:
		col = Color(Gfx.c("w"), 0.7 + 0.3 * pulse) if alive else Gfx.c("w")
	else:
		col = Gfx.c("j").lerp(Gfx.c("W"), p)
	for i in bolt.size() - 1:
		var a: Vector2 = bolt[i]
		var b: Vector2 = bolt[i + 1]
		ci.draw_line(at.call(cx + a.x * k2, cy + a.y * k2, z1), at.call(cx + b.x * k2, cy + b.y * k2, z1), col, 1.0)
		ci.draw_line(at.call(cx + a.x * k2 + 1.0, cy + a.y * k2, z1), at.call(cx + b.x * k2 + 1.0, cy + b.y * k2, z1), col, 1.0)


## A roman numeral (I to IV), centred at (cx, cy), drawn in 2×2 pixel blocks.
static func draw_numeral(ci: CanvasItem, n: int, cx: float, cy: float, col: Color, drop: float) -> void:
	const S := 2.0
	var I := ["###", ".#.", ".#.", ".#.", "###"]
	var V := ["#.#", "#.#", "#.#", "#.#", ".#."]
	var glyphs := [I] if n == 1 else ([I, I] if n == 2 else ([I, I, I] if n == 3 else [I, V]))
	var width := (glyphs.size() * 4.0 - 1.0) * S
	var x0 := roundf(cx - width / 2.0)
	var y0 := roundf(cy - 2.5 * S) + drop
	for k in glyphs.size():
		for ry in 5:
			var row: String = glyphs[k][ry]
			for rx in 3:
				if row[rx] == "#":
					Gfx.rect(ci, x0 + (k * 4 + rx) * S, y0 + ry * S, S, S, col)


## The Ethernet sign over a port: an RJ45 socket whose eight pins light up
## (gold) from left to right.
static func draw_eth_sign(ci: CanvasItem, cx: float, top: float, progress: float, time: float) -> void:
	var glow := 0.5 + 0.5 * sin(time * 2.0)
	Gfx.rect(ci, cx - 9.0, top - 3.0, 18, 16, Color(0.05, 0.04, 0.1, 0.65))
	Gfx.rect_lines(ci, cx - 9.0, top - 3.0, 18, 16, 1.0, Color(0.18, 0.89, 0.90, 0.4 + 0.3 * glow))
	var line := Color(1.0, 0.97, 0.88, 0.95)
	var x0 := roundf(cx - 6.0)
	var y0 := roundf(top)
	# The socket's outline, with the latch notch at the bottom.
	Gfx.rect(ci, x0, y0, 12, 1, line)
	Gfx.rect(ci, x0, y0, 1, 7, line)
	Gfx.rect(ci, x0 + 11.0, y0, 1, 7, line)
	Gfx.rect(ci, x0, y0 + 6.0, 4, 1, line)
	Gfx.rect(ci, x0 + 8.0, y0 + 6.0, 4, 1, line)
	Gfx.rect(ci, x0 + 3.0, y0 + 6.0, 1, 3, line)
	Gfx.rect(ci, x0 + 8.0, y0 + 6.0, 1, 3, line)
	Gfx.rect(ci, x0 + 3.0, y0 + 9.0, 6, 1, line)
	# Eight pins.
	var lit := floori(progress * 8.0)
	for k in 8:
		Gfx.rect(ci, x0 + 2.0 + k, y0 + 2.0, 1, 2, Color(0.91, 0.71, 0.19) if k < lit else Color(0.35, 0.38, 0.45))
