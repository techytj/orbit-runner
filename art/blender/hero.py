"""Builds the hero: model, materials and skeleton. Faces +X, feet at z=0, about 1.15 m tall.
blender -b --factory-startup -P art/blender/hero.py -- art/models/hero.glb [preview.png]"""
import bpy, bmesh, math, os, sys
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "models", "hero.glb")]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

def material(name, color, rough=0.5, metal=0.0, emit=0.0, coat=0.0, sheen=0.0, sss=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Coat Weight"].default_value = coat
    b.inputs["Sheen Weight"].default_value = sheen
    b.inputs["Subsurface Weight"].default_value = sss
    if emit:
        b.inputs["Emission Color"].default_value = (*color, 1)
        b.inputs["Emission Strength"].default_value = emit
    return m

HOOD = material("hood", (0.016, 0.030, 0.125), 0.55, sheen=0.3)
SUIT = material("suit", (0.030, 0.046, 0.125), 0.42)
FACE = material("face", (0.93, 0.80, 0.70), 0.42, sss=0.15)
GOLD = material("gold", (1.0, 0.58, 0.16), 0.26, metal=0.9)
GLOVE = material("glove", (0.045, 0.055, 0.095), 0.38, coat=0.3)
ARMOR = material("armor", (0.80, 0.83, 0.90), 0.30, metal=0.15, coat=0.6)
SEAM = material("seam", (0.12, 0.62, 1.0), 0.3, emit=3.0)
EYE = material("eye", (0.008, 0.012, 0.045), 0.06, coat=1.0)
IRIS = material("iris", (0.10, 0.60, 1.0), 0.2, emit=1.8)
SHINE = material("shine", (1.0, 1.0, 1.0), 0.2, emit=1.6)
BLUSH = material("blush", (0.95, 0.42, 0.38), 0.6)
STAR = material("star", (1.0, 0.70, 0.24), 0.3, emit=3.5)
MOUTH = material("mouth", (0.20, 0.10, 0.08), 0.6)

parts = []
NECK = Vector((0, 0, .58))
def body_z(z):
    """Boots stay put, legs double in length, torso stretches a little."""
    if z < .16: return z
    if z < .30: return .16 + (z - .16) * 2.05
    return .447 + (z - .30) * 1.12
def grow(p, bone):
    p = Vector(p)
    if bone.startswith(("head", "tail", "eye")):
        q = p - NECK
        return Vector((0, 0, body_z(.58))) + Vector((q.x * .72, q.y * .68, q.z * .73))
    if bone.startswith("hand"):      # hands keep their shape and just follow the wrist
        wr = Vector((.03, math.copysign(.275, p.y), .335))
        return grow(wr, "forearm") + (p - wr) * 1.12
    if bone.startswith(("arm", "forearm", "hand")):
        sh = Vector((0, math.copysign(.105, p.y), .515))
        q = p - sh
        return Vector((0, sh.y * 1.50, body_z(.515) - .012)) + Vector((q.x * 1.34, q.y * .98, q.z * 1.34))
    if bone.startswith(("thigh", "shin", "foot")):
        c = math.copysign(.076, p.y)      # thicken each leg around its own middle and widen the stance
        k = 1.0 if p.z < .165 else 1.10
        return Vector((p.x * k, c * 1.12 + (p.y - c) * k, body_z(p.z)))
    chest = ramp(p.z, .36, .49)
    return Vector((p.x * (.84 + .16 * chest), p.y * (.86 + .56 * chest), body_z(p.z)))
def finish(bm, name, mat, weights, subsurf=0, smooth=True):
    """weights: function(position) -> {bone: weight}"""
    me = bpy.data.meshes.new(name)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me)
    scene.collection.objects.link(ob)
    me.materials.append(mat)
    if subsurf:
        md = ob.modifiers.new("s", "SUBSURF"); md.levels = md.render_levels = subsurf
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True); bpy.ops.object.modifier_apply(modifier="s"); ob.select_set(False)
    for p in me.polygons: p.use_smooth = smooth
    groups = {}
    for v in me.vertices:
        wd = weights(v.co)
        lead = max(wd, key=wd.get)
        old = v.co.copy(); v.co = grow(old, lead)
        for bone, w in wd.items():
            if w > 0.001:
                g = groups.get(bone) or groups.setdefault(bone, ob.vertex_groups.new(name=bone))
                g.add([v.index], w, "REPLACE")
    parts.append(ob)
    return ob

def only(bone): return lambda p: {bone: 1.0}

def ball(name, at, size, mat, weights, seg=32, rot=None, shape=None):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2, radius=1)
    for v in bm.verts:
        if shape: v.co = shape(v.co)
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
        if rot: v.co = rot @ v.co
        v.co += Vector(at)
    return finish(bm, name, mat, weights)

def tube(name, pts, radii, mat, weights, seg=20, caps=True):
    pts = [Vector(p) for p in pts]
    bm = bmesh.new(); rings = []
    ref = Vector((0, 1, 0))
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        a = t.cross(ref)
        if a.length < 0.05: a = t.cross(Vector((1, 0, 0)))
        a.normalize(); b = t.cross(a)
        rings.append([bm.verts.new(p + (a * math.cos(k * math.tau / seg) + b * math.sin(k * math.tau / seg)) * radii[i]) for k in range(seg)])
    for r, s in zip(rings, rings[1:]):
        for k in range(seg): bm.faces.new((r[k], r[(k + 1) % seg], s[(k + 1) % seg], s[k]))
    if caps: bm.faces.new(rings[0]); bm.faces.new(rings[-1])
    return finish(bm, name, mat, weights)

def curve(ctrl, n):
    """Smooth path through control points."""
    c = [Vector(p) for p in ctrl]; c = [c[0] * 2 - c[1]] + c + [c[-1] * 2 - c[-2]]
    out = []
    for i in range(n + 1):
        f = i / n * (len(c) - 3); k = min(int(f), len(c) - 4); t = f - k
        a, b, d, e = c[k:k + 4]
        out.append(0.5 * (2 * b + (d - a) * t + (2 * a - 5 * b + 4 * d - e) * t * t + (3 * b - a - 3 * d + e) * t ** 3))
    return out

def star(name, at, r, depth, mat, weights, facing="X", points=5, inner=.56):
    """Plump rounded star."""
    bm = bmesh.new()
    n = points * 2
    front, back = bm.verts.new((depth, 0, 0)), bm.verts.new((-depth, 0, 0))
    rim = []
    for i in range(n):
        a = math.pi / 2 + i * math.tau / n
        q = r if i % 2 == 0 else r * inner
        rim.append(bm.verts.new((0, math.cos(a) * q, math.sin(a) * q)))
    for i in range(n):
        bm.faces.new((front, rim[i], rim[(i + 1) % n])); bm.faces.new((back, rim[(i + 1) % n], rim[i]))
    if facing == "Y": bmesh.ops.rotate(bm, verts=bm.verts, matrix=Matrix.Rotation(math.pi / 2, 3, "Z"))
    bmesh.ops.translate(bm, verts=bm.verts, vec=at)
    return finish(bm, name, mat, weights, subsurf=1 if points == 4 else 2)

def ramp(x, a, b): return max(0.0, min(1.0, (x - a) / (b - a)))

# ------------------------------------------------------------------ head
HC = Vector((0.015, 0, 0.80))
head = only("head")
def cheeks(p):
    k = 1 + 0.16 * max(0, -p.z) * (1 - abs(p.z)) * 2      # square jaw, flat chin
    return Vector((p.x * k, p.y * k, max(p.z, -.90)))
ball("face", HC, (0.262, 0.285, 0.255), FACE, head, 48, shape=cheeks)

# hood: a shell with a soft heart-shaped face opening
def opening(d):
    """>0 inside the opening"""
    y, z = d.y, d.z + 0.10
    h = .44 if z > 0 else .74
    return 0 if d.x < 0 else 1 - (abs(y / .80) ** 3.4 + abs(z / h) ** 3.4) ** (1 / 3.4)
bm = bmesh.new()
bmesh.ops.create_uvsphere(bm, u_segments=96, v_segments=64, radius=1)
bmesh.ops.rotate(bm, verts=bm.verts, matrix=Matrix.Rotation(math.pi / 2, 3, "Y"))   # poles face forward
bmesh.ops.delete(bm, geom=[v for v in bm.verts if opening(v.co) > 0], context="VERTS")
for _ in range(10):
    edge = [v for v in bm.verts if v.is_boundary]
    new = {v: sum((e.other_vert(v).co for e in v.link_edges if e.is_boundary), Vector()) / 2 for v in edge}
    for v, c in new.items(): v.co = v.co.lerp(c, 0.6).normalized()
rim = []
v = next(v for v in bm.verts if v.is_boundary); seen = set()
while v and v not in seen:
    seen.add(v); rim.append(v.co.copy())
    v = next((e.other_vert(v) for e in v.link_edges if e.is_boundary and e.other_vert(v) not in seen), None)
HS = Vector((0.300, 0.322, 0.298))
def hood_pos(d, k=1.0):
    back = max(0, -d.x)
    return HC + Vector((d.x * HS.x * k - back * 0.035, d.y * HS.y * k, d.z * HS.z * k + 0.012 + back * 0.02))
for v in bm.verts: v.co = hood_pos(v.co)
hood = finish(bm, "hood", HOOD, head)
trim = [hood_pos(p, 0.995) for p in rim]
bm = bmesh.new(); seg = 12; rings = []
for i, p in enumerate(trim):
    t = (trim[(i + 1) % len(trim)] - trim[i - 1]).normalized(); out = (p - HC).normalized()
    a = (out - t * out.dot(t)).normalized(); b = t.cross(a)
    rings.append([bm.verts.new(p + (a * math.cos(k * math.tau / seg) + b * math.sin(k * math.tau / seg)) * 0.017) for k in range(seg)])
for i in range(len(rings)):
    r, s = rings[i], rings[(i + 1) % len(rings)]
    for k in range(seg): bm.faces.new((r[k], r[(k + 1) % seg], s[(k + 1) % seg], s[k]))
finish(bm, "hood_trim", GOLD, head)

# eyes: narrow, with a straight upper lid slanting down to the nose. Separate bones, so they can blink
for s, side in ((1, "L"), (-1, "R")):
    e = only("eye." + side)
    at = HC + Vector((0.243, 0.108 * s, -0.022))
    turn = Matrix.Rotation(0.38 * s, 3, "Z")
    def lid(p, s=s, top=.42, slope=.16):
        lim = top + slope * p.y * s
        return Vector((p.x, p.y, min(p.z, lim)))
    ball("eye" + side, at, (0.024, 0.060, 0.056), EYE, e, 48, turn, lid)
    f = turn @ Vector((1, 0, 0)); r = turn @ Vector((0, 1, 0))
    ball("iris" + side, at + f * 0.0100 + r * -.004 * s + Vector((0, 0, -0.016)), (0.0185, 0.033, 0.040), IRIS, e, 32, turn, lambda p, s=s: lid(p, s, .86, .12))
    ball("pupil" + side, at + f * 0.0165 + r * -.004 * s + Vector((0, 0, -0.016)), (0.0165, 0.016, 0.020), EYE, e, 24, turn)
    ball("shine" + side, at + f * 0.0290 + r * 0.013 + Vector((0, 0, 0.012)), (0.0045, 0.0070, 0.0080), SHINE, e, 16, turn)
    brow = curve([at + f * .031 + r * s * y + Vector((-.012 * abs(y) * 12, 0, z)) for y, z in ((-.070, .034), (-.02, .046), (.035, .056), (.080, .050))], 16)
    tube("brow" + side, brow, [.0065 + .0095 * math.sin(math.pi * (.22 + .62 * i / 16)) for i in range(17)], HOOD, head, 14)
# a hint of a one-sided smile
smile = [HC + Vector((0.262 - t * t * 0.007, t * 0.046 - .006, -0.128 + .016 * max(0, -t) ** 1.5 + .002 * t * t)) for t in [i / 6 - 1 for i in range(13)]]
tube("mouth", smile, [0.0048 * math.sqrt(max(0.05, 1 - (i / 6 - 1) ** 2)) for i in range(13)], MOUTH, head, 10)

# comet tail of the hood: grows out of the crown and sweeps back
TAIL = [(-0.10, 0, 0.98), (-0.24, 0, 1.01), (-0.38, 0, 0.98), (-0.51, 0, 0.92), (-0.63, 0, 0.85), (-0.74, 0, 0.80)]
tp = curve([(0.03, 0, 0.93)] + TAIL, 48)
tail_x = [Vector(p) for p in TAIL]
def tail_weights(p):
    d = [(p - q).length for q in tail_x[:-1]]
    w = {("tail%d" % (i + 1)): 1 / (x + 0.02) ** 3 for i, x in enumerate(d)}
    hd = 1 - ramp((p - HC).length, 0.27, 0.36)
    s = sum(w.values()); w = {k: v / s * (1 - hd) for k, v in w.items()}
    w["head"] = hd
    best = sorted(w.items(), key=lambda kv: -kv[1])[:4]; s = sum(v for _, v in best)
    return {k: v / s for k, v in best}
# starts narrow and buried in the crown, so it swells out of the hood without a seam
tr = [(0.200 * (1 - i / 48) ** 0.95 + 0.010) * (0.45 + 0.55 * math.sin(min(1, i / 11) * math.pi / 2)) for i in range(49)]
tube("hood_tail", tp, tr, HOOD, tail_weights, 28)
for k in (34,):       # gold bands
    a, b = tp[k], tp[k + 1]; d = (b - a).normalized()
    tube("band%d" % k, [a - d * 0.012, a - d * 0.006, a + d * 0.006, a + d * 0.012], [tr[k] * .98, tr[k] + 0.009, tr[k] + 0.008, tr[k] * .97], GOLD, tail_weights, 28)
star("tail_star", Vector(TAIL[-1]) + Vector((-0.045, 0, -0.035)), 0.135, 0.034, STAR, only("tail5"), "Y", 4, .34)

# ------------------------------------------------------------------ body
def body_w(p):
    k = ramp(p.z, 0.34, 0.50); return {"hips": 1 - k, "spine": k}
prof = [(0.255, .04), (0.27, .098), (0.31, .132), (0.36, .145), (0.42, .142), (0.48, .136), (0.53, .112), (0.57, .074), (0.60, .06)]
tube("torso", [(0, 0, z) for z, _ in prof], [r for _, r in prof], SUIT, body_w, 32)
tube("belt", [(0, 0, z) for z in (.318, .323, .339, .344)], [.134, .148, .149, .140], GOLD, body_w, 32)
collar = [(0.552, .080), (0.560, .098), (0.578, .100), (0.588, .080)]
tube("collar", [(0, 0, z) for z, _ in collar], [r for _, r in collar], GOLD, only("spine"), 32)
def plate(p):
    return Vector((p.x, math.copysign(abs(p.y) ** .72, p.y), math.copysign(abs(p.z) ** .72, p.z)))
ball("chestplate", (.070, 0, .474), (.082, .108, .060), ARMOR, only("spine"), 40, shape=plate)
tube("chestlight", [(.137 - 4.2 * y * y, y, .474) for y in [i * .009 - .072 for i in range(17)]], [.0075] * 17, SEAM, only("spine"), 12)
star("core", (.153, 0, .474), .040, .014, STAR, only("spine"), "X", 4, .42)

for s, side in ((1, "L"), (-1, "R")):
    sh, el, wr = Vector((0, .105 * s, .515)), Vector((0, .205 * s, .425)), Vector((.03, .275 * s, .335))
    pts = curve([sh, el, wr], 14)
    def arm_w(p, sh=sh, el=el, side=side):
        k = ramp((p - sh).length, (el - sh).length - .035, (el - sh).length + .035)
        return {"arm." + side: 1 - k, "forearm." + side: k}
    tube("arm" + side, pts, [.047 - .010 * i / 14 for i in range(15)], SUIT, arm_w)
    d = (wr - el).normalized()
    tube("cuff" + side, [wr - d * .022, wr - d * .012, wr + d * .014, wr + d * .024], [.040, .056, .059, .045], GOLD, only("forearm." + side))
    hw = only("hand." + side)
    # one soft mitten that tapers and curls slightly forward, plus a thumb
    tube("mitten" + side, curve([wr + d * .010, wr + d * .050, wr + d * .092 + Vector((.010, 0, 0)), wr + d * .128 + Vector((.026, 0, 0))], 16),
         [.030 + .034 * math.sin(min(1, i / 9) * math.pi / 2) if i < 10 else .064 * math.sqrt(max(.02, 1 - ((i - 9) / 7) ** 2)) for i in range(17)], GLOVE, hw, 24)
    ball("thumb" + side, wr + d * .060 + Vector((.056, -.010 * s, .012)), (.024, .023, .038), GLOVE, hw, 20, Matrix.Rotation(.75, 3, "Y"))

    ball("pauldron" + side, sh + Vector((0, .026 * s, .010)), (.076, .066, .058), ARMOR, only("arm." + side), 28, Matrix.Rotation(-.55 * s, 3, "X"), lambda p: Vector((p.x, p.y, max(p.z, -.25))))
    fm = el.lerp(wr, .45)
    tube("bracer" + side, [el.lerp(wr, k) for k in (.18, .22, .5, .74, .78)], [.040, .050, .052, .049, .038], ARMOR, only("forearm." + side), 24)
    hip, kn, an = Vector((0, .068 * s, .300)), Vector((.012, .076 * s, .205)), Vector((0, .080 * s, .115))
    def leg_w(p, side=side):
        k = 1 - ramp(p.z, .175, .235); return {"thigh." + side: 1 - k, "shin." + side: k}
    tube("leg" + side, curve([hip, kn, an], 12), [.064 - .014 * i / 12 for i in range(13)], SUIT, leg_w)
    tube("legseam" + side, curve([(p[0], p[1] + r * s, p[2]) for p, r in ((hip, .058), (kn, .054), (an + Vector((0, 0, .055)), .050))], 12), [.0065] * 13, SEAM, leg_w, 10)
    tube("bootcuff" + side, [(0, .08 * s, z) for z in (.118, .126, .150, .158)], [.055, .073, .074, .058], GOLD, only("shin." + side))
    fw = only("foot." + side)
    def boot(p): return Vector((p.x * (1 + .10 * (p.x > 0)), p.y * (1 + .16 * p.x), p.z if p.z > 0 else p.z * .72))
    ball("boot" + side, (.036, .084 * s, .070), (.128, .070, .076), ARMOR, fw, 32, shape=boot)
    ball("sole" + side, (.038, .084 * s, .021), (.137, .076, .017), GOLD, fw, 32, shape=lambda p: Vector((p.x, p.y * (1 + .16 * p.x), p.z)))

# ------------------------------------------------------------------ skeleton
arm = bpy.data.armatures.new("rig"); rig = bpy.data.objects.new("Hero", arm)
scene.collection.objects.link(rig); bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
def bone(name, a, b, parent=None):
    e = arm.edit_bones.new(name); e.head, e.tail = grow(a, name), grow(b, name)
    if parent: e.parent = arm.edit_bones[parent]
bone("hips", (0, 0, .30), (0, 0, .40))
bone("spine", (0, 0, .40), (0, 0, .57), "hips")
bone("head", (0, 0, .58), (0, 0, .80), "spine")
for i in range(5): bone("tail%d" % (i + 1), TAIL[i], TAIL[i + 1], "tail%d" % i if i else "head")
for s, side in ((1, "L"), (-1, "R")):
    bone("eye." + side, HC + Vector((.236, .103 * s, 0)), HC + Vector((.236, .103 * s, .06)), "head")
    bone("arm." + side, (0, .105 * s, .515), (0, .205 * s, .425), "spine")
    bone("forearm." + side, (0, .205 * s, .425), (.03, .275 * s, .335), "arm." + side)
    bone("hand." + side, (.03, .275 * s, .335), (.05, .32 * s, .27), "forearm." + side)
    bone("thigh." + side, (0, .068 * s, .300), (.012, .076 * s, .205), "hips")
    bone("shin." + side, (.012, .076 * s, .205), (0, .080 * s, .115), "thigh." + side)
    bone("foot." + side, (0, .080 * s, .115), (.10, .080 * s, .05), "shin." + side)
bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.object.select_all(action="DESELECT")
for o in parts: o.select_set(True)
bpy.context.view_layer.objects.active = parts[0]
bpy.ops.object.join()
body = parts[0]; body.name = "HeroMesh"
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=.004); bpy.ops.object.mode_set(mode="OBJECT")
body.parent = rig
md = body.modifiers.new("rig", "ARMATURE"); md.object = rig
print("HERO: %d triangles, %d bones" % (sum(len(p.vertices) - 2 for p in body.data.polygons), len(arm.bones)))
bpy.ops.export_scene.gltf(filepath=args[0], export_format="GLB", export_yup=True, export_animations=False, export_skins=True)

# ------------------------------------------------------------------ preview
if len(args) > 1:
    scene.render.engine = "CYCLES"
    # Fedora's Blender has no NVIDIA rendering, so keep this light enough for the processor
    scene.cycles.samples = 20; scene.cycles.use_denoising = True
    scene.world = bpy.data.worlds.new("w"); scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (.030, .036, .085, 1)
    def light(at, power, color, size):
        l = bpy.data.lights.new("l", "AREA"); l.energy = power; l.color = color; l.size = size
        o = bpy.data.objects.new("l", l); o.location = at; scene.collection.objects.link(o)
        o.rotation_euler = (Vector((0, 0, .6)) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
    light((2, -2, 2.4), 48, (1, .93, .84), 1.4); light((-1.6, -1, 1.8), 34, (.5, .7, 1), .8); light((-.5, 2.2, 1.5), 42, (.75, .55, 1), 1)
    bpy.ops.mesh.primitive_plane_add(size=200); p = bpy.context.object; p.data.materials.append(material("floor", (.09, .10, .17), .5))
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); scene.collection.objects.link(cam); scene.camera = cam
    cam.data.lens = 66; scene.render.resolution_x = 630; scene.render.resolution_y = 720
    for i, at in enumerate([(3.2, -1.6, 1.0), (.5, -3.7, .95), (2.0, -.9, 1.08)]):
        cam.location = at; cam.rotation_euler = (Vector((-.16, 0, .66) if i < 2 else (.02, 0, .99)) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
        cam.data.lens = 66 if i < 2 else 125
        scene.render.filepath = args[1].replace(".png", "%d.png" % i); bpy.ops.render.render(write_still=True)
