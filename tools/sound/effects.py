#!/usr/bin/env python3
"""Every sound effect in the game. Run: python3 tools/sound/effects.py [names]"""
import sys, zlib
from concurrent.futures import ProcessPoolExecutor
from dsp import *
F = {}      # name -> (function, loudness, variations)
def fx(lufs, takes=1):
    def add(f): F[f.__name__] = (f, lufs, takes); return f
    return add
u = lambda r, a, b: r.uniform(a, b)

# ---- feet and jumps: cloth, air and a soft tuned lift
@fx(-27, 6)
def step(r):
    k = u(r, .85, 1.15); thud = boom(.10, 170*k, 75*k, .012, .028) * .55; grass = whoosh(.13, r, [(0, 3400*k), (1, 1500)], [(0, 0), (.06, 1), (.35, .35), (1, 0)], .7) * .5
    return mix((thud, 0, 1), (grass, .002, 1), (crackle(.10, r, 160, 1800, 7000, .002, [(0, 1), (1, 0)]), .004, .5))
@fx(-27, 6)
def step_stone(r):
    k = u(r, .9, 1.12); return verb(mix((boom(.08, 240*k, 110*k, .008, .02), 0, .5), (ring(620*k, .12, r, PLATE, .62, .022), 0, .5), (crackle(.07, r, 260, 2500, 9000, .0015, [(0, 1), (1, 0)]), .002, .55)), "small", .22)
@fx(-23, 3)
def jump(r):
    k = u(r, .97, 1.03); n = S(.30); t = T(n); f = (330 + 420 * (1 - np.exp(-t * 13))) * k; body = pan(sine(f, n) + .22*sine(f*2, n) + .10*sine(f*3.01, n), 0) * np.exp(-t * 11) * fade(n, .004)
    return verb(mix((body, 0, .5), (whoosh(.26, r, [(0, 700), (.5, 2600), (1, 1500)], [(0, 0), (.12, 1), (1, 0)], .9), 0, .55), (boom(.09, 190, 90, .012, .025), 0, .45), (ring(1980*k, .3, r, GLASS, .4, .07), .03, .07)), "open", .16)
@fx(-20)
def jump3(r):
    notes = [(62, 0), (69, .055), (74, .11), (81, .165)]; return verb(mix((jump(r), 0, .8), (whoosh(.7, r, [(0, 500), (.4, 5200), (1, 2000)], [(0, 0), (.25, 1), (1, 0)], .8), 0, .6), *[(ring(hz(m + 12), .9, r, GLASS, .45, .30), a, .22) for m, a in notes]), "hall", .28)
@fx(-22, 2)
def walljump(r): return verb(mix((boom(.12, 260, 95, .014, .035), 0, .8), (crackle(.16, r, 300, 900, 6000, .003, [(0, 1), (1, 0)]), 0, .7), (jump(r), .025, .8)), "small", .2)
@fx(-25, 4)
def land(r): k = u(r, .9, 1.1); return mix((boom(.16, 150*k, 62*k, .018, .045), 0, .9), (whoosh(.22, r, [(0, 2600), (1, 600)], [(0, 0), (.05, 1), (1, 0)], .7), 0, .5), (crackle(.16, r, 180, 1500, 6000, .002, [(0, 1), (1, 0)]), .01, .4))
@fx(-20, 2)
def land_hard(r): return verb(mix((boom(.40, 170, 44, .035, .11, 2.4), 0, 1), (whoosh(.4, r, [(0, 1900), (1, 280)], [(0, 0), (.03, 1), (.4, .3), (1, 0)], .6, "lp"), 0, .8), (crackle(.35, r, 260, 500, 4500, .004, [(0, 1), (1, 0)]), .01, .8)), "open", .2)
@fx(-16, 2)
def slam(r): return verb(mix((boom(.9, 210, 34, .055, .26, 3.2), 0, 1.1), (drive(whoosh(.6, r, [(0, 3200), (.3, 700), (1, 160)], [(0, 0), (.01, 1), (.3, .4), (1, 0)], .6, "lp"), 2), 0, .9), (crackle(.8, r, 330, 250, 3800, .007, [(0, 1), (.4, .4), (1, 0)]), .02, 1.1), (ring(92, .7, r, PLATE, .75, .12), 0, .35)), "open", .3)
@fx(-23, 2)
def wallrun(r): return whoosh(.32, r, [(0, 900), (.5, 2300), (1, 1300)], [(0, 0), (.2, 1), (1, 0)], 1.) + mix((crackle(.32, r, 220, 1200, 6500, .002), 0, .5))[:, :S(.32)]
@fx(-28)
def glide(r): return whoosh(.8, r, [(0, 420), (.5, 900), (1, 600)], [(0, 0), (.25, 1), (.7, .7), (1, 0)], .9, air=.5)

# ---- speed: turbines, light and bent air
def _streak(r, secs, lo, hi, peak=.18):
    n = S(secs); t = np.linspace(0, 1, n); f = lo + (hi - lo) * (1 - np.exp(-t * 7)); a = np.interp(t, [0, peak * .4, 1], [0, 1, 0]) ** 1.5; return lp(supersaw(f, n, r, 5, .02), 3200) * a
@fx(-19)
def dash(r): return verb(mix((boom(.5, 240, 48, .05, .16, 2.4), 0, .9), (whoosh(.75, r, [(0, 900), (.12, 6200), (1, 700)], [(0, 0), (.05, 1), (.35, .45), (1, 0)], .8), 0, 1), (_streak(r, .6, 90, 420), 0, .35), (ring(1480, .8, r, GLASS, .55, .22), .01, .10)), "open", .25)
@fx(-20, 2)
def airdash(r): return verb(mix((boom(.25, 260, 80, .03, .07), 0, .6), (whoosh(.45, r, [(0, 1500), (.15, 7000), (1, 1200)], [(0, 0), (.06, 1), (.4, .35), (1, 0)], .8), 0, 1), (_streak(r, .35, 180, 700), 0, .3)), "open", .22)
@fx(-19)
def boost(r): return verb(mix((_streak(r, .9, 110, 880, .1), 0, .45), (boom(.4, 180, 55, .05, .14), 0, .8), (whoosh(.9, r, [(0, 600), (.3, 7500), (1, 1800)], [(0, 0), (.1, 1), (1, 0)], .8), 0, .8), *[(ring(hz(m), .8, r, GLASS, .5, .25), i * .05, .13) for i, m in enumerate((74, 81, 86))]), "hall", .22)
@fx(-20)
def spring(r):
    n = S(.7); t = T(n); f = 150 * (1 + 2.4 * (1 - np.exp(-t * 9))) * (1 + .10 * np.sin(2*np.pi*17*t) * np.exp(-t * 6)); coil = pan((sine(f, n) + .5*sine(f*2.02, n) + .25*sine(f*3.9, n)) * np.exp(-t * 5.5), 0) * fade(n, .002)
    return verb(mix((coil, 0, .6), (ring(540, .8, r, BAR, .55, .18), 0, .25), (whoosh(.5, r, [(0, 800), (1, 5200)], [(0, 0), (.2, 1), (1, 0)], .9), .02, .5)), "open", .2)
@fx(-25)
def charge(r):
    n = S(1.0); t = np.linspace(0, 1, n); f = 70 * 2 ** (t * 2.0); wob = .75 + .25 * np.sin(2*np.pi*np.cumsum(9 + 26 * t) / SR); x = moving(supersaw(f, n, r, 5, .016), 350 * 2 ** (t * 3.6), "lp", 1.6) * wob * np.minimum(t * 5, 1) * fade(n, .01, .06)
    return mix((x, 0, .5), (whoosh(1., r, [(0, 500), (1, 5000)], [(0, 0), (.95, 1), (1, 0)], 1.2), 0, .4))
@fx(-22)
def homing(r):
    n = S(.28); t = T(n); f = 620 + 1500 * (t / .28) ** .6; return verb(mix((pan(sine(f, n) + .3*sine(f*2, n), 0) * np.exp(-t * 7) * fade(n, .003), 0, .45), (whoosh(.32, r, [(0, 2200), (1, 8000)], [(0, 0), (.2, 1), (1, 0)], .9), 0, .8)), "open", .25)
@fx(-18, 3)
def hit(r): k = u(r, .95, 1.06); return verb(mix((boom(.3, 380*k, 70, .03, .07, 3), 0, 1), (drive(whoosh(.14, r, [(0, 5200), (1, 900)], [(0, 1), (.2, .7), (1, 0)], .6, "lp"), 2.5), 0, .8), (ring(880*k, .7, r, BAR, .6, .16), 0, .28), (crackle(.3, r, 260, 2500, 11000, .002, [(0, 1), (1, 0)]), 0, .7)), "open", .22)
@fx(-23)
def orbit(r):
    n = S(1.3); t = T(n); wh = np.sin(2*np.pi*3.4*t); f = 146.8 * (1 + .012*wh); x = (sine(f, n) + .5*sine(f*1.5, n) + .3*sine(f*2.01, n)) * curve(n, [(0, 0), (.12, 1), (.5, .5), (1, 0)]); return verb(mix((pan(x, wh * .8), 0, .45), (whoosh(1.2, r, [(0, 350), (.3, 1600), (1, 500)], [(0, 0), (.15, 1), (1, 0)], 1.4), 0, .7)), "hall", .3)
@fx(-19)
def sling(r): return verb(mix((boom(.35, 300, 70, .04, .1), 0, .7), (whoosh(.8, r, [(0, 700), (.18, 8500), (1, 900)], [(0, 0), (.06, 1), (1, 0)], .8), 0, 1), (_streak(r, .7, 146, 880, .1), 0, .4), (ring(1174, 1., r, GLASS, .5, .3), 0, .12)), "hall", .25)
@fx(-24, 2)
def twirl(r):
    n = S(.42); t = T(n); x = whoosh(.42, r, [(0, 1600), (.3, 4600), (1, 2200)], [(0, 0), (.2, 1), (1, 0)], 1.); p = np.sin(2*np.pi*4.8*t) * .9; return np.stack([x[0] * (1 - p) , x[1] * (1 + p)]) * .8

# ---- creatures and stone
@fx(-19, 3)
def stomp(r):
    k = u(r, .96, 1.05); n = S(.26); t = T(n); f = (300 + 260 * np.sin(np.minimum(t * 16, np.pi))) * k; return verb(mix((boom(.22, 300*k, 72, .022, .06, 2.4), 0, 1), (pan(sine(f, n) * np.exp(-t * 15), 0), .01, .5), (whoosh(.16, r, [(0, 3400), (1, 900)], [(0, 1), (1, 0)], .7), 0, .5), (ring(1320*k, .3, r, GLASS, .4, .06), 0, .12)), "small", .2)
@fx(-21, 2)
def pop(r): return verb(mix((boom(.14, 620, 170, .02, .04), 0, .7), *[(ring(hz(m) * u(r, .99, 1.01), .8, r, GLASS, .5, .22), .015 + i * .035, .16) for i, m in enumerate((86, 91, 98))], (whoosh(.35, r, [(0, 1500), (1, 7000)], [(0, 0), (.1, 1), (1, 0)], .8), 0, .6)), "open", .3)
@fx(-21, 2)
def kick(r): return verb(mix((boom(.2, 260, 85, .018, .05, 2.4), 0, 1), (ring(410, .4, r, PLATE, .66, .07), 0, .4), (whoosh(.3, r, [(0, 1200), (1, 3600)], [(0, 0), (.15, 1), (1, 0)], .8), .01, .6)), "small", .2)
@fx(-26)
def grab(r): return mix((whoosh(.14, r, [(0, 1600), (1, 700)], [(0, 0), (.2, 1), (1, 0)], .8), 0, .7), (boom(.1, 170, 90, .02, .03), .04, .8), (ring(900, .2, r, PLATE, .5, .02), .05, .2))
@fx(-23)
def throw(r): return whoosh(.38, r, [(0, 900), (.3, 4200), (1, 1300)], [(0, 0), (.22, 1), (1, 0)], .9) + 0
@fx(-20)
def mount(r): return verb(mix((boom(.22, 160, 62, .03, .07), 0, 1), (crackle(.2, r, 130, 500, 2600, .005, [(0, 1), (1, 0)]), .01, .6), (ring(294, .5, r, BAR, .45, .12), .03, .25), (ring(440, .5, r, BAR, .45, .12), .10, .25)), "open", .2)
@fx(-16)
def ram(r): return verb(mix((boom(.7, 260, 40, .05, .18, 3.4), 0, 1.1), (drive(whoosh(.45, r, [(0, 4200), (1, 260)], [(0, 1), (.25, .5), (1, 0)], .6, "lp"), 2.4), 0, .9), (ring(180, .8, r, PLATE, .8, .12), 0, .5), (crackle(.6, r, 300, 300, 5000, .006, [(0, 1), (1, 0)]), .01, .9)), "open", .25)
@fx(-20)
def leap(r): return verb(mix((boom(.25, 130, 60, .03, .08), 0, .8), (whoosh(.6, r, [(0, 400), (.4, 3200), (1, 1200)], [(0, 0), (.15, 1), (1, 0)], .8), 0, .9), *[(ring(hz(m), .6, r, BAR, .4, .16), .02 + i * .05, .18) for i, m in enumerate((67, 74, 79))]), "open", .25)
@fx(-23, 3)
def clack(r): k = u(r, .92, 1.08); return verb(mix((ring(330*k, .22, r, PLATE, .72, .035), 0, .6), (boom(.1, 220*k, 100, .01, .03), 0, .7), (crackle(.06, r, 200, 2000, 8000, .0015), 0, .4)), "small", .25)
@fx(-22, 2)
def crack(r): return verb(mix((ring(240, .3, r, PLATE, .85, .03), 0, .5), (crackle(.42, r, 170, 500, 7500, .004, [(0, 1), (.3, .4), (.6, .7), (1, 0)]), 0, 1.2), (boom(.18, 130, 60, .02, .05), 0, .6)), "open", .22)
@fx(-19, 3)
def crumble(r): return verb(mix((boom(.5, 140, 42, .04, .14, 2.4), 0, .8), (crackle(1.0, r, 260, 220, 4200, .009, [(0, 1), (.25, .7), (1, 0)]), 0, 1.4), (whoosh(.9, r, [(0, 1500), (1, 240)], [(0, 0), (.04, 1), (.4, .35), (1, 0)], .6, "lp"), 0, .7), *[(ring(u(r, 240, 620), .2, r, PLATE, .8, .03), .05 + r.random() * .5, u(r, .1, .4)) for _ in range(9)]), "open", .22)
@fx(-23, 2)
def spark(r): return verb(mix((crackle(.4, r, 330, 1800, 12000, .002, [(0, 1), (1, 0)]), 0, 1), (whoosh(.3, r, [(0, 5000), (1, 1200)], [(0, 1), (1, 0)], .7), 0, .5)), "small", .2)
@fx(-20, 2)
def fire(r): return verb(mix((whoosh(.6, r, [(0, 380), (.12, 2400), (1, 500)], [(0, 0), (.06, 1), (.4, .4), (1, 0)], .7, "lp"), 0, 1.2), (boom(.25, 210, 62, .04, .07, 2.4), 0, .9), (crackle(.5, r, 190, 700, 6000, .003, [(0, 1), (1, 0)]), .02, .8), (_streak(r, .35, 220, 520), 0, .2)), "open", .2)

# ---- light: dust, medals, power, doors
@fx(-24)
def dust(r): f = hz(84); return verb(mix((ring(f, .9, r, GLASS, .42, .26, .5), 0, .5), (ring(f * 1.5, .9, r, GLASS, .35, .22, .9), .035, .28), (whoosh(.12, r, [(0, 7000), (1, 11000)], [(0, 0), (.2, 1), (1, 0)], 1.), 0, .10)), "plate", .22)
@fx(-23)
def pod_dust(r): f = hz(84); return verb(mix((boom(.1, 240, 120, .015, .03), 0, .4), (ring(f, 1., r, GLASS, .5, .3), 0, .5), (ring(f*1.5, 1., r, GLASS, .45, .3), .05, .4), (ring(f*2, 1., r, GLASS, .4, .3), .10, .3)), "plate", .28)
@fx(-20)
def pod_item(r): return verb(mix((boom(.2, 200, 80, .03, .07), 0, .6), *[(ring(hz(m), 1.2, r, GLASS, .5, .35), i * .06, .30) for i, m in enumerate((72, 76, 79, 84, 88))], (whoosh(.8, r, [(0, 700), (1, 6500)], [(0, 0), (.4, 1), (1, 0)], .9), 0, .4)), "hall", .28)
def _chord(r, notes, secs, cut, a=.02):
    n = S(secs); x = sum(supersaw(hz(m), n, r, 5, .010) for m in notes) / len(notes) ** .6; e = adsr(n, a, secs * .6, .25, secs * .5); return moving(x, 400 + cut * np.exp(-T(n) * 3.2 / secs), "lp", .8) * e
@fx(-17)
def power(r): return verb(mix((boom(.8, 130, 40, .06, .24, 2.2), 0, .9), (_chord(r, (50, 57, 62, 66, 69), 1.5, 7000), .0, .42), *[(ring(hz(m), 1.4, r, GLASS, .55, .4), i * .055, .20) for i, m in enumerate((74, 78, 81, 86, 90, 93))], (whoosh(1.2, r, [(0, 400), (.35, 9000), (1, 3000)], [(0, 0), (.3, 1), (1, 0)], .8), 0, .5)), "hall", .28)
@fx(-17)
def medal(r): return verb(mix((boom(.5, 150, 55, .05, .15), 0, .5), *[(ring(hz(m), 2.4, r, BOWL if i % 2 else GLASS, .55, .75), t, .26) for i, (m, t) in enumerate(((74, 0), (78, .09), (81, .18), (85, .27), (90, .40)))], (_chord(r, (62, 66, 69, 73), 1.8, 4500, .08), .1, .22), (whoosh(1.4, r, [(0, 2000), (1, 11000)], [(0, 0), (.35, 1), (1, 0)], .9), 0, .25)), "hall", .35)
@fx(-18, 3)
def moonstone(r): return verb(mix((boom(.7, 90, 48, .08, .22), 0, .5), *[(ring(hz(m), 2.6, r, BOWL, .4, .9), t, .3) for m, t in ((62, 0), (69, .03), (76, .10), (81, .20))], (whoosh(1.5, r, [(0, 900), (1, 5000)], [(0, 0), (.4, 1), (1, 0)], .8), 0, .22)), "vast", .32)
@fx(-15)
def veil(r): return verb(mix((boom(1.6, 110, 34, .1, .5, 2.), 0, .8), (_chord(r, (50, 57, 64, 69, 73, 76), 2.8, 5200, .10), 0, .42), *[(ring(hz(m), 2.4, r, GLASS, .5, .7), .1 + i * .07, .16) for i, m in enumerate((69, 73, 76, 81, 85, 88, 93))], (whoosh(2.4, r, [(0, 500), (.4, 6500), (1, 1200)], [(0, 0), (.3, 1), (1, 0)], .7), 0, .6)), "vast", .3)
@fx(-14)
def allstars(r):
    """Five stars answer one another up the scale, a breath, then the whole sky opens."""
    five = [(ring(hz(m), 2.6, r, GLASS if i % 2 else BOWL, .6, .7), i * .19, .30) for i, m in enumerate((74, 78, 81, 86, 90))]
    lift = (whoosh(1.2, r, [(0, 500), (1, 10000)], [(0, 0), (.9, 1), (1, 0)], .9), 0, .45)
    bloom = [(boom(2., 140, 33, .1, .6, 2.4), 1.15, 1.), (_chord(r, (38, 50, 57, 62, 66, 69, 74, 78), 4.2, 9500, .015), 1.15, .62), (_chord(r, (55, 62, 67, 71, 74, 79), 1.0, 7000, .02), .62, .22)]
    rain = [(ring(hz(m), 2.2, r, GLASS, .6, .6), 1.2 + i * .085, .17) for i, m in enumerate((86, 90, 93, 98, 93, 90, 98, 102, 105, 102, 98, 110))]
    return verb(mix(lift, *five, *bloom, *rain), "vast", .28)
@fx(-19)
def life(r):
    return verb(mix((boom(.6, 140, 55, .05, .2), 0, .6), *[(ring(hz(m), 2.6, r, BOWL if i % 2 else GLASS, .55, .8), i * .085, .30) for i, m in enumerate((69, 74, 78, 81, 86))], (_chord(r, (50, 62, 66, 69, 74), 2.2, 6500, .03), .40, .45)))
@fx(-16)
def over(r):
    fall = [(ring(hz(m), 3.0, r, BOWL, .45, .9), i * .20, .32) for i, m in enumerate((74, 69, 65, 62))]
    return verb(mix((boom(2.4, 110, 30, .1, .7, 2.6), .62, 1.), (_chord(r, (38, 45, 50, 53, 57), 3.6, 1500, .06), .55, .6), *fall), "vast", .3)
@fx(-19)
def checkpoint(r): return verb(mix((boom(.5, 120, 58, .05, .16), 0, .7), (_chord(r, (62, 69, 74, 78), 1.3, 3800, .03), 0, .3), *[(ring(hz(m), 1.8, r, BOWL, .5, .6), t, .28) for m, t in ((74, 0), (81, .12), (86, .24))]), "hall", .3)
@fx(-15)
def finish(r): return verb(mix((boom(1.4, 150, 37, .08, .45, 2.4), .0, 1.), (_chord(r, (50, 57, 62, 66, 69, 74), 3.4, 9000, .02), 0, .5), *[(ring(hz(m), 2.6, r, GLASS, .55, .7), t, .22) for m, t in ((74, 0), (78, .14), (81, .28), (86, .42), (90, .56), (93, .70), (98, .98))], (whoosh(3., r, [(0, 600), (.2, 9000), (1, 3000)], [(0, 0), (.1, 1), (1, 0)], .8), 0, .35)), "vast", .24)
@fx(-20)
def warp(r):
    n = S(1.0); t = np.linspace(0, 1, n); f = 880 * 2 ** (-t * 3.4); x = pan((sine(f, n) + .4*sine(f*1.5, n)) * (1 - t) ** 1.3, np.sin(2*np.pi*(3 + 9*t)*t) * .9); return verb(mix((x * fade(n, .01), 0, .4), (whoosh(1., r, [(0, 7000), (1, 260)], [(0, 0), (.1, 1), (1, 0)], 1.5), 0, 1), (boom(.6, 110, 34, .1, .2), .35, .8)), "hall", .35)
@fx(-20)
def warp_out(r):
    n = S(.9); t = np.linspace(0, 1, n); f = 110 * 2 ** (t * 3.2); x = pan((sine(f, n) + .4*sine(f*1.5, n)) * np.sin(np.pi * t ** .7), np.sin(2*np.pi*(9 - 5*t)*t) * .9); return verb(mix((x, 0, .4), (whoosh(.9, r, [(0, 260), (1, 7500)], [(0, 0), (.7, 1), (1, 0)], 1.5), 0, 1), (ring(1174, 1., r, GLASS, .5, .35), .62, .3)), "hall", .35)

# ---- water, ropes and turned gravity
@fx(-22, 3)
def stroke(r): return verb(mix((whoosh(.45, r, [(0, 320), (.35, 1500), (1, 420)], [(0, 0), (.25, 1), (1, 0)], 1.2), 0, .9), (boom(.3, 130, 60, .06, .10), 0, .5), *[(ring(r.uniform(600, 1500), .25, r, BOWL, .3, .05), .05 + i * r.uniform(.03, .06), .10) for i in range(5)]), "cave", .25)
@fx(-17, 3)
def splash(r): return verb(mix((boom(.5, 170, 48, .05, .16), 0, .9), (whoosh(.8, r, [(0, 5200), (.3, 2600), (1, 700)], [(0, 0), (.04, 1), (.35, .45), (1, 0)], .7), 0, 1.), (crackle(.9, r, 90, 900, 4200, .012), .05, .35), *[(ring(r.uniform(500, 1300), .3, r, BOWL, .3, .06), .15 + i * .06, .10) for i in range(6)]), "hall", .25)
@fx(-19, 2)
def surface(r): return verb(mix((whoosh(.6, r, [(0, 700), (.4, 4800), (1, 2600)], [(0, 0), (.3, 1), (1, 0)], .8), 0, 1.), (crackle(.8, r, 70, 1500, 6000, .010), .12, .4), (boom(.25, 90, 170, .06, .08), 0, .4)), "hall", .25)
@fx(-20)
def flip(r):
    n = S(.7); t = np.linspace(0, 1, n); x = pan(sine(196 * 2 ** (np.sin(np.pi * t) * 1.1), n) * np.sin(np.pi * t) ** 1.2, np.sin(2*np.pi*2*t) * .7); return verb(mix((x, 0, .45), (whoosh(.7, r, [(0, 500), (.5, 5200), (1, 700)], [(0, 0), (.5, 1), (1, 0)], 1.1), 0, .8), (ring(hz(81), 1.2, r, GLASS, .45, .4), .28, .22)), "hall", .35)
@fx(-20, 2)
def rope(r): return verb(mix((boom(.25, 150, 70, .04, .08), 0, .6), (whoosh(.4, r, [(0, 900), (1, 3800)], [(0, 0), (.3, 1), (1, 0)], 1.), 0, .5), (ring(hz(69), 1.4, r, GLASS, .5, .45), 0, .30), (ring(hz(76), 1.4, r, GLASS, .5, .45), .05, .24)), "hall", .3)
# ---- one level's own things
@fx(-20, 2)
def swap(r): return verb(mix((ring(hz(74), .5, r, GLASS, .5, .16), 0, .5), (ring(hz(81), .6, r, GLASS, .5, .2), .06, .5), (whoosh(.3, r, [(0, 2500), (.5, 7000), (1, 3000)], [(0, 0), (.3, 1), (1, 0)], .8), 0, .4)), "hall", .3)
@fx(-20, 2)
def geyser(r): return verb(mix((whoosh(1.7, r, [(0, 700), (.15, 6500), (1, 2200)], [(0, 0), (.08, 1), (.6, .7), (1, 0)], .8), 0, 1.), (boom(.5, 110, 40, .05, .15), 0, .7), (crackle(1.4, r, 120, 1500, 8000, .005, [(0, 1), (1, 0)]), .05, .3)), "vast", .3)
@fx(-19, 3)
def meteor(r): return verb(mix((boom(1.1, 130 * u(r, .9, 1.1), 28, .05, .4, 2.6), 0, 1.), (crackle(.9, r, 150, 300, 4200, .010, [(0, 1), (1, 0)]), .01, .6), (whoosh(.8, r, [(0, 3000), (1, 500)], [(0, 1), (1, 0)], .8), 0, .4)), "open", .3)
# ---- between worlds
@fx(-18)
def laser(r):
    n = S(1.1); t = T(n); f = 220 + 1500 * np.exp(-t * 7); zap = pan((sine(f, n) + .5 * sine(f * 1.51, n) + .3 * sine(f * 2.02, n)) * np.exp(-t * 3.2), 0) * fade(n, .002)
    return verb(mix((zap, 0, .5), (_streak(r, 1., 300, 1900, .1), 0, .5), (boom(.6, 190, 42, .05, .2, 2.), 0, .9), (whoosh(1., r, [(0, 9000), (.2, 5000), (1, 900)], [(0, 0), (.02, 1), (.3, .4), (1, 0)], .8), 0, .6)), "vast", .35)
@fx(-16)
def unlock(r):
    return verb(mix((boom(2.4, 120, 26, .06, .9, 2.8), 0, 1.), (crackle(2.2, r, 220, 1500, 11000, .010, [(0, 1), (.3, .5), (1, 0)]), .02, .5), *[(ring(r.uniform(900, 4600), 1.6, r, GLASS, .7, .4), .03 + i * r.uniform(.02, .07), .10) for i in range(18)], *[(ring(hz(m), 3.4, r, BOWL, .5, 1.4), .55 + i * .09, .16) for i, m in enumerate((50, 57, 62, 66, 69, 74, 78, 81))]), "vast", .5)
def _engine(r, secs, env, tone):
    n = S(secs); t = np.linspace(0, 1, n); body = drive(moving(pan(r.standard_normal(n), 0) + .6 * r.standard_normal((2, n)), 160 * 2 ** (tone(t) * 4.), "lp", 1.1) * 2.4, 2.) * curve(n, env)
    return mix((body, 0, .8), (crackle(secs, r, 60, 200, 3200, .012, env), 0, .5))
@fx(-17)
def launch(r):
    return verb(mix((_engine(r, 4.6, [(0, 0), (.06, .5), (.25, .7), (.32, 1), (.6, .7), (1, 0)], lambda t: np.clip(t * 1.5, 0, 1)), 0, 1.), (boom(1.6, 90, 28, .05, .6, 2.), 1.15, .9), (whoosh(3., r, [(0, 400), (.4, 5200), (1, 1200)], [(0, 0), (.3, 1), (1, 0)], .8), 1.1, .5)), "open", .3)
@fx(-19)
def touchdown(r):
    return verb(mix((_engine(r, 2.7, [(0, .3), (.5, .7), (.88, 1), (1, 0)], lambda t: 1 - t * .5), 0, 1.), (boom(.6, 120, 40, .05, .2), 2.48, .9), (whoosh(1.2, r, [(0, 5000), (1, 1500)], [(0, 0), (.05, 1), (1, 0)], .7), 2.5, .4)), "open", .3)
@fx(-18, 3)
def shatter(r): return verb(mix((boom(.3, 160, 60, .04, .08), 0, .6), (crackle(.7, r, 160, 2200, 9000, .008), 0, .5), *[(ring(r.uniform(1400, 4200), .7, r, GLASS, .7, .16), i * r.uniform(.01, .03), .14) for i in range(9)]), "hall", .25)

# ---- harm, and losing a life
@fx(-17, 2)
def hurt(r):
    n = S(.5); t = T(n); f = 340 * np.exp(-t * 2.6); return verb(mix((boom(.4, 300, 52, .04, .11, 3), 0, 1), (drive(moving(supersaw(f, n, r, 5, .03), 3000 * np.exp(-t * 6) + 200), 2) * np.exp(-t * 6), 0, .5), (crackle(.4, r, 260, 1500, 9000, .003, [(0, 1), (1, 0)]), 0, .8), (ring(620, .6, r, PLATE, .72, .10), 0, .25)), "open", .25)
@fx(-15)
def death(r):
    """The blow, then the bottom falls out of the world."""
    n = S(1.5); t = T(n); f = 220 * np.exp(-t * 1.5); fall = moving(supersaw(f, n, r, 7, .022), 2600 * np.exp(-t * 1.9) + 120, "lp", 1.4) * curve(n, [(0, 0), (.02, 1), (.5, .45), (1, 0)])
    return verb(mix((boom(1.4, 240, 28, .07, .5, 3.4), 0, 1.2), (drive(whoosh(.5, r, [(0, 6500), (.2, 1200), (1, 200)], [(0, 1), (.15, .6), (1, 0)], .6, "lp"), 3), 0, .9), (fall, 0, .5), (ring(196, 1.6, r, PLATE, .85, .32), 0, .35), (crackle(.5, r, 330, 1800, 11000, .003, [(0, 1), (1, 0)]), 0, .7)), "vast", .32)
@fx(-14)
def burst(r):
    """A star going out: glass, a wave of air, and a high chord that hangs."""
    suck = whoosh(.16, r, [(0, 900), (1, 7000)], [(0, 0), (.95, 1), (1, 0)], 1.); shards = [(ring(np.exp(u(r, np.log(1100), np.log(5200))), 1.1, r, GLASS, .6, u(r, .08, .4)), .12 + r.random() ** 2 * .7, u(r, .05, .2)) for _ in range(46)]
    return verb(mix((suck, 0, .5), (boom(1.8, 190, 30, .06, .55, 3), .14, 1.2), (whoosh(1.8, r, [(0, 8000), (.15, 2600), (1, 260)], [(0, 0), (.01, 1), (.2, .4), (1, 0)], .6, "lp"), .14, 1.0), *shards, (_chord(r, (62, 69, 73, 76, 81), 3., 5200, .02), .14, .34)), "vast", .42)
@fx(-19)
def reborn(r):
    """Everything drawn back in, a breath, and a warm chord."""
    gather = [(ring(np.exp(u(r, np.log(1400), np.log(4200))), .6, r, GLASS, .5, .16), i * .016 + r.random() * .02, .03 + .11 * i / 24) for i in range(24)]; return verb(mix((whoosh(.5, r, [(0, 500), (1, 6500)], [(0, 0), (.9, 1), (1, 0)], 1.), 0, .6), *gather, (boom(.5, 120, 58, .05, .16), .42, .8), (_chord(r, (62, 69, 74, 78, 81), 1.6, 4800, .02), .42, .36), (ring(hz(86), 1.6, r, BOWL, .5, .6), .42, .3)), "hall", .35)
@fx(-20)
def comet(r): return verb(mix((whoosh(1., r, [(0, 5000), (.4, 1200), (1, 6000)], [(0, 0), (.1, 1), (1, 0)], .9), 0, .9), (_streak(r, .8, 880, 220), 0, .3), *[(ring(hz(m), .8, r, GLASS, .5, .25), i * .07, .2) for i, m in enumerate((93, 88, 81, 76))]), "hall", .3)
@fx(-20)
def warp_in(r): return reborn(r)

# ---- the Magnetar: iron, magnets and pressure
def _iron(r, secs, f, k=.85): return drive(ring(f, secs, r, PLATE, k, secs * .3), 2.2)
@fx(-15)
def boss_wake(r):
    n = S(2.6); t = np.linspace(0, 1, n); growl = moving(supersaw(36.7 * (1 + .5 * t), n, r, 7, .03), 120 * 2 ** (t * 5), "lp", 2.2) * (.7 + .3 * np.sin(2*np.pi*np.cumsum(5 + 22*t) / SR)) * curve(n, [(0, 0), (.6, 1), (.9, .9), (1, 0)]); return verb(mix((drive(growl, 2.4), 0, .8), (_iron(r, 1.8, 73), 1.7, .7), (boom(1.6, 120, 27, .1, .5, 3), 1.7, 1.2)), "vast", .3)
@fx(-19)
def boss_warn(r):
    n = S(.8); t = np.linspace(0, 1, n); f = 220 * 2 ** (t * 1.6); return verb(mix((drive(moving(supersaw(f, n, r, 5, .025), 600 * 2 ** (t * 3)), 2) * (.55 + .45 * np.sign(np.sin(2*np.pi*13*T(n)))) * fade(n, .02, .06), 0, .5), (whoosh(.8, r, [(0, 400), (1, 6000)], [(0, 0), (.95, 1), (1, 0)], 1.2), 0, .6)), "open", .25)
@fx(-12)
def boss_slam(r): return verb(mix((boom(2.2, 180, 24, .08, .65, 4), 0, 1.3), (drive(whoosh(1.4, r, [(0, 5000), (.2, 700), (1, 120)], [(0, 1), (.15, .6), (1, 0)], .6, "lp"), 3), 0, 1), (_iron(r, 1.6, 98), 0, .5), (crackle(1.6, r, 300, 200, 4200, .010, [(0, 1), (.3, .5), (1, 0)]), .03, 1.4)), "vast", .3)
@fx(-13)
def boss_hit(r):
    n = S(1.2); t = T(n); f = 420 * np.exp(-t * 2.2) * (1 + .08 * np.sin(2*np.pi*31*t)); return verb(mix((boom(1., 330, 38, .05, .28, 4), 0, 1.2), (_iron(r, 1.4, 164), 0, .7), (drive(moving(supersaw(f, n, r, 7, .04), 5000 * np.exp(-t * 3) + 200), 3) * np.exp(-t * 3), 0, .5), (crackle(.9, r, 420, 1500, 12000, .003, [(0, 1), (1, 0)]), 0, 1)), "vast", .3)
@fx(-12)
def boss_dead(r):
    parts = [(boom(3.4, 200, 22, .10, 1.1, 4), .5, 1.4), (drive(whoosh(3.2, r, [(0, 9000), (.1, 1600), (1, 110)], [(0, 1), (.1, .6), (1, 0)], .6, "lp"), 3), .5, 1.1), (_iron(r, 3., 82), .5, .7), (_chord(r, (50, 57, 62, 66, 69, 74), 4.6, 8000, .3), .9, .5)]
    parts += [(boss_hit(r)[:, :S(.6)] * fade(S(.6), 0, .3), i * .13, .35 + .12 * i) for i in range(4)] + [(ring(np.exp(u(r, 6.8, 8.5)), 1.4, r, GLASS, .6, .35), .6 + r.random() * 2, u(r, .04, .16)) for _ in range(40)]; return verb(mix(*parts), "vast", .34)

# ---- menus: small, soft, tuned
@fx(-30)
def menu_move(r): return verb(mix((ring(hz(81), .25, r, GLASS, .3, .05, .3), 0, .6), (boom(.05, 300, 180, .008, .015), 0, .3)), "small", .15)
@fx(-25)
def menu_pick(r): return verb(mix((boom(.14, 220, 110, .02, .04), 0, .5), (ring(hz(74), .7, r, GLASS, .4, .18, .5), 0, .5), (ring(hz(81), .8, r, GLASS, .4, .22, .8), .06, .45)), "plate", .25)
@fx(-26)
def menu_back(r): return verb(mix((boom(.12, 180, 90, .02, .04), 0, .5), (ring(hz(81), .5, r, GLASS, .35, .12, .5), 0, .4), (ring(hz(74), .6, r, GLASS, .35, .16, .8), .06, .45)), "plate", .22)

# ---- the machines, mazes and creatures of the later worlds
_air = lambda r, secs, a, b, peak=.1, q=.9: whoosh(secs, r, [(0, a), (1, b)], [(0, 0), (peak, 1), (1, 0)], q)
@fx(-21, 2)
def switch(r): return verb(mix((boom(.16, 240, 90, .02, .05), 0, .8), (ring(410, .5, r, BAR, .5, .12), 0, .35), (ring(hz(74), .9, r, GLASS, .45, .28, .5), .07, .4), (ring(hz(81), 1., r, GLASS, .45, .32, .8), .13, .4)), "plate", .25)
@fx(-25)
def switch_off(r): return verb(mix((boom(.14, 180, 70, .02, .05), 0, .7), (ring(hz(69), .6, r, GLASS, .3, .16, .5), 0, .35), (ring(hz(62), .7, r, GLASS, .3, .2, .7), .08, .35)), "small", .2)
@fx(-20, 2)
def lever(r): return verb(mix((crackle(.22, r, 90, 700, 3200, .008, [(0, 1), (1, .4)]), 0, .6), (boom(.28, 170, 55, .03, .09, 2.2), .20, 1), (ring(230, .8, r, PLATE, .5, .2), .20, .45)), "open", .28)
@fx(-20)
def key(r): return verb(mix(*[(ring(hz(m), 1.3, r, GLASS, .55, .4, .8), k * .07, .4) for k, m in enumerate((74, 78, 81, 86, 90))], (_air(r, .7, 1200, 7000, .3), 0, .3)), "hall", .3)
@fx(-22)
def wrong(r):
    n = S(.5); t = T(n); return verb(mix((lp(supersaw(np.where(t < .16, 116., 98.), n, r, 5, .02), 900) * np.exp(-t * 5) * fade(n, .005), 0, .7), (ring(155, .5, r, PLATE, .4, .12), 0, .4)), "small", .2)
def _toll(m):
    def f(r): return verb(mix((ring(hz(m), 3.2, r, PLATE, .45, 1.1, .5), 0, .5), (ring(hz(m) * 2.76, 2., r, BAR, .5, .5, .8), 0, .22), (pan(sine(hz(m) / 2, S(3.)), 0) * np.exp(-T(S(3.)) * 1.6) * fade(S(3.), .004), 0, .35), (boom(.06, 700, 300, .006, .01), 0, .3)), "hall", .3)
    return f
for _k, _m in enumerate((57, 61, 64, 69, 73)): F[f"bell{_k}"] = (_toll(_m), -19, 1)
@fx(-18)
def gate(r): return verb(mix((lp(crackle(1.4, r, 120, 120, 1500, .014, [(0, .3), (.2, 1), (.8, .8), (1, 0)]), 1800), 0, 1), (whoosh(1.4, r, [(0, 160), (1, 420)], [(0, 0), (.15, 1), (.85, .9), (1, 0)], .8, "lp"), 0, .9), (boom(.7, 120, 38, .05, .2, 2.6), 1.25, 1), (ring(140, 1.2, r, PLATE, .45, .3), 1.25, .4)), "hall", .3)
@fx(-20, 3)
def cap(r):
    k = u(r, .94, 1.06); n = S(.55); t = T(n); f = 95 * k * (1 + 1.9 * (1 - np.exp(-t * 12))) * (1 + .13 * np.sin(2*np.pi*13*t) * np.exp(-t * 7))
    return verb(mix((lp(pan(sine(f, n) + .35*sine(f*2, n) + .15*sine(f*3, n), 0), 1800) * np.exp(-t * 6.5) * fade(n, .004), 0, 1), (_air(r, .35, 600, 2200, .1), 0, .35), (crackle(.5, r, 60, 3000, 9000, .002, [(0, 1), (1, 0)]), .03, .25)), "open", .22)
@fx(-23)
def breath(r): return verb(mix((_air(r, .7, 500, 1700, .35, .8), 0, .7), *[(boom(.09, u(r, 500, 700), u(r, 900, 1300), .03, .03), .08 + k * .07, .3) for k in range(6)], (ring(hz(81), .8, r, GLASS, .35, .25), .25, .2)), "small", .25)
@fx(-15)
def flood(r): return verb(mix((boom(2.2, 80, 30, .2, .9, 2.4), 0, 1), (whoosh(2.8, r, [(0, 200), (.4, 1500), (1, 500)], [(0, 0), (.35, 1), (1, 0)], .6, "lp"), 0, 1), (crackle(2.4, r, 160, 400, 3000, .006, [(0, 0), (.4, 1), (1, 0)]), .1, .5)), "hall", .3)
@fx(-18)
def glare(r):
    n = S(1.5); t = np.linspace(0, 1, n); return verb(mix((supersaw(52 * (1 + .5 * t), n, r, 7, .02) * np.interp(t, [0, .5, 1], [0, 1, 0]), 0, .5), (ring(hz(87), 1.5, r, GLASS, .8, .6), 0, .22), (ring(hz(88), 1.5, r, GLASS, .8, .6), .01, .22), (whoosh(1.4, r, [(0, 300), (1, 5000)], [(0, 0), (.6, 1), (1, 0)], 1.2), 0, .5)), "hall", .3)
@fx(-25, 3)
def near(r): return verb(mix((crackle(.4, r, 90, 500, 2800, .008, [(0, .3), (.7, 1), (1, 0)]), 0, .7), (_air(r, .4, 400, 1600, .7), 0, .4), (boom(.18, 160, 80, .02, .05), .32, .7), (ring(hz(66 + int(r.integers(0, 3)) * 5), .6, r, GLASS, .4, .2), .32, .2)), "small", .22)
@fx(-23)
def wrapped(r): return verb(mix((_streak(r, .4, 900, 200, .3), 0, .3), (_air(r, .45, 6000, 900, .15), 0, .6), (ring(hz(78), .7, r, GLASS, .4, .25), .1, .25)), "plate", .3)
@fx(-18, 2)
def root(r): return verb(mix((boom(.6, 150, 40, .05, .18, 2.8), 0, 1), (crackle(.6, r, 260, 300, 3600, .006, [(0, 1), (.4, .5), (1, 0)]), 0, .8), (_air(r, .4, 300, 1700, .15, .7), .02, .5)), "open", .25)
@fx(-16)
def boss_inhale(r): return verb(mix((whoosh(2.2, r, [(0, 200), (1, 2600)], [(0, 0), (.85, 1), (1, 0)], .9), 0, 1), (whoosh(2.2, r, [(0, 80), (1, 260)], [(0, 0), (.8, 1), (1, 0)], 1.4, "lp"), 0, .9), (crackle(2.1, r, 60, 900, 5000, .003, [(0, 0), (1, 1)]), 0, .3)), "hall", .25)
@fx(-16, 2)
def boss_spit(r): return verb(mix((boom(.6, 260, 45, .05, .16, 3.), 0, 1), (_air(r, .8, 3800, 400, .04, .7), 0, .8), (_streak(r, .5, 700, 90, .05), 0, .35)), "hall", .25)
@fx(-18)
def boss_blink(r): return verb(mix((_air(r, .5, 7000, 300, .6), 0, .7), (boom(.7, 90, 34, .05, .2, 2.2), .42, 1), (ring(hz(61), 1.4, r, PLATE, .5, .5), .42, .35)), "hall", .3)

# ---- his three gifts
@fx(-25)
def fist_ready(r): return verb(mix(*[(ring(hz(m), .6, r, GLASS, .5, .22), i * .035, .30) for i, m in enumerate((74, 81, 86))], (whoosh(.3, r, [(0, 1200), (1, 7000)], [(0, 0), (.8, 1), (1, 0)], 1.), 0, .35)), "plate", .2)
@fx(-18, 2)
def fist(r): k = u(r, .96, 1.05); return verb(mix((boom(.42, 300*k, 52, .035, .11, 2.6), 0, 1.), (whoosh(.6, r, [(0, 1400), (.12, 7600*k), (1, 1100)], [(0, 0), (.05, 1), (.3, .5), (1, 0)], .75), 0, 1.), (_streak(r, .5, 130*k, 560*k, .12), 0, .32), (ring(hz(81), .7, r, BAR, .5, .2), .01, .15)), "open", .24)
@fx(-23, 2)
def fist_home(r): k = u(r, .97, 1.04); return verb(mix((boom(.16, 260*k, 95, .02, .05), 0, .9), (whoosh(.22, r, [(0, 6000), (1, 1400)], [(0, .2), (.5, 1), (1, 0)], .8), 0, .5), (ring(hz(74)*k, .5, r, GLASS, .5, .18), .02, .22)), "plate", .18)
@fx(-24, 3)
def starstep(r): b = (69, 74, 76)[int(r.integers(3))]; return verb(mix((boom(.10, 230, 110, .015, .03), 0, .4), *[(ring(hz(b + m), .9, r, GLASS, .5, .32), i * .045, .30) for i, m in enumerate((0, 7, 12))]), "plate", .26)
@fx(-23)
def shrink(r):
    n = S(.32); t = T(n); f = 340 + 900 * (t / .32) ** .7; return verb(mix((pan((sine(f, n) + .35*sine(f*2, n)) * np.exp(-t * 7), 0) * fade(n, .004), 0, .5), (ring(hz(86), .8, r, GLASS, .5, .3), .16, .25), (whoosh(.3, r, [(0, 1200), (1, 6000)], [(0, 0), (.4, 1), (1, 0)], .9), 0, .35)), "plate", .22)
@fx(-23)
def grow(r):
    n = S(.34); t = T(n); f = 1050 - 760 * (t / .34) ** .7; return verb(mix((pan((sine(f, n) + .35*sine(f*2, n)) * np.exp(-t * 6), 0) * fade(n, .004), 0, .5), (boom(.25, 190, 80, .03, .08), .08, .5), (whoosh(.3, r, [(0, 5000), (1, 900)], [(0, 0), (.4, 1), (1, 0)], .9), 0, .35)), "plate", .22)
@fx(-18)
def fullmoon(r): return verb(mix((boom(1.0, 105, 34, .07, .34, 2.2), 0, 1.), (_chord(r, (38, 45, 50, 57), 1.1, 2600, .03), 0, .45), *[(ring(hz(m), 1.5, r, BOWL, .45, .5), i * .05, .22) for i, m in enumerate((62, 69, 74))]), "open", .3)
@fx(-15, 2)
def smash(r): return verb(mix((boom(1.2, 150, 30, .04, .4, 3.), 0, 1.), (crackle(1.1, r, 240, 500, 6500, .010, [(0, 1), (.2, .6), (1, 0)]), .01, .75), (drive(whoosh(.3, r, [(0, 4200), (1, 500)], [(0, 1), (.3, .6), (1, 0)], .6, "lp"), 2.2), 0, .6), *[(ring(r.uniform(700, 3000), .9, r, GLASS, .7, .3), .02 + i * .05, .09) for i in range(7)]), "open", .3)
# ---- the third blow, time held back, a Moonling set free
@fx(-18, 2)
def nova(r): k = u(r, .97, 1.04); return verb(mix((boom(.7, 170*k, 46, .03, .2, 2.6), 0, 1.), (whoosh(.5, r, [(0, 900), (.15, 8200*k), (1, 1500)], [(0, 0), (.06, 1), (1, 0)], .8), 0, .9), *[(ring(hz(m)*k, 1.1, r, GLASS, .5, .4), .03 + i * .03, .26) for i, m in enumerate((69, 76, 81, 88))]), "plate", .26)
@fx(-19)
def timehold(r): n = S(1.5); t = T(n); f = 520 * np.exp(-t * 1.5) + 70; return verb(mix((pan((sine(f, n) + .3*sine(f*2, n)) * np.exp(-t * 2.2), 0) * fade(n, .01), 0, .55), *[(ring(hz(m), .5, r, GLASS, .5, .3), .05 + .10 * i * (1 + i * .22), .30 * .86 ** i) for i, m in enumerate((86, 81, 86, 81, 86, 81))], (whoosh(1.2, r, [(0, 6000), (1, 260)], [(0, 0), (.08, 1), (1, 0)], .7), 0, .6)), "hall", .32)
@fx(-19)
def rescue(r): return verb(mix(*[(ring(hz(m), 1.3, r, GLASS, .5, .5), i * .085, .32) for i, m in enumerate((74, 78, 81, 86, 90))], (crackle(.35, r, 160, 1200, 9000, .006, [(0, 1), (1, 0)]), 0, .4), (whoosh(.6, r, [(0, 1800), (1, 8000)], [(0, 0), (.5, 1), (1, 0)], 1.), .1, .3)), "hall", .28)
def make(job):
    name, take = job; f, lufs, takes = F[name]; rng = np.random.default_rng(zlib.crc32(f"{name}{take}".encode())); x = trim(balance(hp(f(rng), 28))); x = np.pad(x, ((0, 0), (0, max(0, S(.08) - x.shape[-1]))))
    x = x / np.abs(x).max(); x = limit(x * 10 ** ((lufs + 3 - loudness(x)) / 20), .93); save(x, f"sfx/{name}{'_%d' % (take + 1) if takes > 1 else ''}.ogg", 7); return report(f"{name} {take + 1}", x)
if __name__ == "__main__":
    names = sys.argv[1:] or list(F)
    with ProcessPoolExecutor(12) as ex:
        for r in ex.map(make, [(n, k) for n in names for k in range(F[n][2])]): print(r)
