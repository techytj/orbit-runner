extends SceneTree
## Every event has a sound, every level its music and air, and the mix answers to the game.
var ok := true
func check(what: String, good: bool, more := "") -> void:
	print("PASS " if good else "FAIL ", what, "  ", more)
	ok = ok and good
func _init() -> void:
	_run()
func _run() -> void:
	await process_frame
	Save.live = false
	var game: Node = load("res://main.tscn").instantiate()
	game.course = 4      # Starfall Symphony, the level built on its song
	root.add_child(game)
	for i in 5: await process_frame
	game.hud.waiting = false
	var quiet := ["fall", "burn", "pound", "lost"]      # reasons and silent cues, not sounds
	var missing := []
	var find := RegEx.create_from_string("&\"([a-z_0-9]+)\"")
	for f: String in ["res://sim/player_sim.gd", "res://sim/world_sim.gd"]:
		for line in FileAccess.get_file_as_string(f).split("\n"):
			if "events.append" in line:
				for m in find.search_all(line):
					var n := m.get_string(1)
					if not n in quiet and not game.sfx.has(StringName(n)) and not n in missing: missing.append(n)
	check("every event in the game has a sound", missing.is_empty(), str(missing))
	var empty := []
	for n: String in Sfx.NAMES:
		if not game.sfx.has(StringName(n)): empty.append(n)
	check("every sound file is there", empty.is_empty(), str(empty))
	var wrong := []
	for t: String in ["hub", "dawn", "gold", "hollow", "aurora", "storm", "comet", "frost", "reef", "abyss", "vein", "ember", "sun", "brass", "wind", "loom", "engine", "corona"]:
		var a: AudioStreamOggVorbis = load("res://art/music/%s_bed.ogg" % t)
		var b: AudioStreamOggVorbis = load("res://art/music/%s_drive.ogg" % t)
		var c: AudioStreamOggVorbis = load("res://art/ambience/%s.ogg" % t)
		if absf(a.get_length() - b.get_length()) > 0.0005 or a.get_length() < 80.0 or c.get_length() < 60.0: wrong.append(t)
	check("six pieces, layers the same length, and air for each", wrong.is_empty(), str(wrong))
	check("the beat level's song is whole bars at 120", is_equal_approx(fmod(load("res://art/music/aurora_bed.ogg").get_length(), 2.0), 0.0))
	for i in 150: await process_frame
	var at: float = game.music._a.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	check("the song keeps to the level's clock", absf(at - game.world.time) < 0.12, "song %.2f, level %.2f" % [at, game.world.time])
	check("music and air are playing", game.music._a.playing and game.air._a.playing)
	game.player.die(&"hit")
	for i in 40: await process_frame
	check("losing a life slows time and muffles the music", Engine.time_scale < 0.95 and Mixer._wall > 0.3, "speed %.2f, muffled %.2f" % [Engine.time_scale, Mixer._wall])
	for i in 400:
		if game.player.dead_t > 0.0: await process_frame
	for i in 90: await process_frame
	check("and it all comes back", game.player.dead_t == 0.0 and Engine.time_scale == 1.0 and Mixer._wall < 0.1 and game.sfx.played.has(&"death") and game.sfx.played.has(&"burst") and game.sfx.played.has(&"reborn"))
	at = game.music._a.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	check("with the song back on the clock", absf(at - game.world.time) < 0.15, "song %.2f, level %.2f" % [at, game.world.time])
	game.hud.toggle_pause()
	for i in 40: await process_frame
	check("the menu muffles it too", Mixer._wall > 0.4)
	game.hud.toggle_pause()
	Input.action_press("right")
	for i in 100: await physics_frame
	Input.action_release("right")
	check("his steps are heard", int(game.sfx.played.get(&"step", 0)) > 3, str(game.sfx.played))
	# a stopped clock must not hold the song on one note: in the pause menu, a film or the star map
	game.hud.toggle_pause()
	var heard: float = game.music._a.get_playback_position()
	for i in 60: await process_frame
	var on: float = game.music._a.get_playback_position() - heard
	check("the song plays on while the level is paused", on > 0.3, "%.2f s in 60 frames" % on)
	game.hud.toggle_pause()
	game.queue_free()
	await process_frame
	for id: int in [Tale.FIRST, Atlas.ID]:
		game = load("res://main.tscn").instantiate()
		game.course = id
		root.add_child(game)
		for i in 30: await process_frame
		heard = game.music._a.get_playback_position()
		for i in 60: await process_frame
		on = game.music._a.get_playback_position() - heard
		check("and in %s" % ("the filmed ending" if id == Tale.FIRST else "the star map"), on > 0.3, "%.2f s in 60 frames" % on)
		check("which is never called Practice", game.hud._title_name.text == Worlds.name(id) and game.hud._title_name.text != "Practice", game.hud._title_name.text)
		game.queue_free()
		await process_frame
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
