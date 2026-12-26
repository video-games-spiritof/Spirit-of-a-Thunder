## The map between levels: a hologram motherboard. Each of its parts is a level.
## A breached part lights up in its zone's neon, wakes the copper around it, and
## sends golden current along the traces to the parts it powers.
class_name MachineMap
extends Node3D

const SIZE := Vector2(Machine.W, Machine.H)
const TARGET := Vector3(Machine.W / 2.0, 0.6, Machine.H / 2.0)
const RIGHT := Vector3(0.70710678, 0, -0.70710678)
const UP := Vector3(-0.35355339, 0.8660254, -0.35355339)
## How far a breached part lights the copper, in cells.
const REACH := 4.6
## Cells of current per second, when a part has just been breached.
const SPEED := 9.0

var camera := Camera3D.new()
var _done := []
var _open := []
## The part just breached, and when its light started.
var _fresh := -1
var _since := 0.0
var _parts := []
var _links := MeshInstance3D.new()
var _board_mat := ShaderMaterial.new()
var _copper_mat := ShaderMaterial.new()
var _current_mat := ShaderMaterial.new()
var _cells: ImageTexture


func _init() -> void:
	_done.resize(Machine.COUNT)
	_done.fill(false)
	_open = Machine.unlocked(_done)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 1.0
	camera.far = 110.0
	add_child(camera)
	var neon := Parts.accent(World.Zone.CORE)
	_board_mat.shader = preload("res://shaders/board.gdshader")
	_board_mat.set_shader_parameter("size", SIZE)
	_board_mat.set_shader_parameter("accent", _rgb(neon))
	_copper_mat.shader = preload("res://shaders/copper.gdshader")
	_current_mat.shader = preload("res://shaders/current.gdshader")
	_current_mat.render_priority = 1

	var top := PlaneMesh.new()
	top.size = SIZE
	top.center_offset = Vector3(SIZE.x / 2.0, 0, SIZE.y / 2.0)
	_mesh(top, _board_mat)
	_glass(Parts.slab(Machine.W, Machine.H, neon), neon, Vector3.ZERO)
	_mesh(_copper(), _copper_mat)
	_links.material_override = _current_mat
	_links.extra_cull_margin = 4.0
	add_child(_links)
	for i in Machine.COUNT:
		var p := Machine.place(i)
		var zone := Machine.zone(i)
		_parts.append(_glass(Parts.meshes(Machine.PARTS[i][1], zone), Parts.accent(zone), Vector3(p.x, 0, p.y)))


static func _rgb(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


func _mesh(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.extra_cull_margin = 2.0
	add_child(m)
	return m


## A part's glass and edges; returns their two materials.
func _glass(meshes: Array, neon: Color, at: Vector3) -> Array:
	var mats := []
	for k in 2:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/glass.gdshader") if k == 0 else preload("res://shaders/edge.gdshader")
		mat.set_shader_parameter("accent", _rgb(neon))
		_mesh(meshes[k], mat).position = at
		mats.append(mat)
	return mats


static func _nearest(p: Vector2) -> int:
	var best := 0
	for i in Machine.COUNT:
		if p.distance_to(Machine.place(i)) < p.distance_to(Machine.place(best)):
			best = i
	return best


## Copper over the whole board in the neon of the nearest part, dull gold where
## the current will run, and status lights along the front edges.
func _copper() -> ArrayMesh:
	var r := Runs.new()
	var used := {}
	for y in Machine.H:
		for x in Machine.W:
			var p := Vector2(x + 0.5, y + 0.5)
			for i in Machine.COUNT:
				var c: Array = Machine.PARTS[i]
				if absf(p.x - c[2]) < c[4] / 2.0 + 0.4 and absf(p.y - c[3]) < c[5] / 2.0 + 0.4:
					used[Vector2i(x, y)] = true
				for n in Machine.next_of(i):
					var t := Machine.trace(i, n)
					for k in range(1, t.size()):
						if p.distance_to(Geometry2D.get_closest_point_to_segment(p, t[k - 1], t[k])) < 0.75:
							used[Vector2i(x, y)] = true
	for i in Machine.COUNT:
		for n in Machine.next_of(i):
			var t := Machine.trace(i, n)
			for k in range(1, t.size()):
				# (A corner cell that never gets power: the current covers these.)
				r.run(t[k - 1], t[k], 0.03, 0.42, 0.0, Color(0, 0, 0, 0), Parts.GOLD.lightened(0.2))
	r.etch(Rng.new(0xB0A2D), Vector2i(Machine.W, Machine.H), used, 700, func(p): return Parts.accent(Machine.zone(_nearest(p))))
	for i in Machine.H:
		if i % 3:
			r.light(Vector3(Machine.W + 0.03, -0.52, i + 0.5), Vector3(0, 0, 0.12), Vector2(Machine.W - 0.5, i + 0.5) / SIZE, i, Parts.POP[i % 3])
	for i in Machine.W:
		if i % 3:
			r.light(Vector3(i + 0.5, -0.52, Machine.H + 0.03), Vector3(0.12, 0, 0), Vector2(i + 0.5, Machine.H - 0.5) / SIZE, i, Parts.POP[i % 3])
	return r.build()


# --- State ----------------------------------------------------------------------
## Show a journey. `fresh`: the part just breached, whose light spreads now.
func open(done: Array, fresh: int, time: float) -> void:
	_done = done.duplicate()
	_open = Machine.unlocked(done)
	_fresh = fresh
	_since = time
	var r := Runs.new()
	for i in Machine.COUNT:
		if not _done[i]:
			continue
		for n in Machine.next_of(i):
			var t := Machine.trace(i, n)
			var along := 0.0
			for k in range(1, t.size()):
				var length := t[k - 1].distance_to(t[k])
				var pieces := maxi(ceili(length), 1)
				for q in pieces:
					var a := t[k - 1].lerp(t[k], float(q) / pieces)
					var b := t[k - 1].lerp(t[k], float(q + 1) / pieces)
					var born := time + 0.9 + along / SPEED if i == fresh else -10.0
					r.run(a, b, 0.05, 1.0, along, Color(born, 0, 0, 0))
					along += length / pieces
	_links.mesh = r.build()
	_paint(time)


## How lit part `i` is: 0 or 1, or on its way if it was just breached.
func _light(i: int, time: float) -> float:
	if not _done[i]:
		return 0.0
	return clampf((time - _since) / 1.2, 0.0, 1.0) if i == _fresh else 1.0


func _paint(time: float) -> void:
	var img := Image.create(Machine.W, Machine.H, false, Image.FORMAT_RGBA8)
	for y in Machine.H:
		for x in Machine.W:
			var p := Vector2(x + 0.5, y + 0.5)
			var g := 0.0
			for i in Machine.COUNT:
				var l := _light(i, time)
				if l > 0.0:
					var c: Array = Machine.PARTS[i]
					var out := Vector2(maxf(absf(p.x - c[2]) - c[4] / 2.0, 0.0), maxf(absf(p.y - c[3]) - c[5] / 2.0, 0.0)).length()
					g = maxf(g, clampf((l * REACH - out) / 1.5, 0.0, 1.0))
			img.set_pixel(x, y, Color(g, 0, 0, 0))
	if _cells == null:
		_cells = ImageTexture.create_from_image(img)
		_board_mat.set_shader_parameter("cells", _cells)
		_copper_mat.set_shader_parameter("cells", _cells)
	else:
		_cells.update(img)


func show_map(scr: Vector2, time: float, _dt: float, hover: int) -> void:
	camera.make_current()
	camera.size = _lines(scr)
	camera.look_at_from_position(TARGET + RIGHT.cross(UP) * 50.0, TARGET)
	for m in [_copper_mat, _current_mat]:
		m.set_shader_parameter("now", time)
	if _fresh != -1 and time - _since < 1.6:
		_paint(time)
	for i in Machine.COUNT:
		var p := _light(i, time)
		# Sleeping parts are faint, open ones breathe, the pointed one stands out.
		var dim := 0.26
		if _open[i] and not _done[i]:
			dim = 0.62 + 0.28 * sin(time * 2.2)
		if hover == i:
			dim = 1.0 if _open[i] else 0.5
		_parts[i][0].set_shader_parameter("progress", p)
		_parts[i][0].set_shader_parameter("now", time)
		_parts[i][1].set_shader_parameter("progress", p)
		_parts[i][1].set_shader_parameter("dim", dim)
		_parts[i][1].set_shader_parameter("width", 2.6 if hover == i and _open[i] else 1.7)


# --- Screen ---------------------------------------------------------------------
## Units the picture is tall, so that the whole board fits.
static func _lines(scr: Vector2) -> float:
	return maxf(40.5 * scr.y / scr.x, 23.4)


func to_screen(p: Vector3, scr: Vector2) -> Vector2:
	var d := p - TARGET
	return scr / 2.0 + Vector2(d.dot(RIGHT), -d.dot(UP)) * scr.y / _lines(scr)


## The part under the mouse, or -1: its box is tested at a few heights.
func hovered(mouse: Vector2, scr: Vector2) -> int:
	var m := (mouse - scr / 2.0) * _lines(scr) / scr.y
	var best := -1
	var near := INF
	for i in Machine.COUNT:
		var c: Array = Machine.PARTS[i]
		for k in 3:
			var y: float = c[6] * k / 2.0
			var total := (UP.y * (y - TARGET.y) + m.y) / 0.35355339
			var split := m.x / 0.70710678
			var p := Vector2(TARGET.x + (total + split) / 2.0, TARGET.z + (total - split) / 2.0)
			var out := Vector2(absf(p.x - c[2]) - c[4] / 2.0, absf(p.y - c[3]) - c[5] / 2.0)
			if maxf(out.x, out.y) < 0.35:
				var d := p.distance_to(Machine.place(i)) / maxf(c[4], c[5])
				if d < near:
					near = d
					best = i
	return best


## A ring over each part still to breach (pulsing when it's open, faint when
## it's locked), and the name of the one under the mouse.
func draw_markers(ci: CanvasItem, scr: Vector2, time: float, hover: int) -> void:
	var u := scr.y / 180.0
	for i in Machine.COUNT:
		if _done[i]:
			continue
		var c: Array = Machine.PARTS[i]
		var p := to_screen(Vector3(c[2], c[6] + 0.9, c[3]), scr)
		if _open[i]:
			var pulse := 0.5 + 0.5 * sin(time * 2.2)
			ci.draw_circle(p, u * (5.0 + 1.5 * pulse), Color(Parts.CYAN, 0.10 + 0.08 * pulse), true, -1.0, true)
			ci.draw_arc(p, u * 3.1, 0, TAU, 40, Color(Icons.INK, 0.8), u * 1.5, true)
			ci.draw_arc(p, u * 3.1, 0, TAU, 40, Parts.CYAN.lerp(Color.WHITE, 0.4 * pulse), u * 0.7, true)
			ci.draw_circle(p, u * 1.1, Color(1, 1, 1, 0.6 + 0.4 * pulse), true, -1.0, true)
		else:
			ci.draw_arc(p, u * 1.7, 0, TAU, 32, Color(1, 1, 1, 0.38), u * 0.4, true)
	if hover != -1:
		var c: Array = Machine.PARTS[hover]
		var p := to_screen(Vector3(c[2], c[6], c[3]), scr)
		var size := clampf(scr.y / 26.0, 16.0, 36.0)
		var name := Machine.title(hover)
		var w := Gfx.text_width(name, size)
		var neon := Parts.accent(Machine.zone(hover))
		var box := Rect2(clampf(p.x - w / 2.0 - size * 0.5, 4.0, scr.x - w - size - 4.0), maxf(p.y - u * 15.0 - size, 4.0), w + size, size * 1.45)
		ci.draw_rect(box, Color(Icons.INK, 0.94))
		Gfx.rect_lines(ci, box.position.x, box.position.y, box.size.x, box.size.y, maxf(u * 0.3, 1.0), Color(neon, 0.9))
		Gfx.text(ci, name, box.position.x + size * 0.5, box.position.y + size * 1.05, size, Icons.PAPER if _open[hover] else Color(Icons.PAPER, 0.55))
