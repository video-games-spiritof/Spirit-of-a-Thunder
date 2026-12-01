## Power spreading over the board: along the traces, and around powered places.
## Nothing grows out of the board: only its copper lights up.
class_name Life
extends RefCounted

const GROW_RATE := 0.7
## The CPU's steps, in cells from its plaza: a first ring, a second ring, then the rest.
const TEMPLE_TREES := 4.0
const TEMPLE_FLOWERS := 8.5
const INF := 1.0e9

## Power per cell, 0..1 (animated).
var green: PackedFloat32Array
## Chebyshev distance to the nearest water cell (capped).
var dwater: PackedInt32Array
## A faint current over the rest of the stage once all its places are alive, 0..1.
var meadow: PackedFloat32Array
var _meadow_start: PackedFloat32Array
var _meadow_on := false
var _goal_g: PackedFloat32Array
var _start: PackedFloat32Array
var _hash: PackedFloat32Array
var _refresh_timer := 0.0


## Distance from a cell centre to a site's rectangle, in cells (0 inside).
static func dist_to_site(i: int, s: World.Site) -> float:
	var px := World.cx(i) + 0.5
	var py := World.cy(i) + 0.5
	var dx := maxf(maxf(s.x - px, 0.0), px - (s.x + s.w))
	var dy := maxf(maxf(s.y - py, 0.0), py - (s.y + s.h))
	return sqrt(dx * dx + dy * dy)


func _init(world: World) -> void:
	var n := World.n()
	green.resize(n)
	meadow.resize(n)
	_goal_g.resize(n)
	_start.resize(n)
	_meadow_start.resize(n)
	_meadow_start.fill(INF)
	dwater.resize(n)
	dwater.fill(255)
	_hash.resize(n)
	var seed := world.seed & 0xFFFFFFFF
	for i in n:
		var x := World.cx(i)
		var y := World.cy(i)
		_hash[i] = Rng.hashf(x, y, seed ^ 0x11FE)


## Recompute where life should be, scheduling growth as a gentle wave.
func refresh(world: World, river: River, now: float) -> void:
	var n := World.n()
	# Distance to water (8-connected BFS, capped at 6).
	dwater.fill(255)
	var q: Array[int] = []
	for i in n:
		if river.water[i]:
			dwater[i] = 0
			q.append(i)
	var head := 0
	while head < q.size():
		var c := q[head]
		head += 1
		var d := dwater[c]
		if d >= 6:
			continue
		var x := World.cx(c)
		var y := World.cy(c)
		for oy in range(-1, 2):
			for ox in range(-1, 2):
				var nx := x + ox
				var ny := y + oy
				if nx < 0 or ny < 0 or nx >= World.W or ny >= World.H:
					continue
				var m := World.idx(nx, ny)
				if dwater[m] > d + 1:
					dwater[m] = d + 1
					q.append(m)

	for i in n:
		var h := _hash[i]
		var g := 0.0
		var delay := 0.2 + h * 0.6
		if not river.water[i] and dwater[i] <= 1:
			g = 1.0
		for k in world.sites.size():
			var s: World.Site = world.sites[k]
			var d := dist_to_site(i, s)
			if s.state == World.FILLING:
				if d <= 1.6 * s.progress():
					g = 1.0
					delay = minf(delay, 0.1)
			elif s.state == World.ALIVE and s.kind == World.TEMPLE:
				# The CPU powers its stage in steps: a first ring, a second ring,
				# then the whole stage.
				var j := h - 0.5
				if d <= TEMPLE_TREES + j:
					g = 1.0
					delay = 0.3 + d * 0.3 + h * 0.3
				elif d <= TEMPLE_FLOWERS + j * 1.5:
					g = 1.0
					delay = 4.0 + (d - TEMPLE_TREES) * 0.4 + h * 0.4
				elif g == 0.0:
					# Away from the traces, power comes last.
					g = 1.0
					delay = 12.0 + (d - TEMPLE_FLOWERS) * 0.45 + h * 0.4
			elif s.state == World.ALIVE:
				var r := World.bloom_radius(s.kind) + (h - 0.5) * 1.4
				if d <= r:
					g = 1.0
					delay = d * 0.35 + h * 0.3
		if river.water[i]:
			g = 0.0
		if g > _goal_g[i]:
			_start[i] = now + delay
		if g < _goal_g[i]:
			_start[i] = minf(_start[i], now)
		_goal_g[i] = g

	# Every place on this stage is alive: a faint current spreads out from the
	# powered paths over the rest of the board.
	if not _meadow_on and world.all_alive():
		_meadow_on = true
		var dist := PackedInt32Array()
		dist.resize(n)
		dist.fill(-1)
		var mq: Array[int] = []
		for i in n:
			if _goal_g[i] > 0.5 or river.water[i]:
				dist[i] = 0
				mq.append(i)
		var mh := 0
		while mh < mq.size():
			var c := mq[mh]
			mh += 1
			for m in World.nbrs4(c):
				if m != World.NONE and dist[m] == -1:
					dist[m] = dist[c] + 1
					mq.append(m)
		for i in n:
			var dd := 12.0 if dist[i] == -1 else float(dist[i])
			_meadow_start[i] = now + 1.5 + dd * 0.3 + _hash[i] * 0.6


## Jump straight to the grown state (menu backdrop).
func settle() -> void:
	green = _goal_g.duplicate()
	_start.fill(0.0)


## Advance sites and growth. Returns the sites that just came alive.
func update(world: World, river: River, dt: float, now: float) -> Array:
	var awakened := []
	var filling := false
	for k in world.sites.size():
		var s: World.Site = world.sites[k]
		if s.state == World.FILLING:
			s.t += dt
			filling = true
			if s.t >= World.fill_time(s.kind):
				s.state = World.ALIVE
				s.t = 0.0
				# The Ethernet port refunds its branch on the stage it leads to instead.
				river.points += World.reward(s.kind)
				if s.kind == World.TEMPLE:
					river.points += world.temple_bonus
				awakened.append(k)
		elif s.state == World.ALIVE:
			s.t += dt
	_refresh_timer -= dt
	if not awakened.is_empty() or (filling and _refresh_timer <= 0.0):
		_refresh_timer = 0.25
		refresh(world, river, now)

	var n := World.n()
	var step := dt * GROW_RATE
	if _meadow_on:
		for i in n:
			if now >= _meadow_start[i]:
				meadow[i] = minf(meadow[i] + dt * 0.6, 1.0)
	for i in n:
		if now < _start[i]:
			continue
		green[i] += clampf(_goal_g[i] - green[i], -step * 2.0, step)
	return awakened
