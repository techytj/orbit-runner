"""The moon-ram: the creature the hero rides. Run:
blender -b -P art/blender/ride.py -- art/preview/ride.png
Faces +X, feet at z=0, back about 1 m up. The first two UV layers carry the resting position and
fur length (x,z / y,fur) so the game can grow fur that stays put while the body moves."""
import bpy, bmesh, math, os, sys
from mathutils import Vector as V, noise
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
HERE = os.path.dirname(os.path.abspath(__file__))
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

def material(name, col, rough=.6, metal=0., emit=0.):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*col, 1); b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit: b.inputs["Emission Color"].default_value = (*col, 1); b.inputs["Emission Strength"].default_value = emit
    return m
FUR = material("fur", (.42, .44, .50), .85)
HORN = material("horn", (.62, .44, .22), .28, .55)
HOOF = material("hoof", (.03, .03, .045), .25)
GLOW = material("glow", (.25, .75, 1.), .3, 0, 3.)
GOLD = material("gold", (.95, .62, .22), .28, 1.)
LEATHER = material("leather", (.035, .06, .17), .55)
EYE = material("eye", (.015, .012, .02), .05)
IRIS = material("iris", (.75, .36, .05), .12, 0, .35)
NOSE = material("nose", (.03, .028, .035), .35)

def obj(bm, name, mat):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); scene.collection.objects.link(o); me.materials.append(mat)
    for p in me.polygons: p.use_smooth = True
    return o
def spline(ctrl, n):
    P = [V(c) for c in ctrl]; P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]; out = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i-1:i+3]
        for k in range(n):
            t = k / n; out.append(.5 * ((2*b) + (c-a)*t + (2*a-5*b+4*c-d)*t*t + (3*b-a-3*c+d)*t**3))
    return out + [P[-2]]
def sweep(bm, pts, rad, seg=20, flat=1.):
    """Rings along a path. rad is a list of radii; flat squashes sideways (Y)."""
    side = None; rings = []
    for i, p in enumerate(pts):
        t = (pts[min(i+1, len(pts)-1)] - pts[max(i-1, 0)]).normalized()
        side = (V((0, 1, 0)) if side is None else side); side = (side - t * side.dot(t)).normalized(); up = t.cross(side)
        r = rad[i]
        rings.append([bm.verts.new(p + side * math.cos(a) * r * flat + up * math.sin(a) * r) for a in [math.tau * k / seg for k in range(seg)]])
    for a, b in zip(rings, rings[1:]):
        for k in range(seg): bm.faces.new((a[k], a[(k+1) % seg], b[(k+1) % seg], b[k]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1])
def limb(ctrl, flat=1., n=8, seg=20):
    """ctrl: list of (x, y, z, radius)"""
    bm = bmesh.new(); pts = spline([c[:3] for c in ctrl], n); rad = [v.x for v in spline([(c[3], 0, 0) for c in ctrl], n)]
    sweep(bm, pts, rad, seg, flat); return bm
def ball(p, s, seg=24):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2, radius=1)
    for v in bm.verts: v.co = V((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2])) + V(p)
    return bm

# ---- one blended body
body = []
B = lambda bm: body.append(obj(bm, "b", FUR))
B(limb([(-.66, 0, .80, .10), (-.54, 0, .82, .225), (-.30, 0, .84, .255), (0, 0, .80, .265), (.28, 0, .82, .29), (.48, 0, .86, .27), (.60, 0, .90, .14)], .92))
B(limb([(.38, 0, .88, .25), (.56, 0, 1.04, .205), (.70, 0, 1.22, .150), (.76, 0, 1.32, .12)], .86))          # neck
B(ball((.80, 0, 1.335), (.165, .125, .135)))                                                                    # skull
B(limb([(.80, 0, 1.335, .125), (.92, 0, 1.275, .100), (1.03, 0, 1.205, .082), (1.09, 0, 1.165, .066)], .86))    # muzzle
B(limb([(.80, 0, 1.25, .085), (.92, 0, 1.18, .062), (1.03, 0, 1.125, .044)], .85))                              # jaw
B(limb([(-.62, 0, .92, .075), (-.74, 0, .93, .085), (-.86, 0, .84, .075), (-.93, 0, .72, .03)], 1.))            # tail
for s in (1, -1):
    B(ball((.36, .15*s, .76), (.17, .11, .21))); B(ball((-.44, .15*s, .76), (.20, .12, .21)))
    B(limb([(.38, .16*s, .72, .115), (.35, .165*s, .54, .078), (.385, .165*s, .34, .050), (.375, .165*s, .20, .036), (.385, .165*s, .10, .044)]))
    B(limb([(-.42, .16*s, .74, .150), (-.34, .17*s, .55, .100), (-.50, .17*s, .36, .052), (-.475, .17*s, .20, .037), (-.455, .17*s, .10, .045)]))
    B(ball((.888, .092*s, 1.372), (.062, .036, .026)))                                                           # brow
    B(limb([(.70, .10*s, 1.37, .032), (.66, .20*s, 1.36, .042), (.62, .29*s, 1.31, .010)], .5))                 # ear
bpy.ops.object.select_all(action="DESELECT")
for o in body: o.select_set(True)
bpy.context.view_layer.objects.active = body[0]; bpy.ops.object.join(); fur = body[0]; fur.name = "Fur"
def apply(o, kind, **kw):
    m = o.modifiers.new("m", kind)
    for k, v in kw.items(): setattr(m, k, v)
    bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="m")
apply(fur, "REMESH", mode="VOXEL", voxel_size=.014, use_smooth_shade=True)
apply(fur, "SMOOTH", factor=.5, iterations=9)
apply(fur, "DECIMATE", ratio=.30)
fur.data.materials.clear(); fur.data.materials.append(FUR)
for p in fur.data.polygons: p.use_smooth = True

ramp = lambda x, a, b: max(0., min(1., (x - a) / (b - a)))
def fur_len(p):
    neck = ramp(p.x, .22, .44) * (1 - ramp(p.x, .74, .84)) * ramp(p.z, .60, .78)
    chest = ramp(p.x, .30, .50) * (1 - ramp(p.x, .72, .80)) * ramp(p.z, .55, .66)
    tail = 1 - ramp(p.x, -.74, -.64)
    legs = ramp(p.z, .30, .62); feather = (1 - ramp(abs(p.z - .14), .03, .09)) * .5
    face = 1 - ramp(p.x, .80, .90) * .93
    saddle = 1 - .9 * (1 - ramp(abs(p.x + .06), .20, .27)) * ramp(p.z, .80, .9)
    return max(.10, max(.36 * legs + .06, neck, chest, tail * .95, feather)) * face * saddle

parts = []
def add(bm, name, mat, bone): o = obj(bm, name, mat); o["bone"] = bone; parts.append(o); return o
for s in (1, -1):
    tag = "L" if s > 0 else "R"
    # horns: one and a half turns, ridged, opening outwards
    pts, rad = [], []
    for i in range(121):
        t = i / 120; a = math.radians(72 + 470 * t); r = .205 * (1 - .52 * t)
        pts.append(V((.665 + math.cos(a) * r, s * (.085 + .055 * min(t * 5, 1) + .17 * t), 1.285 + math.sin(a) * r)))
        rad.append(max((.066 * (1 - t) ** .75 + .004) * (1 + .13 * math.sin(i * 1.05) * (1 - t * .5)), .004))
    bm = bmesh.new(); sweep(bm, pts, rad, 18); add(bm, "horn", HORN, "head")
    add(ball(pts[2] - V((0, .01*s, 0)), (.075, .055, .05)), "band", GOLD, "head")
    # glowing seam along the outside of each horn
    bm = bmesh.new(); sweep(bm, [p + V((0, s * rad[i] * 1.0, 0)) for i, p in enumerate(pts[8:108], 8)], [max(rad[i] * .20, .003) for i in range(8, 108)], 8); add(bm, "seam", GLOW, "head")
    add(ball((.893, .098*s, 1.335), (.033, .020, .030)), "eye", EYE, "head")
    add(ball((.899, .110*s, 1.337), (.025, .0125, .024), 16), "iris", IRIS, "head")
    add(ball((.903, .1195*s, 1.337), (.017, .005, .009), 12), "pupil", EYE, "head")
    add(ball((1.115, .034*s, 1.19), (.016, .013, .013), 12), "nostril", EYE, "head")
    for x, b in ((.392, "fore_c"), (-.448, "hind_c")):
        y = (.165 if x > 0 else .17) * s
        bm = limb([(x - .008, y, .115, .046), (x + .004, y, .06, .055), (x + .018, y, .004, .068)], .92, 4); add(bm, "hoof", HOOF, b + "." + tag)
        bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=8, radius=1)
        for v in bm.verts: v.co = V((x - .006 + v.co.x * .056, y + v.co.y * .053, .108 + v.co.z * .011))
        add(bm, "ring", GLOW, b + "." + tag)
add(ball((1.095, 0, 1.185), (.040, .046, .036)), "nose", NOSE, "head")
add(ball((.905, 0, 1.415), (.018, .022, .034), 8), "star", GLOW, "head")

# saddle: a shaped pad on the back with a rolled gold edge, and a girth strap
def pad(x0, x1, half, lift, name, mat, thick):
    bm = bmesh.new(); g = []
    for i in range(25):
        u = i / 24; row = []
        for j in range(33):
            a = (j / 32 - .5) * 2 * half * (1 - .25 * abs(u * 2 - 1) ** 4)
            x = x0 + (x1 - x0) * u; r = .262 + lift
            horn = .055 * abs(u * 2 - 1) ** 2.5 * math.cos(min(abs(a), 1.5)) ** 2
            row.append(bm.verts.new((x, math.sin(a) * r * .95, .815 + math.cos(a) * (r + horn))))
        g.append(row)
    for a, b in zip(g, g[1:]):
        for j in range(32): bm.faces.new((a[j], a[j+1], b[j+1], b[j]))
    o = add(bm, name, mat, "spine"); m = o.modifiers.new("s", "SOLIDIFY"); m.thickness = thick; m.offset = 1
    b = o.modifiers.new("b", "BEVEL"); b.width = .006; b.segments = 2
    for mm in ("s", "b"): bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier=mm)
    return o
pad(-.285, .165, 1.25, .010, "edge", GOLD, .018); pad(-.265, .145, 1.18, .022, "saddle", LEATHER, .024)
bm = bmesh.new(); pts = [V((-.02, math.sin(a) * .262, .805 + math.cos(a) * .283)) for a in [math.tau * k / 48 for k in range(49)]]
sweep(bm, pts, [.013] * 49, 8); add(bm, "girth", GOLD, "spine")

# ---- skeleton
arm = bpy.data.armatures.new("rig"); rig = bpy.data.objects.new("Ride", arm); scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode="EDIT")
def bone(n, a, b, parent=None):
    e = arm.edit_bones.new(n); e.head, e.tail = a, b; e.parent = arm.edit_bones[parent] if parent else None
bone("spine", (-.10, 0, .84), (.16, 0, .84)); bone("rump", (-.10, 0, .84), (-.55, 0, .82), "spine"); bone("chest", (.16, 0, .84), (.46, 0, .88), "spine")
bone("neck", (.46, 0, .92), (.72, 0, 1.24), "chest"); bone("head", (.72, 0, 1.28), (1.08, 0, 1.18), "neck")
bone("tail1", (-.62, 0, .90), (-.78, 0, .91), "rump"); bone("tail2", (-.78, 0, .91), (-.93, 0, .72), "tail1")
for s, t in ((1, "L"), (-1, "R")):
    bone("ear."+t, (.70, .10*s, 1.37), (.62, .29*s, 1.31), "head")
    for n, par, y, P in (("fore", "chest", .16, [(.38, .74), (.35, .54), (.385, .34), (.385, .10), (.42, .0)]), ("hind", "rump", .165, [(-.42, .76), (-.34, .55), (-.50, .36), (-.455, .10), (-.42, .0)])):
        # upper leg, lower leg (knee or hock down), hoof
        a, k, h, f, g = P; mid = k if n == "hind" else h
        if n == "fore": bone(f"{n}_a.{t}", (a[0], y*s, a[1]), (h[0], y*s, h[1]), par); bone(f"{n}_b.{t}", (h[0], y*s, h[1]), (f[0], y*s, f[1]), f"{n}_a.{t}")
        else: bone(f"{n}_a.{t}", (a[0], y*s, a[1]), (k[0], y*s, k[1]), par); bone(f"{n}_k.{t}", (k[0], y*s, k[1]), (h[0], y*s, h[1]), f"{n}_a.{t}"); bone(f"{n}_b.{t}", (h[0], y*s, h[1]), (f[0], y*s, f[1]), f"{n}_k.{t}")
        bone(f"{n}_c.{t}", (f[0], y*s, f[1]), (g[0], y*s, g[1]), f"{n}_b.{t}")
bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.object.select_all(action="DESELECT"); fur.select_set(True); rig.select_set(True); bpy.context.view_layer.objects.active = rig
bpy.ops.object.parent_set(type="ARMATURE_AUTO")
loose = sum(1 for v in fur.data.vertices if not v.groups)
for o in parts:
    g = o.vertex_groups.new(name=o["bone"]); g.add(range(len(o.data.vertices)), 1., "REPLACE")
# resting position and fur length for the fur shader
for o in [fur] + parts:
    me = o.data; a = me.uv_layers.new(name="UVMap"); b = me.uv_layers.new(name="UV2")
    for l in me.loops:
        p = me.vertices[l.vertex_index].co; a.data[l.index].uv = (p.x, p.z); b.data[l.index].uv = (p.y, fur_len(p) if o is fur else 0)
bpy.ops.object.select_all(action="DESELECT")
for o in parts: o.select_set(True)
bpy.context.view_layer.objects.active = parts[0]; bpy.ops.object.join(); gear = parts[0]; gear.name = "Gear"
gear.parent = rig; m = gear.modifiers.new("Armature", "ARMATURE"); m.object = rig
print("RIDE: fur %d tris, gear %d tris, %d bones, %d loose points" % (sum(len(p.vertices)-2 for p in fur.data.polygons), sum(len(p.vertices)-2 for p in gear.data.polygons), len(arm.bones), loose))
bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "..", "models", "ride.glb"), export_format="GLB", export_skins=True, export_animations=False, export_yup=True)

if args:
    scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 16; scene.cycles.use_denoising = True
    w = bpy.data.worlds.new("w"); scene.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.10, .13, .24, 1)
    for p, e, c in (((2.5, -3, 3.5), 260, (1, .87, .7)), ((-3, -2, 2), 90, (.5, .65, 1)), ((-1, 3, 3), 200, (.7, .6, 1))):
        l = bpy.data.lights.new("l", "AREA"); l.energy = e; l.size = 2; l.color = c; o = bpy.data.objects.new("l", l); o.location = p; o.rotation_euler = (V((0, 0, .8)) - V(p)).to_track_quat("-Z", "Y").to_euler(); scene.collection.objects.link(o)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); scene.collection.objects.link(cam); scene.camera = cam; cam.data.lens = 60
    scene.render.resolution_x = 760; scene.render.resolution_y = 640
    for i, (p, t) in enumerate((((.1, -3.6, 1.2), (.1, 0, .82)), ((2.7, -2.1, 1.6), (.15, 0, .85)))):
        cam.location = p; cam.rotation_euler = (V(t) - V(p)).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.abspath(args[0]).replace(".png", "_%d.png" % i); bpy.ops.render.render(write_still=True)
