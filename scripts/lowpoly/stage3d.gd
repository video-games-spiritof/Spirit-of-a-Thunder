## One stage as a hologram: a glass circuit board seen by a fixed camera that
## matches the 2D isometric projection (Gfx.iso), so input, rings and signs line up.
## It only reads the game's state; the rules live in World, River and Life.
class_name Stage3D
extends Node3D

## Canvas pixels per unit (one unit = one cell) for the 2:1 view at 30 degrees.
const PX := 11.3137
const N := 24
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
	var accent := Parts.accent(w.zone)
	_board_mat.set_shader_parameter("accent", _rgb(accent))
	_cells = null
	_paint_cells()
	_copper.mesh = _copper_mesh()

	_place(Parts.slab(N, N, accent), null, Vector3.ZERO)
	_place(Parts.meshes("Pad", w.zone), null, _middle(w.spring))
	for s in w.sites:
		var c: Vector2 = s.center()
		var o := Vector3(c.x, 0, c.y)
		if s.kind == World.BUS:
			_place(Parts.meshes("Bus", w.zone), s, Vector3.ZERO)
			continue
		var turn := 0.0
		if s.kind == World.FALL and s.x + s.w != N:
			turn = -PI / 2.0
		elif World.is_puzzle(s.kind) or s.kind == World.SHRINE:
			turn = PI / 4.0 if World.is_puzzle(s.kind) else 0.0
		_place(Parts.meshes("Transistor" if World.is_puzzle(s.kind) else PARTS[s.kind], w.zone), s, o, turn)
		for f in Effects.fountains(s):
			_place(Parts.meshes("SparkGap", w.zone), s, Vector3(f.x, 0, f.y) / World.TILE)


func _place(meshes: Array, site: World.Site, o: Vector3, turn := 0.0) -> void:
	var mats := []
	for k in 2:
		var m := MeshInstance3D.new()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/glass.gdshader") if k == 0 else preload("res://shaders/edge.gdshader")
		mat.set_shader_parameter("accent", _rgb(Parts.accent(_stage.world.zone)))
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


## Etched copper, and the status lights along the board's edge.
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
	var neon := Parts.accent(w.zone)
	r.etch(rng, Vector2i(N, N), used, 420, func(_at): return neon)
	for i in N:
		if rng.f() < 0.55:
			r.light(Vector3(N + 0.03, -0.52, i + 0.5), Vector3(0, 0, 0.12), Vector2(N - 0.5, i + 0.5) / N, i, Parts.POP[i % 3])
		if rng.f() < 0.55:
			r.light(Vector3(i + 0.5, -0.52, N + 0.03), Vector3(0.12, 0, 0), Vector2(i + 0.5, N - 0.5) / N, i + 7.0, Parts.POP[i % 3])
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
