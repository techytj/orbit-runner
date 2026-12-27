extends Node3D
## Runs a course. Options after "--":
##   --bot               let the bot play
##   --shot=FILE,SECS    play SECS with the bot, save a picture and quit
##   --course=N          1-15 the levels, 16-18 the secret ones, 101 platforming practice, 102 speed practice,
##                       0, -1 and -2 the hubs of the three worlds
##   --at=X,Y,POWER,ride      start somewhere else, for pictures
##   --close             near camera, for looking at the hero
##   --burst=N           with --shot: N more pictures, three frames apart
##   --press=orbit:1:3    press a button from one second to another (left, right, jump, strike, dash, orbit, down), comma between
##   --pose=NAME         hold one pose at the start
##   --screen=NAME       with --shot: title, pause, settings, results, stars or crown
##   --two               second player joins (bot plays both with --bot)
##   --quality=0-3       Low, Medium, High, Ultra for this run
##   --bench=SECS        bot plays with vsync off, prints frame times and quits

var world: WorldSim
var player: PlayerSim
var path: CoursePath
var view: CourseView
var hero: Hero
var cam: ChaseCamera
var hud: Hud
var sfx: Sfx
var air: Soundscape
var bot: Bot
var fx: Bursts
var bye: Farewell
var joy: Triumph
var tale: Epilogue
var _home := 0           # the world the star map opens on
var stage: Tale      # the ending being played, if one is
var pace := Pace.new()        # draws as fast as it can, and keeps it above sixty
var trip: Voyage             # rockets and beams, in a world's square
var _flown := -1             # the way a rocket has just brought us
var _shown := false
var _seen_at := 0.0
var _every := 3      # frames between burst pictures
var _still := false  # nobody at the controls, for pictures
var course := -1           # see Worlds: below 0 a hub, 0-39 the levels, 100 and 101 practice
var music: Music
var buddy: PlayerSim       # second player, drop-in
var friend: Hero
var two := false
var _pad_two := -1         # the second player's pad; -1 means they have the keyboard
var _bot_two: Bot
var _env: Environment
var _leaving := 0.0        # fading out towards _to
var _to := -1
var _from := 0             # which door you came out of, by where it leads
var _sky: ShaderMaterial
var _lens: CameraAttributesPractical
var _sun: DirectionalLight3D
var _done := 0.0
var _at: PackedStringArray
var secs := 0.0
var _all := false          # all five stars have been celebrated
var _counted := 0          # small stars already counted towards a life
var _breathed := false      # he has met an air bubble in this level, and been told what it is
var _packed := [0, 0]      # the power-up and the spare he takes with him from the square into a level
var _over := false         # starting over after the last life
var _half := {}            # the level being made, until it is handed over
var _before := 0           # stars caught on earlier visits
var _played := 0.0
var _pose := ""
var _burst := 0
var _stop := 0.0       # hit-stop
var _shot := ""
var _shot_at := 0.0
var _bench := 0.0
var _benched := 0.0      # its own clock: the level's starts over when the lives run out
var _screen := ""
var _quiet := false        # the press that left the title screen is not also a jump
var _frames: Array[float] = []
var _cpu: Array[float] = []
var _last_us := 0
var _logic_us := 0
var curtain: Curtain
var quick := false         # no opening and no curtain: tests, pictures and timing runs
var curtained := false     # for the test of the opening, which has no screen
var loading := false       # a level is being built behind the curtain
var _worker: Thread
var ahead := 0.0           # share of the opening spent reading files
var _keep: Array = []      # things loaded early, held so they stay ready

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bot") or a.begins_with("--shot") or a.begins_with("--bench"):
			Save.live = false
	Save.load_all()
	Pads.apply()
	# the engine's own menu actions have no gamepad buttons for choose and back
	for a: Array in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var e := InputEventJoypadButton.new()
		e.button_index = a[1]
		e.device = -1
		if not InputMap.action_has_event(a[0], e): InputMap.action_add_event(a[0], e)
	Input.joy_connection_changed.connect(func(_id: int, on: bool) -> void:
		if not on and not hud.waiting and not get_tree().paused: hud.toggle_pause())
	for a in OS.get_cmdline_user_args():
		if a == "--bot":
			bot = Bot.new()
		elif a.begins_with("--course="):
			course = int(a.trim_prefix("--course=")) - 1
		elif a.begins_with("--at="):
			_at = a.trim_prefix("--at=").split(",")
		elif a.begins_with("--every="):
			_every = int(a.trim_prefix("--every="))
		elif a == "--still":
			_still = true
		elif a == "--close":
			ChaseCamera.close = true
		elif a.begins_with("--burst="):
			_burst = int(a.trim_prefix("--burst="))
		elif a.begins_with("--press="):
			for q in a.trim_prefix("--press=").split(","): _press.append(q.split(":"))
		elif a.begins_with("--pose="):
			_pose = a.trim_prefix("--pose=")
		elif a.begins_with("--shot="):
			_shot = a.trim_prefix("--shot=").get_slice(",", 0)
			_shot_at = float(a.get_slice(",", 1))
			bot = Bot.new()
		elif a == "--two":
			two = true
			_bot_two = Bot.new()
		elif a.begins_with("--quality="):
			Save.live = false
			Save.data.settings.quality = int(a.trim_prefix("--quality="))
		elif a.begins_with("--screen="):
			_screen = a.trim_prefix("--screen=")
			var base := (0 if course > -2 else -1 - course) * Worlds.PER      # pictures only, never saved
			if not Save.live and _screen == "secret":      # every star, and the hidden door not seen yet
				for i in Worlds.LEVELS: Save.data.levels[str(base + i)] = {time = 99.0, medals = 31}
				Save.data.beams = -1
			if not Save.live and _screen in ["beams", "beams3", "lit"]:
				for i in (3 if _screen == "lit" else Worlds.LEVELS): Save.data.levels[str(base + i)] = {time = 99.0}
				Save.data.beams = (0b1111110 if _screen == "beams3" else 0 if _screen == "beams" else 7) << (base / Worlds.PER * Worlds.LEVELS)
				if _screen == "beams3": _screen = "beams"
			if not Save.live and _screen == "folk":
				for i in 5: Save.data.moonlings[str(base + i)] = 1
			if not Save.live and _screen in ["crown", "results"]: Save.data.stars = {"0": 31, "1": 5}      # pictures only, never saved
		elif a.begins_with("--bench="):
			_bench = float(a.trim_prefix("--bench="))
			bot = Bot.new()
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_environment()
	hud = Hud.new()
	add_child(hud)
	quick = quick or _shot != "" or _bench > 0.0 or DisplayServer.get_name() == "headless" and not curtained
	if not quick and course == -1:      # every game begins among the stars, looking at the furthest world he has reached
		course = Atlas.ID
		for i in Worlds.WORLDS: _home = i if Worlds.open(i) else _home
	curtain = Curtain.new()
	add_child(curtain)
	if not quick: curtain.begin()
	hud.restart.connect(func() -> void:
		if quick: _start()
		else: _go(course))
	hud.go_hub.connect(func() -> void: _from = course; _go(Atlas.ID if course == Worlds.TUTORIAL else -1 - Worlds.world(course)))
	hud.changed.connect(_settings)
	hud.begun.connect(func() -> void: cam.on_stage = false)
	hud.two = two
	hud.learn.connect(func() -> void: _go(Worlds.TUTORIAL))
	hud.skip.connect(func() -> void: Lessons.skip(world, player.pos.x))
	hud.second.connect(func() -> void: _join(not two, -1))
	Mixer.setup()
	hud.tick.connect(func(n: StringName) -> void: sfx.play(n))
	air = Soundscape.new()
	add_child(air)
	music = Music.new()
	add_child(music)
	bye = Farewell.new()
	add_child(bye)
	joy = Triumph.new()
	add_child(joy)
	joy.ready_with(bye)
	tale = Epilogue.new()
	add_child(tale)
	tale.over.connect(_next)
	fx = Bursts.new()
	add_child(fx)
	sfx = Sfx.new()
	add_child(sfx)
	cam = ChaseCamera.new()
	add_child(cam)
	_settings()
	if not quick:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		_open_up()
		return
	_start()
	if _shot == "" and _bench == 0.0:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	else:
		for i in 0 if stage or _screen in ["beams", "launch", "arrive", "secret"] else int(maxf(_shot_at - 1.0, 0.0) * 120.0):
			_tick(1.0 / 120.0)
			_react()
		if _shot_at > 3.0 or not _at.is_empty(): hud._title_t = 9.0
	if _screen == "title" or (_shot == "" and _bench == 0.0 and not bot and course < 0):
		hud.intro()
	if _screen == "stars":      # the five-star moment, _shot_at seconds in
		_before = 15
		hud.fresh(15)
		world.medals[4].taken = true
		_starred()
	if _screen == "titleset":      # settings, opened from the title
		hud.intro()
		hud._show(hud._set_box)
	if _screen in ["pause", "settings", "controller"]:
		hud._pause.show()
		hud._show({pause = hud._main_box, settings = hud._set_box, controller = hud._pad_box}[_screen])
	if _screen == "launch": trip.launch(trip._rockets.keys()[0], hero.global_position)
	if _screen == "arrive": trip.arrive(trip._rockets.keys()[-1])
	if _screen.begins_with("ending"):
		var q := _screen.split("_")      # ending_LINE_SECONDS[_CARD]
		tale._t = 12.0; tale._line = int(q[1]); tale._lt = float(q[2]); tale._ct = 2.5
		if q.size() > 3: tale._card = int(q[3])
		tale._words()
	if _screen == "results":
		hud.results(player, 36.53, {record = true}, "Space to continue")
		hud._done_t = 5.0
		cam.snap(player)

## Fade out, change level, fade in.
func _go(to: int) -> void:
	if _leaving <= 0.0:
		_to = to
		_leaving = 0.45
		if quick:
			hud.fade(1.0)
		else:
			hud.busy = true
			var best := Save.level(to)
			var line := Worlds.place(to)
			if _over: line = "Out of lives. Back to the start of the level with %d new ones" % Save.LIVES
			curtain.tint = Tale.HUES[clampi(to / 8 if to >= 0 else -to - 1, 0, 4)] if to < 40 else Color(0.42, 0.66, 1.0)      # each world has its own sky
			curtain.close(Worlds.name(to), line if _over else line + ("  ·  Best %s" % Hud.clock(best.time) if to >= 0 and best.has("time") else ""))

## The opening: the star flies its orbit while the first level is made ready.
func _open_up() -> void:
	loading = true
	await get_tree().process_frame
	music.play(Worlds.track(course))
	Materials.cells()
	Materials.noise()      # generated textures must be started on the main thread
	await _load_level(true)
	if (course < 0 or Atlas.is_map(course)) and not bot:
		hud.intro()
		cam.stage = 1.0
		cam.on_stage = course < 0
	await _settle()
	curtain.ringed.connect(func() -> void: sfx.play(&"reborn"), CONNECT_ONE_SHOT)
	await _raise()

func _raise() -> void:
	await curtain.finish()
	if course >= 0: music.restart()
	await curtain.opened
	hud.busy = false

## True while the level waits, ready, behind the curtain.
func _held() -> bool:
	return curtain.busy and not curtain.opening and _leaving <= 0.0

## Build the next level on another thread, so the curtain keeps moving.
func _load_level(first := false) -> void:
	loading = true
	var out := {}
	_half = out
	CourseView.built = 0.0
	_worker = Thread.new()
	_worker.start(_make.bind(course, _from, out, first))
	while _worker.is_alive():
		curtain.progress = ahead + (1.0 - ahead) * CourseView.built if first else CourseView.built
		await get_tree().process_frame
	_worker.wait_to_finish()
	_half = {}
	_start(out)

## Where the camera will be at up to five places spread along the level.
func _outlook() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	if stage or not Worlds.is_level(course): return out
	var here := Transform3D(Basis(Vector3.UP, path.yaw(player.pos.x)), path.to3(player.pos))
	var away := here.affine_inverse() * cam.global_transform
	var n := world.checkpoints.size()
	for i in mini(n, 5):
		var p: Vector2 = world.checkpoints[i * n / mini(n, 5)].pos
		out.append(Transform3D(Basis(Vector3.UP, path.yaw(p.x)), path.to3(p)) * away)
	return out

var _shown_before := {}
## Every effect is shown once, tiny, behind the curtain. The graphics card prepares a new one the first time it is
## drawn, and that takes long enough to see.
func _rehearse() -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null: return
	var acts: Array[Node3D] = []
	var at := func(n: Node3D) -> void:
		eye.add_child(n)
		n.position = Vector3(0.1 * (acts.size() % 12) - 0.55, 0.0, -3.0)
		acts.append(n)
	for n: Node in find_children("*", "GPUParticles3D", true, false):
		var p := n as GPUParticles3D
		var key := [p.process_material, p.draw_pass_1, p.material_override]
		if p.process_material == null or _shown_before.has(key): continue
		_shown_before[key] = true
		var c := GPUParticles3D.new()
		c.process_material = p.process_material; c.draw_pass_1 = p.draw_pass_1; c.material_override = p.material_override
		c.amount = 4; c.lifetime = 0.5; c.local_coords = p.local_coords
		c.trail_enabled = p.trail_enabled; c.trail_lifetime = p.trail_lifetime
		c.visibility_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)
		at.call(c)
	for n: Node in find_children("*", "GeometryInstance3D", true, false):      # and whatever is still hidden
		var many := n as MultiMeshInstance3D
		if many and not many.is_visible_in_tree() and many.multimesh and many.multimesh.mesh:
			var one := MultiMesh.new()
			one.transform_format = many.multimesh.transform_format
			one.use_colors = many.multimesh.use_colors; one.use_custom_data = many.multimesh.use_custom_data
			one.mesh = many.multimesh.mesh
			one.instance_count = 1
			var q := MultiMeshInstance3D.new()
			q.multimesh = one; q.material_override = many.material_override
			q.scale = Vector3.ONE * 0.01
			at.call(q)
			continue
		var m := n as MeshInstance3D
		if m == null or m.is_visible_in_tree() or m.mesh == null or m.skin != null: continue
		var look := m.material_override if m.material_override else m.get_active_material(0) if m.mesh.get_surface_count() > 0 else null
		if look == null or _shown_before.has(look): continue
		_shown_before[look] = true
		var c := MeshInstance3D.new()
		c.mesh = m.mesh; c.material_override = m.material_override
		c.scale = Vector3.ONE * 0.01
		at.call(c)
	if not fx.rehearse(eye.global_position - eye.global_basis.z * 4.0) and acts.is_empty(): return
	for i in 5: await get_tree().process_frame
	for n in acts: n.queue_free()

## Let the first few pictures, which prepare the graphics card, happen out of sight.
func _settle() -> void:
	loading = false
	hud.busy = true
	await curtain.warm(self)
	await _rehearse()
	# nothing on the curtain moves until frames come quickly and evenly, so nothing can be seen to stutter
	var good := 0
	var from := Time.get_ticks_msec()
	while good < 12 and Time.get_ticks_msec() - from < 2500:
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		good = good + 1 if Time.get_ticks_usec() - t < 18000 else 0
	await pace.fit(get_tree(), _outlook())
	if await pace.let_go(get_tree()): for i in 6: await get_tree().process_frame

func _make(which: int, door: int, out: Dictionary, first: bool) -> void:
	out.world = _world(which)
	Themes.use(out.world.theme)
	out.path = CoursePath.new(out.world.bends, out.world.reach() + 60.0)
	var second: Thread
	if Atlas.is_map(which):
		out.stage = Atlas.new()
		second = Thread.new()      # beside the reading of files; the two share nothing
		second.start(out.stage.make.bind(out.path, _home))
	if first:
		var all := Materials.wanted()
		all.append_array(["res://art/models/hero.glb", "res://art/models/ride.glb"])
		for f in all: ResourceLoader.load_threaded_request(f, "", true)
		for i in all.size():
			_keep.append(ResourceLoader.load_threaded_get(all[i]))
			ahead = 0.6 * (i + 1) / all.size()
	if second: second.wait_to_finish()
	out.view = CourseView.new()
	out.view.folk = Worlds.world(which)
	if Save.data.moonlings.has(str(which)): out.world.captive = {}
	out.view.setup(out.world, out.path)

static func _world(which: int) -> WorldSim:
	var w := Worlds.build(which)
	w.seen = Save.stars(which) if Worlds.is_level(which) else 0
	return w

func _exit_tree() -> void:
	if _worker == null or not _worker.is_started(): return
	# closed while still loading: the loader hands work to the renderer, which only this thread can do, so keep
	# doing it until the loader is finished; just waiting here would lock the two together for good
	while _worker.is_alive():
		RenderingServer.force_sync()
		OS.delay_msec(2)
	_worker.wait_to_finish()
	# nobody will ever use what it made; left lying about, it crashes the engine on its way out
	for k: String in ["view", "stage"]:
		if is_instance_valid(_half.get(k)): _half[k].free()
	_half = {}

func _next() -> void:
	var home := Worlds.world(course)
	if Tale.is_tale(course): _from = Worlds.WAY + home + 1 if home < Worlds.WORLDS - 1 else home * Worlds.PER + Worlds.LEVELS - 1      # out beside the way on
	elif player.secret: _from = player.portal
	elif course == Worlds.TUTORIAL: _from = 0
	elif Worlds.is_secret(course) or not Worlds.is_level(course): _from = course
	else: _from = course + 1
	_go(Atlas.ID if course == Worlds.TUTORIAL else -1 - home)

func _settings() -> void:
	var set: Dictionary = Save.data.settings
	Pads.apply()
	if view: view.reword()
	Mixer.volume("Music", set.music)
	Mixer.volume("Effects", set.sound)
	Mixer.volume("Menu", set.sound)
	Mixer.volume("Ambience", set.ambience)
	cam.shake_scale = set.shake
	var q := int(set.quality)
	var v := get_viewport()
	pace.begin(v, q, quick)
	v.mesh_lod_threshold = [3.0, 2.0, 1.0, 0.7][q]
	_env.ssil_enabled = q >= 2
	_env.ssao_enabled = q >= 1
	_env.ssr_enabled = q >= 3
	_env.volumetric_fog_enabled = q >= 1
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][q], q < 3)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q])
	_sun.directional_shadow_max_distance = [60.0, 85.0, 110.0, 150.0][q]
	_lens.dof_blur_far_enabled = q >= 1

func _start(ready := {}) -> void:
	var began := Time.get_ticks_msec()
	_done = 0.0
	_over = false
	if view:
		view.queue_free()
		hero.queue_free()
		if friend: friend.queue_free()
	world = ready.world if ready else _world(course)
	_light(world.theme)
	path = ready.path if ready else CoursePath.new(world.bends, world.reach() + 60.0)
	if course < 0:
		world.start = world.portals[0].pos + Vector2(-3.0, 0.3)
		for q in world.portals:
			if q.level == _from: world.start = q.pos + Vector2(-3.0, 0.3)
	player = PlayerSim.new(world)
	player.power = _packed[0]
	player.reserve = _packed[1]
	_packed = [0, 0]
	if _at.size() >= 2:
		player.pos = Vector2(float(_at[0]), float(_at[1]))
		player.spawn = player.pos
		if _at.size() > 2: player.power = int(_at[2])
		if _at.size() > 3:      # start in the saddle
			world.creatures.append({kind = "ride", pos = player.pos, vel = Vector2.ZERO, dir = 1.0, state = "idle", alive = true, home = player.pos, grace = 0.0, r = 0.45, t = 0.0})
			player._mount(world.creatures[-1])
	view = ready.view if ready else CourseView.new()
	add_child(view)
	if not ready:
		view.folk = Worlds.world(course)
		if Save.data.moonlings.has(str(course)): world.captive = {}
		view.setup(world, path)
	view.scenery.motes()
	if trip:
		trip.queue_free()
		trip = null
	cam.film = 0.0
	_shown = false
	if course < 0:
		trip = Voyage.new()
		add_child(trip)
		trip.setup(world, path, Worlds.world(course))
		trip.sound = sfx
		trip.shake = cam.bump
		trip.say = hud.title
		trip.doors = view.extras.doors
		trip.go.connect(_fly)
		if _flown >= 0 and not quick: trip.arrive(_flown)
	_flown = -1
	hero = Hero.new()
	add_child(hero)
	hero.setup(player, path)
	_shoes(hero, player)
	view.hero = hero
	hero.force = _pose
	friend = null
	buddy = null
	cam.friend = null
	if two: _add_buddy()
	cam.path = path
	cam.snap(player)
	secs = 0.0
	joy.clear()
	_play_ending(ready.get("stage"))
	_all = false
	_before = world.seen
	_counted = 0
	_breathed = false
	hud.fresh(_before)
	hud.in_hub = course < 0
	hud.where = Worlds.sign(course)
	hud.teaching = course == Worlds.TUTORIAL
	if hud.teaching and Save.data.tutorial == 0:      # offered once, not every time
		Save.data.tutorial = 1
		Save.store()
	var best := Save.level(course)
	hud.title(world.name if world.name != "" else Worlds.name(course), "Best  %s" % Hud.clock(best.time) if best.has("time") else Worlds.place(course))
	if not quick and course >= 0 or stage: hud._title_t = 9.0      # the curtain has already said where this is
	music.play(Worlds.track(course))
	if course >= 0: music.restart()
	sfx.tune(world.theme if course != -1 else "hub")
	air.level(world.theme if course != -1 else "hub", world, path, view.scenery.falls)
	if _bench > 0.0: print("BENCH level built in %d ms" % (Time.get_ticks_msec() - began))

## If this is the end of a world, set its stage.
func _play_ending(made: Tale = null) -> void:
	if stage:
		stage.queue_free()
		stage = null
		_settings()
	tale.hide()
	tale.on = false
	_sky.set_shader_parameter("space", 0.0)
	hud.in_map = Atlas.is_map(course)
	if not Tale.is_tale(course) and not hud.in_map: return
	for i in 240: player.step(PlayerInput.new(), 1.0 / 120.0)      # let him land
	hero.remember()
	stage = made if made else Atlas.new() if hud.in_map else Tale.new()
	add_child(stage)
	stage.setup(path, _home if hud.in_map else Worlds.world(course), hero)
	stage.sound = sfx
	stage.shake = cam.bump
	stage.space = func(out: bool) -> void:
		view.visible = not out
		_env.volumetric_fog_enabled = not out and int(Save.data.settings.quality) >= 1
		_sky.set_shader_parameter("space", 1.0 if out else 0.0)
	_sky.set_shader_parameter("giant_size", 0.0001)
	_sky.set_shader_parameter("hole", 0.0)
	_lens.dof_blur_far_enabled = false
	if stage is Atlas:
		stage.space.call(true)
		(stage as Atlas).chosen.connect(_arrive)
		return
	tale.begin(Worlds.world(course), stage)

func _direct(dt: float) -> void:
	if stage is Atlas:
		var map := stage as Atlas
		map.pad = hud.pad
		map.rouse(not hud.waiting and not loading)
		if _screen == "fly" and map._go < 0.0: map.pick()      # pictures of the flight, _shot_at seconds in
		map.step(dt)
	else:
		if tale.on and not _held() and Input.is_action_just_pressed("jump"): tale.next()
		tale.update(dt)
	hero.force = stage.hero_pose if _pose == "" else _pose
	hero.visible = not stage.hide_hero
	if stage.hero_at != Vector3.INF: hero.global_position = stage.hero_at
	if friend: friend.visible = false
	cam.film = 1.0
	cam._film_at = Vector3.INF      # no gliding between one picture and the next
	cam.film_at = stage.film_at
	cam.film_to = stage.film_to

## Footfalls, on grass or stone, with a little dust when he is moving.
func _shoes(h: Hero, p: PlayerSim) -> void:
	h.stepped.connect(func(hard: float) -> void:
		if p.mode != PlayerSim.GROUND or p.chain < 0:
			return
		var c := world.terrain.chains[p.chain]
		if c.kind != "rail": sfx.foot(c.base == INF and c.kind != "planet", hard * (1.0 if h == hero else 0.6)))

func _add_buddy() -> void:
	buddy = PlayerSim.new(world)
	buddy.lead = player
	buddy.pos = player.pos + Vector2(-1.0, 0.4)
	buddy.spawn = player.spawn
	friend = Hero.new()
	friend.second = true
	add_child(friend)
	friend.setup(buddy, path)
	_shoes(friend, buddy)
	view.friend = friend
	cam.friend = buddy

## Player two drops in or out at any moment. pad = the controller they pressed A on.
func _join(on: bool, pad: int) -> void:
	var pads := Input.get_connected_joypads()
	two = on
	if on: _pad_two = pad if pad >= 0 else (pads[1] if pads.size() > 1 else -1)
	hud.two = two
	if two and buddy == null:
		_add_buddy()
		fx.burst(path.to3(buddy.pos), &"warp")
	elif not two and buddy:
		fx.burst(friend.position, &"warp")
		buddy._drop_all()
		friend.queue_free()
		friend = null
		buddy = null
		view.friend = null
		cam.friend = null

func _input(e: InputEvent) -> void:
	if not two and not hud.waiting and not get_tree().paused and e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A:
		var pads := Input.get_connected_joypads()
		if pads.size() > 1 and e.device == pads[1]:
			_join(true, e.device)
	elif (e is InputEventJoypadButton or e is InputEventJoypadMotion) and e.device == _pad_two and two and e.is_action_pressed("respawn"):
		_join(false, -1)

## How far an action is pressed on one person's own controls (pad -1 = none).
static func _own(action: String, pad: int, keys: bool) -> float:
	var most := 0.0
	for e in InputMap.action_get_events(action):
		if e is InputEventKey and keys and Input.is_physical_key_pressed(e.physical_keycode):
			most = 1.0
		elif e is InputEventJoypadButton and pad >= 0 and Input.is_joy_button_pressed(pad, e.button_index):
			most = 1.0
		elif e is InputEventJoypadMotion and pad >= 0:
			var v := Input.get_joy_axis(pad, e.axis) * signf(e.axis_value)
			if v > (Pads.dead() if e.axis == Pads.across() else 0.3): most = maxf(most, v)
	return most

func _stick_down() -> bool:
	for id in 8:
		if Input.get_joy_axis(id, Pads.along()) > 0.7:
			return true
	return false

func _controls(pad: int, keys: bool) -> PlayerInput:
	var i := PlayerInput.new()
	i.x = _own("right", pad, keys) - _own("left", pad, keys)
	if absf(i.x) > 0.85:
		i.x = signf(i.x)
	i.down = _own("down", pad, keys) > 0.5 or (pad >= 0 and Input.get_joy_axis(pad, Pads.along()) > 0.7)
	i.jump = _own("jump", pad, keys) > 0.5
	i.strike = _own("strike", pad, keys) > 0.5
	i.dash = _own("dash", pad, keys) > 0.5
	i.orbit = _own("orbit", pad, keys) > 0.4
	return i

func _environment() -> void:
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://render/stars.gdshader")
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_QUALITY      # the sky holds still, so its light is worked out once
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.15
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.03
	e.glow_hdr_threshold = 1.1
	e.ssao_enabled = true
	e.ssao_radius = 1.2
	e.ssao_intensity = 2.4
	e.ssil_enabled = true
	# no SDFGI: it can't be told apart in these scenes, and costs a dropped frame whenever it moves along with him
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	e.fog_light_color = Color(0.34, 0.37, 0.62)
	e.fog_sun_scatter = 0.25
	e.fog_density = 0.0016
	e.fog_aerial_perspective = 0.35
	e.fog_sky_affect = 0.0
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.0035
	e.volumetric_fog_albedo = Color(0.80, 0.84, 1.0)
	e.volumetric_fog_anisotropy = 0.55
	e.volumetric_fog_length = 90.0
	e.volumetric_fog_sky_affect = 0.0
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.14
	e.adjustment_saturation = 1.08
	_env = e
	_sky = sm
	var we := WorldEnvironment.new()
	we.environment = e
	var lens := CameraAttributesPractical.new()      # the far distance goes a touch soft
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = 55.0
	lens.dof_blur_far_transition = 90.0
	lens.dof_blur_amount = 0.035
	we.camera_attributes = lens
	_lens = lens
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.look_at_from_position(Vector3(0.72, 0.62, 0.42), Vector3.ZERO)
	sun.light_color = Color(1.0, 0.86, 0.68)
	sun.light_energy = 3.3
	sun.light_angular_distance = 0.6
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_max_distance = 110.0
	add_child(sun)
	_sun = sun

func _light(theme: String) -> void:
	Themes.use(theme)
	var t := Themes.now
	_env.ambient_light_energy = t.ambient
	_env.tonemap_exposure = t.exposure
	_env.fog_light_color = t.fog
	_env.fog_density = t.fog_density
	_env.volumetric_fog_density = t.mist
	_env.volumetric_fog_albedo = t.mist_col
	_sun.look_at_from_position((t.sun_dir as Vector3).normalized(), Vector3.ZERO)
	_sun.light_color = t.sun
	_sun.light_energy = t.sun_power
	for k: Array in [["zenith", t.zenith], ["mid", t.mid], ["far_glow", t.far], ["near_sun", t.near_sun], ["nebula_a", t.nebula_a], ["nebula_b", t.nebula_b],
			["nebula", t.nebula], ["aurora", t.aurora], ["giant_dir", t.giant], ["giant_size", t.giant_size], ["giant_tint", t.giant_tint], ["hole", t.get("hole", 0.0)]]:
		_sky.set_shader_parameter(k[0], k[1])

var _press: Array = []      # for pictures: [button, from, to] in seconds
func _read() -> PlayerInput:
	var i := PlayerInput.new()
	if not _press.is_empty():
		for q: PackedStringArray in _press:
			if _played < float(q[1]) or _played > float(q[2]): continue
			match q[0]:
				"left": i.x = -1.0
				"right": i.x = 1.0
				_: i.set(q[0], true)
		return i
	if hud.waiting or hud.closed:
		_quiet = true
		hud.closed = false
		return i
	if _quiet:      # wait for the menu buttons to be let go, but let him walk
		_quiet = Input.is_action_pressed("jump") or Input.is_action_pressed("dash")
		i.x = Input.get_axis("left", "right")
		return i
	if two:      # one pad: player one has it, player two the keyboard. Two pads: one each, keyboard with player one
		var pads := Input.get_connected_joypads()
		var mine := -1
		for p in pads:
			if p != _pad_two:
				mine = p
				break
		return _controls(mine, _pad_two >= 0 or mine < 0)
	i.x = Input.get_axis("left", "right")
	if absf(i.x) > 0.85:
		i.x = signf(i.x)
	i.down = Input.is_action_pressed("down") or _stick_down()
	i.jump = Input.is_action_pressed("jump")
	i.strike = Input.is_action_pressed("strike")
	i.dash = Input.is_action_pressed("dash")
	i.orbit = Input.is_action_pressed("orbit")
	return i

## The rocket is on its way up: change worlds behind the curtain.
func _fly(level: int) -> void:
	if level == Worlds.MAP:
		_home = Worlds.world(course)
		_go(Atlas.ID)
		return
	_from = Worlds.MAP
	_flown = _from
	_go(-1 - (level - Worlds.WAY))

## Across the star map to a world: he lands by the rocket that brought him.
func _arrive(which: int) -> void:
	_home = which
	_from = Worlds.MAP
	_flown = Worlds.MAP
	_go(-1 - which)

func _tick(dt: float) -> void:
	hero.remember()
	_played += dt
	player.step(PlayerInput.new() if _pose != "" or _still or (bot and player.finished) else (bot.think(player, dt) if bot and _press.is_empty() else _read()), dt)
	if buddy:
		friend.remember()
		var i := PlayerInput.new()
		if bot:
			if _pose == "" and not buddy.finished and _bot_two: i = _bot_two.think(buddy, dt)
		elif not hud.waiting and (_pad_two >= 0 or not Input.get_connected_joypads().is_empty()):
			i = _controls(_pad_two, _pad_two < 0)
		buddy.step(i, dt)
		player.share(buddy)
	world.step(dt)
	if world.trail: world.trail.follow(player, dt)
	if not player.finished:
		secs += dt

## Small stars add up to lives, on every level and on the first world's square.
func _earn() -> void:
	var got := player.dust - _counted
	_counted = player.dust
	if got <= 0 or not (Worlds.is_level(course) or course == -1): return
	if Save.earn(got) > 0:
		sfx.play(&"life")
		hud.life()
		fx.burst(hero.position, &"medal")
		_rumble(0.3, 0.4, 0.25)

func _react() -> void:
	_earn()
	for e in player.events:
		sfx.play(e, player.chain_stomps)
		hero.react(e)
		match e:
			&"stomp": _stop = 0.03; cam.bump(0.25); _rumble(0.3, 0.3, 0.08)
			&"power": _stop = 0.16; cam.bump(0.35); _rumble(0.4, 0.6, 0.3); fx.burst(hero.position, &"power")
			&"medal": fx.burst(hero.position, &"medal"); _starred()
			&"nova": cam.bump(0.45); _rumble(0.5, 0.7, 0.2); fx.burst(hero.position, &"power")
			&"timehold": cam.bump(0.3); _rumble(0.6, 0.3, 0.4); fx.burst(hero.position, &"medal")
			&"rescue": _freed()
			&"splash", &"surface":
				view.marvels.splash(player.pos, player.vel)
				_rumble(0.25, 0.2, 0.12)
			&"moonstone": fx.burst(hero.position, &"moonstone"); cam.bump(0.2); _rumble(0.2, 0.4, 0.12)
			&"kick": cam.bump(0.2)
			&"switch", &"lever": cam.bump(0.2); _rumble(0.3, 0.3, 0.1); fx.burst(hero.position, &"land")
			&"key":
				fx.burst(hero.position, &"moonstone"); _rumble(0.3, 0.4, 0.2)
				if world.dials.has("dawn"): hud.beacon(int(world.dials.dawn), 3)
			&"wrong": cam.bump(0.15); _rumble(0.5, 0.1, 0.15)
			&"cap": _rumble(0.2, 0.4, 0.12); fx.burst(hero.position - Vector3(0, 0.4, 0), &"land")
			&"wrapped": fx.burst(hero.position, &"warp")
			&"mount": _stop = 0.04; cam.bump(0.35); _rumble(0.3, 0.5, 0.12); fx.burst(hero.position, &"land")
			&"ram": cam.bump(0.45); _rumble(0.4, 0.9, 0.25); fx.burst(hero.position - Vector3(0, 0.3, 0), &"power")
			&"leap": fx.burst(hero.position - Vector3(0, 0.5, 0), &"warp")
			&"hurt": _stop = 0.08; cam.bump(0.6); _rumble(0.6, 0.8, 0.25)
			&"land", &"land_hard": fx.burst(hero.position - Vector3(0, 0.4, 0), &"land")
			&"warp": fx.burst(hero.position, &"warp")
			&"warp_out": cam.snap(player); fx.burst(path.to3(player.pos), &"warp")
			&"hit": _stop = 0.045; cam.bump(0.45); _rumble(0.3, 0.6, 0.12)
			&"slam": _stop = 0.05; cam.bump(0.8); _rumble(0.9, 0.6, 0.2)
			&"fist_ready": _rumble(0.15, 0.35, 0.10)
			&"fist": cam.bump(0.35); _rumble(0.5, 0.5, 0.14); fx.burst(hero.position, &"land")
			&"fist_home": cam.bump(0.12); _rumble(0.2, 0.2, 0.06)
			&"starstep": _rumble(0.15, 0.25, 0.10); fx.burst(hero.position, &"land")
			&"shrink", &"grow": _rumble(0.12, 0.2, 0.07); fx.burst(hero.position, &"land")
			&"fullmoon": cam.bump(0.35); _rumble(0.5, 0.6, 0.2)
			&"smash": _stop = 0.05; cam.bump(1.0); _rumble(1.0, 0.9, 0.35); fx.burst(hero.position, &"power")
			&"dash", &"boost", &"sling", &"spring": cam.bump(0.3); _rumble(0.2, 0.5, 0.14)
			&"death":
				_stop = 0.012     # in slow time, so about a tenth of a second
				bye.begin(player.power == 2)
				cam.bump(0.9)
				_rumble(1.0, 1.0, 0.45)
			&"burst":
				var end := path.to3(player.pos)
				bye.burst(end, player.cause == &"fall", path.yaw(player.pos.x))
				cam.bump(1.0)
				_rumble(0.7, 1.0, 0.5)
			&"lost":
				if Worlds.is_level(course) and not Save.lose():      # that was the last one: the level starts over
					sfx.play(&"over")
					_over = true
					_go(course)
					continue
				if world.bpm > 0.0 and course >= 0: music.follow(world.time, true)
				cam.snap(player); bye.reborn(path.to3(player.pos)); _rumble(0.4, 0.1, 0.2)
	player.events.clear()
	if buddy:
		for e in buddy.events:
			sfx.play(e, buddy.chain_stomps, friend.position)
			friend.react(e)
			match e:
				&"comet", &"warp_in", &"medal", &"power": fx.burst(friend.position, &"warp" if e in [&"comet", &"warp_in"] else e)
				&"land", &"land_hard": fx.burst(friend.position - Vector3(0, 0.4, 0), &"land")
				&"moonstone": fx.burst(friend.position, &"moonstone")
				&"hit", &"slam", &"stomp": cam.bump(0.3)
			if e == &"medal": _starred()
			elif e == &"rescue": _freed()
		buddy.events.clear()
	for e: Array in world.events:
		sfx.play(e[0], 0, path.to3(e[1]))
		match e[0]:
			&"boss_slam": cam.bump(1.1); _rumble(1.0, 1.0, 0.35)
			&"boss_hit": _stop = 0.10; cam.bump(0.9); _rumble(0.8, 1.0, 0.3)
			&"boss_dead": _stop = 0.22; cam.bump(1.4); _rumble(1.0, 1.0, 0.8)
			&"boss_wake", &"boss_warn", &"boss_inhale": cam.bump(0.4)
			&"boss_spit", &"boss_blink": cam.bump(0.7); _rumble(0.5, 0.8, 0.25)
			&"root": cam.bump(0.45)
			&"gate": cam.bump(0.35); _rumble(0.2, 0.5, 0.5)
			&"flood": cam.bump(1.0); _rumble(0.6, 0.9, 1.2)
			&"glare": cam.bump(0.6); _rumble(0.7, 0.4, 0.3)
			&"veil": cam.bump(0.5); _rumble(0.4, 0.7, 0.35)
		fx.burst(path.to3(e[1]), e[0])
	world.events.clear()

## Which stars have been caught this time, one bit each.
func _caught() -> int:
	var got := 0
	for m in world.medals.size():
		if world.medals[m].taken: got |= 1 << m
	return got

## A Moonling is out of its crystal. The last of a world's eight brings a life.
func _freed() -> void:
	_rumble(0.4, 0.7, 0.3)
	if not Worlds.is_level(course): return
	Save.rescue(course)
	var which := Worlds.world(course)
	var n := Save.moonlings(which)
	hud.freed(n, Worlds.PER, Worlds.SHORT[which])
	if n == Worlds.PER:
		Save.earn(Save.PER_LIFE)
		sfx.play(&"life")
		hud.life()

## A star was caught. It is kept at once, and the fifth is an occasion.
func _starred() -> void:
	if not Worlds.is_level(course): return
	var got := _caught()
	Save.keep(course, got)
	if not _all and (got == 31 or (got | _before == 31 and _before != 31)):
		_all = true
		joy.begin()
		sfx.play(&"allstars")
		hud.triumph(Worlds.name(course), Worlds.world(course) if not Worlds.is_secret(course) and Worlds.secret_open(Worlds.world(course)) else -1)
		cam.bump(0.4)
		_rumble(0.3, 0.5, 0.4)

func _rumble(weak: float, strong: float, t: float) -> void:
	if int(Save.data.settings.rumble) == 0: return
	for id in Input.get_connected_joypads():
		Input.start_joy_vibration(id, weak, strong, t)

func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_advance(dt)
	_logic_us += Time.get_ticks_usec() - t0

func _advance(dt: float) -> void:
	if loading or player == null or _held():
		return
	if _stop > 0.0:
		_stop -= dt
		hero.remember()
		return
	# View on the second pad means "leave", not "send player one back"
	if Input.is_action_just_pressed("respawn") and not (trip and trip.busy) and not (_pad_two >= 0 and _own("respawn", _pad_two, false) > 0.5):
		player.respawn()
	if stage or trip and trip.busy:
		_played += dt
		hero.remember()
		if friend: friend.remember()
	else:
		_tick(dt)
		_react()
	if player.portal >= 0 and course < 0 and _leaving <= 0.0:
		if player.portal >= Worlds.WAY:      # by rocket to another world's square
			if quick: _fly(player.portal)
			elif not trip.busy:
				trip.launch(player.portal, hero.global_position)
				player.portal = -1
		else:
			_from = player.portal
			_go(player.portal)
	if _leaving > 0.0:
		_leaving -= dt
		if _leaving <= 0.0:
			_packed = [player.power, player.reserve] if course < 0 and Worlds.is_level(_to) else [0, 0]
			course = _to
			if quick:
				_start()
				hud.fade(0.0)
			else:
				await _load_level()
				await _settle()
				await _raise()
			return
	if player.finished:
		if _done == 0.0:
			var got := _caught()
			var best := Save.finish(course, secs, got, player.dust, player.secret) if Worlds.is_level(course) else {}
			hud.results(player, secs, best, "%s to continue" % (Pads.named("jump") if hud.pad else "Space"))
		_done += dt
		if _done > 1.6 and Input.is_action_just_pressed("jump") and _leaving <= 0.0:
			if Worlds.is_last(course): _go(Tale.FIRST + Worlds.world(course))      # the end of a world
			else: _next()

func _process(dt: float) -> void:
	if loading or player == null:
		return
	if not curtain.busy: pace.update(dt / maxf(Engine.time_scale, 0.01))
	if world.dark: _env.tonemap_exposure = lerpf(_env.tonemap_exposure, float(Themes.now.exposure) * (1.0 - 0.55 * smoothstep(0.2, world.nerve, player.gloom)), 1.0 - exp(-9.0 * dt))      # the dark closes in
	var t0 := Time.get_ticks_usec()
	var real := dt / maxf(Engine.time_scale, 0.01)
	Engine.time_scale = minf(Farewell.pace(player), joy.pace())
	hero.update(Engine.get_physics_interpolation_fraction(), dt)
	if friend: friend.update(Engine.get_physics_interpolation_fraction(), dt)
	view.marvels.grips.clear()
	for q: Array in [[player, hero], [buddy, friend]]:
		if q[1] and q[0].mode == PlayerSim.ROPE: view.marvels.grips[q[0].rope] = q[1]
	view.creatures(dt)
	if world.air > 0.0:
		view.works.gasp = move_toward(view.works.gasp, 1.0 - smoothstep(0.35, 0.60, player.air / world.air), dt * 2.0)
		if not _breathed and player.wet and world.vents.any(func(v: Dictionary) -> bool: return player.pos.distance_squared_to(v.pos) < v.r * v.r):
			_breathed = true
			hud.bubble()
	view.works.update(dt, hero.global_position + Vector3(0, 0.3, 0), player.power == 3)
	view.works.follow(hero, dt)
	view.clear_signs(cam, hero.global_position, dt)
	view.gifts.update(dt, [player, buddy] if buddy else [player], hero.global_position + Vector3(0, 0.3, 0))
	view.marvels.touch(player, hero, minf(dt, 0.05))
	if friend: view.marvels.touch(buddy, friend, minf(dt, 0.05))
	if trip:
		if not _shown and not hud.waiting and not trip.busy and not get_tree().paused:
			_shown = true
			if not quick or _screen in ["beams", "secret"]: trip.welcome()
		var pace := minf(real, 0.05) if not get_tree().paused else 0.0
		if _shot != "" and trip.busy:      # pictures keep the show in step with their own clock
			pace = _played - _seen_at
			_seen_at = _played
		trip.quiet = not hud._pause.visible
		trip.update(pace, cam, hero.draw_pos.x, hero.global_position)
		if trip.busy and trip.film > 0.5 and Input.is_action_just_pressed("jump"): trip.skip()
		if trip.busy and trip.hero_at != Vector3.INF: hero.global_position = trip.hero_at
		hero.visible = not (trip.busy and trip.hide_hero)
		if friend: friend.visible = not trip.busy
		cam.film = trip.film
		cam.film_at = trip.film_at
		cam.film_to = trip.film_to
	if stage: _direct(minf(real, 0.05) if not get_tree().paused and not _held() else 0.0)
	cam.update(player, hero.draw_pos, dt)
	if trip: trip.label(cam, not hud.waiting and not get_tree().paused and not hud.busy)
	bye.update(player, cam, hero.global_position, minf(real, 0.05))
	if joy.update(hero.global_position, minf(real, 0.05)):
		cam.bump(0.8)
		_rumble(0.8, 1.0, 0.45)
	view.scenery.follow(hero.global_position, dt)
	hud.hush = player.dead_t > 0.0 or stage != null or trip != null and trip.busy
	hud.folk = Save.moonlings(Worlds.world(course)) if hud.in_hub and view.met(hero.global_position) else 0
	hud.update(player, secs)
	if world.bpm > 0.0 and course >= 0 and not _held():
		music.follow(world.time)
	music.update(player, minf(real, 0.05))
	air.update(player, cam.global_position, minf(real, 0.05))
	Mixer.muffle(1.0 if player.dead_t > 0.0 else 0.42 if player.wet else 0.0, minf(real, 0.05), 5.0)
	_logic_us += Time.get_ticks_usec() - t0
	if _shot != "" and _played >= _shot_at:
		var file := _shot
		_shot = ""
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(file)
		for i in _burst:      # more pictures, three frames apart, to judge a movement
			for k in _every:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(file.replace(".png", "_%02d.png" % (i + 1)))
		get_tree().quit()
	if _bench > 0.0:
		var now := Time.get_ticks_usec()
		if _last_us > 0 and Engine.get_process_frames() > 60:
			var rid := get_viewport().get_viewport_rid()
			_frames.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu() + _logic_us / 1000.0)
			_logic_us = 0
		_logic_us = 0
		_last_us = now
		_benched += real
		if _benched > _bench or player.finished:
			_frames.sort()
			var sum := 0.0
			for f in _frames: sum += f
			var worst := _frames[int(_frames.size() * 0.99)]
			_cpu.sort()
			print("BENCH %s: graphics card average %.2f ms, worst 1%% %.2f ms | processor middle %.2f ms, worst 1%% %.2f ms | %d frames" % [DisplayServer.window_get_size(), sum / _frames.size(), worst, _cpu[_cpu.size() / 2], _cpu[int(_cpu.size() * 0.99)], _frames.size()])
			_bench = 0.0
			get_tree().quit()
