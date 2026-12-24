class_name Pace
extends RefCounted
## Draws as many frames as the PC can, without tearing where the system allows it. If a heavy moment
## threatens to drop below sixty, the picture is drawn a little smaller and sharpened back up.

const STEPS: Array[float] = [1.0, 0.87, 0.77, 0.67, 0.59, 0.50]
const SLOW := 1.0 / 68.0      # act before it reaches sixty
var step := 0
var _v: Viewport
var _best := 0               # the first step this quality starts from
var _on := false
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
	step = _best
	_mean = 0.0; _t = 0.0
	Engine.max_fps = 0
	if _on:
		if not _checked: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_MAILBOX)
		RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
	_apply()

func _apply() -> void:
	var s := STEPS[step]
	_v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if s < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	_v.use_taa = s >= 1.0
	_v.scaling_3d_scale = s

func update(real: float) -> void:
	if not _on or real > 0.25: return      # loading, or the window was hidden
	_t += real
	_mean = real if _mean == 0.0 else lerpf(_mean, real, 1.0 - exp(-real * 5.0))
	if _t < 1.5: return
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(_v.get_viewport_rid()) / 1000.0
	if not _checked and _t > 3.0:      # still tied to the screen although there is time to spare? then let go fully
		_checked = true
		var beat := 1.0 / maxf(DisplayServer.screen_get_refresh_rate(), 30.0)
		if gpu > 0.0 and gpu < beat * 0.7 and absf(_mean - beat) < beat * 0.06: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	decide(_mean, gpu, real)

## Smaller at once when it is slow because of the graphics card; larger only after a good while with room to spare.
func decide(frame: float, gpu: float, dt: float) -> void:
	_late = _late + dt if frame > SLOW and gpu > frame * 0.6 else 0.0
	var bigger := pow(STEPS[maxi(step - 1, 0)] / STEPS[step], 2.0)
	_easy = _easy + dt if step > _best and gpu * bigger < SLOW * 0.80 else 0.0
	if _late > 0.25 and step < STEPS.size() - 1:
		step += 1
		_late = -0.4
		_easy = 0.0
		_patience = minf(_patience * 1.5, 45.0)
		if _v: _apply()
	elif _easy > _patience:
		step -= 1
		_easy = 0.0
		if _v: _apply()
