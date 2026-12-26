## Builds hologram parts: dark glass faces plus the edges that outline them.
class_name MeshKit
extends RefCounted

## No glow: the part keeps the region's colour on its edges only.
const NONE := Color(0, 0, 0, 0)

## The colour of ordinary edges.
var accent := Color.WHITE

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _ev := PackedVector3Array()
var _ec := PackedColorArray()
var _euv := PackedVector2Array()
var _euv2 := PackedVector2Array()


static func at(p: Vector3, turn := Vector3.ZERO, scale := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(turn) * Basis.from_scale(scale), p)


func edge(a: Vector3, b: Vector3, col: Color, when := 0.0) -> void:
	var c := Color(col, when)
	for q in [[a, b, 1.0], [a, b, -1.0], [b, a, 1.0], [a, b, 1.0], [b, a, 1.0], [b, a, -1.0]]:
		var d: Vector3 = q[1] - q[0]
		_ev.append(q[0])
		_ec.append(c)
		_euv.append(Vector2(d.x, d.y))
		_euv2.append(Vector2(d.z, q[2]))


## Add triangles as one part. `glow`: the colour its faces take once powered;
## `when`: the progress (0..1) at which it lights; `clear`: how light the glass is.
func part(tris: PackedVector3Array, xf: Transform3D, glow := NONE, when := 0.0, clear := 0.10, outline := true, centres := PackedVector3Array()) -> void:
	var lines := {}
	var lit := glow.a > 0.0
	var face := Color(glow if lit else accent, when)
	for i in range(0, tris.size(), 3):
		var p := [xf * tris[i], xf * tris[i + 1], xf * tris[i + 2]]
		var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
		if n.length_squared() < 1e-12:
			continue
		n = n.normalized()
		var from: Vector3 = xf.origin if centres.is_empty() else xf * centres[i / 3]
		if n.dot((p[0] + p[1] + p[2]) / 3.0 - from) < 0.0:
			n = -n
		for q in p:
			_v.append(q)
			_n.append(n)
			_c.append(face)
			_uv.append(Vector2(0.92 if lit else 0.0, clear))
		if not outline:
			continue
		for e in [[0, 1], [1, 2], [2, 0]]:
			var a: Vector3 = p[e[0]]
			var b: Vector3 = p[e[1]]
			var ka := Vector3i((a * 500.0).round())
			var kb := Vector3i((b * 500.0).round())
			var key := [ka, kb] if ka < kb else [kb, ka]
			if lines.has(key):
				# Edges inside a flat face aren't drawn.
				if lines[key][2].dot(n) > 0.96:
					lines[key][3] = false
			else:
				lines[key] = [a, b, n, true]
	for l in lines.values():
		if l[3]:
			edge(l[0], l[1], glow.lightened(0.25) if lit else accent * 0.85, when)


func box(size: Vector3, xf: Transform3D, glow := NONE, when := 0.0, clear := 0.10, outline := true) -> void:
	var h := size / 2.0
	var t := PackedVector3Array()
	for ax in 3:
		for s in [-1.0, 1.0]:
			var q := []
			for uv in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var v := Vector3.ZERO
				v[ax] = s * h[ax]
				v[(ax + 1) % 3] = uv[0] * h[(ax + 1) % 3]
				v[(ax + 2) % 3] = uv[1] * h[(ax + 2) % 3]
				q.append(v)
			t.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
	part(t, xf, glow, when, clear, outline)


## A cylinder, cone or (4 sides, turned) bevelled slab, centred on its middle.
func cyl(top: float, bottom: float, height: float, sides: int, xf: Transform3D, glow := NONE, when := 0.0, clear := 0.10) -> void:
	var t := PackedVector3Array()
	var hh := height / 2.0
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var a0 := Vector3(cos(a) * bottom, -hh, sin(a) * bottom)
		var b0 := Vector3(cos(b) * bottom, -hh, sin(b) * bottom)
		var a1 := Vector3(cos(a) * top, hh, sin(a) * top)
		var b1 := Vector3(cos(b) * top, hh, sin(b) * top)
		t.append_array([a0, b0, b1, a0, b1, a1, a1, b1, Vector3(0, hh, 0), a0, b0, Vector3(0, -hh, 0)])
	part(t, xf, glow, when, clear)


## A square slab `w` wide, its top narrower by `bevel` on each side.
func slab(w: float, h: float, bevel: float, y: float, glow := NONE, when := 0.0, clear := 0.10, o := Vector3.ZERO) -> void:
	cyl((w / 2.0 - bevel) * sqrt(2.0), w / 2.0 * sqrt(2.0), h, 4, at(o + Vector3(0, y + h / 2.0, 0), Vector3(0, PI / 4.0, 0)), glow, when, clear)


func ring(r: float, thick: float, sides: int, xf: Transform3D, glow := NONE, when := 0.0) -> void:
	var t := PackedVector3Array()
	var c := PackedVector3Array()
	const M := 4
	var pt := func(i: int, j: int) -> Vector3:
		var a := TAU * i / sides
		var b := TAU * (j + 0.5) / M
		return Vector3(cos(a) * (r + cos(b) * thick), sin(b) * thick, sin(a) * (r + cos(b) * thick))
	for i in sides:
		var a := TAU * (i + 0.5) / sides
		var mid := Vector3(cos(a) * r, 0, sin(a) * r)
		for j in M:
			t.append_array([pt.call(i, j), pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j), pt.call(i + 1, j + 1), pt.call(i, j + 1)])
			c.append_array([mid, mid])
	part(t, xf, glow, when, 0.10, true, c)


## A cut crystal: two pyramids base to base.
func gem(r: float, h: float, sides: int, xf: Transform3D, glow := NONE, when := 0.0) -> void:
	var t := PackedVector3Array()
	for i in sides:
		var a := Vector3(cos(TAU * i / sides) * r, 0, sin(TAU * i / sides) * r)
		var b := Vector3(cos(TAU * (i + 1) / sides) * r, 0, sin(TAU * (i + 1) / sides) * r)
		t.append_array([a, b, Vector3(0, h, 0), a, b, Vector3(0, -h, 0)])
	part(t, xf, glow, when, 0.16)


## A lightning bolt lying flat, `s` long from its middle, with some thickness.
func bolt(s: float, y: float, glow: Color, when: float, turn := 0.0) -> void:
	var pts := [Vector2(-0.15, -1.0), Vector2(0.55, -1.0), Vector2(0.12, -0.25), Vector2(0.6, -0.25), Vector2(-0.45, 1.0), Vector2(-0.12, 0.1), Vector2(-0.6, 0.1)]
	var xf := at(Vector3(0, y, 0), Vector3(0, turn, 0))
	var ids := Geometry2D.triangulate_polygon(PackedVector2Array(pts))
	var t := PackedVector3Array()
	for i in ids:
		t.append(Vector3(pts[i].x * s, 0.05, pts[i].y * s))
	part(t, xf, glow, when, 0.03, false)
	for i in pts.size():
		var a: Vector2 = pts[i] * s
		var b: Vector2 = pts[(i + 1) % pts.size()] * s
		edge(xf * Vector3(a.x, 0.06, a.y), xf * Vector3(b.x, 0.06, b.y), glow.lightened(0.3), when)


func faces() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func edges() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _ev
	a[Mesh.ARRAY_COLOR] = _ec
	a[Mesh.ARRAY_TEX_UV] = _euv
	a[Mesh.ARRAY_TEX_UV2] = _euv2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
