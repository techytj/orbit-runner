#!/usr/bin/env python3
"""The game's music: written note by note below, played by synthesised instruments, mixed and mastered.
Each piece comes as two layers that fit exactly: "bed" (harmony, melody) and "drive" (drums, bass punch),
so the game can lean on the drums when there is something to do. Run: python3 tools/sound/score.py [names]"""
import sys, zlib
from concurrent.futures import ProcessPoolExecutor
from dsp import *

# ---- instruments (all return stereo)
def pad(m, n, r, bright=1.): f = hz(m); x = supersaw(f, n, r, 7, .012); return moving(x, curve(n, [(0, 500), (.45, 1700 * bright), (1, 700)]), "lp", .75, 5) * adsr(n, .35, .5, .85, .5)
def glassy(m, n, r): f = hz(m); t = T(n); x = sine(f, n) + .35 * np.sin(2*np.pi*f*2*t + 1.4 * np.exp(-t * 6) * np.sin(2*np.pi*f*7*t)) * np.exp(-t * 3); return pan(x * np.exp(-t * 1.9) * fade(n, .003, .05), 0) + ring(f * 2, n / SR, r, GLASS, .3, .35)[:, :n] * .22
def keys(m, n, r):
    """A soft felted piano."""
    f = hz(m); t = T(n); x = 0
    for k in range(1, 11): x = x + np.sin(2*np.pi*f*k*(1 + .00035*k*k)*t + r.random()*6) * np.exp(-t * (1.1 + .55 * k) * (f / 400) ** .35) / k ** 1.75
    ham = bp(noise(n, r, 1), 500, .8) * np.exp(-t * 70) * .5; y = pan(x + ham, np.clip((m - 66) / 40, -.5, .5)); return lp(y, 3800) * fade(n, .002, .12)
def pluck(m, n, r, cut=5200, d=9.): f = hz(m); x = supersaw(f, n, r, 5, .009, .8); return moving(x, 260 + cut * np.exp(-T(n) * d), "lp", 1.1, 7) * np.exp(-T(n) * 4.2) * fade(n, .002, .03)
def bow(m, n, r): f = hz(m); x = supersaw(f, n, r, 5, .007, 1.); x = lp(x, 2600 + f) + bp(noise(n, r), min(f * 4, 9000), 1.5) * .10; return bell_eq(x, 1100, 3) * adsr(n, .035, .3, .75, .06)
def choir(m, n, r):
    f = hz(m) * (1 + .005 * np.sin(2*np.pi*5.1*T(n) + r.random()*6)); x = supersaw(f, n, r, 7, .010, 1.); return sum(bp(x, fc, q) * g for fc, q, g in ((650, 5, 1.), (1100, 6, .7), (2600, 7, .35), (3300, 8, .2))) * 2.2 * adsr(n, .3, .5, .85, .5)
def line(notes, beat, n, r, kind="lead", slide=.045):
    """One voice through a whole tune, gliding from note to note."""
    f = np.full(n, hz(notes[0][2])); g = np.zeros(n); at = 0
    for i, (b, d, m) in enumerate(notes):
        a = S(b * beat); z = min(S((b + d * .96) * beat), n); f[a:] = hz(m)
        e = adsr(z - a, .012, .25, .72, .05); g[a:z] = np.maximum(g[a:z], e)
    k = np.exp(-T(S(slide * 5)) / slide); k /= k.sum(); lf = np.log(f); w = np.pad(lf, (len(k), 0), constant_values=lf[0]); m2 = int(2 ** np.ceil(np.log2(len(w) + len(k)))); f = np.exp(np.fft.irfft(np.fft.rfft(w, m2) * np.fft.rfft(k, m2), m2)[len(k):len(k)+n])
    f = f * (1 + .0045 * np.sin(2*np.pi*5.4*T(n)) * np.minimum(lp(g, 3), 1))
    if kind == "lead": x = supersaw(f, n, r, 5, .008, .7) + pan(sine(f, n) * .5 + saw(f / 2, n) * .22, 0); x = moving(x, 900 + 5200 * lp(g, 9).clip(0, 1), "lp", .9, 6)
    elif kind == "horn": x = supersaw(f, n, r, 5, .006, .8) + pan(saw(f / 2, n) * .5, 0); x = drive(moving(x, 300 + 2100 * lp(g, 5).clip(0, 1), "lp", .8, 6), 1.5)
    else: x = pan(sine(f, n) + .3 * sine(f * 2, n) + .10 * sine(f * 3, n), 0) + bp(noise(n, r), 2500, .7) * .02      # flute of glass
    return x * g
def sub(m, n): f = hz(m); t = T(n); return pan(np.tanh(1.6 * (sine(f, n) + .22 * sine(f * 2, n))) * fade(n, .006, .03), 0)
def growl(m, n, r, move=2.): f = hz(m); x = supersaw(f, n, r, 5, .022, .5); return drive(moving(x, 240 + 900 * (.5 + .5 * np.sin(2*np.pi*move*T(n) - 1.5)) ** 2, "lp", 1.3, 6), 2.) * fade(n, .006, .03)
# ---- drums
def kick(n, punch=1.): t = T(n); f = 46 + 190 * np.exp(-t * 48) + 60 * np.exp(-t * 14); x = np.tanh(1.9 * np.sin(2*np.pi*np.cumsum(f) / SR) * np.exp(-t * 6.5)); c = np.exp(-t * 420) * .5; return pan((x + c * punch) * fade(n, .0004, .02), 0)
def snare(n, r, tone=196., ringy=11.):
    t = T(n); b = (np.sin(2*np.pi*tone*t) + .6*np.sin(2*np.pi*tone*1.52*t)) * np.exp(-t * 20); w = noise(n, r); return pan(b * .7, 0) + hp(w, 1700) * np.exp(-t * ringy) * .42 + bp(w, 900, .8) * np.exp(-t * 26) * .7
def clap(n, r): t = T(n); e = sum(np.where(t >= d, np.exp(-(t - d) * 190), 0) for d in (0, .010, .021)) * .7 + np.where(t >= .03, np.exp(-(t - .03) * 17), 0); return bp(noise(n, r), 1500, .9) * e * 1.6
def hat(n, r, d=70.): t = T(n); m = sum(np.sign(np.sin(2*np.pi*f*t + r.random())) for f in (2050, 3073, 3691, 4227, 5419, 6320)) / 6; return hp(pan(m, .0) * .55 + noise(n, r) * .55, 7600, .9) * np.exp(-t * d) * .6
def shaker(n, r): return bp(noise(n, r), 6200, .8) * curve(n, [(0, 0), (.2, 1), (1, 0)]) ** 2 * .9
def drum(n, r, f=70.): t = T(n); x = np.sin(2*np.pi*(f*t + f*.12*(1 - np.exp(-t*16)))) * np.exp(-t * 5.2); return pan(np.tanh(1.8 * x), 0) + lp(noise(n, r), 1500) * np.exp(-t * 34) * .5
def tick(n, r): return ring(r.uniform(1400, 4200), n / SR, r, BAR, .5, .02)[:, :n]
def riser(secs, r): n = S(secs); return whoosh(secs, r, [(0, 300), (1, 9000)], [(0, 0), (.97, 1), (1, 0)], .8) + moving(supersaw(110 * 2 ** (2 * np.linspace(0, 1, n) ** 2), n, r, 5, .03), curve(n, [(0, 200), (1, 5000)]), "lp") * curve(n, [(0, 0), (1, .22)])
def impact(r): return mix((boom(2.4, 110, 30, .12, .8, 2.4), 0, .9), (whoosh(2.6, r, [(0, 9000), (.2, 3000), (1, 700)], [(0, 1), (.12, .4), (1, 0)], .6, "lp"), 0, .5))
def crash(r): n = S(2.6); return hp(noise(n, r), 4200) * np.exp(-T(n) * 2.1) * .4 + ring(520, 2.6, r, PLATE, .9, .5)[:, :n] * .05

class Piece:
    def __init__(s, name, bpm, bars):
        s.r = np.random.default_rng(zlib.crc32(name.encode())); s.n = smooth(S(bars * 240 / bpm)); s.beat = s.n / SR / bars / 4; s.bar = s.beat * 4; s.bars = bars; s.memo = {}
        s.bus = {k: np.zeros((2, s.n)) for k in ("music", "music_wet", "echo", "low", "drums", "drums_wet")}; s.kicks = []
    def add(s, bus, x, at, g):
        i = S(at) % s.n; x = x * g
        while x.shape[-1]:
            m = min(s.n - i, x.shape[-1]); s.bus[bus][:, i:i+m] += x[:, :m]; x = x[:, m:]; i = 0
    def play(s, f, args, beats, at, g=1., side=0., wet=.3, echo_=0., tail=0.):
        """at in beats from the start; side pans; the same note is only made once."""
        key = (f.__name__, str(args), round(beats, 3))
        if key not in s.memo: s.memo[key] = f(*args, S(beats * s.beat + tail), s.r)
        x = s.memo[key]
        if side: x = np.stack([x[0] * (1 - max(side, 0)), x[1] * (1 + min(side, 0))]) + np.stack([x[1] * max(-side, 0) * .5, x[0] * max(side, 0) * .5])
        s.add("music", x, at * s.beat, g); s.add("music_wet", x, at * s.beat, g * wet)
        if echo_: s.add("echo", x, at * s.beat, g * echo_)
    def tune(s, notes, at, beats, kind, g, wet=.4, echo_=.3, up=0):
        notes = [(b, d, m + up) for b, d, m in notes]; key = (kind, str(notes))
        if key not in s.memo: s.memo[key] = line(notes, s.beat, S((beats + .5) * s.beat), s.r, kind)
        for bus, k in (("music", 1), ("music_wet", wet), ("echo", echo_)): s.add(bus, s.memo[key], at * s.beat, g * k)
    def low(s, x, at, g): s.add("low", x, at * s.beat, g)
    def hit(s, x, at, g, wet=.05, side=0.):
        if side: x = np.stack([x[0] * (1 - side), x[1] * (1 + side)])
        s.add("drums", x, at * s.beat, g)
        if wet: s.add("drums_wet", x, at * s.beat, g * wet)
    def beat_(s, bar, rows, g=1., swing=0.):
        """Rows of sixteen: x loud, o middling, - soft."""
        for name, pat in rows.items():
            for i, c in enumerate(pat):
                if c not in "xo-": continue
                v = {"x": 1., "o": .62, "-": .34}[c] * s.r.uniform(.92, 1.06); at = bar * 4 + i / 4 + (swing / 4 if i % 2 else 0) + (0 if name in ("kick",) else s.r.uniform(-.006, .008)); make, amp, wet, side = s.kit[name]
                key = ("kit", name, s.r.integers(4) if name != "kick" else 0)
                if key not in s.memo: s.memo[key] = make()
                s.hit(s.memo[key], max(at, 0), amp * v * g, wet, side)
                if name == "kick": s.kicks.append((at * s.beat, v))
    def done(s, name, hall="hall", wet=.5, duck=.55, lufs=-15.5, echo_beats=.75, back=.45, drums_at=-1.5, low_at=-5., shine=-11.):
        n = s.n; pump = np.ones(n); shape = 1 - duck * np.exp(-T(S(.45)) / .11) * np.minimum(T(S(.45)) / .004, 1)
        for at, v in s.kicks:
            i = (S(at) + np.arange(len(shape))) % n; pump[i] = np.minimum(pump[i], 1 - (1 - shape) * v)
        soft = 1 - (1 - pump) * .6; b = s.bus; ec = echo(b["echo"], echo_beats * s.beat, back, 1., wrap=True) - b["echo"]
        bed = hp(b["music"], 130, wrap=True) * soft + hp(verb(b["music_wet"] + ec * .4, hall, wet, wrap=True, dry=0.), 160, wrap=True) * soft + hp(ec, 200, wrap=True) * soft * .5
        low = hp(b["low"], 26, wrap=True) * pump; drums = b["drums"] + hp(verb(b["drums_wet"], "plate", .8, wrap=True, dry=0.), 200, wrap=True)
        bed = bell_eq(bed, 320, -2., .8, wrap=True); bed = shelf(wide(bed, 1.2), 5000, 3.5, wrap=True)
        # balance by ear-weighted loudness: the tune leads, the drums sit just behind it, the bass holds it up
        for _ in range(2):      # open up the top until it has the presence of a finished record
            dull = shine - bands(bed)[3]
            if dull > 0: bed = shelf(bed, 2000, min(dull * .9, 7), wrap=True)
        L = loudness(bed); drums = drums * 10 ** ((L + drums_at - loudness(drums)) / 20); low = low * 10 ** ((L + low_at - loudness(low)) / 20); bedmix, drv = bed + low * .55, drums + low * .45
        full = bedmix + drv; g = 10 ** ((lufs - loudness(full)) / 20)
        for _ in range(2):      # one gain curve for both layers, so together they are the finished mix
            y = full * g; p = glue(y, -17, 2.0); c = np.where(np.abs(y).max(0) > 1e-4, np.abs(p).max(0) / (np.abs(y).max(0) + 1e-9), 1.); c = c * limit_curve(y * c, .86, wrap=True); g *= 10 ** ((lufs - loudness(y * c)) / 20)
        c = c * g
        c = c * limit_curve(full * c, .86, wrap=True)
        a, d = bedmix * c, drv * c; save(a, f"music/{name}_bed.ogg", 6); save(d, f"music/{name}_drive.ogg", 6); tot = np.clip(a + d, -1, 1)
        return report(name, tot) + f"  bed {loudness(a):.1f} drive {loudness(d):.1f}  " + (f"ends {np.abs(tot[:, 0] - tot[:, -1]).max():.3f}")

def standard_kit(s, tone=196., ringy=11.):
    r = s.r; s.kit = dict(kick=(lambda: kick(S(.42)), .62, .02, 0), snare=(lambda: snare(S(.45), r, tone, ringy), .50, .28, 0), clap=(lambda: clap(S(.4), r), .42, .35, 0), hat=(lambda: hat(S(.12), r), .20, .06, .25), open=(lambda: hat(S(.4), r, 13), .17, .12, -.2), shake=(lambda: shaker(S(.09), r), .15, .08, -.35), tick=(lambda: tick(S(.12), r), .22, .5, .5), tick2=(lambda: tick(S(.12), r), .20, .6, -.55), drum=(lambda: drum(S(.9), r, 68), .55, .35, -.15), drum2=(lambda: drum(S(.7), r, 96), .42, .35, .25), ghost=(lambda: snare(S(.2), r, tone * 1.1, 26), .14, .2, .1))
def chords(s, bar, notes, beats, g, wet=.6, bright=1., make=pad):
    for i, m in enumerate(notes): s.play(make, (m,), beats, bar * 4, g, (i / max(len(notes) - 1, 1) - .5) * 1.1, wet, tail=.5)
def arp(s, bar, notes, pat, g, make=pluck, up=12, wet=.35, ec=.35, beats=1.):
    """pat: which chord note on each sixteenth, . for none"""
    for i, c in enumerate(pat):
        if c != ".": k = int(c); m = notes[k % len(notes)] + 12 * (k // len(notes)) + up; s.play(make, (m,), beats, bar * 4 + i / 4, g * (1.12 if i % 4 == 0 else .85) * s.r.uniform(.9, 1.05), np.sin(i * 1.9 + bar) * .7, wet, ec)
def turn(s, bar, secs_bars=2, big=1.):
    s.hit(riser(secs_bars * s.bar, s.r), (bar - secs_bars) * 4, .16 * big, .2); s.hit(impact(s.r), bar * 4, .34 * big, .3); s.hit(crash(s.r), bar * 4, .30 * big, .2)

# ---- the pieces
def hub():
    """The Shattered Halo: a garden at rest."""
    s = Piece("hub", 80, 32); standard_kit(s); C = [(50, 57, 61, 64, 66), (47, 54, 57, 61, 62), (43, 54, 59, 62, 66), (45, 52, 57, 59, 64)]
    A = [(0, 3, 78), (3, 1, 76), (4, 4, 73), (8, 2, 74), (10, 2, 78), (12, 4, 81), (16, 3, 83), (19, 1, 81), (20, 2, 78), (22, 2, 74), (24, 3, 76), (27, 1, 74), (28, 4, 71)]; B = A[:10] + [(24, 2, 76), (26, 2, 78), (28, 4, 74)]
    for b in range(0, 32, 2):
        c = C[(b // 2) % 4]; q = b // 8; chords(s, b, c[1:], 8.4, .055, .7); s.low(sub(c[0] - 12, S(7.6 * s.beat)) * adsr(S(7.6 * s.beat), .15, 1.5, .6, .8), b * 4, .15)
        for k in (0, 1): arp(s, b + k, c, ["0.2.4.3.5.3.2.4.", "1.3.5.4.6.4.3.2."][k], .070 if q else .055, keys, 12, .5, .3, 3.)
        if q >= 2: chords(s, b, (c[2] + 12, c[4] + 12), 8.4, .035, .8, make=choir)
        if q in (2, 3):
            for k in (0, 1): s.beat_(b + k, dict(kick="x.......-.......", shake="..-...o...-...o.", tick="......-.....-..." if k else "...-......-....."), .62)
    for sec, t in ((1, A), (2, B), (3, A)):
        for (at, d, m) in t: s.play(glassy, (m,), d + 2, sec * 32 + at, .085, .1, .7, .4)
        if sec == 2: s.tune(t, sec * 32, 32, "flute", .06, .7, .3, -12)
    return s.done("hub", "vast", .42, .25, -18.5, drums_at=-9., low_at=-8., shine=-16.)
def dawn():
    """First Light: setting off."""
    s = Piece("dawn", 112, 48); standard_kit(s, 200); C = [(50, 57, 62, 64, 66), (49, 57, 61, 64, 69), (47, 57, 62, 66, 69), (43, 55, 59, 62, 69)]; D = [(43, 55, 59, 62, 66), (45, 57, 61, 64, 69), (42, 57, 61, 64, 69), (47, 54, 62, 66, 71)]
    H = [(0, .75, 74), (.75, .75, 76), (1.5, 1.5, 78), (3, 1, 81), (4, 1.5, 76), (5.5, .5, 73), (6, 2, 69), (8, .75, 74), (8.75, .75, 76), (9.5, 1.5, 78), (11, 1, 83), (12, 1.5, 81), (13.5, .5, 78), (14, 2, 74),
         (16, .75, 78), (16.75, .75, 79), (17.5, 1.5, 81), (19, 1, 85), (20, 1.5, 83), (21.5, .5, 81), (22, 2, 76), (24, 1, 74), (25, 1, 78), (26, 1, 81), (27, 1, 79), (28, 3, 78), (31, 1, 76)]
    M = [(0, 2, 83), (2, 1, 81), (3, 1, 78), (4, 3, 76), (7, 1, 78), (8, 2, 81), (10, 1, 78), (11, 1, 76), (12, 4, 74), (16, 2, 83), (18, 1, 86), (19, 1, 85), (20, 3, 81), (23, 1, 83), (24, 2, 85), (26, 1, 81), (27, 1, 78), (28, 4, 78)]
    for b in range(48):
        sec = 0 if b < 4 else 1 if b < 12 else 2 if b < 20 else 3 if b < 28 else 4 if b < 36 else 5 if b < 44 else 6; c = (D if sec == 4 else C)[b % 4]; full = sec in (2, 4, 5)
        chords(s, b, c[1:], 4.3, .052 if full else .042, .6); arp(s, b, c, "0.2.4.2.5.4.2.4." if not full else "0424.424052424.4", .052, pluck, 12, .35, .4, .9)
        if sec: s.low(sub(c[0] - 12, S(3.7 * s.beat)), b * 4, .15 if not full else .10)
        if full:
            for at, d in ((0, .7), (.75, .5), (1.5, .9), (2.75, .5), (3.25, .6)): s.low(growl(c[0], S(d * s.beat), s.r, 3.), b * 4 + at, .11)
            chords(s, b, (c[2] + 12, c[4] + 12), 4.3, .026, .8, make=bow)
        if sec in (1, 6): s.beat_(b, dict(kick="x.....-.o.......", clap="....-.......-...", shake="-.o.-.o.-.o.-.o.", tick="...-..-....-..-."), .7, .12)
        if sec == 3: s.beat_(b, dict(kick="x...............", tick="..-..-..-..-..-.", tick2="....-.....-.....") | (dict(snare="x.x.x.x.xxxxxxxx") if b == 27 else {}), .55)
        if full: s.beat_(b, dict(kick="x..x..x...x.....", snare="....x.......x..-", hat="x-o-x-o-x-o-x-ox", open="..............o.", shake="--o---o---o---o-") | (dict(drum="..........x.x.xx") if b % 8 == 7 else {}), .92, .10)
    for (at, d, m) in H: s.play(keys, (m,), d + 1.5, 16 + at, .15, 0, .5, .35)
    s.tune(H, 48, 32, "lead", .088); s.tune(M, 112, 32, "lead", .088); s.tune(H, 144, 32, "lead", .088); s.tune([(b, d, m - 5 if m % 12 in (6, 1) else m - 3 if m % 12 in (2, 9) else m - 4) for b, d, m in H], 144, 32, "flute", .05)
    for (at, d, m) in M: s.play(glassy, (m - 12,), d + 2, 80 + at, .075, 0, .7, .4)
    for b in (12, 28, 36): turn(s, b)
    return s.done("dawn", "hall", .45, .5, -15.5)
def gold():
    """Ringway: liquid drum and bass, for running flat out."""
    s = Piece("gold", 172, 72); standard_kit(s, 210, 13); C = [(40, 55, 59, 62, 66), (36, 55, 59, 62, 64), (43, 55, 59, 62, 69), (42, 57, 62, 64, 69)]
    H = [(0, 1.5, 71), (1.5, 1.5, 74), (3, 1, 78), (4, 3, 76), (7, 1, 74), (8, 1.5, 71), (9.5, 1.5, 74), (11, 1, 76), (12, 4, 67), (16, 1.5, 71), (17.5, 1.5, 74), (19, 1, 79), (20, 3, 78), (23, 1, 76), (24, 2, 74), (26, 2, 69), (28, 4, 71)]
    K = [(0, 3, 83), (3, 1, 81), (4, 2, 78), (6, 2, 76), (8, 3, 79), (11, 1, 78), (12, 4, 74), (16, 3, 83), (19, 1, 86), (20, 2, 85), (22, 2, 81), (24, 3, 78), (27, 1, 76), (28, 4, 78)]
    for b in range(72):
        sec = min(b // 8, 8); c = C[(b // 2) % 4]; full = sec in (1, 2, 3, 5, 6, 7)
        if b % 2 == 0: chords(s, b, c[1:], 8.3, .046, .6)
        arp(s, b, c, ["0.3.1.4.2.5.3.4.", "0.3.6.4.2.5.3.1."][b % 2], .050, pluck, 12, .35, .45, .8)
        if full:
            s.beat_(b, dict(kick="x.........x....." if b % 2 == 0 else "x..x......x.....", snare="....x.......x...", hat="x-o-x-o-x-o-x-o-", ghost=".......-.-.....-", open="..o.......o.....", shake="-o-o-o-o-o-o-o-o") | (dict(snare="....x..x.x..x.xx") if b % 8 == 7 else {}), .95)
            for at, d, up in ((0, 1.4, 0), (1.5, .45, 0), (2.5, 1.2, 0), (3.75, .25, 12)): s.low(growl(c[0] - (0 if c[0] < 42 else 12) + up, S(d * s.beat), s.r, 1.43), b * 4 + at, .15)
            s.low(sub(c[0] - (0 if c[0] < 42 else 12), S(3.6 * s.beat)), b * 4, .13)
        else:
            s.beat_(b, dict(hat="..o...o...o...o.", tick="...-..-...-..-..") | (dict(kick="x...x...x...x...", snare="x.x.x.x.xxxxxxxx") if b % 8 == 7 else {}), .6); s.low(sub(c[0] - (0 if c[0] < 42 else 12), S(3.8 * s.beat)), b * 4, .12)
        if sec in (2, 6, 7) and b % 2 == 0: chords(s, b, (c[2] + 12, c[4] + 12), 8.3, .026, .8, make=choir)
    for sec, t, k, g in ((1, H, "flute", .10), (2, H, "lead", .080), (3, K, "lead", .080), (4, H, "flute", .09), (5, H, "lead", .080), (6, K, "lead", .082), (7, H, "lead", .082)): s.tune(t, sec * 32, 32, k, g, .45, .35, 12 if t is H and sec > 4 else 0)
    for b in (8, 40): turn(s, b, 4)
    s.hit(crash(s.r), 24 * 4, .25, .2); s.hit(crash(s.r), 56 * 4, .25, .2); return s.done("gold", "hall", .40, .45, -15.)
def hollow():
    """Hollow Moon: deep, slow and curious."""
    s = Piece("hollow", 88, 36); standard_kit(s, 170, 8); C = [(45, 52, 59, 60, 64), (41, 53, 57, 60, 64), (38, 53, 57, 60, 64), (40, 52, 56, 59, 65)]
    H = [(0, 3, 76), (4, 2, 72), (6, 2, 71), (8, 4, 69), (13, 1, 72), (14, 2, 74), (16, 3, 76), (20, 2, 77), (22, 2, 74), (24, 4, 71), (29, 3, 68)]; G = [(0, 2, 81), (2, 2, 79), (4, 4, 76), (8, 3, 77), (11, 1, 76), (12, 4, 72), (16, 2, 74), (18, 2, 77), (20, 4, 81), (24, 2, 80), (26, 2, 77), (28, 4, 76)]
    for b in range(36):
        sec = 0 if b < 4 else 1 + (b - 4) // 8; c = C[(b // 2) % 4]; on = sec in (1, 2, 4)
        if b % 2 == 0: chords(s, b, c[1:], 8.4, .050, .8); chords(s, b, (c[1], c[3]), 8.4, .034, .9, make=choir); s.low(sub(c[0] - 12, S(7.4 * s.beat)) * adsr(S(7.4 * s.beat), .02, 2., .45, .6), b * 4, .19)
        arp(s, b, c, ["0..3..2..4..1...", "..2..4..3..5..2."][b % 2], .055, glassy, 12, .6, .5, 2.)
        s.beat_(b, dict(tick="..-.-..-..-.-..o", tick2="-..-..o..-..-...") , .55, .15)
        if on: s.beat_(b, dict(kick="x.....o...-.....", clap="........x.......", hat="..-...-...-...-.", shake="-...o...-...o..-", ghost="...-.......-..-.") | (dict(drum="..........o..o.x") if b % 4 == 3 else {}), .85, .15)
        elif sec == 3: s.beat_(b, dict(drum="x...............", drum2="......-......-.."), .6)
    for sec, t in ((0, H), (1, G), (2, H), (3, G)):
        for at, d, m in t: s.play(glassy, (m,), d + 3, 16 + sec * 32 + at, .10, .15 * (-1) ** sec, .8, .5)
        if sec in (1, 3): s.tune(t, 16 + sec * 32, 32, "flute", .06, .8, .4, -12)
    return s.done("hollow", "cave", .42, .3, -17., drums_at=-5., low_at=-6., shine=-15.)
def aurora():
    """Starfall Symphony: the level itself dances to this, so the beat never leaves."""
    s = Piece("aurora", 120, 56); standard_kit(s, 205); C = [(37, 56, 59, 63, 64), (33, 56, 59, 61, 64), (40, 56, 59, 64, 66), (35, 54, 59, 63, 66)]
    H = [(0, .75, 80), (.75, .75, 83), (1.5, .5, 85), (2.5, .5, 83), (3, 1, 80), (4, .75, 76), (4.75, .75, 80), (5.5, .5, 83), (6.5, 1.5, 81), (8, .75, 80), (8.75, .75, 83), (9.5, .5, 88), (10.5, .5, 87), (11, 1, 83), (12, 1, 78), (13, 1, 80), (14, 2, 75)]
    K = [(0, 3, 76), (3, 1, 78), (4, 4, 80), (8, 3, 83), (11, 1, 80), (12, 4, 78), (16, 3, 76), (19, 1, 78), (20, 3, 80), (23, 1, 81), (24, 2, 83), (26, 2, 85), (28, 4, 87)]
    for b in range(56):
        sec = b // 8; c = C[b % 4]; full = sec in (1, 2, 4, 5, 6); mid = sec == 3
        chords(s, b, c[1:], 4.3, .040 if full else .055, .6)
        for i, ch in enumerate("x..x..x...x.x..." if b % 2 == 0 else "x..x..x..x..x.x."):
            if ch == "x" and (full or mid):
                for k, m in enumerate(c[1:]): s.play(pluck, (m + (12 if k < 2 else 0),), .7, b * 4 + i / 4, .052, (k - 1.5) * .5, .35, .25)
        arp(s, b, c, "0.4.2.5.3.6.4.7.", .034, glassy, 12, .5, .4, 1.)
        s.low(sub(c[0] + (12 if c[0] < 35 else 0), S(3.7 * s.beat)), b * 4, .11)
        for i in range(8 if full else 0):
            if i % 2: s.low(growl(c[0] + 12, S(.42 * s.beat), s.r, 2.), b * 4 + i * .5, .15)
        rows = dict(kick="x...x...x...x...", hat="..o...o...o...o.", clap="....o.......o...") if not full else dict(kick="x...x...x...x...", clap="....x.......x...", open="..x...x...x...x.", hat="x-o-x-o-x-o-x-oo", shake="-o--o-o--o--o-o-", tick="...-..-....-..-.")
        if b % 8 == 7: rows["snare"] = "........o.o.oxxx"
        s.beat_(b, rows, .95 if full else .75)
        if sec in (2, 5, 6) and b % 2 == 0: chords(s, b, (c[2] + 12, c[4] + 12), 8.2, .020, .8, make=choir)
    for sec in (1, 2, 5, 6):
        for h in range(2): s.tune(H, sec * 32 + h * 16, 16, "lead", .072 if sec > 1 else .05)
    for at, d, m in K: s.play(glassy, (m,), d + 2, 96 + at, .10, 0, .7, .5)
    s.tune(K, 128, 32, "lead", .080); s.tune(K, 192, 32, "flute", .055, .6, .3, -12)
    for b in (8, 32): turn(s, b)
    return s.done("aurora", "hall", .42, .6, -15.)
def storm():
    """The Magnetar: strings, war drums and iron."""
    s = Piece("storm", 150, 64); standard_kit(s, 180, 10); C = [(38, 50, 57, 62, 65), (39, 51, 58, 63, 67), (38, 50, 57, 62, 65), (34, 50, 58, 62, 65)]; D = [(43, 55, 58, 62, 67), (39, 55, 58, 63, 67), (36, 55, 60, 63, 67), (33, 52, 57, 61, 67)]
    H = [(0, 3, 62), (3, 1, 65), (4, 4, 69), (8, 3, 70), (11, 1, 67), (12, 4, 63), (16, 3, 62), (19, 1, 65), (20, 3, 69), (23, 1, 74), (24, 3, 72), (27, 1, 70), (28, 4, 65)]; K = [(0, 4, 74), (4, 4, 70), (8, 3, 75), (11, 1, 74), (12, 4, 70), (16, 3, 72), (19, 1, 74), (20, 4, 75), (24, 3, 76), (27, 1, 73), (28, 4, 69)]
    for b in range(64):
        sec = b // 8; c = (D if sec in (3, 6) else C)[(b // 2) % 4]; full = sec in (1, 2, 3, 5, 6, 7); root = c[0] if c[0] > 34 else c[0] + 12
        for i in range(16):      # the strings never stop
            m = [c[3], c[3], c[4], c[3], c[3] + 7 if sec not in (3, 6) else c[4] + 5, c[3], c[4], c[2] + 12][i % 8]
            if i % 2 == 0 or full: s.play(bow, (m,), .24, b * 4 + i / 4, (.070 if i % 4 == 0 else .046) * (1 if full else .85), (-.5 if i % 2 else .3), .35, .08)
        if b % 2 == 0:
            chords(s, b, c[1:], 8.2, .034, .7); chords(s, b, (c[1], c[3], c[4]), 8.2, .032 if full else .045, .9, make=choir)
            s.low(growl(root, S(7.6 * s.beat), s.r, .625) * adsr(S(7.6 * s.beat), .01, 1.4, .5, .3), b * 4, .19)
        for i in range(8 if full else 0): s.low(growl(root - (12 if root > 40 else 0) + 12, S(.40 * s.beat), s.r, 5.), b * 4 + i * .5, .13)
        s.beat_(b, dict(drum="x..o..x..o..x.o." if b % 2 == 0 else "x..o..x..o.ox.xx", drum2="..-...-..x-...-x"), .95)
        if full: s.beat_(b, dict(kick="x..x..x.x..x..x.", snare="....x.......x...", hat="x-o-x-o-x-o-x-o-", open="..............x.") | (dict(snare="....x...x.x.xxxx") if b % 8 == 7 else {}), .88)
    s.tune(H, 32, 32, "horn", .12, .5, .1); s.tune(H, 64, 32, "horn", .12, .5, .1); s.tune(H, 64, 32, "lead", .05, .5, .2, 12); s.tune(K, 96, 32, "lead", .085); s.tune(K, 96, 32, "horn", .08, .5, .1, -12)
    s.tune(H, 128, 32, "flute", .08, .7, .4, 12); s.tune(H, 160, 32, "horn", .12, .5, .1); s.tune(K, 192, 32, "lead", .085); s.tune(H, 224, 32, "horn", .12, .5, .1); s.tune(H, 224, 32, "lead", .055, .5, .2, 12)
    for b in (8, 40): turn(s, b, 4, 1.2)
    for b in (16, 24, 48, 56): s.hit(impact(s.r), b * 4, .28, .3); s.hit(crash(s.r), b * 4, .28, .2)
    return s.done("storm", "hall", .40, .4, -14.5, drums_at=-.5, low_at=-5.)
ALL = dict(hub=hub, dawn=dawn, gold=gold, hollow=hollow, aurora=aurora, storm=storm)
def run(n): return ALL[n]()
if __name__ == "__main__":
    with ProcessPoolExecutor(6) as ex:
        for r in ex.map(run, sys.argv[1:] or list(ALL)): print(r)
