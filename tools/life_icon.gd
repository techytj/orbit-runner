extends SceneTree
## Photographs the hero for the lives in the corner: art/ui/life.png, 24 pictures of him turning a little, six to a row.
## Needs a screen: gamescope --backend headless -- .tools/godot/godot --path . --display-driver x11 -s tools/life_icon.gd
const SIDE := 160
const COUNT := 24

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	Save.live = false
	var v := SubViewport.new()
	v.size = Vector2i(SIDE, SIDE) * 3      # taken large and shrunk, for clean edges
	v.own_world_3d = true
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_8X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.72, 1.0)
	e.ambient_light_energy = 1.5
	var we := WorldEnvironment.new()
	we.environment = e
	v.add_child(we)
	for l: Array in [[Vector3(-42, -28, 0), Color(1.0, 0.94, 0.84), 2.4], [Vector3(-20, 150, 0), Color(0.45, 0.68, 1.0), 2.4]]:      # the sun, and a rim of sky
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]; d.light_color = l[1]; d.light_energy = l[2]
		v.add_child(d)
	var w := Worlds.build(0)
	var p := PlayerSim.new(w)
	p.mode = PlayerSim.GROUND
	var h := Hero.new()
	v.add_child(h)
	h.setup(p, CoursePath.new([], 100.0))
	h._light.hide()
	var cam := Camera3D.new()
	cam.fov = 14.0
	v.add_child(cam)
	cam.make_current()
	for i in 200:
		h._blink = 9.0
		h.update(1.0, 1.0 / 60.0)
		if i % 20 == 0: await process_frame
	var sheet := Image.create(SIDE * 6, SIDE * COUNT / 6, false, Image.FORMAT_RGBA8)
	var head: Vector3 = h.sk.global_transform * h.sk.get_bone_global_pose(h._bone.head).origin
	for k in COUNT:
		var a := 0.24 + 0.26 * sin(TAU * k / COUNT)
		var at := head + Vector3(-0.13, 0.10, 0)
		cam.position = at + Vector3(sin(a), 0.10, cos(a)) * 3.3
		cam.look_at(at)
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		var im := v.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(SIDE, SIDE, Image.INTERPOLATE_LANCZOS)
		for y in SIDE:      # he fades out below the chest, and nothing touches the next picture
			var keep := 1.0 - smoothstep(0.74, 0.95, float(y) / SIDE)
			for x in SIDE:
				var c := im.get_pixel(x, y)
				c.a *= keep * float(x > 2 and y > 2 and x < SIDE - 3)
				im.set_pixel(x, y, c)
		sheet.blit_rect(im, Rect2i(0, 0, SIDE, SIDE), Vector2i(k % 6, k / 6) * SIDE)
	sheet.fix_alpha_edges()
	sheet.save_png("res://art/ui/life.png")
	print("SAVED")
	quit()
