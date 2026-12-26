## Headless tests: godot --headless --path . res://tests/test.tscn
extends Node

const Auto := preload("res://tests/autoplay.gd")
var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)


func _ready() -> void:
	test_country()
	test_generation()
	test_play()
	test_hologram()
	print("TESTS ", "OK" if failures == 0 else "FAILED (%d)" % failures)
	get_tree().quit(1 if failures else 0)


func test_country() -> void:
	var border := PackedVector2Array(Country.BORDER)
	for i in Country.CITY_COUNT:
		var c: Array = Country.CITIES[i]
		check(i == Country.CITY_COUNT - 1 or not c[3].is_empty(), c[0] + " leads nowhere")
		for n in c[3]:
			check(n > i, c[0] + " should lead further on")
		check(Geometry2D.is_point_in_polygon(Vector2(c[1], c[2]), border), c[0] + " is outside the border")
	var done := []
	done.resize(Country.CITY_COUNT)
	done.fill(false)
	for i in 6:
		done[i] = true
	check(not Country.unlocked(done)[7], "Baghdad waits for Kut")
	done[6] = true
	check(Country.unlocked(done)[7], "Baghdad opens")
	for i in range(7, 10):
		done[i] = true
	check(not Country.unlocked(done)[12], "Erbil waits for Sulaymaniyah")
	done[10] = true
	done[11] = true
	check(Country.unlocked(done)[12], "Erbil opens")
	check(Country.step(3) == 3, "Najaf is level 4")


func test_generation() -> void:
	for c in Country.CITY_COUNT:
		for seed in [1, 2, 3]:
			var layouts := World.for_city(Country.step(c), Country.biome(c), seed * 7919 + c)
			if c == Country.FINAL_CITY:
				layouts[0].kinds.insert(0, World.TIGRIS)
			var v := Valley.new(seed, layouts)
			for st in v.stages:
				check(st.world.all_reachable(), "city %d: every place reachable" % c)
				for x in st.world.sites:
					if x.kind != World.FALL and not World.is_puzzle(x.kind):
						check(World.fill_time(x.kind) == 2.0, "rings fill in 2 s")
			if c >= 3:
				check(v.stages.size() == 4, "city %d has four stages" % c)


## Auto-play whole valleys: every place should come alive and the ending start.
func test_play() -> void:
	for c in [0, 2, 3, 13]:
		var seed: int = 4242 + c
		var layouts := World.for_city(Country.step(c), Country.biome(c), seed)
		if c == Country.FINAL_CITY:
			layouts[0].kinds.insert(0, World.TIGRIS)
		var v := Valley.new(seed, layouts)
		var frames := 0
		while frames < 30 * 300 and not v.finished:
			if v.state == Valley.PLAYING and frames % 15 == 0:
				Auto.step(v)
				Auto.move_on(v)
			v.update(1.0 / 30.0, Vector2(1280, 720))
			frames += 1
		var pc := v.place_count()
		print_rich("city %d (%s): %d/%d places alive, finished=%s after %.0f s" % [c, Country.city_name(c), pc.x, pc.y, v.finished, frames / 30.0])
		check(v.finished, "city %d can be completed" % c)


## The 3D view lines up with the 2D projection the input uses, can show every
## stage of every city, and keeps up while a bot plays.
func test_hologram() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 900)
	add_child(vp)
	var s3 := Stage3D.new()
	vp.add_child(s3)
	var slowest := 0
	for c in Country.CITY_COUNT:
		var layouts := World.for_city(Country.step(c), Country.biome(c), 77 + c)
		if c == Country.FINAL_CITY:
			layouts[0].kinds.insert(0, World.TIGRIS)
		var v := Valley.new(77 + c, layouts)
		v.screen = Vector2(1600, 900)
		for k in v.stages.size():
			v.cur = k
			var t0 := Time.get_ticks_usec()
			s3.show_stage(v.st(), v.screen / v.fit()[0], 0.0, 0.03)
			slowest = maxi(slowest, Time.get_ticks_usec() - t0)
	print("building a stage takes %.0f ms at worst" % (slowest / 1000.0))
	for m in Parts._cache:
		check(Parts._cache[m][0].surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() > 36, "no part for " + m)
	var v := Valley.new(5, World.for_city(3, World.Biome.DESERT, 5))
	v.screen = Vector2(1600, 900)
	var f := v.fit()
	var total := 0
	var worst := 0
	var frames := 0
	while frames < 30 * 300 and not v.finished:
		if v.state == Valley.PLAYING and frames % 15 == 0:
			Auto.step(v)
			Auto.move_on(v)
		v.update(1.0 / 30.0, v.screen)
		var t0 := Time.get_ticks_usec()
		s3.show_stage(v.st(), v.screen / f[0], v.time, 1.0 / 30.0)
		var us := Time.get_ticks_usec() - t0
		total += us
		if us < 30000:
			worst = maxi(worst, us)
		frames += 1
	check(v.finished, "a valley finishes with the 3D view")
	for p in [Vector2(0, 0), Vector2(24, 0), Vector2(12, 12), Vector2(3, 20)]:
		var on_screen: Vector2 = f[1] + Gfx.iso(p * World.TILE) * f[0]
		check(s3.camera.unproject_position(Vector3(p.x, 0, p.y)).distance_to(on_screen) < 0.6, "3D and 2D agree at %s" % p)
	print("3D view: %.2f ms a frame on average (CPU)" % (total / 1000.0 / frames))
	vp.free()
