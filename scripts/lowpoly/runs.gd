## Flat runs of copper and golden current lying on a board, for the copper and
## current shaders.
class_name Runs
extends RefCounted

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
func run(a: Vector2, b: Vector2, y: float, reach: float, start: float, data: Color, tone := Color.WHITE) -> void:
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
	quad(p, q, h, start + h, tone, data)

func dot(c: Vector2, y: float, reach: float, start: float, data: Color, tone := Color.WHITE) -> void:
	var p := []
	var q := []
	for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		p.append(Vector3(c.x + k.x * reach, y, c.y + k.y * reach))
		q.append(k * reach)
	quad(p, q, -1.0, start, tone, data)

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


const DIRS := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]


## Etch a board of `size` cells with copper: short runs between cell centres
## with 45 degree bends, ending in vias. `used` cells stay clear; `tone` gives
## the neon of a cell.
func etch(rng: Rng, size: Vector2i, used: Dictionary, tries: int, tone: Callable) -> void:
	var grid := Vector2(size)
	var free := func(c: Vector2i) -> bool:
		return c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y and not used.has(c)
	for _try in tries:
		var c := Vector2i(rng.below(size.x), rng.below(size.y))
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
			var at := Vector2(path[i]) + Vector2(0.5, 0.5)
			var a := at / grid
			var col: Color = tone.call(at)
			if i > 0:
				var from := Vector2(path[i - 1]) + Vector2(0.5, 0.5)
				var b := from / grid
				run(from, at, 0.02, 0.42, start + i, Color(b.x, b.y, a.x, a.y), col)
			if i == 0 or i == path.size() - 1:
				dot(at, 0.025, 0.42, start, Color(a.x, a.y, a.x, a.y), col)


## A small status light on a board's side: `at` its middle, `along` its half length.
func light(at: Vector3, along: Vector3, cell: Vector2, phase: float, col: Color) -> void:
	var up := Vector3(0, 0.05, 0)
	quad([at - along - up, at + along - up, at + along + up, at - along + up], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], -2.0, phase, col, Color(cell.x, cell.y, cell.x, cell.y))
