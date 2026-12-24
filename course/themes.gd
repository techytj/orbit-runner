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
## The later levels: which look each starts from, and what is different about it.
const MORE := {
	"comet": ["dawn", {biome = "ice", sun = Color(0.86, 0.93, 1.0), sun_power = 3.0, zenith = Color(0.16, 0.26, 0.48), mid = Color(0.22, 0.42, 0.62), far = Color(0.55, 0.74, 0.86), near_sun = Vector3(0.85, 0.95, 1.05),
		nebula_a = Color(0.25, 0.45, 0.90), nebula_b = Color(0.35, 0.90, 0.95), nebula = 1.2, giant = Vector3(0.30, 0.26, -0.92), giant_size = 0.20, giant_tint = Color(0.62, 0.82, 1.0),
		fog = Color(0.34, 0.50, 0.68), mist_col = Color(0.86, 0.95, 1.0), top = Color(0.86, 0.95, 1.0), side = Color(0.55, 0.70, 0.90), moss = 0.25, root = Color(0.12, 0.30, 0.42), tip = Color(0.70, 0.92, 1.0),
		cloud = Color(0.86, 0.94, 1.0), cloud_dark = Color(0.16, 0.26, 0.46), cloud_haze = Color(0.42, 0.60, 0.78), crystals = [Color(0.35, 0.80, 1.0), Color(0.60, 0.95, 1.0), Color(0.45, 0.55, 1.0)], crystal_gap = 9.0, motes = Color(0.85, 0.95, 1.0), falls = 0.3}],
	"frost": ["comet", {aurora = 0.55, sun_dir = Vector3(0.62, 0.42, 0.50), zenith = Color(0.10, 0.18, 0.40), mid = Color(0.18, 0.36, 0.60), giant = Vector3(-0.34, 0.24, -0.91), giant_size = 0.26, crystal_gap = 7.0}],
	"reef": ["hollow", {biome = "reef", sun = Color(0.62, 0.95, 1.0), sun_power = 2.5, zenith = Color(0.04, 0.20, 0.32), mid = Color(0.05, 0.32, 0.42), far = Color(0.18, 0.58, 0.60), nebula_a = Color(0.90, 0.35, 0.60), nebula_b = Color(0.20, 0.90, 0.80), nebula = 0.7,
		fog = Color(0.08, 0.30, 0.38), fog_density = 0.0030, top = Color(0.95, 0.62, 0.72), side = Color(0.45, 0.66, 0.78), moss = 0.6, root = Color(0.36, 0.08, 0.24), tip = Color(1.0, 0.50, 0.62), crystals = [Color(1.0, 0.45, 0.60), Color(0.25, 1.0, 0.85), Color(1.0, 0.72, 0.35)], crystal_gap = 7.0, motes = Color(0.7, 1.0, 0.95), roof = false}],
	"abyss": ["hollow", {biome = "reef", sun = Color(0.55, 0.72, 1.0), sun_power = 2.2, zenith = Color(0.04, 0.07, 0.20), mid = Color(0.06, 0.12, 0.30), far = Color(0.16, 0.26, 0.50), nebula_a = Color(0.35, 0.25, 0.80), nebula_b = Color(0.20, 0.60, 0.95),
		fog = Color(0.08, 0.13, 0.30), fog_density = 0.0030, top = Color(0.52, 0.66, 0.90), side = Color(0.46, 0.50, 0.74), moss = 0.5, root = Color(0.08, 0.10, 0.34), tip = Color(0.40, 0.60, 1.0), crystals = [Color(0.30, 0.55, 1.0), Color(0.65, 0.40, 1.0)], crystal_gap = 9.0, motes = Color(0.6, 0.75, 1.0)}],
	"vein": ["hollow", {biome = "ice", sun = Color(1.0, 0.80, 0.66), sun_power = 2.5, zenith = Color(0.16, 0.10, 0.18), mid = Color(0.24, 0.16, 0.24), far = Color(0.48, 0.32, 0.36), nebula_a = Color(0.80, 0.35, 0.40), nebula_b = Color(0.55, 0.45, 0.95), nebula = 0.6,
		fog = Color(0.26, 0.18, 0.26), top = Color(0.78, 0.72, 0.80), side = Color(0.62, 0.50, 0.54), moss = 0.15, root = Color(0.20, 0.14, 0.24), tip = Color(0.75, 0.62, 0.90), crystals = [Color(0.75, 0.40, 1.0), Color(1.0, 0.45, 0.35)], crystal_gap = 9.0, motes = Color(0.9, 0.7, 1.0)}],
	"ember": ["storm", {biome = "ice", sun = Color(1.0, 0.66, 0.42), sun_power = 3.4, zenith = Color(0.10, 0.08, 0.16), mid = Color(0.28, 0.12, 0.14), far = Color(0.78, 0.32, 0.16), near_sun = Vector3(1.6, 0.6, 0.25), nebula_a = Color(1.0, 0.35, 0.18), nebula_b = Color(0.35, 0.70, 1.0),
		fog = Color(0.42, 0.18, 0.14), top = Color(0.66, 0.74, 0.90), side = Color(0.62, 0.44, 0.44), crystals = [Color(1.0, 0.42, 0.14), Color(0.40, 0.80, 1.0)], motes = Color(1.0, 0.55, 0.25)}],
	"sun": ["gold", {biome = "machine", sun = Color(1.0, 0.84, 0.64), sun_power = 3.4, zenith = Color(0.07, 0.06, 0.10), mid = Color(0.20, 0.13, 0.15), far = Color(0.80, 0.50, 0.26), near_sun = Vector3(2.0, 0.9, 0.3), nebula_a = Color(1.0, 0.45, 0.16), nebula_b = Color(1.0, 0.76, 0.34), nebula = 0.9, giant = Vector3(-0.20, 0.24, -0.95), giant_size = 0.34, giant_tint = Color(1.0, 0.62, 0.30),
		fog = Color(0.28, 0.19, 0.18), top = Color(0.36, 0.36, 0.42), side = Color(0.34, 0.32, 0.38), moss = 0.0, root = Color(0.24, 0.12, 0.04), tip = Color(1.0, 0.70, 0.26), crystals = [Color(1.0, 0.62, 0.18), Color(1.0, 0.36, 0.14)], crystal_gap = 20.0, falls = 0.0}],
	"brass": ["sun", {top_scan = "rock_tile_floor", side_scan = "rock_face_03", sun_dir = Vector3(0.72, 0.50, 0.52), sun = Color(1.0, 0.93, 0.80), sun_power = 3.8, zenith = Color(0.16, 0.34, 0.58), mid = Color(0.40, 0.58, 0.70), far = Color(0.98, 0.86, 0.66), nebula = 0.45, giant_tint = Color(1.0, 0.86, 0.62),
		fog = Color(0.52, 0.56, 0.60), top = Color(1.0, 0.90, 0.72), side = Color(0.86, 0.72, 0.54), cloud = Color(1.0, 0.94, 0.84), cloud_dark = Color(0.36, 0.40, 0.52), cloud_haze = Color(0.72, 0.72, 0.72), motes = Color(1.0, 0.92, 0.7)}],
	"wind": ["sun", {grow = "dust", top_scan = "snow_02", side_scan = "rock_face_03", sun_dir = Vector3(-0.60, 0.34, 0.62), sun = Color(1.0, 0.86, 0.62), sun_power = 4.6, zenith = Color(0.10, 0.20, 0.44), mid = Color(0.62, 0.40, 0.52), far = Color(1.0, 0.78, 0.46), nebula = 1.0, giant = Vector3(0.34, 0.22, -0.91), giant_size = 0.20,
		fog = Color(0.70, 0.48, 0.42), top = Color(1.10, 0.76, 0.40), side = Color(0.98, 0.56, 0.32), cloud = Color(1.0, 0.82, 0.62), cloud_dark = Color(0.50, 0.24, 0.30), cloud_haze = Color(0.90, 0.60, 0.48), crystals = [Color(1.0, 0.72, 0.24), Color(0.40, 0.80, 1.0)], motes = Color(1.0, 0.85, 0.5)}],
	"loom": ["sun", {grow = "ice", top_scan = "rock_boulder_dry", side_scan = "rock_face_03", sun = Color(0.86, 0.80, 1.0), sun_power = 3.0, zenith = Color(0.05, 0.03, 0.16), mid = Color(0.18, 0.10, 0.38), far = Color(0.72, 0.36, 0.70), nebula_a = Color(0.62, 0.28, 1.0), nebula_b = Color(1.0, 0.45, 0.75), nebula = 1.7, giant_tint = Color(0.80, 0.55, 1.0),
		fog = Color(0.24, 0.15, 0.40), top = Color(0.72, 0.60, 1.0), side = Color(0.52, 0.40, 0.80), cloud = Color(0.62, 0.42, 0.84), cloud_dark = Color(0.10, 0.05, 0.24), cloud_haze = Color(0.36, 0.22, 0.56), crystals = [Color(0.66, 0.36, 1.0), Color(1.0, 0.45, 0.80), Color(1.0, 0.74, 0.34)], crystal_gap = 12.0, motes = Color(0.85, 0.7, 1.0)}],
	"engine": ["sun", {sun = Color(0.62, 0.88, 1.0), sun_power = 2.6, zenith = Color(0.005, 0.02, 0.04), mid = Color(0.01, 0.07, 0.11), far = Color(0.05, 0.30, 0.36), near_sun = Vector3(0.4, 0.9, 1.0), nebula_a = Color(0.05, 0.55, 0.75), nebula_b = Color(0.10, 0.30, 0.90), nebula = 0.8, giant_tint = Color(0.30, 0.62, 0.80), giant_size = 0.22,
		fog = Color(0.03, 0.12, 0.16), top = Color(0.34, 0.44, 0.52), side = Color(0.22, 0.30, 0.38), cloud = Color(0.12, 0.34, 0.40), cloud_dark = Color(0.01, 0.04, 0.07), cloud_haze = Color(0.05, 0.18, 0.22), crystals = [Color(1.0, 0.50, 0.12), Color(0.20, 0.90, 1.0)], crystal_gap = 12.0, motes = Color(1.0, 0.6, 0.25)}],
	"corona": ["sun", {top_scan = "rock_boulder_dry", side_scan = "rock_face_03", sun = Color(1.0, 0.66, 0.38), sun_power = 4.4, zenith = Color(0.16, 0.02, 0.02), mid = Color(0.62, 0.12, 0.04), far = Color(1.0, 0.60, 0.16), nebula_a = Color(1.0, 0.30, 0.08), nebula_b = Color(1.0, 0.80, 0.30), nebula = 1.6, giant_size = 0.48,
		fog = Color(0.52, 0.15, 0.06), top = Color(0.26, 0.21, 0.22), side = Color(0.30, 0.20, 0.19), cloud = Color(1.0, 0.44, 0.14), cloud_dark = Color(0.36, 0.05, 0.02), cloud_haze = Color(0.80, 0.24, 0.08), crystals = [Color(1.0, 0.30, 0.10), Color(1.0, 0.80, 0.30)], crystal_gap = 10.0, motes = Color(1.0, 0.5, 0.2)}],
	"farside": ["dawn", {biome = "dust", sun_dir = Vector3(0.70, 0.40, 0.42), sun = Color(1.0, 0.99, 0.96), sun_power = 5.2, zenith = Color(0.002, 0.002, 0.006), mid = Color(0.004, 0.005, 0.012), far = Color(0.015, 0.018, 0.035), near_sun = Vector3(0.4, 0.4, 0.45), nebula = 0.22, aurora = 0.0,
		giant = Vector3(0.24, 0.30, -0.92), giant_size = 0.30, giant_tint = Color(0.42, 0.74, 1.0), fog = Color(0.02, 0.022, 0.04), fog_density = 0.0008, mist_col = Color(0.20, 0.21, 0.26), top = Color(1.05, 1.08, 1.16), side = Color(0.62, 0.70, 0.86), moss = 0.0,
		cloud = Color(0.10, 0.10, 0.13), cloud_dark = Color(0.01, 0.01, 0.02), cloud_haze = Color(0.03, 0.03, 0.05), crystals = [Color(0.85, 0.93, 1.0), Color(1.0, 0.62, 0.30)], crystal_gap = 34.0, motes = Color(0.9, 0.9, 1.0), falls = 0.0}],
	"tail": ["frost", {aurora = 1.0, sun = Color(0.66, 1.0, 0.88), sun_power = 2.4, zenith = Color(0.01, 0.04, 0.08), mid = Color(0.02, 0.17, 0.18), far = Color(0.14, 0.50, 0.42), nebula_a = Color(0.10, 0.95, 0.55), nebula_b = Color(0.55, 0.30, 1.0), nebula = 1.9, giant_size = 0.12,
		fog = Color(0.05, 0.20, 0.20), top = Color(0.62, 0.92, 0.88), side = Color(0.24, 0.42, 0.50), crystals = [Color(0.25, 1.0, 0.70), Color(0.62, 0.45, 1.0)], motes = Color(0.6, 1.0, 0.85), cloud = Color(0.24, 0.52, 0.50), cloud_dark = Color(0.02, 0.08, 0.10), cloud_haze = Color(0.10, 0.30, 0.30)}],
	"eclipse": ["sun", {sun = Color(1.0, 0.60, 0.52), sun_power = 2.8, zenith = Color(0.008, 0.004, 0.012), mid = Color(0.07, 0.012, 0.025), far = Color(0.62, 0.07, 0.07), nebula_a = Color(1.0, 0.12, 0.16), nebula_b = Color(0.45, 0.16, 0.90), nebula = 1.5, giant = Vector3(0.05, 0.32, -0.94), giant_size = 0.46, giant_tint = Color(0.03, 0.02, 0.03),
		fog = Color(0.16, 0.03, 0.05), top = Color(0.20, 0.18, 0.23), side = Color(0.20, 0.16, 0.20), crystals = [Color(1.0, 0.72, 0.28), Color(0.58, 0.34, 1.0)], motes = Color(1.0, 0.45, 0.40), cloud = Color(0.34, 0.07, 0.09), cloud_dark = Color(0.03, 0.01, 0.02), cloud_haze = Color(0.22, 0.04, 0.06)}],
}
static var _made := {}

## A level's look, complete.
static func get_look(name: String) -> Dictionary:
	if ALL.has(name): return ALL[name]
	if not MORE.has(name): return ALL.dawn
	if not _made.has(name):
		var t := get_look(MORE[name][0]).duplicate()
		t.merge(MORE[name][1], true)
		_made[name] = t
	return _made[name]

static var now: Dictionary = ALL.dawn

static func use(name: String) -> void:
	now = get_look(name)
	Materials.recolour(now)
