extends SceneTree
## However gently the stick is pushed, his feet carry him: they lift, and the one on the ground stays put.
var ok := true
func check(what: String, good: bool, more := "") -> void:
	print("PASS " if good else "FAIL ", what, "  ", more)
	ok = ok and good
func lean(v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_LEFT_X
	e.axis_value = v
	Input.parse_input_event(e)
func _init() -> void:
	_run()
func _run() -> void:
	await process_frame
	Save.live = false
	Save.data.tutorial = 1
	Save.data.settings.stick = 0
	var game: Node = load("res://main.tscn").instantiate()
	game.course = -1
	root.add_child(game)
	for i in 5: await process_frame
	game.hud.waiting = false
	var h: Hero = game.hero
	await measure(game, "his feet walk", h.sk, [h._bone.foot_L, h._bone.foot_R], 2.0, 0.35)
	var beast := {}
	for c: Dictionary in game.world.creatures:
		if c.kind == "ride": beast = c
	game.player._mount(beast)
	for i in 5: await process_frame
	var view: RideView = null
	for v: Node in game.view.find_children("*", "", true, false):
		if v is RideView and is_same(v.c, beast): view = v
	await measure(game, "his mount walks", view._sk, ["fore_c_L", "fore_c_R", "hind_c_L", "hind_c_R"].map(func(b: String) -> int: return view._bn[b]), 1.6, 0.45)
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)

func measure(game: Node, what: String, sk: Skeleton3D, bones: Array, brisk: float, most: float) -> void:
	var h: Hero = game.hero
	# up to a brisk walk the planted foot must hold; faster than that he is all but running
	for v: float in [0.17, 0.2, 0.3, 0.45, 0.65, 1.0]:
		game.player.pos = Vector2(2, 0.45)
		game.player.gs = 0.0
		lean(v)
		for i in 50: await process_frame
		var slid := 0.0; var went := 0.0; var up := 0.0; var steps := 0
		var feet: Array[Vector3] = []
		var at := Vector3.ZERO
		var low := -1
		for i in 260:
			await process_frame
			var now: Array[Vector3] = []
			for b: int in bones: now.append(sk.global_transform * sk.get_bone_global_pose(b).origin)
			var down := 0
			var top := -INF
			for k in now.size():
				if now[k].y < now[down].y: down = k
				top = maxf(top, now[k].y)
			if i > 0:
				went += Vector2(h.global_position.x - at.x, h.global_position.z - at.z).length()
				if down != low: steps += 1
				var least := INF      # one foot or the other should be holding the ground
				var along := (h.global_position - at).normalized()      # he is turned a little to the camera: only the way he goes counts
				for k in now.size(): least = minf(least, absf((now[k] - feet[k]).dot(along)))
				slid += least
			up = maxf(up, top - now[down].y)
			feet = now; at = h.global_position; low = down
		var speed: float = absf(game.player.gs)
		check("at %.2f m/s %s" % [speed, what], steps > 0 and up > 0.03 and (slid < went * most if speed < brisk else steps > 6), "%d steps over %.2f m, lifted %.2f m, slid %.0f%%" % [steps, went, up, 100.0 * slid / maxf(went, 0.001)])
		lean(0.0)
		for i in 20: await process_frame
