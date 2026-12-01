## Particles and light effects (no creatures). All positions are in world pixels.
class_name Effects
extends RefCounted

## SPARK: falling sparks (pink or cyan); JET: the core's spark jets.
enum P { SPARK, SPARKLE, BUBBLE, DUST, RIPPLE, JET }

const GRAVITY := 70.0
const TILE := 16.0


class Particle:
	var kind: int
	## Spark colour (0: magenta, 1: cyan).
	var variant := 0
	var x: float
	var y: float
	var vx := 0.0
	var vy := 0.0
	var life := 0.0
	var max_life := 1.0
	var phase := 0.0

	## Height above the board of a jet spark (phase keeps v0 + life).
	func height() -> float:
		var v0 := phase - life
		return maxf(v0 * life - GRAVITY * 0.5 * life * life, 0.0)


var particles: Array = []
var _rng: Rng
var _emit := PackedFloat32Array()
var _ripple_acc := 0.0
var _jet_acc := 0.0


## Pixel geometry of a site: centre and radii of its socket.
static func site_geom(s: World.Site) -> Rect2:
	var c := s.center() * TILE
	return Rect2(c.x, c.y, s.w * TILE / 2.0 - 2.0, s.h * TILE / 2.0 - 2.0) # (cx, cy, rx, ry)


func _init(seed: int) -> void:
	_rng = Rng.new(seed ^ 0xFA)
	_emit.resize(8)


func _particle(kind: int, x: float, y: float, vx: float, vy: float, max_life: float, phase := 0.0, variant := 0) -> void:
	var p := Particle.new()
	p.kind = kind
	p.x = x
	p.y = y
	p.vx = vx
	p.vy = vy
	p.max_life = max_life
	p.phase = phase
	p.variant = variant
	particles.append(p)


## A burst of light over a newly powered place.
func awaken(world: World, k: int) -> void:
	var g := site_geom(world.sites[k])
	for _i in 48:
		var a := _rng.range_f(0.0, TAU)
		var v := _rng.range_f(10.0, 40.0)
		_particle(P.SPARKLE, g.position.x, g.position.y, cos(a) * v, sin(a) * v - 10.0, _rng.range_f(1.0, 2.0))


## Spark points of the core (world pixels). The CPU has none.
static func fountains(s: World.Site) -> Array:
	var out := []
	if s.kind == World.SHRINE:
		var g := site_geom(s)
		out.append(Vector2(g.position.x - 2.0 * TILE, g.position.y + 1.6 * TILE))
		out.append(Vector2(g.position.x + 1.6 * TILE, g.position.y - 2.0 * TILE))
	return out


func _jet(x: float, y: float, v0: float) -> void:
	var a := _rng.range_f(0.0, TAU)
	var spread := _rng.range_f(2.0, 9.0)
	_particle(P.JET, x, y, cos(a) * spread, sin(a) * spread * 0.7, 2.0 * v0 / GRAVITY, v0)


func update(dt: float, world: World, water: PackedByteArray) -> void:
	# Ripples of light: a few rings at a time on random trace cells.
	var wet := water.count(1)
	_ripple_acc += dt * minf(wet * 0.03, 2.5)
	while _ripple_acc >= 1.0:
		_ripple_acc -= 1.0
		for _i in 12:
			var i := _rng.below(water.size())
			if water[i]:
				var x := (World.cx(i) + _rng.range_f(0.25, 0.75)) * TILE
				var y := (World.cy(i) + _rng.range_f(0.25, 0.75)) * TILE
				_particle(P.RIPPLE, x, y, 0, 0, _rng.range_f(1.2, 1.8))
				break

	# Emitters: falling sparks, bubbles of light, and rising light while a place fills.
	for k in world.sites.size():
		if k >= _emit.size():
			break
		var s: World.Site = world.sites[k]
		var g := site_geom(s)
		var rate := 0.0
		if s.state == World.FILLING:
			rate = 10.0
		elif s.state == World.ALIVE:
			match s.kind:
				World.OLD_TREE: rate = 1.6
				World.BASIN: rate = 3.0
				World.FALL: rate = 6.0
		if rate == 0.0:
			continue
		_emit[k] += dt * rate
		while _emit[k] >= 1.0:
			_emit[k] -= 1.0
			if s.state == World.FILLING:
				_particle(P.SPARKLE, g.position.x + _rng.range_f(-g.size.x, g.size.x), g.position.y + _rng.range_f(-g.size.y, g.size.y), 0, -_rng.range_f(8.0, 16.0), _rng.range_f(0.8, 1.6))
			elif s.kind == World.OLD_TREE:
				# Sparks falling from the Tesla coil.
				_particle(P.SPARK, g.position.x + _rng.range_f(-16.0, 16.0), g.position.y - 26.0 + _rng.range_f(-6.0, 6.0), _rng.range_f(2.0, 6.0), _rng.range_f(5.0, 9.0), _rng.range_f(4.0, 7.0), _rng.range_f(0.0, TAU), 1 if _rng.f() < 0.3 else 0)
			else:
				_particle(P.BUBBLE, g.position.x + _rng.range_f(-3.0, 3.0), g.position.y + _rng.range_f(-2.0, 2.0), 0, -_rng.range_f(3.0, 7.0), _rng.range_f(0.6, 1.2))

	# Sparks around a living core, bursting out of the board as its power
	# sweeps the stage. (The CPU powers its stage without any.)
	var jets := []
	for s in world.sites:
		if s.state != World.ALIVE or s.kind != World.SHRINE:
			continue
		for f in fountains(s):
			jets.append([f.x, f.y, 7.0])
		if s.t < 12.0:
			var r: float = s.t / 0.35 * TILE
			var g := site_geom(s)
			var fade: float = 1.0 - s.t / 12.0
			for _i in 6:
				var a := _rng.range_f(0.0, TAU)
				var x := g.position.x + cos(a) * r
				var y := g.position.y + sin(a) * r
				if x > 8.0 and y > 8.0 and x < World.W * TILE - 8.0 and y < World.H * TILE - 8.0:
					jets.append([x, y, 5.0 * fade])
	for j in jets:
		_jet_acc += dt * j[2]
		while _jet_acc >= 1.0:
			_jet_acc -= 1.0
			_jet(j[0], j[1], _rng.range_f(26.0, 38.0))

	for p in particles:
		p.life += dt
		p.phase += dt
		match p.kind:
			P.SPARK:
				p.x += (p.vx + sin(p.phase * 2.0) * 8.0) * dt
				p.y += p.vy * dt
			P.SPARKLE:
				p.vx *= 1.0 - dt * 2.0
				p.vy *= 1.0 - dt * 1.0
				p.x += p.vx * dt
				p.y += p.vy * dt
			P.BUBBLE:
				p.y += p.vy * dt
			P.JET:
				p.x += p.vx * dt
				p.y += p.vy * dt
			P.DUST:
				p.vx *= 1.0 - dt * 4.0
				p.vy *= 1.0 - dt * 4.0
				p.x += p.vx * dt
				p.y += p.vy * dt
	particles = particles.filter(func(p): return p.life < p.max_life)


## A puff of smoke: the stream can't go this way.
func puff(x: float, y: float) -> void:
	for _i in 8:
		var a := _rng.range_f(0.0, TAU)
		var v := _rng.range_f(8.0, 20.0)
		_particle(P.DUST, x, y, cos(a) * v, sin(a) * v - 4.0, _rng.range_f(0.4, 0.8))


## A shimmer travelling along a cell (used by the ending wave).
func sparkle_at(x: float, y: float) -> void:
	_particle(P.SPARKLE, x, y, _rng.range_f(-4.0, 4.0), -_rng.range_f(6.0, 14.0), _rng.range_f(0.8, 1.5))
