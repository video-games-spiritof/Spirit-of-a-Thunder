## One stage as a hologram: a glass circuit board seen by a fixed camera that
## matches the 2D isometric projection (Gfx.iso), so input, rings and signs line up.
## It only reads the game's state; the rules live in World, River and Life.
class_name Stage3D
extends Node3D

## Canvas pixels per unit (one unit = one cell) for the 2:1 view at 30 degrees.
const PX := 11.3137
const N := 24
const DEPTH := 1.1
const PARTS := {
	World.POND: "Socket", World.BASIN: "Regulator", World.GROVE: "Capacitors", World.MEADOW: "LedMatrix",
	World.OLD_TREE: "Coil", World.MARSH: "Memory", World.TEMPLE: "Cpu", World.SHRINE: "Core", World.FALL: "Port",
}

var camera := Camera3D.new()
var _board := MeshInstance3D.new()
var _copper := MeshInstance3D.new()
var _current := MeshInstance3D.new()
var _board_mat := ShaderMaterial.new()
var _copper_mat := ShaderMaterial.new()
var _current_mat := ShaderMaterial.new()
var _stage: Valley.Stage
var _cells: ImageTexture
var _nodes := []
## Materials that follow a place: [glass, edges, site].
var _lit := []
var _river_key := 0
## When each cell's trace was drawn.
var _born := {}
var _slow := 0.0


func _init() -> void:
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 1.0
	camera.far = 110.0
	add_child(camera)
	_board_mat.shader = preload("res://shaders/board.gdshader")
	_copper_mat.shader = preload("res://shaders/copper.gdshader")
	_copper_mat.render_priority = 0
	_current_mat.shader = preload("res://shaders/current.gdshader")
	_current_mat.render_priority = 1
	for m in [[_board, _board_mat], [_copper, _copper_mat], [_current, _current_mat]]:
		m[0].material_override = m[1]
		add_child(m[0])
	var quad := PlaneMesh.new()
	quad.size = Vector2(N, N)
	quad.center_offset = Vector3(N / 2.0, 0, N / 2.0)
	_board.mesh = quad


# --- Per frame ----------------------------------------------------------------
## Show `stage`; `view` is the picture's size in canvas pixels, whose middle is
## the canvas's middle.
func show_stage(stage: Valley.Stage, view: Vector2, time: float, dt: float) -> void:
	var fresh := stage != _stage
	if fresh:
		_stage = stage
		_rebuild()
	# Aim so that canvas pixels fall exactly where Gfx.iso puts them.
	var mid := Gfx.uniso(Gfx.canvas() / 2.0) / World.TILE
	var target := Vector3(mid.x, 0, mid.y)
	var back := Vector3(cos(PI / 6.0) * sqrt(0.5), sin(PI / 6.0), cos(PI / 6.0) * sqrt(0.5))
	camera.look_at_from_position(target + back * 50.0, target)
	camera.size = view.y / PX

	var key := hash(stage.river.water)
	if key != _river_key or fresh:
		_river_key = key
		_draw_current(-10.0 if fresh else time)
		_slow = 0.0
	_slow -= dt
	if _slow <= 0.0 or fresh:
		_slow = 0.08
		_paint_cells()
	_copper_mat.set_shader_parameter("now", time)
	_current_mat.set_shader_parameter("now", time)
	for l in _lit:
		var p: float = 1.0 if l[2] == null else l[2].progress()
		l[0].set_shader_parameter("progress", p)
		l[0].set_shader_parameter("now", time)
		l[1].set_shader_parameter("progress", p)


# --- Building a stage -----------------------------------------------------------
static func _rgb(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


func _rebuild() -> void:
	for n in _nodes:
		n.queue_free()
	_nodes.clear()
	_lit.clear()
	_born.clear()
	var w := _stage.world
	var accent := Parts.accent(w.biome)
	_board_mat.set_shader_parameter("accent", _rgb(accent))
	_copper_mat.set_shader_parameter("accent", _rgb(accent))
	_copper_mat.set_shader_parameter("hi", _rgb(accent.lerp(Color.WHITE, 0.72)))
	_cells = null
	_paint_cells()
	_copper.mesh = _copper_mesh()

	_place(_sides(accent), null, Vector3.ZERO)
	_place(Parts.meshes("Pad", w.biome), null, _middle(w.spring))
	for s in w.sites:
		var c: Vector2 = s.center()
		var o := Vector3(c.x, 0, c.y)
		if s.kind == World.TIGRIS:
			_place(Parts.meshes("Bus", w.biome), s, Vector3.ZERO)
			continue
		var turn := 0.0
		if s.kind == World.FALL and s.x + s.w != N:
			turn = -PI / 2.0
		elif World.is_puzzle(s.kind) or s.kind == World.SHRINE:
			turn = PI / 4.0 if World.is_puzzle(s.kind) else 0.0
		_place(Parts.meshes("Transistor" if World.is_puzzle(s.kind) else PARTS[s.kind], w.biome), s, o, turn)
		for f in Effects.fountains(s):
			_place(Parts.meshes("SparkGap", w.biome), s, Vector3(f.x, 0, f.y) / World.TILE)


func _place(meshes: Array, site: World.Site, o: Vector3, turn := 0.0) -> void:
	var mats := []
	for k in 2:
		var m := MeshInstance3D.new()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/glass.gdshader") if k == 0 else preload("res://shaders/edge.gdshader")
		mat.set_shader_parameter("accent", _rgb(Parts.accent(_stage.world.biome)))
		m.mesh = meshes[k]
		m.material_override = mat
		m.transform = Transform3D(Basis(Vector3.UP, turn), o)
		# Edges widen in the shader; never cull them.
		m.extra_cull_margin = 2.0
		add_child(m)
		_nodes.append(m)
		mats.append(mat)
	_lit.append([mats[0], mats[1], site])


static func _middle(i: int) -> Vector3:
	return Vector3(World.cx(i) + 0.5, 0, World.cy(i) + 0.5)


## The board's two visible sides: layers of glass outlined in neon.
func _sides(accent: Color) -> Array:
	var k := MeshKit.new()
	k.accent = accent
	var y := 0.0
	for l in [[0.2, 0.0, 0.10], [0.12, 0.06, 0.16], [0.42, 0.0, 0.05], [0.36, 0.22, 0.03]]:
		var a := Vector3(-l[1] * 0.5 + N / 2.0, y - l[0] / 2.0, -l[1] * 0.5 + N / 2.0)
		k.box(Vector3(N - 0.01, l[0], N - 0.01), MeshKit.at(Vector3(N / 2.0, a.y - 0.012, N / 2.0)), MeshKit.NONE, 0.0, l[2])
		y -= l[0]
	for i in range(2, N, 2):
		var d := -0.32
		k.edge(Vector3(i, d, N), Vector3(i, -DEPTH, N), accent * 0.35)
		k.edge(Vector3(N, d, i), Vector3(N, -DEPTH, i), accent * 0.35)
	return [k.faces(), k.edges()]


func _paint_cells() -> void:
	var life := _stage.life
	var img := _stage.img
	for i in World.n():
		img.set_pixel(World.cx(i), World.cy(i), Color(clampf(life.green[i], 0, 1), 0.0, clampf(life.meadow[i], 0, 1), 1.0 if _stage.river.water[i] else 0.0))
	if _cells == null:
		_cells = ImageTexture.create_from_image(img)
		_board_mat.set_shader_parameter("cells", _cells)
		_copper_mat.set_shader_parameter("cells", _cells)
	else:
		_cells.update(img)


## Collects flat runs for the copper and current shaders.
class Runs:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var custom := PackedFloat32Array()

	func quad(p: Array, q: Array, half: float, start: float, c: Color, data: Color) -> void:
		for i in [0, 1, 2, 0, 2, 3]:
			v.append(p[i])
			uv.append(q[i])
			uv2.append(Vector2(half, start))
			col.append(c)
			custom.append_array([data.r, data.g, data.b, data.a])

	## A run from `a` to `b` on the board, with `reach` around it for its glow.
	func run(a: Vector2, b: Vector2, y: float, reach: float, start: float, data: Color) -> void:
		var m := (a + b) / 2.0
		var h := a.distance_to(b) / 2.0
		var d := (b - a) / maxf(h * 2.0, 0.0001)
		var n := d.orthogonal()
		var p := []
		var q := []
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var l := Vector2(c.x * (h + reach), c.y * reach)
			var g := m + d * l.x + n * l.y
			p.append(Vector3(g.x, y, g.y))
			q.append(l)
		quad(p, q, h, start + h, Color.WHITE, data)

	func dot(c: Vector2, y: float, reach: float, start: float, data: Color) -> void:
		var p := []
		var q := []
		for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.append(Vector3(c.x + k.x * reach, y, c.y + k.y * reach))
			q.append(k * reach)
		quad(p, q, -1.0, start, Color.WHITE, data)

	func build() -> ArrayMesh:
		var m := ArrayMesh.new()
		if v.is_empty():
			return m
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_COLOR] = col
		a[Mesh.ARRAY_CUSTOM0] = custom
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		return m


## Etched copper: short runs between cell centres with 45 degree bends, ending
## in vias, and the status lights along the board's edge.
func _copper_mesh() -> ArrayMesh:
	var w := _stage.world
	var r := Runs.new()
	var rng := Rng.new((w.seed & 0x7FFFFFFF) ^ 0xC0B)
	var used := {}
	for i in World.n():
		if w.site_at[i] != World.NO_SITE:
			used[Vector2i(World.cx(i), World.cy(i))] = true
	for y in range(-1, 2):
		for x in range(-1, 2):
			used[Vector2i(World.cx(w.spring) + x, World.cy(w.spring) + y)] = true
	var free := func(c: Vector2i) -> bool:
		return c.x >= 0 and c.y >= 0 and c.x < N and c.y < N and not used.has(c)
	var uv := func(c: Vector2i) -> Vector2:
		return (Vector2(c) + Vector2(0.5, 0.5)) / N
	const DIRS := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]
	for _try in 420:
		var c := Vector2i(rng.below(N), rng.below(N))
		if not free.call(c):
			continue
		var path := [c]
		var d := rng.below(4) * 2
		for _s in 3 + rng.below(7):
			if rng.f() < 0.36:
				d = (d + (1 if rng.f() < 0.5 else 7)) % 8
			var next: Vector2i = path.back() + DIRS[d]
			if not free.call(next) or path.has(next):
				break
			path.append(next)
		if path.size() < 3:
			continue
		var start := rng.range_f(0.0, 40.0)
		for i in path.size():
			used[path[i]] = true
			var a: Vector2 = uv.call(path[i])
			if i > 0:
				var b: Vector2 = uv.call(path[i - 1])
				r.run(b * N, a * N, 0.02, 0.42, start + i, Color(b.x, b.y, a.x, a.y))
			if i == 0 or i == path.size() - 1:
				r.dot(a * N, 0.025, 0.42, start, Color(a.x, a.y, a.x, a.y))
	for i in N:
		for side in 2:
			if rng.f() < 0.45:
				continue
			var cell := Vector2(N - 0.5, i + 0.5) / N if side == 0 else Vector2(i + 0.5, N - 0.5) / N
			var p := []
			for c in [Vector2(-0.12, -0.05), Vector2(0.12, -0.05), Vector2(0.12, 0.05), Vector2(-0.12, 0.05)]:
				p.append(Vector3(N + 0.03, -0.52 + c.y, i + 0.5 + c.x) if side == 0 else Vector3(i + 0.5 + c.x, -0.52 + c.y, N + 0.03))
			r.quad(p, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], -2.0, i + side * 7.0, Parts.POP[i % 3], Color(cell.x, cell.y, cell.x, cell.y))
	return r.build()


## The golden traces, cell to cell, cutting corners at 45 degrees. New cells
## appear with a flash.
func _draw_current(time: float) -> void:
	var river := _stage.river
	for c in _born.keys():
		if not river.water[c]:
			_born.erase(c)
	# Cells where another trace starts keep their corner, so the two meet there.
	var forks := {}
	for b in river.branches:
		forks[b.origin] = true
	var r := Runs.new()
	for b in river.branches:
		if b.cells.is_empty():
			continue
		var cells := [b.origin]
		cells.append_array(b.cells)
		var at := func(i: int) -> Vector2:
			return Vector2(World.cx(i) + 0.5, World.cy(i) + 0.5)
		var pos: Vector2 = at.call(b.origin)
		var along := float(b.origin % 17)
		for i in range(1, cells.size()):
			var c: int = cells[i]
			if not _born.has(c):
				_born[c] = time
			var data := Color(_born[c], 0, 0, 0)
			var stops := [(at.call(cells[i - 1]) + at.call(c)) / 2.0]
			if i == cells.size() - 1 or forks.has(c):
				stops.append(at.call(c))
			for s in stops:
				r.run(pos, s, 0.05, 1.0, along, data)
				along += pos.distance_to(s)
				pos = s
			if i == cells.size() - 1 or forks.has(c):
				r.dot(pos, 0.055, 1.0, along, data)
	_current.mesh = r.build()
	_current.extra_cull_margin = 4.0
