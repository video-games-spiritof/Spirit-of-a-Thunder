## The map of Iraq between valleys, as a hologram: a floating wireframe of the
## land. Every revitalized city lights the mesh around it in its region's neon,
## and the rivers turn into golden current.
class_name CountryMap
extends RefCounted

const LON0 := 38.79
const LAT1 := 37.38
const KX := 0.84 # cos(33°)
## Size of a facet and reach of a revitalized city, in degrees.
const FACET := 0.27
const REACH := 0.8

var screen: Vector2
var deg: float
var origin: Vector2
var _mesh: ArrayMesh
var _outline := PackedVector2Array()
var _foot := PackedVector2Array()
## Revitalized cities: [place, neon].
var _healed := []
var _dim := PackedVector2Array()
## Lit edges, by neon.
var _bright := {}
var _dry := []
var _wet := []


func _init(done: Array, seed: int, scr: Vector2) -> void:
	screen = Vector2(maxf(scr.x, 1.0), maxf(scr.y, 1.0))
	var size := Vector2((48.57 - LON0) * KX, LAT1 - 29.06)
	deg = minf(screen.x * 0.9 / size.x, screen.y * 0.86 / size.y)
	origin = (screen - size * deg) / 2.0 - Vector2(0, screen.y * 0.02)
	for i in Country.CITY_COUNT:
		if done[i]:
			_healed.append([_flat(Vector2(Country.CITIES[i][1], Country.CITIES[i][2])), Parts.accent(Country.biome(i))])
	_build(seed)
	_find_rivers(seed)


## Longitude/latitude to degrees on the page.
static func _flat(geo: Vector2) -> Vector2:
	return Vector2((geo.x - LON0) * KX, LAT1 - geo.y)


func to_screen(geo: Vector2) -> Vector2:
	return origin + _flat(geo) * deg


func city_screen(i: int) -> Vector2:
	return to_screen(Vector2(Country.CITIES[i][1], Country.CITIES[i][2]))


func stale(scr: Vector2) -> bool:
	return (screen - scr).length() > 1.0


## How powered the land is here (above 0 near a revitalized city), and its neon.
func _life(p: Vector2, seed: int) -> Array:
	var g := -1.0
	var col := Color.WHITE
	for c in _healed:
		var near: float = 1.0 - p.distance_to(c[0]) / REACH
		if near > g:
			g = near
			col = c[1]
	return [g + (Rng.fbm(p.x * 1.6, p.y * 1.6, seed + 3, 2) - 0.5) * 0.4, col]


## The relief: gentle everywhere, mountains in the north-east.
static func _height(p: Vector2, seed: int) -> float:
	var ridge := clampf((p.x - 3.0 - p.y * 0.9) / 2.2, 0.0, 1.0)
	return Rng.value_noise(p.x * 1.7, p.y * 1.7, seed) * 0.08 + ridge * 0.32 * Rng.value_noise(p.x * 2.6 + 9.0, p.y * 2.6, seed + 1)


func _build(seed: int) -> void:
	var border := PackedVector2Array()
	for k in Country.BORDER.size():
		var a := _flat(Country.BORDER[k])
		var b := _flat(Country.BORDER[(k + 1) % Country.BORDER.size()])
		var n := maxi(int(a.distance_to(b) / 0.2), 1)
		for i in n:
			border.append(a.lerp(b, float(i) / n))
	var pts := border.duplicate()
	for j in 33:
		for i in 33:
			var p := Vector2(i + (0.5 if j % 2 else 0.0) + (Rng.hashf(i, j, 71) - 0.5) * 0.6, j + (Rng.hashf(i, j, 72) - 0.5) * 0.6) * FACET
			if Geometry2D.is_point_in_polygon(p, border) and not Array(border).any(func(b): return p.distance_to(b) < 0.12):
				pts.append(p)
	# Points of the land are raised by its relief; the border stays level.
	var on_page := PackedVector2Array()
	for i in pts.size():
		on_page.append(origin + (pts[i] - Vector2(0, 0.0 if i < border.size() else _height(pts[i], seed))) * deg)

	var v := PackedVector2Array()
	var col := PackedColorArray()
	var glass := Parts.accent(World.Biome.PLAINS)
	var drop := Vector2(0, 0.3) * deg
	for k in border.size():
		var a := on_page[k]
		var b := on_page[(k + 1) % border.size()]
		for p in [a, b, b + drop, a, b + drop, a + drop]:
			v.append(p)
			col.append(Color(glass * 0.06, 1.0))
	var seen := {}
	var ids := Geometry2D.triangulate_delaunay(pts)
	for t in range(0, ids.size(), 3):
		var q := [ids[t], ids[t + 1], ids[t + 2]]
		var m := (pts[q[0]] + pts[q[1]] + pts[q[2]]) / 3.0
		if not Geometry2D.is_point_in_polygon(m, border):
			continue
		var life := _life(m, seed)
		var lit: bool = life[0] > 0.0
		var base: Color = life[1] if lit else glass
		var c := base * ((0.13 if lit else 0.045) * (0.7 + 0.6 * Rng.hashf(t, 5, 74)))
		c.a = 1.0
		for i in q:
			v.append(on_page[i])
			col.append(c)
		for e in [[q[0], q[1]], [q[1], q[2]], [q[2], q[0]]]:
			e.sort()
			var key := Vector2i(e[0], e[1])
			if seen.has(key) or (e[0] < border.size() and e[1] < border.size()):
				continue
			seen[key] = true
			if lit:
				if not _bright.has(base):
					_bright[base] = PackedVector2Array()
				_bright[base].append_array([on_page[e[0]], on_page[e[1]]])
			else:
				_dim.append_array([on_page[e[0]], on_page[e[1]]])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = col
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	for k in border.size() + 1:
		_outline.append(on_page[k % border.size()])
		_foot.append(on_page[k % border.size()] + drop)


## Split the rivers into dry and flowing runs, with softened bends.
func _find_rivers(seed: int) -> void:
	for r in [Country.TIGRIS, Country.EUPHRATES, Country.SHATT]:
		var pts := PackedVector2Array()
		for i in r.size() - 1:
			for k in 6:
				pts.append(_flat(r[i].lerp(r[i + 1], k / 6.0)))
		pts.append(_flat(r[r.size() - 1]))
		var line := PackedVector2Array()
		for p in pts:
			line.append(origin + p * deg)
		_dry.append(line)
		var run := PackedVector2Array()
		for i in pts.size():
			if _life(pts[i], seed)[0] > 0.0:
				run.append(line[i])
			else:
				if run.size() > 1:
					_wet.append(run)
				run = PackedVector2Array()
		if run.size() > 1:
			_wet.append(run)


## The city under the mouse, or -1.
func hovered(mouse: Vector2) -> int:
	for i in Country.CITY_COUNT:
		if mouse.distance_to(city_screen(i)) < screen.y * 0.032:
			return i
	return -1


func draw(ci: CanvasItem, time: float) -> void:
	var neon := Parts.accent(World.Biome.PLAINS)
	var w := maxf(screen.y / 900.0, 0.8)
	ci.draw_polyline(_foot, Color(neon, 0.28), w, true)
	ci.draw_mesh(_mesh, null)
	ci.draw_multiline(_dim, Color(neon, 0.2), w, true)
	for c in _bright:
		ci.draw_multiline(_bright[c], Color(c, 0.14), w * 4.0, true)
		ci.draw_multiline(_bright[c], Color(c, 0.75), w * 1.2, true)
	ci.draw_polyline(_outline, Color(neon, 0.18), w * 6.0, true)
	ci.draw_polyline(_outline, neon, w * 1.8, true)
	for l in _dry:
		ci.draw_polyline(l, Color(0.05, 0.05, 0.03), deg * 0.09, true)
		ci.draw_polyline(l, Color(0.45, 0.36, 0.13), deg * 0.045, true)
	for l in _wet:
		ci.draw_polyline(l, Color(Parts.GOLD, 0.22), deg * 0.2, true)
		ci.draw_polyline(l, Parts.GOLD, deg * 0.07, true)
		ci.draw_polyline(l, Color(1.0, 0.97, 0.8, 0.7 + 0.3 * sin(time * 3.0)), deg * 0.025, true)


## City markers: lit in its region's neon when revitalized, golden and pulsing
## when open, a dim pad otherwise; the hovered city's name above it.
func draw_markers(ci: CanvasItem, done: Array, time: float, hover: int) -> void:
	var u := screen.y / 180.0
	var open := Country.unlocked(done)
	for i in Country.CITY_COUNT:
		var p := city_screen(i)
		var pulse := 0.5 + 0.5 * sin(time * 1.8 + i)
		var r := u * 2.6 * (1.2 if hover == i else 1.0)
		if done[i]:
			var neon := Parts.accent(Country.biome(i))
			ci.draw_circle(p, r * 1.2, Icons.INK, true, -1.0, true)
			ci.draw_arc(p, r * 1.2, 0, TAU, 32, neon, u * 0.45, true)
			Icons.draw(ci, "Led", p, r * 1.7, neon)
		elif open[i]:
			ci.draw_circle(p, r * (2.3 + 0.5 * pulse), Color(Parts.CYAN, 0.12 + 0.1 * pulse), true, -1.0, true)
			ci.draw_circle(p, r * 1.15, Icons.INK, true, -1.0, true)
			ci.draw_arc(p, r * 1.3, 0, TAU, 32, Color(Parts.CYAN, 0.6 + 0.4 * pulse), u * 0.5, true)
			ci.draw_circle(p, r * 0.75, Parts.CYAN.lightened(0.25 * pulse), true, -1.0, true)
		else:
			ci.draw_circle(p, r * 0.9, Icons.INK, true, -1.0, true)
			ci.draw_arc(p, r * 0.85, 0, TAU, 32, Color(0.85, 0.92, 0.92, 0.9), u * 0.4, true)
	if hover != -1:
		var p := city_screen(hover)
		var size := clampf(screen.y / 28.0, 16.0, 34.0)
		var name := Country.city_name(hover)
		var w := Gfx.text_width(name, size)
		var y := p.y - u * 7.0
		var box := Rect2(p.x - w / 2.0 - size * 0.5, y - size * 1.05, w + size, size * 1.45)
		ci.draw_rect(box, Color(Icons.INK, 0.92))
		Gfx.rect_lines(ci, box.position.x, box.position.y, box.size.x, box.size.y, 1.5, Color(Parts.CYAN, 0.7))
		Gfx.text(ci, name, p.x - w / 2.0, y, size, Icons.PAPER)
