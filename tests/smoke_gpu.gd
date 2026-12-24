extends SceneTree
# Proves the full renderer works on this machine: draws a lit scene and saves a picture.
func _initialize() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.04, 0.1)
	env.sdfgi_enabled = true
	env.volumetric_fog_enabled = true
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var ball := MeshInstance3D.new()
	ball.mesh = SphereMesh.new()
	world.add_child(ball)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 2)
	world.add_child(cam)
	_shoot.call_deferred()

func _shoot() -> void:
	for i in 60:
		await process_frame
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	print("GPU: ", RenderingServer.get_video_adapter_name(), " | method: ", RenderingServer.get_current_rendering_method(), " | driver: ", RenderingServer.get_current_rendering_driver_name(), " | saved: ", err == OK)
	quit(0 if err == OK else 1)
