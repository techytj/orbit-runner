#!/usr/bin/env python3
"""Draws the game's logo and icon: bevelled letters, with a ringed planet for the first O.
Run: python3 tools/logo.py   (needs numpy and Pillow)"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "..", "art", "ui")
def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def blur(a, r): return np.asarray(Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), float) / 255
def over(dst, rgb, a):
    """Lay colour rgb with cover a on top of premultiplied dst."""
    a = a[..., None]; dst[..., :3] = dst[..., :3] * (1 - a) + rgb * a; dst[..., 3:] = dst[..., 3:] * (1 - a) + a
def add(dst, rgb, a): dst[..., :3] += np.asarray(rgb) * a[..., None]; dst[..., 3] = np.maximum(dst[..., 3], np.clip(a * max(rgb), 0, 1))
def noise(h, w, seed, scale):
    r = np.random.default_rng(seed); out = np.zeros((h, w))
    for o, amp in ((scale, .55), (scale // 2, .28), (scale // 5, .17)):
        o = max(o, 2); g = r.random((h // o + 3, w // o + 3)); out += amp * np.asarray(Image.fromarray(g.astype(np.float32)).resize((w, h), Image.BICUBIC))
    return out
def planet(dst, cx, cy, r, ring=1.62, tilt=-.42, squash=.27, star=True, seed=4):
    """A sunlit planet, its ring passing behind and in front, and the runner's star on the ring."""
    h, w = dst.shape[:2]; y, x = np.mgrid[0:h, 0:w].astype(float); X = (x - cx) / r; Y = (y - cy) / r; px = 1.4 / r
    c, s = np.cos(tilt), np.sin(tilt); U = X * c + Y * s; V = (-X * s + Y * c) / squash; D = np.hypot(U, V); front = (-X * s + Y * c) > 0
    band = np.zeros_like(D) if ring == 0 else step(ring - .27, ring - .27 + px * 4, D) * (1 - step(ring + .02, ring + .02 + px * 4, D)) * (.55 + .45 * np.cos((D - ring) * 62) ** 2) * (1 - .85 * np.exp(-((D - ring + .11) / .018) ** 2))
    lit = .55 + .45 * np.clip(-U / max(ring, .1) * .9 + .35, 0, 1); gold = np.stack([1.0 * lit, .80 * lit, .47 * lit], -1); ice = np.stack([.72 * lit, .86 * lit, 1. * lit], -1); k = step(ring - .16, ring - .04, D)[..., None]; rc = ice * (1 - k) + gold * k
    R = np.hypot(X, Y); shade = (R < 1) & (X * .6 + Y * .5 > 0); back = band * ~front; back = back * (1 - .75 * (np.hypot(X + .1, Y + .05) < 1.12))
    over(dst, rc, np.clip(back, 0, 1))
    disc = 1 - step(1 - px, 1 + px, R); Z = np.sqrt(np.clip(1 - R * R, 0, 1)); L = np.array([-.62, -.58, .53]); lam = np.clip(X * L[0] + Y * L[1] + Z * L[2], 0, 1)
    n = noise(h, w, seed, max(int(r * .5), 4)); belts = .5 + .5 * np.sin((Y * c - X * s) * 9 + n * 5.5); base = np.stack([.13 + .22 * belts, .30 + .30 * belts, .66 + .26 * belts], -1)
    rim = (1 - Z) ** 2.6 * step(-.35, .7, X * L[0] + Y * L[1] + Z * L[2]); col = base * (.10 + 1.25 * lam[..., None] ** .85) + np.array([.55, .80, 1.]) * rim[..., None] * 1.1
    col = np.clip(col, 0, 1); over(dst, col, disc)
    shadow = np.exp(-((D - ring * .93) / .16) ** 2) * (R < 1) * front * .0; over(dst, np.zeros(3), np.clip(shadow, 0, 1))
    over(dst, rc, np.clip(band * front, 0, 1))
    if star:
        a = -.62; sx = cx + r * ring * .93 * (np.cos(a) * c - np.sin(a) * squash * s); sy = cy + r * ring * .93 * (np.cos(a) * s + np.sin(a) * squash * c)
        P = np.abs(x - sx) / r; Q = np.abs(y - sy) / r; q = (P ** .5 + Q ** .5) ** 2; size = .62; cover = 1 - step(size - px * 6, size + px * 6, q)
        add(dst, (.60, .82, 1.), .55 * np.exp(-(np.hypot(P, Q) / .30) ** 2)); over(dst, np.stack([np.ones_like(q), .97 - .16 * np.clip(q / size, 0, 1), .90 - .42 * np.clip(q / size, 0, 1)], -1), cover)
def save(dst, name, size):
    a = np.clip(dst[..., 3:], 1e-6, 1); im = np.concatenate([np.clip(dst[..., :3] / a, 0, 1), np.clip(dst[..., 3:], 0, 1)], -1)
    im = Image.fromarray((im * 255).astype(np.uint8), "RGBA").resize(size, Image.LANCZOS); im.save(os.path.join(OUT, name), optimize=True); return im
def logo():
    """The letters are modelled and rendered by art/blender/logo.py; the planet takes the place of the first O."""
    W, H = 2400, 520; at = os.path.join(HERE, "..", "art", "blender", "logo_letters.png")
    im = np.asarray(Image.open(at).convert("RGBA"), float) / 255; im = np.roll(im, -78, 1); dst = np.zeros((H, W, 4)); a = im[..., 3]      # with the planet, in the middle
    ys = np.where(a.max(1) > .5)[0]; xs = np.where(a.max(0) > .5)[0]; cy = (ys[0] + ys[-1]) / 2; r = (ys[-1] - ys[0]) * .50; cx = xs[0] - r * 1.18
    glow = blur(a, 46) * .60 + blur(a, 14) * .45; y, x = np.mgrid[0:H, 0:W]; glow = np.maximum(glow, .75 * np.exp(-((np.hypot(x - cx, y - cy) / r - .4).clip(0) / .75) ** 2)); glow = np.clip(glow, 0, 1) * step(0, 40, np.minimum(np.minimum(x, W - 1 - x), np.minimum(y, H - 1 - y)))
    dst[..., 3] = glow * .72; dst[..., :3] = np.array([.03, .12, .42]) * dst[..., 3:]      # a soft blue shade lifts it off any sky
    over(dst, im[..., :3], a); planet(dst, cx, cy, r, ring=1.50); save(dst, "logo.png", (W, H))
    print("the O sits at %.4f, %.4f of the picture, radius %.4f of its width" % (cx / W, cy / H, r / W))
def icon():
    N = 2048; dst = np.zeros((N, N, 4)); y, x = np.mgrid[0:N, 0:N] / N; q = ((np.abs(x - .5) / .47) ** 5 + (np.abs(y - .5) / .47) ** 5) ** .2; body = 1 - step(.995, 1.005, q)
    n = noise(N, N, 2, 420); sky = np.stack([.035 + .10 * n * (1 - y), .05 + .09 * n, .15 + .26 * n * (1.1 - y * .6)], -1); neb = np.exp(-((x + y * .55 - .95 + (n - .5) * .5) / .16) ** 2); sky += neb[..., None] * np.array([.20, .13, .34]) * .9
    r = np.random.default_rng(7)
    for _ in range(150):
        a, b, s, v = r.random(), r.random(), r.uniform(.6, 2.2) / N * 1.6, r.uniform(.25, .95); i0, i1, j0, j1 = (int(max(k * N - 16, 0)) for k in (b, b, a, a)); i1 += 32; j1 += 32
        sky[i0:i1, j0:j1] += (np.exp(-((x[i0:i1, j0:j1] - a) ** 2 + (y[i0:i1, j0:j1] - b) ** 2) / s ** 2) * v)[..., None]
    rim = step(.93, 1., q); sky = np.clip(sky + rim[..., None] * np.array([.18, .30, .52]) * (1.15 - y[..., None]), 0, 1); over(dst, sky, body)
    top = np.zeros_like(dst); planet(top, N * .5, N * .52, N * .262, ring=1.54); a = top[..., 3] * body; dst[..., :3] = dst[..., :3] * (1 - a[..., None]) + top[..., :3] * body[..., None]; dst[..., 3] = np.maximum(dst[..., 3], a)
    im = save(dst, "icon.png", (1024, 1024)); im.resize((256, 256), Image.LANCZOS).save(os.path.join(OUT, "icon.ico"), sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])
def emblem():
    N = 1536; dst = np.zeros((N, N, 4)); planet(dst, N / 2, N / 2, N / 2.2, ring=0, star=False); save(dst, "planet.png", (768, 768))
if __name__ == "__main__": os.makedirs(OUT, exist_ok=True); logo(); icon(); emblem()
