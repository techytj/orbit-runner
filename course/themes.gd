class_name Themes
extends RefCounted
## The light, sky and colours of each level.

const ALL := {
	"dawn": {sun_dir = Vector3(0.72, 0.62, 0.42), sun = Color(1.0, 0.86, 0.68), sun_power = 3.3, ambient = 0.8, exposure = 1.15,
		zenith = Color(0.35, 0.40, 0.55), mid = Color(0.305, 0.40, 0.635), far = Color(0.61, 0.55, 0.71), near_sun = Vector3(1.25, 0.62, 0.34),
		nebula_a = Color(0.68, 0.35, 0.72), nebula_b = Color(0.25, 0.68, 0.76), nebula = 1.15, aurora = 0.0, giant = Vector3(-0.30, 0.20, -0.93), giant_size = 0.30, giant_tint = Color.WHITE,
		fog = Color(0.34, 0.37, 0.62), fog_density = 0.0016, mist = 0.0035, mist_col = Color(0.80, 0.84, 1.0),
		top = Color(0.62, 0.92, 0.80), side = Color(0.62, 0.68, 0.86), moss = 1.0, root = Color(0.16, 0.26, 0.10), tip = Color(0.56, 0.70, 0.36),
		cloud = Color(1.0, 0.80, 0.70), cloud_dark = Color(0.17, 0.19, 0.40), cloud_haze = Color(0.45, 0.40, 0.62),
		crystals = [Color(0.25, 0.75, 1.0), Color(0.62, 0.35, 1.0), Color(0.2, 0.95, 0.8)], crystal_gap = 16.0, roof = false, motes = Color(1.0, 0.9, 0.6), falls = 0.4},
	"gold": {sun_dir = Vector3(0.80, 0.30, 0.50), sun = Color(1.0, 0.76, 0.52), sun_power = 3.9, ambient = 0.85, exposure = 1.12,
		zenith = Color(0.24, 0.34, 0.56), mid = Color(0.40, 0.46, 0.64), far = Color(0.80, 0.62, 0.55), near_sun = Vector3(1.9, 0.82, 0.28),
		nebula_a = Color(0.85, 0.42, 0.40), nebula_b = Color(0.95, 0.72, 0.42), nebula = 0.7, aurora = 0.0, giant = Vector3(0.36, 0.30, -0.88), giant_size = 0.22, giant_tint = Color(1.0, 0.85, 0.72),
		fog = Color(0.55, 0.46, 0.50), fog_density = 0.0013, mist = 0.0018, mist_col = Color(1.0, 0.92, 0.84),
		top = Color(1.0, 0.86, 0.52), side = Color(0.80, 0.72, 0.72), moss = 1.0, root = Color(0.30, 0.24, 0.08), tip = Color(0.92, 0.70, 0.30),
		cloud = Color(1.0, 0.76, 0.50), cloud_dark = Color(0.42, 0.26, 0.38), cloud_haze = Color(0.86, 0.56, 0.44),
		crystals = [Color(1.0, 0.62, 0.20), Color(1.0, 0.40, 0.30)], crystal_gap = 22.0, roof = false, motes = Color(1.0, 0.8, 0.4), falls = 0.5},
	"hollow": {sun_dir = Vector3(0.35, 0.85, 0.38), sun = Color(0.74, 0.88, 1.0), sun_power = 2.6, ambient = 0.75, exposure = 1.25,
		zenith = Color(0.10, 0.18, 0.28), mid = Color(0.10, 0.20, 0.30), far = Color(0.22, 0.38, 0.46), near_sun = Vector3(0.22, 0.42, 0.50),
		nebula_a = Color(0.20, 0.50, 0.60), nebula_b = Color(0.35, 0.85, 0.75), nebula = 0.8, aurora = 0.0, giant = Vector3(0.10, 0.34, -0.93), giant_size = 0.17, giant_tint = Color(0.62, 0.85, 1.0),
		fog = Color(0.13, 0.22, 0.29), fog_density = 0.0022, mist = 0.0050, mist_col = Color(0.82, 0.95, 1.0),
		top = Color(0.50, 0.90, 0.82), side = Color(0.62, 0.70, 0.82), moss = 1.0, root = Color(0.06, 0.20, 0.20), tip = Color(0.30, 0.74, 0.66),
		cloud = Color(0.40, 0.68, 0.72), cloud_dark = Color(0.08, 0.16, 0.24), cloud_haze = Color(0.18, 0.38, 0.44),
		crystals = [Color(0.15, 0.95, 0.85), Color(0.25, 0.65, 1.0), Color(0.70, 0.35, 1.0), Color(1.0, 0.45, 0.75)], crystal_gap = 6.0, roof = true, motes = Color(0.4, 1.0, 0.9), falls = 0.55},
	"aurora": {sun_dir = Vector3(-0.40, 0.70, 0.55), sun = Color(0.88, 0.86, 1.0), sun_power = 2.6, ambient = 0.85, exposure = 1.2,
		zenith = Color(0.10, 0.09, 0.26), mid = Color(0.24, 0.18, 0.46), far = Color(0.52, 0.34, 0.66), near_sun = Vector3(0.50, 0.32, 0.70),
		nebula_a = Color(0.85, 0.35, 0.80), nebula_b = Color(0.35, 0.50, 1.0), nebula = 1.7, aurora = 1.0, giant = Vector3(-0.55, 0.26, -0.80), giant_size = 0.24, giant_tint = Color(0.82, 0.78, 1.0),
		fog = Color(0.27, 0.24, 0.45), fog_density = 0.0020, mist = 0.0032, mist_col = Color(0.86, 0.78, 1.0),
		top = Color(0.72, 0.84, 1.0), side = Color(0.70, 0.68, 0.90), moss = 1.0, root = Color(0.15, 0.17, 0.28), tip = Color(0.62, 0.58, 0.86),
		cloud = Color(0.76, 0.60, 0.95), cloud_dark = Color(0.14, 0.11, 0.34), cloud_haze = Color(0.38, 0.28, 0.58),
		crystals = [Color(1.0, 0.45, 0.90), Color(0.45, 0.55, 1.0), Color(0.35, 1.0, 0.90)], crystal_gap = 9.0, roof = false, motes = Color(1.0, 0.7, 1.0), falls = 0.35},
	"storm": {sun_dir = Vector3(0.62, 0.42, 0.55), sun = Color(1.0, 0.74, 0.58), sun_power = 3.0, ambient = 0.9, exposure = 1.15,
		zenith = Color(0.12, 0.08, 0.14), mid = Color(0.22, 0.14, 0.22), far = Color(0.52, 0.26, 0.26), near_sun = Vector3(1.7, 0.42, 0.16),
		nebula_a = Color(0.85, 0.22, 0.22), nebula_b = Color(0.55, 0.25, 0.80), nebula = 1.3, aurora = 0.0, giant = Vector3(0.05, 0.30, -0.95), giant_size = 0.42, giant_tint = Color(1.0, 0.52, 0.42),
		fog = Color(0.22, 0.15, 0.20), fog_density = 0.0018, mist = 0.0032, mist_col = Color(0.90, 0.78, 0.80),
		top = Color(0.72, 0.66, 0.70), side = Color(0.56, 0.54, 0.62), moss = 0.0, root = Color(0.20, 0.09, 0.08), tip = Color(0.62, 0.28, 0.18),
		cloud = Color(0.80, 0.42, 0.34), cloud_dark = Color(0.13, 0.07, 0.13), cloud_haze = Color(0.26, 0.15, 0.20),
		crystals = [Color(1.0, 0.25, 0.18), Color(0.75, 0.25, 1.0)], crystal_gap = 9.0, roof = false, motes = Color(1.0, 0.45, 0.15), falls = 0.0},
}
static var now: Dictionary = ALL.dawn

static func use(name: String) -> void:
	now = ALL.get(name, ALL.dawn)
	Materials.recolour(now)
