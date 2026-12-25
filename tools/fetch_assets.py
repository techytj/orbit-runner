#!/usr/bin/env python3
"""Download the CC0 scans the game uses from Poly Haven into art/scans (safe to run again)."""
import hashlib, json, os, sys, urllib.request
from concurrent.futures import ThreadPoolExecutor
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "scans")
TEXTURES = ["rocky_terrain_02", "rock_face_03", "rock_boulder_dry", "rock_tile_floor", "metal_plate_02", "rough_linen", "denim_fabric", "fabric_leather_02",
            "snow_02", "coral_ground_02", "seaside_rock", "rusty_metal_grid", "rusty_metal_02", "monastery_stone_floor"]
MODELS = ["moon_rock_01", "moon_rock_03", "moon_rock_05", "moon_rock_07", "rock_moss_set_01", "rock_moss_set_02",
          "rock_face_01", "rock_face_02", "namaqualand_cliff_01", "fern_02", "shrub_sorrel_01", "flower_empodium", "modular_fort_01",
          "quiver_tree_01", "quiver_tree_02", "modular_industrial_pipes_01"]
def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "generic asset fetcher"}), timeout=60).read()
def save(item):
    url, path, md5 = item
    if os.path.exists(path) and hashlib.md5(open(path, "rb").read()).hexdigest() == md5: return 0
    data = get(url)
    if hashlib.md5(data).hexdigest() != md5: sys.exit("checksum mismatch: " + url)
    os.makedirs(os.path.dirname(path), exist_ok=True); open(path, "wb").write(data); return len(data)
def plan(a):
    f = json.loads(get("https://api.polyhaven.com/files/" + a)); out = []
    if a in TEXTURES:
        for name, key in (("diff", "Diffuse"), ("nor", "nor_gl"), ("arm", "arm")):
            j = f[key]["2k"]["jpg"]; out.append((j["url"], f"{OUT}/{a}/{a}_{name}.jpg", j["md5"]))
            open_import(f"{OUT}/{a}/{a}_{name}.jpg", name == "nor")
    else:
        g = f["gltf"]["1k" if a in ("fern_02", "shrub_sorrel_01", "flower_empodium") else "2k"]["gltf"]
        out.append((g["url"], f"{OUT}/{a}/{a}.gltf", g["md5"]))
        for rel, i in g["include"].items(): out.append((i["url"], os.path.normpath(f"{OUT}/{a}/{rel}"), i["md5"]))
    return out
def open_import(path, normal):
    if os.path.exists(path + ".import"): return
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path + ".import", "w").write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=true\ncompress/normal_map=%d\nmipmaps/generate=true\nroughness/mode=0\ndetect_3d/compress_to=0\n' % (1 if normal else 2))
with ThreadPoolExecutor(8) as ex:
    items = [i for p in ex.map(plan, TEXTURES + MODELS) for i in p]
    print("%d files, %.1f MB fetched" % (len(items), sum(ex.map(save, items)) / 1e6))
