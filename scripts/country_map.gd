## The map of Iraq between valleys, as a circuit layout: Iraq is a board
## outlined in cyan with etched copper, every revitalized city powers up the
## circuitry around it, and the rivers turn from dull copper into gold traces.
class_name CountryMap
extends RefCounted

const LON0 := 38.79
const LAT1 := 37.38
const KX := 0.84 # cos(33°)
const LONG_SIDE := 260.0

const BG := Color8(0x0e, 0x0b, 0x1c)
const GRID := Color8(0x1a, 0x15, 0x30)
const LAND := Color8(0x1e, 0x24, 0x42)
const LAND_D := Color8(0x1a, 0x1f, 0x3a)
const ETCH := Color8(0x34, 0x3d, 0x68)
const EDGE := Color8(0x22, 0xa0, 0xa6)
const POWER := Color8(0x22, 0x34, 0x5a)
const LIT := Color8(0x2d, 0xe2, 0xe6)
const HI := Color8(0xa8, 0xf8, 0xff)
const BED := Color8(0x5a, 0x44, 0x22)
const WATER := Color8(0xe8, 0xb6, 0x30)
const WATER_L := Color8(0xf6, 0xd5, 0x5c)

var texture: ImageTexture
var img_size: Vector2
## Image pixels per (lon·cosφ, lat) degree, and image-space origin.
var deg: float
var origin: Vector2
var screen: Vector2


func _init(done: Array, seed: int, scr: Vector2) -> void:
	screen = Vector2(maxf(scr.x, 1.0), maxf(scr.y, 1.0))
	if screen.x >= screen.y:
		img_size = Vector2(LONG_SIDE, roundf(LONG_SIDE * screen.y / screen.x))
	else:
		img_size = Vector2(roundf(LONG_SIDE * screen.x / screen.y), LONG_SIDE)
	var wdeg := (48.57 - LON0) * KX
	var hdeg := LAT1 - 29.06
	deg = minf(img_size.x * 0.92 / wdeg, img_size.y * 0.92 / hdeg)
	origin = (img_size - Vector2(wdeg, hdeg) * deg) / 2.0
	_paint(done, seed)


func to_img(geo: Vector2) -> Vector2:
	return origin + Vector2((geo.x - LON0) * KX, LAT1 - geo.y) * deg


func to_geo(p: Vector2) -> Vector2:
	var d := (p - origin) / deg
	return Vector2(d.x / KX + LON0, LAT1 - d.y)


## Image pixel → screen scale.
func px() -> float:
	return screen.x / img_size.x


func city_screen(i: int) -> Vector2:
	var c: Array = Country.CITIES[i]
	return to_img(Vector2(c[1], c[2])) * px()


func stale(scr: Vector2) -> bool:
	return (screen - scr).length() > 1.0


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return (a + ab * t - p).length()


func _paint(done: Array, seed: int) -> void:
	var w := int(img_size.x)
	var h := int(img_size.y)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var border := PackedVector2Array()
	for g in Country.BORDER:
		border.append(to_img(g))
	var mask := PackedByteArray()
	mask.resize(w * h)
	for y in h:
		for x in w:
			mask[y * w + x] = 1 if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), border) else 0
	# Distance to the nearest river, stamped around each segment (only nearby pixels matter).
	var river_d := PackedFloat32Array()
	river_d.resize(w * h)
	river_d.fill(INF)
	for r in [Country.TIGRIS, Country.EUPHRATES, Country.SHATT]:
		for s in range(r.size() - 1):
			var a := to_img(r[s])
			var b := to_img(r[s + 1])
			for y in range(maxi(int(minf(a.y, b.y)) - 3, 0), mini(int(maxf(a.y, b.y)) + 4, h)):
				for x in range(maxi(int(minf(a.x, b.x)) - 3, 0), mini(int(maxf(a.x, b.x)) + 4, w)):
					var k := y * w + x
					river_d[k] = minf(river_d[k], _seg_dist(Vector2(x + 0.5, y + 0.5), a, b))
	var healed := []
	for i in Country.CITY_COUNT:
		if done[i]:
			var c: Array = Country.CITIES[i]
			healed.append(to_img(Vector2(c[1], c[2])))
	var radius := deg * 0.75
	for y in h:
		for x in w:
			var k := y * w + x
			var p := Vector2(x + 0.5, y + 0.5)
			var n := Rng.fbm(x * 0.06, y * 0.06, seed + 3, 3)
			var hsh := Rng.hashf(x, y, seed)
			# Etched copper on a 6 px grid.
			var nx := x / 6
			var ny := y / 6
			var lx := x % 6
			var ly := y % 6
			var etched := (ly == 3 and ((lx >= 3 and _right(nx, ny, seed)) or (lx <= 3 and nx > 0 and _right(nx - 1, ny, seed)))) \
				or (lx == 3 and ((ly >= 3 and _down(nx, ny, seed)) or (ly <= 3 and ny > 0 and _down(nx, ny - 1, seed))))
			var col: Color
			if not mask[k]:
				col = GRID if x % 12 == 0 or y % 12 == 0 else BG
			else:
				var on_border := x == 0 or y == 0 or x == w - 1 or y == h - 1 \
					or not mask[k - 1] or not mask[k + 1] or not mask[k - w] or not mask[k + w]
				# Power spreads around revitalized cities (noisy edge).
				var g := -1.0
				for c in healed:
					g = maxf(g, 1.0 - (p - c).length() / radius)
				g += (n - 0.5) * 0.45
				var river := river_d[k]
				if on_border:
					col = EDGE
				elif river < 1.1:
					col = WATER if g > 0.0 else BED
				elif river < 1.8 and g > 0.0:
					col = WATER_L
				elif g > 0.08:
					if etched:
						col = HI if hsh < 0.15 else LIT
					else:
						col = HI if hsh < 0.02 else POWER
				elif g > 0.0:
					col = ETCH.lerp(LIT, 0.5) if etched else LAND.lerp(POWER, 0.5)
				elif etched:
					col = ETCH
				elif n < 0.4:
					col = LAND_D
				else:
					col = LAND
			img.set_pixel(x, y, col)
	texture = ImageTexture.create_from_image(img)


static func _right(x: int, y: int, seed: int) -> bool:
	return Rng.hashf(x, y, seed + 20) < 0.35


static func _down(x: int, y: int, seed: int) -> bool:
	return Rng.hashf(x, y, seed + 21) < 0.32


## The city under the mouse, or -1.
func hovered(mouse: Vector2) -> int:
	for i in Country.CITY_COUNT:
		if (mouse - city_screen(i)).length() < px() * 5.0:
			return i
	return -1


## City markers: a green LED when revitalized, a glowing cyan node when open, a
## silver pad otherwise;
## the hovered city's name above it.
func draw_markers(ci: CanvasItem, done: Array, time: float, hover: int) -> void:
	var p_ := px()
	var open := Country.unlocked(done)
	for i in Country.CITY_COUNT:
		var p := city_screen(i)
		var pulse := 0.5 + 0.5 * sin(time * 1.8 + i)
		var lift := 1.2 if hover == i else 1.0
		var r := p_ * 2.4 * lift
		if done[i]:
			var s := maxf(p_ * 1.1 * lift, 1.0)
			Gfx.spr_scaled(ci, "Led", p.x - 3.5 * s, p.y - 3.5 * s, s)
		elif open[i]:
			ci.draw_circle(p, r * (2.2 + 0.4 * pulse), Color(0.18, 0.89, 0.90, 0.12 + 0.08 * pulse))
			ci.draw_circle(p, r * 1.5, Color(0.18, 0.89, 0.90, 0.25 + 0.15 * pulse))
			ci.draw_circle(p, r * 1.08, Color(0.05, 0.04, 0.1, 0.7))
			ci.draw_circle(p, r, Color(0.18, 0.89, 0.90, 1.0))
			ci.draw_circle(p - Vector2(r, r) * 0.3, r * 0.35, Color(0.66, 0.97, 1.0, 0.9))
		else:
			ci.draw_circle(p, r * 1.08, Color(0.05, 0.04, 0.1, 0.6))
			ci.draw_circle(p, r * 0.85, Color(0.83, 0.85, 0.9, 0.92))
			ci.draw_circle(p, r * 0.35, Color(0.2, 0.21, 0.28, 1.0))
	if hover != -1:
		var p := city_screen(hover)
		var size := clampf(screen.y / 30.0, 16.0, 30.0)
		var name := Country.city_name(hover)
		var x := p.x - Gfx.text_width(name, size) / 2.0
		var y := p.y - p_ * 5.5
		Gfx.text(ci, name, x + 2.0, y + 2.0, size, Color(0.03, 0.02, 0.06, 0.8))
		Gfx.text(ci, name, x, y, size, Color(1.0, 0.98, 0.93, 1.0))
