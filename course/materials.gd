class_name Materials
extends RefCounted
## Shared surfaces built from the scans in art/scans.

static var _made := {}
## Cooler light on the warm desert scans, so everything belongs to one place.
const TINT := {"rock_moss_set_01": Color(0.62, 0.74, 0.86), "rock_moss_set_02": Color(0.72, 0.80, 0.90), "modular_fort_01": Color(0.58, 0.66, 0.84),
	"rock_face_01": Color(0.86, 0.94, 1.1), "rock_face_02": Color(0.90, 0.97, 1.12), "namaqualand_cliff_01": Color(0.52, 0.66, 0.92)}
const DIR := "res://art/scans/"

const SURFACES := ["rocky_terrain_02", "rock_face_03", "rock_boulder_dry", "rock_tile_floor", "metal_plate_02", "rough_linen", "denim_fabric", "fabric_leather_02", "snow_02", "coral_ground_02", "seaside_rock", "rusty_metal_grid", "rusty_metal_02", "monastery_stone_floor"]
const MODELS := ["moon_rock_01", "moon_rock_03", "moon_rock_05", "moon_rock_07", "rock_moss_set_01", "rock_moss_set_02", "rock_face_01", "rock_face_02",
	"namaqualand_cliff_01", "fern_02", "shrub_sorrel_01", "flower_empodium", "modular_fort_01", "quiver_tree_01", "quiver_tree_02", "modular_industrial_pipes_01"]

## Everything heavy a level can need, for reading side by side while the game opens.
static func wanted() -> PackedStringArray:
	var out := PackedStringArray()
	for n: String in MODELS: out.append("%s%s/%s.gltf" % [DIR, n, n])
	for n: String in SURFACES:
		for p: String in ["diff", "nor", "arm"]: out.append("%s%s/%s_%s.jpg" % [DIR, n, n, p])
	return out

static func tex(name: String, part: String) -> Texture2D:
	return load("%s%s/%s_%s.jpg" % [DIR, name, name, part])

static func _shader(path: String, sets: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for k: String in sets:
		m.set_shader_parameter(k, sets[k])
	return m

static func ground(bare := false) -> ShaderMaterial:
	var key := "bare" if bare else "ground"
	if not _made.has(key):
		_made[key] = _shader("res://render/ground.gdshader", {
			top_d = tex("rocky_terrain_02", "diff"), top_n = tex("rocky_terrain_02", "nor"), top_a = tex("rocky_terrain_02", "arm"),
			side_d = tex("rock_face_03", "diff"), side_n = tex("rock_face_03", "nor"), side_a = tex("rock_face_03", "arm"),
			moss = 0.0 if bare else 1.0})
	return _made[key]

static func globe(centre: Vector3, r: float) -> ShaderMaterial:
	var m: ShaderMaterial = ground().duplicate()
	m.set_shader_parameter("globe", Vector4(centre.x, centre.y, centre.z, r))
	return m

static func stone(name := "rock_tile_floor", scale := 0.5, tint := Color(0.80, 0.86, 1.0), track := false, own := false) -> ShaderMaterial:
	var key := "%s%s%s%s%s" % [name, scale, tint, track, own]
	if not _made.has(key):
		_made[key] = _shader("res://render/stone.gdshader", {
			tex_d = tex(name, "diff"), tex_n = tex(name, "nor"), tex_a = tex(name, "arm"),
			metal_d = tex("metal_plate_02", "diff"), metal_a = tex("metal_plate_02", "arm"),
			scale = scale, tint = tint, track = track, own = own, metal = name == "metal_plate_02"})
	return _made[key]

## Woven cloth or worn metal over a plain colour, for the hero's outfit.
static func dress(m: StandardMaterial3D, scan: String, size: float, depth: float) -> void:
	m.normal_enabled = true
	m.normal_texture = tex(scan, "nor")
	m.normal_scale = depth
	m.roughness_texture = tex(scan, "arm")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.uv1_scale = Vector3.ONE * size

static func noise() -> NoiseTexture2D:
	if not _made.has("noise"):
		var n := FastNoiseLite.new()
		n.frequency = 0.012
		n.fractal_octaves = 5
		var t := NoiseTexture2D.new()
		t.width = 512; t.height = 512
		t.seamless = true
		t.noise = n
		t.generate_mipmaps = true
		_made.noise = t
	return _made.noise

## Cells with bright walls, for the light that ripples throw on the bed of a pool.
static func cells() -> NoiseTexture2D:
	if not _made.has("cells"):
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
		n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
		n.frequency = 0.026
		var t := NoiseTexture2D.new()
		t.width = 512; t.height = 512
		t.seamless = true
		t.noise = n
		t.generate_mipmaps = true
		_made.cells = t
	return _made.cells

static func grass() -> ShaderMaterial:
	if not _made.has("grass"):
		_made.grass = _shader("res://render/grass.gdshader", {})
	return _made.grass

static func crystal(c: Color, glow := 1.0) -> ShaderMaterial:
	var key := "crystal%s%s" % [c, glow]
	if not _made.has(key):
		_made[key] = _shader("res://render/crystal.gdshader", {tint = c, glow = glow})
	return _made[key]

## Named meshes out of a scanned model.
static func scans(name: String) -> Array[Mesh]:
	var key := "scan" + name
	if not _made.has(key):
		var out: Array[Mesh] = []
		var s: Node = load("%s%s/%s.gltf" % [DIR, name, name]).instantiate()
		for n: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			if not "LOD" in n.name or "LOD0" in n.name:
				var tint: Color = TINT.get(name, Color.WHITE)
				for i in n.mesh.get_surface_count():
					var m := n.mesh.surface_get_material(i) as StandardMaterial3D
					if m and tint != Color.WHITE:
						m.albedo_color = tint
				out.append(n.mesh)
		s.free()
		_made[key] = out
	return _made[key]

## New level, new colours: everything made from now on uses them.
static func recolour(t: Dictionary) -> void:
	for k: String in ["ground", "bare", "grass"]:
		_made.erase(k)
	var kind: String = t.get("biome", "moon")
	var top: String = {ice = "snow_02", dust = "snow_02", reef = "coral_ground_02", machine = "rusty_metal_grid"}.get(kind, "rocky_terrain_02")
	top = t.get("top_scan", top)
	var side: String = {reef = "seaside_rock", machine = "rusty_metal_02"}.get(kind, "rock_face_03")
	side = t.get("side_scan", side)
	for bare: bool in [false, true]:
		var m := ground(bare)
		if kind != "moon":
			for p: Array in [["d", "diff"], ["n", "nor"], ["a", "arm"]]:
				m.set_shader_parameter("top_" + p[0], tex(top, p[1]))
				m.set_shader_parameter("side_" + p[0], tex(side, p[1]))
		m.set_shader_parameter("top_tint", t.top)
		m.set_shader_parameter("side_tint", t.side)
		m.set_shader_parameter("moss", 0.0 if bare else t.moss)
	grass().set_shader_parameter("root", t.root)
	grass().set_shader_parameter("tip", t.tip)
