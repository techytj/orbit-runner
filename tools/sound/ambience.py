#!/usr/bin/env python3
"""The air of each level: a minute and more of wind, water, creatures and stone that loops without a seam,
and the steady sounds the game moves around you (waterfalls, doors, rails, rushing air).
Run: python3 tools/sound/ambience.py [names]"""
import sys, zlib
from concurrent.futures import ProcessPoolExecutor
from dsp import *
LONG = 72.0
u = lambda r, a, b: r.uniform(a, b)
class Bed:
    """A circular tape: anything that runs off the end comes back at the start."""
    def __init__(s, secs, r): s.n = S(secs); s.r = r; s.dry = np.zeros((2, s.n)); s.wet = np.zeros((2, s.n))
    def put(s, x, at, g=1., wet=.3):
        i = np.arange(x.shape[-1]) + int(at * SR); i %= s.n
        for c in (0, 1): np.add.at(s.dry[c], i, x[c] * g); np.add.at(s.wet[c], i, x[c] * g * wet)
    def lay(s, x, g=1., wet=0.): s.dry += x * g; s.wet += x * g * wet
    def out(s, kind, amount=1.): return s.dry + verb(s.wet, kind, amount, wrap=True, dry=0.)
def air(r, n, lo, hi, tilt=1., same=.45):
    """Looping noise with a sloped band; same = how much both ears share."""
    f = np.fft.rfftfreq(n, 1/SR); H = 1 / (1 + (lo / np.maximum(f, 1)) ** 4) ** .5 / (1 + (f / hi) ** 4) ** .5 * np.maximum(f, 20) ** (-tilt / 2)
    w = noise(n, r) * (1 - same) ** .5 + noise(n, r, 1) * same ** .5; y = np.fft.irfft(np.fft.rfft(w) * H, n); return y / np.sqrt((y ** 2).mean())
def gusts(r, n, period, depth=.75): return (1 - depth) + depth * drift(n, r, period) ** 1.6
def wind(r, n, base=380, rough=1., whistle=0.):
    slow = gusts(r, n, 7.); side = drift(n, r, 9., -.6, .6); y = air(r, n, 40, base, 1.2) * (.5 + .5 * slow) * .8 + air(r, n, base * .8, base * 4, 1.) * slow ** 1.7 * .5 * rough + air(r, n, 2500, 9000, .6, .2) * slow ** 3 * .16 * rough
    for k in range(int(whistle * 3)):
        f = base * u(r, 1.6, 4.2); y += air(r, n, f * .97, f * 1.03, 0., .1) * (gusts(r, n, 11., 1.) ** 3) * .10
    return y * np.stack([1 - side, 1 + side])
def leaves(r, n, amount=1.):
    g = gusts(r, n, 5., 1.) ** 2; flick = np.abs(air(r, n, 6, 26, 0., .2)); return air(r, n, 2600, 9500, .4, .15) * g * (.35 + .65 * flick) * amount
def water(r, n, deep=1.):
    y = air(r, n, 90, 700, .9, .4) * .7 * deep + air(r, n, 700, 5200, .7, .25) * .55 + air(r, n, 4000, 13000, .3, .1) * .13; return y * (.88 + .12 * air(r, n, .2, 2.5, 0., .3))
def bird(r, kind):
    """Not from this world: gliding whistles with a flutter in them."""
    base = u(r, 1500, 3000) * [1, .55, 1.5][kind]; notes = r.integers(2, 7); parts = []; at = 0.
    for _ in range(notes):
        d = [u(r, .07, .2), u(r, .25, .6), u(r, .03, .07)][kind]; n = S(d); t = np.linspace(0, 1, n); f = base * 2 ** (u(r, -.35, .35) + u(r, -.6, .6) * t + .3 * np.sin(np.pi * t) * u(r, -1, 1)); f = f * (1 + .035 * np.sin(2*np.pi*u(r, 18, 34) * d * t))
        parts.append((pan(sine(f, n) + .16 * sine(f * 2, n), 0) * np.sin(np.pi * t) ** .8, at, u(r, .5, 1))); at += d + u(r, .02, .12) * (3 if kind == 1 else 1)
    return mix(*parts)
def drip(r):
    d = u(r, .05, .12); n = S(d * 3); t = T(n); f = u(r, 650, 2100) * (1 + .9 * (1 - np.exp(-t / d * 1.4))); return pan(sine(f, n) * np.exp(-t / d * 3) * fade(n, .001), 0)
def thunder(r):
    secs = u(r, 5, 9); n = S(secs); e = np.zeros(n)
    for _ in range(r.integers(5, 11)): i = int(r.random() ** 1.6 * n * .6); e[i:] += u(r, .3, 1) * np.exp(-T(n - i) / u(r, .3, 1.4))
    k = np.hanning(S(.07)); e = np.convolve(e, k / k.sum())[:n]; return lp(noise(n, r) * .6 + noise(n, r, 1) * .7, u(r, 120, 300), poles=2) * e * fade(n, .02, 1.) * 5
def spread_out(r, count, gap=.15):
    k = np.sort(r.random(count)); return (k * (1 - gap) + gap * np.arange(count) / count) * LONG
PENTA = (0, 2, 4, 7, 9); MINOR = (0, 3, 5, 7, 10)
def chimes(b, r, root, scale, count, g, kind=GLASS, dec=1.4):
    for at in spread_out(r, count):
        for k in range(r.integers(1, 4)): b.put(pan(ring(hz(root + r.choice(scale) + 12 * r.integers(0, 3)), 3., r, kind, .38, dec * u(r, .6, 1.2)).mean(0), u(r, -.95, .95)), at + k * u(r, .08, .5), g * u(r, .3, 1), .8)
def hum(r, n, root, notes, dark=900):
    """A drone whose strings swell and turn slowly round the head. Whole cycles, so it loops."""
    y = np.zeros((2, n)); secs = n / SR; t = T(n)
    for m in notes:
        for det in (-.07, .06):
            f = round(hz(root + m + det) * secs) / secs; x = sum(np.sin(2*np.pi*f*k*t + r.random() * 6) / k ** 1.5 / (1 + (f * k / dark) ** 2) for k in range(1, 9)); y += pan(x * drift(n, r, 13., .15, 1.), drift(n, r, 17., -.9, .9))
    return y / len(notes)

def hub(r):
    b = Bed(LONG, r); n = b.n; b.lay(wind(r, n, 300, .6), .055); b.lay(leaves(r, n), .030); b.lay(water(r, n, .7) * drift(n, r, 20., .6, 1.), .014, .2); b.lay(hum(r, n, 38, (0, 7, 12, 16)), .035, .4)
    chimes(b, r, 74, PENTA, 11, .035, BOWL, 1.8)
    for at in spread_out(r, 9): b.put(pan(bird(r, r.integers(0, 2)).mean(0), u(r, -.9, .9)), at, u(r, .010, .035), .9)
    return b.out("hall", .8)
def dawn(r):
    b = Bed(LONG, r); n = b.n; b.lay(wind(r, n, 340, .8), .062); b.lay(leaves(r, n, 1.2), .042); b.lay(water(r, n, .8) * drift(n, r, 18., .4, 1.), .016, .2)
    for at in spread_out(r, 24): b.put(lp(pan(bird(r, r.integers(0, 3)).mean(0), u(r, -.95, .95)), u(r, 2800, 9000)), at, u(r, .012, .055), .7)
    buzz = air(r, n, 4200, 5200, 0., .1) * (.5 + .5 * np.sin(2*np.pi*np.round(23 * LONG) / LONG * T(n))) ** 3 * gusts(r, n, 6., 1.) ** 2; b.lay(buzz, .012); chimes(b, r, 74, PENTA, 5, .022)
    return b.out("open", .9)
def gold(r):
    b = Bed(LONG, r); n = b.n; b.lay(wind(r, n, 260, 1.2, 1.6), .080); b.lay(air(r, n, 5000, 14000, .2, .1) * gusts(r, n, 3., 1.) ** 3, .018)      # sand on stone
    b.lay(hum(r, n, 28, (0, 7, 12, 19), 500), .045, .3)
    for at in spread_out(r, 7): b.put(pan(whoosh(4., r, [(0, 180), (.5, 420), (1, 200)], [(0, 0), (.4, 1), (1, 0)], 5.).mean(0), u(r, -.8, .8)), at, u(r, .05, .13), .8)      # the great ring, singing
    for at in spread_out(r, 9): b.put(pan(ring(u(r, 140, 420), 3., r, PLATE, .55, .7).mean(0), u(r, -.9, .9)), at, u(r, .006, .02), 1.)
    for at in spread_out(r, 6): b.put(lp(pan(bird(r, 1).mean(0), u(r, -.9, .9)), 2400), at, u(r, .015, .035), 1.2)
    return b.out("hall", .8)
def hollow(r):
    b = Bed(LONG, r); n = b.n; b.lay(air(r, n, 35, 170, 1., .3) * gusts(r, n, 9., .6), .085); b.lay(wind(r, n, 210, .4, 1.), .028, .5); b.lay(water(r, n, 1.) * drift(n, r, 25., .3, 1.), .010, .6); b.lay(hum(r, n, 33, (0, 7, 12, 14, 19), 700), .050, .5)
    for at in spread_out(r, 85, .05): b.put(pan(drip(r).mean(0), u(r, -.98, .98)), at, u(r, .012, .10) ** 1.1, 1.1)
    chimes(b, r, 69, MINOR, 9, .030, BOWL, 2.2)
    for at in spread_out(r, 5): b.put(crumble_far(r), at, u(r, .03, .07), 1.)
    for at in spread_out(r, 6): b.put(lp(pan(bird(r, 1).mean(0), u(r, -.9, .9)), 1500), at, u(r, .02, .05), 1.6)
    return b.out("cave", .9)
def crumble_far(r): return lp(crackle(1.6, r, 70, 200, 2200, .010, [(0, 1), (.4, .3), (1, 0)]), 1400)
def aurora(r):
    b = Bed(LONG, r); n = b.n; b.lay(wind(r, n, 300, .6, .7), .042); b.lay(hum(r, n, 37, (0, 7, 14, 19), 800), .038, .5)
    for f in (1108.7, 1661.2, 2217.5, 3322.4, 4434.9, 6644.9): b.lay(air(r, n, f * .996, f * 1.004, 0., .05) * gusts(r, n, 5., 1.) ** 3 * np.stack([1 - (p := drift(n, r, 6., -1, 1)), 1 + p]), .020 * (1100 / f) ** .45, .8)      # light you can hear
    for at in spread_out(r, 26): b.put(pan(whoosh(u(r, .5, 1.6), r, [(0, 1800), (1, 9000)], [(0, 0), (.6, 1), (1, 0)], 1.6).mean(0), u(r, -1, 1)), at, u(r, .012, .04), .9)
    b.lay(np.sum([crack_bed(r, n, 26)], 0), .016, .4); chimes(b, r, 73, MINOR, 16, .024)
    return b.out("vast", .6)
def crack_bed(r, n, rate):
    x = crackle(n / SR, r, rate, 2000, 11000, .002); return np.pad(x, ((0, 0), (0, max(0, n - x.shape[-1]))))[:, :n] * gusts(r, n, 4., .9)
def storm(r):
    b = Bed(LONG, r); n = b.n; b.lay(wind(r, n, 300, 1.5, 1.4), .100); b.lay(air(r, n, 28, 95, .6, .5) * gusts(r, n, 8., .7), .070); b.lay(hum(r, n, 26, (0, 1, 7, 12), 420), .055, .3); b.lay(crack_bed(r, n, 46), .045, .15)
    for at in spread_out(r, 7, .5): b.put(thunder(r), at, u(r, .10, .26), .5)
    for at in spread_out(r, 6): b.put(pan(whoosh(3., r, [(0, 90), (.5, 260), (1, 100)], [(0, 0), (.5, 1), (1, 0)], 4.).mean(0), u(r, -.8, .8)), at, u(r, .10, .22), .7)
    return b.out("hall", .7)

# ---- steady sounds that follow things about
def falls(r): n = S(9); return water(r, n) * .2
def door(r):
    n = S(8); y = hum(r, n, 45, (0, 7, 12, 16), 1500) * .5 + air(r, n, 500, 2600, .5, .1) * drift(n, r, 1.6, .2, 1.) * .12
    for f in (1318.5, 1975.5, 2637.): y += air(r, n, f * .99, f * 1.01, 0., 0.) * gusts(r, n, 1.4, 1.) ** 2 * .05
    return y
def grind(r):
    n = S(4); y = air(r, n, 1800, 9000, .3, .35) * (.55 + .45 * np.abs(air(r, n, 20, 70, 0., .5))) * .35
    for k, f in enumerate((410, 653, 1012, 1480, 2210, 3170)): y += air(r, n, f * .985, f * 1.015, 0., .3) * .30 / (1 + k * .3)
    return y + crack_bed(r, n, 90) * .5
def rush(r): n = S(8); return air(r, n, 250, 1600, .8, .3) * (.8 + .2 * drift(n, r, .7)) + air(r, n, 1600, 9000, .6, .15) * drift(n, r, .5, .3, 1.) * .4
def roar(r):
    n = S(8); y = drive(air(r, n, 35, 260, .8, .4) * (.6 + .4 * np.abs(air(r, n, 5, 16, 0., .4))), 1.2) + air(r, n, 300, 3500, 1., .25) * drift(n, r, .4, .4, 1.) * .5 + crack_bed(r, n, 160) * 1.6; return y
def magnet(r):
    n = S(6); t = T(n); y = np.zeros((2, n))
    for m, w in ((26, 4), (26.4, 5), (38, 7), (45, 3)): f = round(hz(m) * 6) / 6; y += pan(np.tanh(2.5 * np.sin(2*np.pi*f*t)) * (.6 + .4 * np.sin(2*np.pi*w*t)), np.sin(2*np.pi*round(w * 6 / 5) / 6 * t) * .7)
    return lp(y, 900, wrap=True) * .3 + air(r, n, 120, 900, 1., .3) * .2
# ---- the later worlds
def bubbles(r):
    parts = [(drip(r) * u(r, .4, 1), k * u(r, .05, .11)) for k in range(r.integers(4, 14))]; return mix(*[(x, t, 1.) for x, t in parts])
def clank(r): return ring(u(r, 180, 620), 1.6, r, PLATE if r.random() < .5 else BAR, .5, u(r, .12, .4))
def ticking(b, r, secs, g, side):      # a clock somewhere, never quite in step with the music
    n = int(LONG / secs)
    for k in range(n): b.put(pan(ring([1900, 1450][k % 2], .12, r, BAR, .5, .02).mean(0), side), k * LONG / n, g * (.7 + .3 * np.sin(k * .21)), .7)
def ice_air(r, base, whistle, chime, root, extra=0):
    b = Bed(LONG, r); n = b.n; b.lay(wind(r, n, base, 1.1, whistle), .060, .3); b.lay(crack_bed(r, n, 14 * extra + 2), .010, .5); b.lay(air(r, n, 5000, 12000, .3, .1) * gusts(r, n, 6., 1.) ** 2, .010, .2)
    for at in spread_out(r, 9): b.put(ring(u(r, 900, 2600), 1.8, r, GLASS, .5, .3), at, u(r, .010, .030), 1.2)
    chimes(b, r, root, PENTA, chime, .030, GLASS, 2.); return b.out("vast", .8)
def comet(r): return ice_air(r, 300, 2., 16, 71)
def frost(r): return ice_air(r, 420, 3., 9, 74, 1)
def sea(r, deep, voices, chime):
    b = Bed(LONG, r); n = b.n; b.lay(air(r, n, 30, 240 * deep, 1., .4) * gusts(r, n, 8., .5), .10); b.lay(lp(water(r, n, 1.2), 1400 * deep) * drift(n, r, 14., .4, 1.), .035, .3)
    for at in spread_out(r, 34, .05): b.put(pan(bubbles(r).mean(0), u(r, -.9, .9)), at, u(r, .02, .08), .7)
    for at in spread_out(r, voices): b.put(lp(pan(bird(r, 1).mean(0), u(r, -.8, .8)), 900), at, u(r, .05, .10), 2.)      # something large, singing far off
    chimes(b, r, 66, PENTA, chime, .026, BOWL, 2.4); return b.out("cave", 1.)
def reef(r): return sea(r, 1.3, 6, 14)
def abyss(r): return sea(r, .7, 11, 7)
def vein(r):
    b = Bed(LONG, r); n = b.n; b.lay(air(r, n, 30, 160, 1., .3) * gusts(r, n, 9., .6), .09); b.lay(hum(r, n, 35, (0, 7, 12, 15, 19), 600), .045, .5)
    for at in spread_out(r, 40, .05): b.put(pan(drip(r).mean(0), u(r, -.95, .95)), at, u(r, .012, .07), 1.1)
    for at in spread_out(r, 14): b.put(lp(clank(r), 2600), at, u(r, .02, .06), 1.6)
    return b.out("cave", .9)
def ember(r):
    b = Bed(LONG, r); n = b.n; b.lay(air(r, n, 28, 150, 1.2, .5) * gusts(r, n, 5., .7), .17); b.lay(wind(r, n, 260, .8, .5), .04, .3); b.lay(crackle(LONG, r, 26, 400, 5200, .010)[:, :n], .05, .3)
    for at in spread_out(r, 9): b.put(crumble_far(r), at, u(r, .05, .12), 1.)
    b.lay(crack_bed(r, n, 30), .016, .4)
    return b.out("cave", .7)
def works(r, base, busy, low_note, hush=1.):
    b = Bed(LONG, r); n = b.n; b.lay(hum(r, n, low_note, (0, 7, 12, 19), 500), .05 * hush, .4); b.lay(wind(r, n, base, .6, .6), .035, .3)
    for secs, side in ((.5, -.7), (.72, .6)) if busy < 40 else ((.25, -.7), (.5, .6), (.375, .1)): ticking(b, r, secs, .012 * hush, side)
    for at in spread_out(r, busy, .05): b.put(pan(clank(r).mean(0), u(r, -.9, .9)), at, u(r, .008, .035) * hush, 1.1)
    for at in spread_out(r, 10): b.put(whoosh(u(r, .8, 2.), r, [(0, 3500), (1, 1800)], [(0, 0), (.1, 1), (1, 0)], .7), at, u(r, .02, .05) * hush, .8)      # steam
    return b.out("hall", .8)
def sun(r): return works(r, 300, 18, 38, .8)
def brass(r): return works(r, 380, 26, 38)
def solar(r):
    b = Bed(LONG, r); n = b.n; b.lay(wind(r, n, 520, 1.5, 2.5), .10, .3); b.lay(hum(r, n, 45, (0, 7, 12), 700), .03, .5); b.lay(crackle(LONG, r, 10, 1200, 7000, .006)[:, :n], .02, .3)
    chimes(b, r, 74, PENTA, 8, .024, BOWL, 1.8); return b.out("open", .6)
def loom(r):
    b = Bed(LONG, r); n = b.n; b.lay(hum(r, n, 41, (0, 7, 14, 16, 21), 900), .06, .6); b.lay(wind(r, n, 240, .4, 1.5), .03, .5); ticking(b, r, .9, .009, .4)
    chimes(b, r, 70, PENTA, 22, .030, GLASS, 2.6); return b.out("vast", 1.)
def engine(r): return works(r, 220, 60, 33, 1.1)
def corona(r):
    b = Bed(LONG, r); n = b.n; b.lay(air(r, n, 28, 190, 1.2, .5) * gusts(r, n, 4., .7), .20); b.lay(wind(r, n, 600, 1.3, .6), .05, .3); b.lay(crackle(LONG, r, 30, 500, 6500, .008)[:, :n], .05, .3)
    for at in spread_out(r, 14): b.put(clank(r), at, u(r, .02, .05), 1.3)
    return b.out("hall", .7)
# ---- the Grove at night, its dark places, and the edge of everything
def cricket(r, n, f, rate):      # something small and patient in the grass
    t = T(n); beat = np.round(rate * n / SR) / (n / SR); on = np.clip(np.sin(2*np.pi*beat*t + r.random() * 6), 0, 1) ** 2 * np.clip(np.sin(2*np.pi*np.round(beat / 7 * n / SR) / (n / SR) * t), 0, 1) ** .5
    return pan(np.sin(2*np.pi*np.round(f * n / SR) / (n / SR) * t) * on, u(r, -.95, .95)) * drift(n, r, 14., .1, 1.)
def frog(r):
    d = u(r, .10, .22); n = S(d); t = T(n); f = u(r, 170, 420); return pan(sum(np.sin(2*np.pi*f*k*t) / k for k in (1, 2, 3, 5)) * (.55 + .45 * np.sin(2*np.pi*u(r, 28, 46)*t)) * np.sin(np.pi * t / d) ** .7, 0)
def grove(r):
    b = Bed(LONG, r); n = b.n; b.lay(wind(r, n, 260, .5), .040); b.lay(leaves(r, n, 1.1), .036); b.lay(water(r, n, .8) * drift(n, r, 22., .4, 1.), .012, .3); b.lay(hum(r, n, 40, (0, 7, 11, 16), 700), .026, .5)
    for f, rate in ((3900, 17), (4350, 21), (3350, 14), (5100, 26), (2850, 12)): b.lay(cricket(r, n, f, rate), .0075, .5)
    for at in spread_out(r, 20):
        x = u(r, -.95, .95); k = r.integers(1, 5); g = u(r, .010, .030); fr = frog(r)
        for j in range(k): b.put(pan(fr.mean(0), x), at + j * u(r, .26, .34), g, 1.2)
    for at in spread_out(r, 9): b.put(lp(pan(bird(r, 1).mean(0), u(r, -.9, .9)), 2000), at, u(r, .014, .035), 1.6)
    chimes(b, r, 76, PENTA, 13, .024, BOWL, 1.8); return b.out("hall", .9)
def deep(r):
    b = Bed(LONG, r); n = b.n; b.lay(air(r, n, 30, 150, 1., .3) * gusts(r, n, 10., .6), .080); b.lay(hum(r, n, 37, (0, 1, 7, 12), 420), .046, .5)
    for at in spread_out(r, 46, .05): b.put(pan(drip(r).mean(0), u(r, -.98, .98)), at, u(r, .010, .07), 1.4)
    for at in spread_out(r, 9): b.put(pan(whoosh(u(r, 1.5, 3.), r, [(0, 240), (.5, 640), (1, 200)], [(0, 0), (.5, 1), (1, 0)], 3.).mean(0), u(r, -1, 1)), at, u(r, .03, .09), 1.2)      # it breathes
    for at in spread_out(r, 11): b.put(crackle(u(r, .3, .8), r, 40, 900, 5200, .003, [(0, 1), (1, 0)]), at, u(r, .010, .03), 1.3)
    chimes(b, r, 73, MINOR, 7, .020, BOWL, 2.4); return b.out("cave", 1.)
def brink(r):
    b = Bed(LONG, r); n = b.n; b.lay(wind(r, n, 230, .5, 1.4), .046, .3); b.lay(hum(r, n, 31, (0, 7, 14, 15, 19), 620), .056, .6); b.lay(air(r, n, 24, 70, .5, .6) * gusts(r, n, 12., .5), .060)
    for at in spread_out(r, 8): b.put(pan(whoosh(6., r, [(0, 1400), (1, 90)], [(0, 0), (.3, 1), (1, 0)], 4.).mean(0), u(r, -.9, .9)), at, u(r, .03, .08), 1.3)      # things falling a very long way
    for at in spread_out(r, 12): b.put(pan(ring(u(r, 180, 520), 3., r, PLATE, .4, .9).mean(0), u(r, -.95, .95)), at, u(r, .008, .022), 1.5)
    chimes(b, r, 72, MINOR, 17, .022, GLASS, 2.2); return b.out("vast", 1.)
def maw(r):
    b = Bed(LONG, r); n = b.n; b.lay(wind(r, n, 260, 1.4, 1.), .080); b.lay(air(r, n, 24, 85, .5, .6) * gusts(r, n, 5., .7), .090); b.lay(hum(r, n, 24, (0, 1, 7, 8, 12), 380), .060, .4); b.lay(crack_bed(r, n, 30), .026, .4)
    for at in spread_out(r, 9): b.put(pan(whoosh(4., r, [(0, 90), (.8, 700), (1, 60)], [(0, 0), (.8, 1), (1, 0)], 3.).mean(0), u(r, -.8, .8)), at, u(r, .10, .22), .9)
    return b.out("vast", .8)
BEDS = dict(grove=(grove, -30), deep=(deep, -30), brink=(brink, -31), maw=(maw, -28), hub=(hub, -31), dawn=(dawn, -30), gold=(gold, -29), hollow=(hollow, -30), aurora=(aurora, -31), storm=(storm, -27),
            comet=(comet, -31), frost=(frost, -29), reef=(reef, -30), abyss=(abyss, -30), vein=(vein, -30), ember=(ember, -28), sun=(sun, -31), brass=(brass, -30), wind=(solar, -28), loom=(loom, -31), engine=(engine, -29), corona=(corona, -27))
LOOPS = dict(falls=(falls, -24), door=(door, -26), grind=(grind, -24), rush=(rush, -24), roar=(roar, -20), magnet=(magnet, -22))
def make(name):
    f, lufs = (BEDS | LOOPS)[name]; r = np.random.default_rng(zlib.crc32(name.encode())); x = hp(f(r), 24, wrap=True)
    if bands(x)[3] < -16: x = shelf(x, 1600, 6, wrap=True)      # let the detail through
    x = master(wide(x, 1.15), lufs, wrap=True); save(x, f"ambience/{name}.ogg", 6)
    j = np.abs(x[:, 0] - x[:, -1]).max() / (np.abs(np.diff(x)).max() + 1e-9); return report(name, x) + f"  join {j:.2f}"
if __name__ == "__main__":
    with ProcessPoolExecutor(8) as ex:
        for r in ex.map(make, sys.argv[1:] or list(BEDS | LOOPS)): print(r)
