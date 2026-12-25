class_name Pace
extends RefCounted
## Draws as many frames as the PC can, without tearing where the system allows it. If a heavy moment
## threatens to drop below sixty, the picture is drawn a little smaller and sharpened back up.

const STEPS: Array[float] = [1.0, 0.87, 0.77, 0.67, 0.59, 0.50]
const ROOM := 0.0135         # the heaviest view behind the curtain, curtain and all, must take no longer than this
const SLOW := 1.0 / 68.0      # act before it reaches sixty
var step := 0
var _v: Viewport
var _best := 0               # the first step this quality starts from
var _on := false
var _quality := -1
var _mean := 0.0
var _late := 0.0
var _easy := 0.0
var _patience := 6.0
var _t := 0.0
var _checked := false

func begin(v: Viewport, quality: int, off: bool) -> void:
	_v = v
	_on = not off
	_best = [4, 2, 0, 0][quality]
	if quality != _quality: step = _best      # otherwise what was found to suit this PC still does
	_quality = quality
	_mean = 0.0; _t = 0.0
	Engine.max_fps = 0
	if _on:
		if not _checked:
			# under Wayland the desktop keeps the picture whole by itself, and Mailbox is often missing there
			_checked = OS.get_environment("XDG_SESSION_TYPE") == "wayland"
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if _checked else DisplayServer.VSYNC_MAILBOX)
		RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
	_apply()

func _apply() -> void:
	var s := STEPS[step]
	if s < 1.0: _v.use_taa = false      # FSR smooths edges itself
	_v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if s < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	_v.use_taa = s >= 1.0
	_v.scaling_3d_scale = s

func update(real: float) -> void:
	if not _on or real > 0.25: return      # loading, or the window was hidden
	_t += real
	_mean = real if _mean == 0.0 else lerpf(_mean, real, 1.0 - exp(-real * 5.0))
	if _t < 1.5: return
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(_v.get_viewport_rid()) / 1000.0
	decide(_mean, gpu, real, false)

## About how the work falls with the size; the curtain and the lighting set-up stay the same.
static func _share(i: int) -> float: return 0.3 + 0.7 * STEPS[i] * STEPS[i]

## Find the size that suits the next place, behind the curtain, where the change can't be seen: look at a few
## spots along it and leave room for the heaviest.
func fit(tree: SceneTree, spots: Array[Transform3D]) -> void:
	if not _on: return
	var eye := _v.get_camera_3d()
	if eye == null: return
	var scout := Camera3D.new()
	scout.fov = eye.fov; scout.near = eye.near; scout.far = eye.far
	scout.attributes = eye.attributes; scout.environment = eye.environment; scout.cull_mask = eye.cull_mask
	eye.get_parent().add_child(scout)
	scout.global_transform = eye.global_transform
	scout.make_current()
	var most := await _cost(tree)
	for at in spots:
		scout.global_transform = at
		most = maxf(most, await _cost(tree))
	eye.make_current()
	scout.queue_free()
	if most <= 0.0: return
	var to := _best
	while to < STEPS.size() - 1 and most * _share(to) / _share(step) > ROOM: to += 1
	if to != step:
		step = to
		_apply()
	for i in 4: await tree.process_frame

func _cost(tree: SceneTree) -> float:
	var all: Array[float] = []
	for i in 9:
		await tree.process_frame
		if i > 3: all.append(RenderingServer.viewport_get_measured_render_time_gpu(_v.get_viewport_rid()) / 1000.0)
	all.sort()
	return all[2]

## Still tied to the screen although there is time to spare? Then let go of it fully. Asked once, behind the
## curtain, because changing it takes a moment that would show.
func let_go(tree: SceneTree) -> bool:
	if not _on or _checked: return false
	_checked = true
	var t := Time.get_ticks_usec()
	for i in 20: await tree.process_frame
	var frame := (Time.get_ticks_usec() - t) / 20.0e6
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(_v.get_viewport_rid()) / 1000.0
	var beat := 1.0 / maxf(DisplayServer.screen_get_refresh_rate(), 30.0)
	if gpu <= 0.0 or gpu >= beat * 0.7 or absf(frame - beat) >= beat * 0.06: return false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	return true

## Smaller at once when it is slow because of the graphics card; larger only after a good while with room to spare.
## While he plays it only ever gets smaller, and only to save the sixty: changing it costs a moment that shows.
func decide(frame: float, gpu: float, dt: float, grow := true) -> void:
	_late = _late + dt if frame > SLOW and gpu > frame * 0.6 else 0.0
	var bigger := pow(STEPS[maxi(step - 1, 0)] / STEPS[step], 2.0)
	_easy = _easy + dt if step > _best and gpu * bigger < SLOW * 0.80 else 0.0
	if _late > 0.25 and step < STEPS.size() - 1:
		step += 1
		_late = -0.4
		_easy = 0.0
		_patience = minf(_patience * 1.5, 45.0)
		if _v: _apply()
	elif grow and _easy > _patience:
		step -= 1
		_easy = 0.0
		if _v: _apply()
