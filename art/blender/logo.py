"""Models the letters of the logo and renders them: art/ui/logo_letters.png, which tools/logo.py sets beside the planet.
Run: blender -b -P art/blender/logo.py -- FONT.ttf OUT.png     (FONT: Exo 2, italic, weight 900)"""
import bpy, sys, math
from mathutils import Vector
FONT, OUT = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
cu = bpy.data.curves.new("t", "FONT")
cu.body = "RBIT RUNNER"; cu.font = bpy.data.fonts.load(FONT); cu.size = 4.3; cu.space_character = 1.045
cu.extrude = 0.42; cu.bevel_depth = 0.085; cu.bevel_resolution = 5; cu.resolution_u = 24; cu.offset = -0.03
ob = bpy.data.objects.new("t", cu); sc.collection.objects.link(ob)
bpy.context.view_layer.objects.active = ob; ob.select_set(True); bpy.ops.object.convert(target="MESH")
me = ob.data
xs = [v.co.x for v in me.vertices]; ys = [v.co.y for v in me.vertices]
W = max(xs) - min(xs); H = max(ys) - min(ys)
k = 18.9 / W                                    # the letters fill this much of a picture 24 wide
ob.scale = (k, k, k); ob.location = (-7.35 - min(xs) * k, -(max(ys) + min(ys)) / 2 * k, 0)
print("LETTERS high", H * k)

def mat(name, build):
    m = bpy.data.materials.new(name); m.use_nodes = True; n = m.node_tree.nodes; l = m.node_tree.links
    b = n.get("Principled BSDF"); build(n, l, b); me.materials.append(m)
def ramp(n, l, stops):
    g = n.new("ShaderNodeTexCoord"); s = n.new("ShaderNodeSeparateXYZ"); r = n.new("ShaderNodeValToRGB"); l.new(g.outputs["Generated"], s.inputs[0]); l.new(s.outputs[1], r.inputs[0])
    e = r.color_ramp.elements
    while len(e) < len(stops): e.new(0.5)
    for i, (p, c) in enumerate(stops): e[i].position = p; e[i].color = (*c, 1)
    return r
def face(n, l, b):                              # a sky with a horizon in it, polished into the metal
    r = ramp(n, l, [(0.0, (0.02, 0.10, 0.55)), (0.30, (0.05, 0.42, 1.0)), (0.49, (0.55, 0.93, 1.0)), (0.51, (0.07, 0.10, 0.42)), (0.72, (0.30, 0.42, 0.95)), (1.0, (0.93, 0.97, 1.0))])
    l.new(r.outputs[0], b.inputs["Base Color"]); l.new(r.outputs[0], b.inputs["Emission Color"])
    b.inputs["Emission Strength"].default_value = 0.30; b.inputs["Metallic"].default_value = 0.85; b.inputs["Roughness"].default_value = 0.20
    b.inputs["Coat Weight"].default_value = 1.0; b.inputs["Coat Roughness"].default_value = 0.03
def edge(n, l, b):                              # a gold rim all the way round
    b.inputs["Base Color"].default_value = (1.0, 0.70, 0.30, 1); b.inputs["Metallic"].default_value = 1.0; b.inputs["Roughness"].default_value = 0.12
    b.inputs["Emission Color"].default_value = (1.0, 0.55, 0.16, 1); b.inputs["Emission Strength"].default_value = 0.16
def side(n, l, b):
    b.inputs["Base Color"].default_value = (0.03, 0.04, 0.22, 1); b.inputs["Metallic"].default_value = 0.9; b.inputs["Roughness"].default_value = 0.28
    b.inputs["Emission Color"].default_value = (0.05, 0.22, 1.0, 1); b.inputs["Emission Strength"].default_value = 0.25
for a in (("face", face), ("edge", edge), ("side", side)): mat(*a)
for p in me.polygons:
    z = abs(p.normal.z); p.material_index = 0 if z > 0.995 else 2 if z < 0.05 else 1; p.use_smooth = 0.05 <= z <= 0.995

def lamp(at, size, power, col, to=(0, 0, 0)):
    d = bpy.data.lights.new("l", "AREA"); d.shape = "RECTANGLE"; d.size, d.size_y = size; d.energy = power; d.color = col
    o = bpy.data.objects.new("l", d); o.location = at; o.rotation_euler = (Vector(to) - Vector(at)).to_track_quat("-Z", "Y").to_euler(); sc.collection.objects.link(o)
lamp((-6, 9, 9), (22, 1.6), 1900, (0.85, 0.93, 1.0)); lamp((8, -8, 7), (20, 1.2), 900, (1.0, 0.62, 0.30)); lamp((0, 1, 16), (60, 5), 900, (0.7, 0.85, 1.0))
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; n = w.node_tree.nodes; l = w.node_tree.links
g = n.new("ShaderNodeTexCoord"); s = n.new("ShaderNodeSeparateXYZ"); r = n.new("ShaderNodeValToRGB"); m = n.new("ShaderNodeMapRange"); m.inputs[1].default_value = -1
l.new(g.outputs["Generated"], s.inputs[0]); l.new(s.outputs[1], m.inputs[0]); l.new(m.outputs[0], r.inputs[0]); l.new(r.outputs[0], n["Background"].inputs[0])
e = r.color_ramp.elements; e[0].color = (0.30, 0.10, 0.05, 1); e[1].color = (0.55, 0.75, 1.0, 1); q = e.new(0.48); q.color = (0.02, 0.02, 0.10, 1); q = e.new(0.62); q.color = (0.10, 0.22, 0.70, 1)
c = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", c); sc.collection.objects.link(co); sc.camera = co
co.location = (0, -5.0, 40); co.rotation_euler = (math.atan2(5.0, 40), 0, 0); c.sensor_width = 36; c.lens = 36 * math.hypot(40, 5) / 24
sc.render.engine = "CYCLES"; sc.cycles.samples = 96; sc.cycles.use_denoising = True
try:
    p = bpy.context.preferences.addons["cycles"].preferences; p.compute_device_type = "OPTIX"; p.get_devices()
    for d in p.devices: d.use = True
    sc.cycles.device = "GPU"
except Exception as x: print("on the processor:", x)
sc.render.film_transparent = True; sc.render.resolution_x, sc.render.resolution_y = 2400, 520; sc.view_settings.view_transform = "Standard"
sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"; sc.render.filepath = OUT
bpy.ops.render.render(write_still=True)
