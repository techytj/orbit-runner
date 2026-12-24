extends Node3D
## Runs a course. Options after "--":
##   --bot               let the bot play
##   --shot=FILE,SECS    play SECS with the bot, save a picture and quit
##   --course=N          1 platforming (default), 2 speed
##   --at=X,Y,POWER      start somewhere else, for pictures
##   --close             near camera, for looking at the hero
##   --burst=N           with --shot: N more pictures, three frames apart
##   --pose=NAME         hold one pose at the start
##   --bench=SECS        bot plays with vsync off, prints frame times and quits

var world: WorldSim
var player: PlayerSim
var path: CoursePath
var view: CourseView
var hero: Hero
var cam: ChaseCamera
var hud: Hud
var sfx: Sfx
var bot: Bot
var fx: Bursts
var course := 0
var _done := 0.0
var _at: PackedStringArray
var secs := 0.0
var _played := 0.0
var _pose := ""
var _burst := 0
var _stop := 0.0       # hit-stop
var _shot := ""
var _shot_at := 0.0
var _bench := 0.0
var _frames: Array[float] = []
var _cpu: Array[float] = []
var _last_us := 0
var _logic_us := 0

static func bind(name: String, keys: Array, buttons: Array, axes: Array = []) -> void:
	if InputMap.has_action(name):
		InputMap.erase_action(name)
	InputMap.add_action(name, 0.3)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(name, e)
	for b in buttons:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.device = -1
		InputMap.action_add_event(name, e)
	for a in axes:
		var e := InputEventJoypadMotion.new()
		e.axis = a[0]
		e.axis_value = a[1]
		e.device = -1
		InputMap.action_add_event(name, e)

func _ready() -> void:
	bind("left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	bind("right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	bind("down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN])
	bind("jump", [KEY_SPACE], [JOY_BUTTON_A])
	bind("strike", [KEY_J, KEY_X], [JOY_BUTTON_X])
	bind("dash", [KEY_K, KEY_SHIFT], [JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER])
	bind("orbit", [KEY_L, KEY_E], [JOY_BUTTON_Y], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]])
	bind("pause", [KEY_ESCAPE], [JOY_BUTTON_START])
	bind("respawn", [KEY_R], [JOY_BUTTON_BACK])
	bind("fullscreen", [KEY_F11], [])
	for a in OS.get_cmdline_user_args():
		if a == "--bot":
			bot = Bot.new()
		elif a.begins_with("--course="):
			course = int(a.trim_prefix("--course=")) - 1
		elif a.begins_with("--at="):
			_at = a.trim_prefix("--at=").split(",")
		elif a == "--close":
			ChaseCamera.close = true
		elif a.begins_with("--burst="):
			_burst = int(a.trim_prefix("--burst="))
		elif a.begins_with("--pose="):
			_pose = a.trim_prefix("--pose=")
		elif a.begins_with("--shot="):
			_shot = a.trim_prefix("--shot=").get_slice(",", 0)
			_shot_at = float(a.get_slice(",", 1))
			bot = Bot.new()
		elif a.begins_with("--bench="):
			_bench = float(a.trim_prefix("--bench="))
			bot = Bot.new()
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_environment()
	hud = Hud.new()
	add_child(hud)
	hud.restart.connect(_start)
	hud.next_course.connect(_next)
	fx = Bursts.new()
	add_child(fx)
	sfx = Sfx.new()
	add_child(sfx)
	cam = ChaseCamera.new()
	add_child(cam)
	_start()
	if _shot == "" and _bench == 0.0:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	else:
		for i in int(maxf(_shot_at - 1.0, 0.0) * 120.0):
			_tick(1.0 / 120.0)
			_react()
		cam.snap(player)

func _next() -> void:
	course = (course + 1) % 2
	_start()

func _start() -> void:
	_done = 0.0
	if view:
		view.queue_free()
		hero.queue_free()
	world = PlatformCourse.build() if course == 0 else TestCourse.build()
	path = CoursePath.new(world.bends, world.goal_x + 60.0)
	player = PlayerSim.new(world)
	if _at.size() >= 2:
		player.pos = Vector2(float(_at[0]), float(_at[1]))
		player.spawn = player.pos
		if _at.size() > 2: player.power = int(_at[2])
	view = CourseView.new()
	add_child(view)
	view.setup(world, path)
	hero = Hero.new()
	add_child(hero)
	hero.setup(player, path)
	hero.force = _pose
	cam.path = path
	cam.snap(player)
	secs = 0.0

func _environment() -> void:
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://render/stars.gdshader")
	sky.sky_material = sm
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 5.0
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.25
	e.glow_enabled = true
	e.glow_intensity = 0.7
	e.glow_bloom = 0.06
	e.ssao_enabled = true
	e.fog_enabled = true
	e.fog_light_color = Color(0.13, 0.14, 0.30)
	e.fog_density = 0.004
	e.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color(1.0, 0.93, 0.84)
	sun.light_energy = 1.9
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)

func _read() -> PlayerInput:
	var i := PlayerInput.new()
	i.x = Input.get_axis("left", "right")
	if absf(i.x) > 0.85:
		i.x = signf(i.x)
	i.down = Input.is_action_pressed("down") or Input.get_joy_axis(0, JOY_AXIS_LEFT_Y) > 0.7
	i.jump = Input.is_action_pressed("jump")
	i.strike = Input.is_action_pressed("strike")
	i.dash = Input.is_action_pressed("dash")
	i.orbit = Input.is_action_pressed("orbit")
	return i

func _tick(dt: float) -> void:
	hero.remember()
	_played += dt
	player.step(PlayerInput.new() if _pose != "" or (bot and player.finished) else (bot.think(player, dt) if bot else _read()), dt)
	world.step(dt)
	if not player.finished:
		secs += dt

func _react() -> void:
	for e in player.events:
		sfx.play(e, player.chain_stomps)
		hero.react(e)
		match e:
			&"stomp": _stop = 0.03; cam.bump(0.25); _rumble(0.3, 0.3, 0.08)
			&"power": _stop = 0.10; fx.burst(hero.position, &"power")
			&"medal": fx.burst(hero.position, &"medal")
			&"hurt": _stop = 0.08; cam.bump(0.6); _rumble(0.6, 0.8, 0.25)
			&"land", &"land_hard": fx.burst(hero.position - Vector3(0, 0.4, 0), &"land")
			&"warp": fx.burst(hero.position, &"warp")
			&"warp_out": cam.snap(player); fx.burst(path.to3(player.pos), &"warp")
			&"hit": _stop = 0.045; cam.bump(0.45); _rumble(0.3, 0.6, 0.12)
			&"slam": _stop = 0.05; cam.bump(0.8); _rumble(0.9, 0.6, 0.2)
			&"dash", &"boost", &"sling", &"spring": cam.bump(0.3); _rumble(0.2, 0.5, 0.14)
			&"lost": cam.snap(player)
	player.events.clear()
	for e: Array in world.events:
		sfx.play(e[0])
		fx.burst(path.to3(e[1]), e[0])
	world.events.clear()

func _rumble(weak: float, strong: float, t: float) -> void:
	for id in Input.get_connected_joypads():
		Input.start_joy_vibration(id, weak, strong, t)

func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_advance(dt)
	_logic_us += Time.get_ticks_usec() - t0

func _advance(dt: float) -> void:
	if _stop > 0.0:
		_stop -= dt
		hero.remember()
		return
	if Input.is_action_just_pressed("respawn"):
		player.respawn()
	_tick(dt)
	_react()
	if player.finished:
		_done += dt
		if _done > 1.0 and Input.is_action_just_pressed("jump"):
			_next()

func _process(dt: float) -> void:
	if Input.is_action_just_pressed("fullscreen"):
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	var t0 := Time.get_ticks_usec()
	hero.update(Engine.get_physics_interpolation_fraction(), dt)
	cam.update(player, hero.draw_pos, dt)
	hud.update(player, secs)
	_logic_us += Time.get_ticks_usec() - t0
	if _shot != "" and _played >= _shot_at:
		var file := _shot
		_shot = ""
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(file)
		for i in _burst:      # more pictures, three frames apart, to judge a movement
			for k in 3:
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
		_last_us = now
		if secs > _bench or player.finished:
			_frames.sort()
			var sum := 0.0
			for f in _frames: sum += f
			var worst := _frames[int(_frames.size() * 0.99)]
			_cpu.sort()
			print("BENCH %s: graphics card average %.2f ms, worst 1%% %.2f ms | processor middle %.2f ms, worst 1%% %.2f ms | %d frames" % [DisplayServer.window_get_size(), sum / _frames.size(), worst, _cpu[_cpu.size() / 2], _cpu[int(_cpu.size() * 0.99)], _frames.size()])
			_bench = 0.0
			get_tree().quit()
