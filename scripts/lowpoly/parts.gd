## Every electronic part of the boards, as holograms built in code. One unit is
## one cell; parts stand on y = 0. A part is drawn dark and complete from the
## start: powering it only lights it, piece by piece. Nothing ever pops up.
class_name Parts
extends RefCounted

const GOLD := Color("ffcf3f")
const PINK := Color("ff4fa8")
const CYAN := Color("45dcff")
const WHITE := Color("f4fff9")
const POP := [Color("ff4fa8"), Color("45dcff"), Color("ffcf3f")]

## Neon of each region: marshes green, plains cyan, desert magenta, mountains violet.
const ACCENT := {
	World.Biome.MARSHES: Color("25f5a8"),
	World.Biome.PLAINS: Color("2fdcf5"),
	World.Biome.DESERT: Color("ff45a4"),
	World.Biome.MOUNTAINS: Color("9d74ff"),
}

static var _cache := {}


static func accent(biome: int) -> Color:
	return ACCENT[biome]


## The glass and the edges of part `name`, in a region's colours: [faces, edges].
static func meshes(name: String, biome: int) -> Array:
	var key := "%s%d" % [name, biome]
	if not _cache.has(key):
		var k := MeshKit.new()
		k.accent = accent(biome)
		_make(k, name)
		if k._v.is_empty():
			push_warning("No part called " + name)
			k.box(Vector3.ONE * 0.2, Transform3D(), Color.MAGENTA)
		_cache[key] = [k.faces(), k.edges()]
	return _cache[key]


static func _spin(i: int, n: int, r: float, y := 0.0, from := 0.0) -> Vector3:
	var a := TAU * i / n + from
	return Vector3(cos(a) * r, y, sin(a) * r)


static func _make(k: MeshKit, name: String) -> void:
	var flat := Vector3.ZERO
	match name:
		"Pad":
			k.cyl(0.52, 0.58, 0.1, 8, MeshKit.at(Vector3(0, 0.05, 0)), GOLD)
			k.cyl(0.3, 0.34, 0.1, 8, MeshKit.at(Vector3(0, 0.15, 0)), Color("fff6cf"))
			for i in 6:
				k.cyl(0.09, 0.1, 0.12, 6, MeshKit.at(_spin(i, 6, 0.82, 0.06, 0.5)))
		"Socket": # CPU socket, 3 x 2 cells
			k.box(Vector3(2.8, 0.14, 1.8), MeshKit.at(Vector3(0, 0.07, 0)))
			for i in 11:
				for s in [-1.0, 1.0]:
					k.box(Vector3(0.1, 0.06, 0.16), MeshKit.at(Vector3(-1.2 + i * 0.24, 0.17, s * 0.74)), GOLD, i * 0.05, 0.1, false)
			k.slab(1.25, 0.22, 0.12, 0.14, MeshKit.NONE, 0.5, 0.16, Vector3(-0.45, 0, 0))
			k.slab(0.62, 0.06, 0.04, 0.36, k.accent, 0.75, 0.1, Vector3(-0.45, 0, 0))
			for i in 3:
				k.box(Vector3(0.42, 0.24, 0.26), MeshKit.at(Vector3(0.82, 0.26, -0.42 + i * 0.42)), POP[i], 0.55 + i * 0.12)
		"Regulator": # power regulator, 2 x 2
			k.cyl(0.82, 0.88, 0.12, 8, MeshKit.at(Vector3(0, 0.06, 0)))
			k.ring(0.56, 0.17, 10, MeshKit.at(Vector3(0, 0.3, 0)), GOLD, 0.25)
			k.cyl(0.2, 0.24, 0.62, 8, MeshKit.at(Vector3(0, 0.43, 0)))
			k.cyl(0.13, 0.16, 0.1, 8, MeshKit.at(Vector3(0, 0.79, 0)), k.accent, 0.7)
		"Capacitors": # capacitor bank, 3 x 3
			var n := 0
			for c in [[-0.72, -0.42, 0.4, 1.35], [0.32, -0.72, 0.37, 1.08], [0.86, 0.28, 0.32, 0.84], [-0.2, 0.55, 0.34, 0.95]]:
				var o := Vector3(c[0], 0, c[1])
				var w := 0.15 + n * 0.2
				k.cyl(c[2], c[2], c[3] * 0.58, 8, MeshKit.at(o + Vector3(0, c[3] * 0.29, 0)), MeshKit.NONE, w)
				k.cyl(c[2] * 1.02, c[2] * 1.02, c[3] * 0.24, 8, MeshKit.at(o + Vector3(0, c[3] * 0.7, 0)), POP[n % 3], w)
				k.cyl(c[2] * 0.84, c[2], c[3] * 0.18, 8, MeshKit.at(o + Vector3(0, c[3] * 0.91, 0)), MeshKit.NONE, w)
				k.box(Vector3(c[2] * 1.2, 0.03, 0.05), MeshKit.at(o + Vector3(0, c[3] + 0.02, 0), Vector3(0, 0.8, 0)), WHITE, w, 0.1, false)
				n += 1
			k.ring(0.28, 0.1, 8, MeshKit.at(Vector3(-0.98, 0.12, 0.75)), GOLD, 0.8)
		"LedMatrix": # 3 x 3
			k.box(Vector3(2.7, 0.14, 2.7), MeshKit.at(Vector3(0, 0.07, 0)))
			for i in 5:
				for j in 5:
					k.slab(0.36, 0.2, 0.06, 0.14, POP[(i * 2 + j * 3) % 3], 0.05 + 0.25 * Vector2(i - 2, j - 2).length(), 0.14, Vector3(-1.0 + i * 0.5, 0, -1.0 + j * 0.5))
		"Coil": # Tesla coil, 2 x 2
			k.cyl(0.66, 0.78, 0.22, 8, MeshKit.at(Vector3(0, 0.11, 0)))
			k.cyl(0.48, 0.58, 0.16, 8, MeshKit.at(Vector3(0, 0.3, 0)))
			k.cyl(0.2, 0.29, 1.6, 8, MeshKit.at(Vector3(0, 1.18, 0)))
			for i in 8:
				k.ring(0.36 - 0.015 * i, 0.045, 8, MeshKit.at(Vector3(0, 0.52 + i * 0.185, 0)), GOLD, 0.08 + i * 0.09)
			k.ring(0.44, 0.16, 8, MeshKit.at(Vector3(0, 2.1, 0)), MeshKit.NONE, 0.8)
			k.gem(0.22, 0.24, 6, MeshKit.at(Vector3(0, 2.36, 0)), WHITE, 0.9)
		"Memory": # memory bank, 4 x 3
			k.box(Vector3(3.6, 0.1, 2.7), MeshKit.at(Vector3(0, 0.05, 0)))
			for i in 4:
				var z := -0.96 + i * 0.64
				var w := i * 0.2
				k.box(Vector3(3.2, 0.14, 0.3), MeshKit.at(Vector3(0, 0.17, z)), GOLD, w + 0.05)
				k.box(Vector3(3.0, 0.78, 0.1), MeshKit.at(Vector3(0, 0.63, z)), MeshKit.NONE, w + 0.08)
				for j in 4:
					k.box(Vector3(0.48, 0.42, 0.15), MeshKit.at(Vector3(-1.08 + j * 0.72, 0.64, z)), MeshKit.NONE, w + 0.08, 0.15)
				k.box(Vector3(2.9, 0.08, 0.13), MeshKit.at(Vector3(0, 1.06, z)), POP[i % 3], w + 0.12)
		"Cpu": # the huge CPU, 6 x 6
			k.slab(5.85, 0.24, 0.05, 0.0)
			for i in 14:
				var u := -2.55 + i * 5.1 / 13.0
				var w := 0.05 + 0.75 * absf(u) / 2.55
				for s in [-1.0, 1.0]:
					k.box(Vector3(0.16, 0.06, 0.62), MeshKit.at(Vector3(u, 0.27, s * 2.45)), GOLD, w, 0.12, false)
					k.box(Vector3(0.62, 0.06, 0.16), MeshKit.at(Vector3(s * 2.45, 0.27, u)), GOLD, w, 0.12, false)
			k.slab(4.0, 0.34, 0.12, 0.24, MeshKit.NONE, 0.3, 0.12)
			k.slab(3.3, 0.26, 0.2, 0.58, MeshKit.NONE, 0.5, 0.16)
			k.bolt(1.05, 0.84, GOLD, 0.85, PI / 4.0)
		"Core": # the core, 3 x 3
			k.slab(2.5, 0.16, 0.05, 0.0)
			k.slab(1.7, 0.22, 0.12, 0.16, MeshKit.NONE, 0.2)
			for i in 4:
				var p := _spin(i, 4, 1.38, 0.0, PI / 4.0)
				k.cyl(0.05, 0.16, 1.15, 4, MeshKit.at(p + Vector3(0, 0.7, 0)), GOLD, 0.15 + i * 0.12)
			k.gem(0.52, 0.78, 6, MeshKit.at(Vector3(0, 1.3, 0)), WHITE, 0.6)
			k.ring(0.8, 0.05, 12, MeshKit.at(Vector3(0, 1.3, 0)), k.accent, 0.75)
		"SparkGap": # beside the core
			k.cyl(0.36, 0.42, 0.14, 8, MeshKit.at(Vector3(0, 0.07, 0)))
			k.gem(0.14, 0.24, 6, MeshKit.at(Vector3(0, 0.34, 0)), CYAN, 0.8)
		"Transistor": # puzzle points, 2 x 2
			k.slab(1.5, 0.12, 0.05, 0.0)
			for i in 3:
				k.box(Vector3(0.09, 0.42, 0.09), MeshKit.at(Vector3(-0.26 + i * 0.26, 0.32, 0)), GOLD, 0.1)
			k.box(Vector3(0.86, 0.74, 0.44), MeshKit.at(Vector3(0, 0.88, 0)), MeshKit.NONE, 0.1, 0.14)
			k.box(Vector3(0.6, 0.12, 0.46), MeshKit.at(Vector3(0, 1.0, 0)), k.accent, 0.1)
		"Port": # Ethernet port, 2 x 2, opening toward +x
			k.box(Vector3(1.8, 0.1, 1.8), MeshKit.at(Vector3(0, 0.05, 0)))
			for s in [-0.68, 0.68]:
				k.box(Vector3(1.25, 0.82, 0.18), MeshKit.at(Vector3(0.2, 0.51, s)))
			k.box(Vector3(1.25, 0.16, 1.54), MeshKit.at(Vector3(0.2, 1.0, 0)))
			k.box(Vector3(0.16, 0.82, 1.18), MeshKit.at(Vector3(-0.35, 0.51, 0)), GOLD, 0.05)
			for i in 8:
				k.box(Vector3(0.7, 0.04, 0.07), MeshKit.at(Vector3(0.25, 0.13, -0.45 + i * 0.128)), GOLD, i / 8.0, 0.12, false)
			k.box(Vector3(0.05, 0.1, 0.22), MeshKit.at(Vector3(0.84, 1.0, -0.5)), CYAN, 0.1, 0.1, false)
			k.box(Vector3(0.05, 0.1, 0.22), MeshKit.at(Vector3(0.84, 1.0, 0.5)), PINK, 0.4, 0.1, false)
		"Bus": # the Tigris: the main bus along the whole back edge
			k.box(Vector3(24.0, 0.08, 1.8), MeshKit.at(Vector3(12.0, 0.04, 1.0)))
			for x in 24:
				for l in 4:
					k.box(Vector3(0.96, 0.05, 0.2), MeshKit.at(Vector3(x + 0.5, 0.1, 0.4 + l * 0.38)), GOLD, x / 24.0 * 0.95, 0.1, false)
				if x % 2 == 0:
					k.box(Vector3(0.12, 0.5, 0.12), MeshKit.at(Vector3(x + 0.7, 0.25, 1.95)), GOLD, x / 24.0 * 0.95)
