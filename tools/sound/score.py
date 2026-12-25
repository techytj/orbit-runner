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
# ---- the later worlds, written as data: chords, tunes, and what each stretch is made of
def song(name, bpm, parts, hall="hall", tone=196., ringy=11., swing=0., lufs=-15.5, wet=.45, duck=.45, **mix_):
    """parts: dicts of bars, ch (one chord a bar, bass first), arp (pattern, instrument, loudness), bass, drums, lead [(tune, kind, loudness, up)], air, fill, turn"""
    s = Piece(name, bpm, sum(p["bars"] for p in parts)); standard_kit(s, tone, ringy); at = 0
    for p in parts:
        C, n = p["ch"], p["bars"]
        for k in range(n):
            b, c = at + k, C[k % len(C)]
            if p.get("pad", .045): chords(s, b, c[1:], 4.3, p.get("pad", .045), .65, make=p.get("padkind", pad))
            if p.get("air"): chords(s, b, (c[2] + 12, c[-1] + 12), 4.3, p["air"], .8, make=choir)
            if p.get("strings"): chords(s, b, (c[2], c[3], c[-1] + 12), 4.1, p["strings"], .6, make=bow)
            for pat, make, g, *up in p.get("arp", ()):
                pat = pat if isinstance(pat, str) else pat[k % len(pat)]; arp(s, b, c, pat, g, make, up[0] if up else 12, .45, .4, 1.6 if make is not pluck else .9)
            bass = p.get("bass")
            if bass == "long": s.low(sub(c[0] - 12, S(3.7 * s.beat)), b * 4, .14)
            elif bass:
                for i, ch in enumerate(bass):
                    if ch in "xo": s.low((growl(c[0], S(.55 * s.beat), s.r, 3.) if ch == "x" else sub(c[0] - 12, S(.5 * s.beat))), b * 4 + i / 4, .11 if ch == "x" else .13)
            if p.get("drums"): s.beat_(b, p["drums"] | (p.get("fill", {}) if k == n - 1 else {}), p.get("hit", .9), swing)
        for t, kind, g, up in p.get("lead", ()):
            long = int(max(a + d for a, d, _ in t) + 3.99) // 4 * 4
            for rep in range(max(n * 4 // long, 1)):
                if kind in ("lead", "horn", "flute"): s.tune(t, (at * 4) + rep * long, long, kind, g, .5, .32, up)
                else:
                    for a, d, m in t: s.play({"glass": glassy, "keys": keys, "bow": bow}[kind], (m + up,), d + 1.5, at * 4 + rep * long + a, g, .05, .6, .4)
        if p.get("turn"): turn(s, at, 2, p["turn"])
        at += n
    return s.done(name, hall, wet, duck, lufs, **mix_)

# the comet's own tune, heard in every level of World 2, and the machine's in World 3
COMET = [(0, 1.5, 71), (1.5, .5, 74), (2, 2, 78), (4, 1, 76), (5, 1, 74), (6, 2, 69), (8, 1.5, 71), (9.5, .5, 74), (10, 1.5, 81), (11.5, .5, 79), (12, 3, 78), (16, 1.5, 79), (17.5, .5, 78), (18, 2, 74), (20, 1, 76), (21, 1, 78), (22, 2, 73), (24, 1.5, 74), (25.5, .5, 73), (26, 2, 69), (28, 4, 71)]
UNDER = [(0, 3, 66), (3, 1, 69), (4, 4, 73), (8, 3, 71), (11, 1, 69), (12, 4, 66), (16, 3, 67), (19, 1, 71), (20, 3, 74), (23, 1, 73), (24, 4, 69), (28, 4, 71)]
DRIVE2 = [(0, .75, 78), (.75, .75, 76), (1.5, .5, 74), (2, 1, 71), (3, 1, 74), (4, .75, 76), (4.75, .75, 78), (5.5, .5, 81), (6, 2, 76), (8, .75, 78), (8.75, .75, 76), (9.5, .5, 74), (10, 1, 83), (11, 1, 81), (12, 2, 78), (14, 1, 76), (15, 1, 73)]
MACHINE = [(0, .5, 62), (.5, .5, 65), (1, 1, 69), (2, .5, 68), (2.5, .5, 69), (3, 1, 74), (4, 1.5, 72), (5.5, .5, 70), (6, 2, 69), (8, .5, 62), (8.5, .5, 65), (9, 1, 70), (10, .5, 69), (10.5, .5, 70), (11, 1, 77), (12, 1.5, 76), (13.5, .5, 73), (14, 2, 69), (16, 1, 74), (17, .5, 72), (17.5, .5, 70), (18, 1, 69), (19, 1, 65), (20, 1.5, 67), (21.5, .5, 69), (22, 2, 70), (24, 1, 69), (25, 1, 65), (26, 1, 64), (27, 1, 61), (28, 4, 62)]
SOAR = [(0, 2, 74), (2, 1, 77), (3, 1, 76), (4, 3, 72), (7, 1, 70), (8, 2, 69), (10, 1, 70), (11, 1, 72), (12, 4, 74), (16, 2, 77), (18, 1, 81), (19, 1, 79), (20, 3, 77), (23, 1, 74), (24, 2, 76), (26, 2, 73), (28, 4, 74)]
Bm = [(47, 54, 59, 62, 66), (43, 55, 59, 62, 69), (50, 57, 62, 66, 73), (45, 57, 61, 64, 71)]; Bm2 = [(43, 55, 59, 62, 66), (45, 57, 61, 64, 69), (47, 59, 62, 66, 69), (42, 54, 61, 64, 69)]
Dm = [(50, 57, 62, 65, 69), (46, 58, 62, 65, 69), (43, 55, 58, 62, 70), (45, 57, 61, 64, 67)]; Dm2 = [(46, 58, 62, 65, 72), (48, 55, 60, 64, 70), (50, 57, 62, 65, 69), (45, 57, 61, 64, 69)]
low = lambda t, k=-12: [(a, d, m + k) for a, d, m in t]

def comet():      # a hush under a frozen sky
    a = dict(ch=Bm, padkind=pad, bass="long"); g = ("0..2..4..3..5...", glassy, .040)
    return song("comet", 76, [a | dict(bars=8, arp=[g]), a | dict(bars=8, arp=[g], lead=[(COMET, "keys", .11, 0)], drums=dict(tick="......-.....-...", shake="....-.......-...")), a | dict(bars=8, ch=Bm2, air=.034, arp=[("0.2.4.3.5.3.2.4.", keys, .060)], lead=[(UNDER, "flute", .06, 0)]), a | dict(bars=8, air=.028, arp=[g], lead=[(COMET, "glass", .085, 0)], drums=dict(kick="x.......-.......", shake="..-...o...-...o."), hit=.6)], "vast", lufs=-18.5, drums_at=-9., low_at=-8., shine=-15.)
def frost():      # bright and quick, like skating
    k = dict(kick="x.....x...x.....", snare="....x.......x...", hat="x-o-x-o-x-o-x-o-", tick="..-..-..-..-..-."); f = dict(fill=dict(drum="........x.x.xxxx")); p = ("0.2.4.5.4.2.4.7.", glassy, .046); q = ("0242524205242524", pluck, .046)
    return song("frost", 126, [dict(bars=4, ch=Bm, arp=[p]), dict(bars=8, ch=Bm, arp=[p], bass="long", lead=[(COMET, "keys", .13, 0)], drums=dict(kick="x.......x.......", shake="-.o.-.o.-.o.-.o.")), dict(bars=8, ch=Bm, arp=[p, q], bass="x..x..x...x..x..", lead=[(COMET, "lead", .085, 0)], drums=k, turn=1.) | f, dict(bars=8, ch=Bm2, arp=[q], bass="x..x..x...x..x..", strings=.024, lead=[(DRIVE2, "lead", .080, 0), (DRIVE2, "flute", .04, -12)], drums=k) | f, dict(bars=8, ch=Bm2, air=.034, arp=[p], lead=[(UNDER, "flute", .065, 12)], drums=dict(tick="..-..-..-..-..-.")), dict(bars=8, ch=Bm, arp=[p, q], bass="x..x..x...x..x..", strings=.022, lead=[(COMET, "lead", .088, 0), (UNDER, "horn", .035, 0)], drums=k, turn=1.) | f], tone=210., drums_at=-2.)
def reef():      # warm water: a slow sway with a bounce in it
    k = dict(kick="x..-....x.-.....", clap="....-.......-..-", shake="-.oo-.o.-.oo-.o.", tick="..-...-...-..-..", tick2="....-..-......-."); m = ("0..3.2..4..2.3..", keys, .070); g = ("..5...4...7...5.", glassy, .034); C = [(43, 55, 59, 66, 69), (42, 54, 61, 64, 69), (45, 57, 61, 64, 71), (47, 54, 62, 66, 69)]
    return song("reef", 98, [dict(bars=4, ch=C, arp=[m], bass="long"), dict(bars=8, ch=C, arp=[m, g], bass="o.....o...o.....", drums=k, hit=.75, lead=[(low(COMET, -12), "flute", .085, 12)]), dict(bars=8, ch=Bm2, arp=[m, g], bass="o..o..o...o..o..", air=.030, drums=k, lead=[(UNDER, "glass", .10, 12)]), dict(bars=8, ch=C, arp=[g], bass="long", air=.036, lead=[(UNDER, "horn", .042, 0)], drums=dict(tick="..-...-...-..-..")), dict(bars=8, ch=C, arp=[m, g], bass="o..o..o...o..o..", drums=k | dict(open="..............o."), lead=[(COMET, "flute", .080, 0), (COMET, "glass", .05, 12)], turn=.6)], "vast", swing=.18, lufs=-16.5)
def abyss():      # a drowned cathedral: voices, slow drums
    C = [(47, 54, 59, 62, 66), (43, 50, 58, 62, 67), (40, 52, 55, 59, 66), (42, 54, 58, 61, 64)]; b = dict(drum="x.....-.x.......", tick="......-.....-..."); o = ("0...2...4...3...", glassy, .050)
    return song("abyss", 84, [dict(bars=4, ch=C, air=.050, bass="long"), dict(bars=8, ch=C, air=.044, arp=[o], bass="long", drums=b, hit=.7, lead=[(UNDER, "horn", .055, -12)]), dict(bars=8, ch=C, air=.050, strings=.022, arp=[o, ("0.3.2.4.0.3.2.5.", keys, .055)], bass="x.....x.....x...", drums=dict(drum="x..x..x...x.x...", drum2="....x.......x..x", shake="..-...-...-...-."), lead=[(COMET, "flute", .075, 0)]), dict(bars=8, ch=Bm2, air=.055, bass="long", arp=[o], lead=[(UNDER, "glass", .10, 0)]), dict(bars=8, ch=C, air=.052, strings=.028, arp=[("0.3.2.4.0.3.2.5.", keys, .055)], bass="x..x..x...x.x...", drums=dict(drum="x..x..x...x.x...", drum2="....x.......x..x", kick="x.......x.......", hat="..-...-...-...-."), lead=[(COMET, "horn", .058, -12), (UNDER, "lead", .040, 12)], turn=1.)], "cave", lufs=-16.5, drums_at=-3.)
def vein():      # iron and pressure: a heavy walk with a ringing hammer
    k = dict(kick="x...x...x...x...", snare="....x.......x...", tick="x..x..x.x..x..x.", tick2="..x...x...x..x..", hat="..o...o...o...o."); C = [(47, 54, 59, 62, 66), (47, 55, 59, 62, 67), (45, 57, 61, 64, 69), (43, 55, 58, 62, 66)]; p = ("0.0.3.0.2.0.4.3.", pluck, .055, 0)
    return song("vein", 108, [dict(bars=4, ch=C, arp=[p], drums=dict(tick="x..x..x.x..x..x.")), dict(bars=8, ch=C, arp=[p], bass="x.x...x.x.x...x.", drums=k, hit=.8, lead=[(UNDER, "horn", .060, 0)]), dict(bars=8, ch=C, arp=[p, ("..4...5...4...7.", glassy, .036)], bass="x.x.x.x.x.x.x.xx", drums=k, lead=[(DRIVE2, "lead", .078, -12)], strings=.024, turn=1.), dict(bars=8, ch=Bm2, air=.040, arp=[("0...2...4...3...", glassy, .05)], bass="long", drums=dict(tick="x.....x.....x...", tick2="...x.....x......"), lead=[(COMET, "keys", .12, 0)]), dict(bars=12, ch=C, arp=[p], bass="x.x.x.x.x.x.x.xx", drums=k | dict(drum="..............xx"), strings=.026, lead=[(DRIVE2, "lead", .080, 0), (low(DRIVE2), "horn", .035, 0)], turn=1.)], "cave", tone=172.)
def ember():      # the heart wakes: fast, dark, all brass and drums
    k = dict(kick="x..x..x.x..x..x.", snare="....x.......x..-", hat="x-x-x-x-x-x-x-x-", drum="x.....x...x.....", drum2="...x.....x...x.."); C = [(47, 54, 59, 62, 66), (43, 55, 59, 62, 67), (40, 52, 59, 64, 67), (42, 54, 58, 61, 66)]; p = ("0202420252024202", pluck, .052, 0)
    return song("ember", 148, [dict(bars=8, ch=C, arp=[p], bass="x..x..x.x..x..x.", drums=dict(drum="x..x..x.x..x..x.", drum2="......x.......xx")), dict(bars=8, ch=C, arp=[p], bass="x..x..x.x..x..x.", strings=.030, drums=k, lead=[(COMET, "horn", .070, -12)], turn=1.), dict(bars=8, ch=C, arp=[p], bass="xxxxxxxxxxxxxxxx", strings=.030, drums=k, lead=[(DRIVE2, "lead", .085, 0)]), dict(bars=8, ch=Bm2, air=.050, bass="long", drums=dict(drum="x.......x.......", tick="..-..-..-..-..-."), lead=[(UNDER, "flute", .08, 0)]), dict(bars=8, ch=C, arp=[p], bass="x..x..x.x..x..x.", air=.036, drums=k, lead=[(COMET, "horn", .064, -12), (COMET, "lead", .070, 0)], turn=1.2), dict(bars=12, ch=C, arp=[p], bass="xxxxxxxxxxxxxxxx", strings=.034, drums=k | dict(open="..o...o...o...o."), lead=[(DRIVE2, "lead", .088, 0), (low(DRIVE2), "horn", .045, 0)])], lufs=-14.5, drums_at=-.5, low_at=-5.)
def sun():      # a workshop at rest, clocks ticking
    t = dict(tick="x...-...x...-...", tick2="..-...-...-...-."); g = ("0.2.3.2.4.2.3.2.", keys, .060)
    return song("sun", 84, [dict(bars=8, ch=Dm, arp=[g], bass="long", drums=t, hit=.6), dict(bars=8, ch=Dm, arp=[g], bass="long", drums=t, hit=.6, lead=[(MACHINE, "glass", .080, 12)]), dict(bars=8, ch=Dm2, air=.034, arp=[("0...4...2...5...", glassy, .045)], bass="long", drums=t, hit=.5, lead=[(SOAR, "flute", .066, 0)]), dict(bars=8, ch=Dm, strings=.020, arp=[g], bass="long", drums=t | dict(kick="x.......-......."), hit=.7, lead=[(MACHINE, "keys", .12, 0)])], "vast", lufs=-18., drums_at=-8., low_at=-8., shine=-15.)
def brass():      # setting off again: a proud march with swing
    k = dict(kick="x.....x.x.......", snare="....x..-....x.--", hat="x.-ox.-ox.-ox.-o", tick="x..-..x..-..x.-."); g = ("0.2.4.2.0.3.4.2.", pluck, .054); b = "x..x..o.x..x..o."; f = dict(fill=dict(snare="x.x.x.xxxxxxxxxx"))
    return song("brass", 116, [dict(bars=4, ch=Dm, arp=[g], drums=dict(tick="x..-..x..-..x.-.")), dict(bars=8, ch=Dm, arp=[g], bass="o.....o.o.....o.", drums=k, hit=.75, lead=[(MACHINE, "keys", .14, 0)]), dict(bars=8, ch=Dm, arp=[g], bass=b, strings=.026, drums=k, lead=[(MACHINE, "horn", .068, 0)], turn=1.) | f, dict(bars=8, ch=Dm2, arp=[g], bass=b, air=.030, drums=k, lead=[(SOAR, "lead", .086, 0), (low(SOAR), "horn", .035, 0)]) | f, dict(bars=8, ch=Dm2, air=.036, arp=[("0...4...2...5...", glassy, .05)], bass="long", drums=dict(tick="x..-..x..-..x.-."), lead=[(SOAR, "glass", .09, 0)]), dict(bars=8, ch=Dm, arp=[g], bass=b, strings=.028, drums=k | dict(open="..............o."), lead=[(MACHINE, "lead", .082, 12), (MACHINE, "horn", .050, 0)], turn=1.) | f], swing=.14, tone=205.)
def solar():      # flat out: broken beats and long lines
    k = dict(kick="x.........x.....", snare="....x..-.-..x..-", hat="x.o.x.o.x.o.x.o.", ghost=".......x.x......", shake="-o-o-o-o-o-o-o-o"); q = ("0.4.2.5.3.4.2.7.", pluck, .046); f = dict(fill=dict(snare="....x..xx.xxxxxx")); b = "x.....x...x....."
    return song("wind", 168, [dict(bars=8, ch=Dm2, arp=[q], air=.030, drums=dict(shake="-o-o-o-o-o-o-o-o")), dict(bars=16, ch=Dm2, arp=[q], bass=b, drums=k, lead=[(SOAR, "lead", .080, 0)], turn=1.) | f, dict(bars=8, ch=Dm, arp=[q], bass="long", air=.040, drums=dict(hat="x...x...x...x..."), lead=[(SOAR, "keys", .13, 0)]), dict(bars=16, ch=Dm, arp=[q], bass=b, strings=.024, drums=k | dict(open="......o.......o."), lead=[(MACHINE, "lead", .080, 12), (MACHINE, "horn", .038, 0)], turn=1.) | f, dict(bars=16, ch=Dm2, arp=[q], bass=b, air=.036, drums=k, lead=[(SOAR, "lead", .084, 0), (low(SOAR), "horn", .040, 0)]) | f], lufs=-15.)
def loom():      # weaving: two patterns that cross, one running backwards
    a = ("0.2.4.5.7.5.4.2.", glassy, .046); z = ("7..5..4..2..0..2", keys, .062, 0); k = dict(kick="x.....-...x.....", tick="..x..x..x..x..x.", tick2="x...x...x...x...", clap="............-..."); C = [(46, 58, 62, 65, 69), (50, 57, 62, 65, 72), (43, 55, 58, 65, 70), (48, 55, 60, 64, 69)]
    return song("loom", 104, [dict(bars=4, ch=C, arp=[a]), dict(bars=8, ch=C, arp=[a, z], bass="long", drums=k, hit=.7, lead=[(SOAR, "flute", .072, 0)]), dict(bars=8, ch=Dm, arp=[z], bass="o.....o...o.....", air=.034, drums=k, lead=[(MACHINE, "glass", .10, 12)]), dict(bars=8, ch=C, arp=[a], air=.044, bass="long", lead=[(low(SOAR), "horn", .050, 0)]), dict(bars=8, ch=C, arp=[a, z], bass="x..x..x...x.....", strings=.024, drums=k | dict(snare="....x.......x...", hat="..o...o...o...o."), lead=[(SOAR, "lead", .078, 0), (low(MACHINE, 0), "flute", .030, 0)], turn=1.)], "vast", lufs=-16.)
def engine():      # exactly 120: every platform and hammer in the level keeps to it
    k = dict(kick="x...x...x...x...", clap="....x.......x...", hat="..x...x...x...x.", tick="x.xx.xx.x.xx.xx.", tick2="...x..x....x..x."); b = "..x...x...x...xx"; p = ("0030020400300250", pluck, .054, 0); f = dict(fill=dict(snare="........x.x.xxxx"))
    return song("engine", 120, [dict(bars=8, ch=Dm, arp=[p], pad=.03, drums=dict(kick="x...x...x...x...", tick="x.xx.xx.x.xx.xx.")), dict(bars=8, ch=Dm, arp=[p], bass=b, drums=k, lead=[(low(MACHINE), "horn", .050, 0)]) | f, dict(bars=8, ch=Dm, arp=[p, ("0242524202425242", pluck, .036)], bass=b, strings=.022, drums=k | dict(open="..o...o...o...o."), lead=[(MACHINE, "lead", .080, 12)], turn=1.) | f, dict(bars=8, ch=Dm2, arp=[("0...4...2...5...", glassy, .05)], air=.044, bass="long", drums=dict(kick="x...............", tick="x.xx.xx.x.xx.xx."), lead=[(SOAR, "keys", .13, 0)]), dict(bars=8, ch=Dm2, arp=[p], bass=b, air=.036, drums=k, lead=[(SOAR, "lead", .084, 0)], turn=1.) | f, dict(bars=8, ch=Dm, arp=[p], bass=b, strings=.026, drums=k | dict(open="..o...o...o...o.", drum="x.......x......."), lead=[(MACHINE, "lead", .078, 12), (MACHINE, "horn", .045, 0)]) | f], duck=.6, lufs=-15.)
def corona():      # the last fight: everything the machine has
    k = dict(kick="x.x...x.x.x...x.", snare="....x.......x.xx", hat="xoxoxoxoxoxoxoxo", drum="x..x..x...x.x...", drum2="..x..x....x..x.."); p = ("0202320242023202", pluck, .050, 0); b = "x.x.x.x.x.x.x.x."; C = [(50, 57, 62, 65, 69), (51, 58, 63, 67, 70), (46, 58, 62, 65, 70), (45, 57, 61, 64, 67)]
    return song("corona", 156, [dict(bars=8, ch=C, arp=[p], bass="x..x..x.x..x..x.", drums=dict(drum="x..x..x.x..x..x.", tick="x.x.x.x.x.x.x.x.")), dict(bars=8, ch=C, arp=[p], bass=b, strings=.032, drums=k, lead=[(MACHINE, "horn", .072, 0)], turn=1.), dict(bars=8, ch=Dm2, arp=[p], bass=b, air=.044, drums=k, lead=[(SOAR, "lead", .086, 0)]), dict(bars=8, ch=C, arp=[p], bass="xxxxxxxxxxxxxxxx", strings=.034, drums=k, lead=[(MACHINE, "lead", .082, 12), (low(MACHINE), "horn", .050, 0)]), dict(bars=8, ch=Dm2, air=.054, bass="long", drums=dict(drum="x.......x.......", tick="x.x.x.x.x.x.x.x."), lead=[(SOAR, "horn", .058, -12)]), dict(bars=16, ch=C, arp=[p], bass=b, strings=.034, air=.034, drums=k | dict(open="..o...o...o...o."), lead=[(MACHINE, "horn", .064, 0), (MACHINE, "lead", .074, 12)], turn=1.3)], lufs=-14.5, drums_at=-.5, low_at=-5.)
# the Grove's lullaby and the Brink's long question; the outro gathers all five worlds' tunes together
DREAM = [(0, 3, 76), (3, 1, 78), (4, 2, 80), (6, 2, 76), (8, 3, 73), (11, 1, 76), (12, 4, 75), (16, 3, 73), (19, 1, 75), (20, 2, 76), (22, 2, 80), (24, 3, 78), (27, 1, 76), (28, 4, 71)]
FROLIC = [(0, .5, 76), (.75, .5, 78), (1.5, .5, 80), (2.5, 1, 83), (4, .5, 81), (4.75, .5, 80), (5.5, .5, 78), (6.5, 1, 76), (8, .5, 73), (8.75, .5, 76), (9.5, .5, 80), (10.5, 1, 78), (12, .75, 75), (13, .75, 76), (14, 2, 71)]
QUESTION = [(0, 4, 67), (4, 3, 75), (7, 1, 74), (8, 4, 72), (12, 2, 70), (14, 2, 68), (16, 4, 67), (20, 3, 72), (23, 1, 74), (24, 3, 75), (27, 1, 79), (28, 4, 74)]
FALL = [(0, 1, 84), (1, .5, 82), (1.5, 1.5, 79), (3, 1, 75), (4, 1, 80), (5, .5, 79), (5.5, 1.5, 75), (7, 1, 72), (8, 1, 82), (9, .5, 80), (9.5, 1.5, 77), (11, 1, 74), (12, 1.5, 79), (13.5, .5, 77), (14, 2, 71)]
Em = [(40, 56, 59, 64, 68), (49, 56, 61, 64, 68), (45, 57, 61, 64, 71), (47, 54, 59, 63, 69)]; Em2 = [(49, 56, 61, 64, 68), (45, 57, 61, 64, 68), (40, 56, 59, 64, 71), (42, 54, 57, 61, 64)]
Cm = [(48, 55, 60, 63, 67), (44, 56, 60, 63, 67), (41, 53, 56, 60, 67), (43, 55, 59, 62, 65)]; Cm2 = [(44, 56, 60, 63, 70), (46, 58, 62, 65, 68), (51, 58, 63, 67, 70), (43, 55, 59, 62, 67)]
shift = lambda t, k: [(a, d, m + k) for a, d, m in t]

def grove():      # half asleep: a lullaby with rain dripping through it
    g = ("0..3..2..4..3..2", keys, .055); d = ("..5.....7...4...", glassy, .034)
    return song("grove", 72, [dict(bars=8, ch=Em, arp=[g], bass="long"), dict(bars=8, ch=Em, arp=[g, d], bass="long", lead=[(DREAM, "flute", .075, 0)], drums=dict(tick="......-.......-.", shake="-.......-......."), hit=.5), dict(bars=8, ch=Em2, air=.036, arp=[d], bass="long", lead=[(DREAM, "glass", .080, 0)]), dict(bars=8, ch=Em, strings=.020, arp=[g, d], bass="long", lead=[(DREAM, "keys", .11, 0), (low(DREAM), "bow", .030, 0)], drums=dict(kick="x.......-.......", shake="-..o-..o-..o-..o"), hit=.6)], "vast", lufs=-18.5, drums_at=-9., low_at=-8., shine=-15.)
def spore():      # everything bounces
    k = dict(kick="x...-.x...x.-...", clap="....x.......x...", shake="o.-.o.-.o.-.o.-.", tick="..x..x....x..x..", tick2="......-..-....-."); g = ("0.4.2.5.3.4.2.7.", keys, .066); b = "o..o..o...o.o..."; f = dict(fill=dict(drum="x..x..x.x.x.xxxx"))
    return song("spore", 118, [dict(bars=4, ch=Em, arp=[g]), dict(bars=8, ch=Em, arp=[g], bass=b, drums=k, hit=.75, lead=[(FROLIC, "glass", .11, 0)]), dict(bars=8, ch=Em, arp=[g, ("..7...5...4...5.", glassy, .036)], bass=b, drums=k, lead=[(FROLIC, "lead", .078, 0), (low(FROLIC), "flute", .040, 0)], turn=.8) | f, dict(bars=8, ch=Em2, air=.036, arp=[("0...3...2...5...", glassy, .05)], bass="long", lead=[(DREAM, "flute", .080, 0)], drums=dict(tick="..x..x....x..x..")), dict(bars=8, ch=Em, arp=[g], bass=b, strings=.024, drums=k | dict(open="..............o."), lead=[(DREAM, "lead", .070, 0), (FROLIC, "keys", .075, 12)], turn=1.) | f], swing=.16, tone=220., lufs=-16.)
def lantern():      # a small light in a great dark: mostly breath, and something walking
    C = [(49, 56, 61, 64, 68), (45, 56, 61, 64, 69), (42, 54, 57, 61, 68), (44, 56, 60, 63, 66)]; o = ("0.....4...3.....", glassy, .048)
    return song("lantern", 66, [dict(bars=4, ch=C, air=.040, bass="long"), dict(bars=8, ch=C, air=.030, arp=[o], bass="long", drums=dict(drum="x...........-...", tick="....-.....-....-"), hit=.6, lead=[(DREAM, "glass", .070, 0)]), dict(bars=8, ch=C, strings=.024, arp=[o, ("0..2....3..2....", keys, .045)], bass="long", drums=dict(drum="x.....-.x...-...", shake="..-...-...-...-."), hit=.7, lead=[(low(DREAM), "bow", .045, 0)]), dict(bars=8, ch=C, air=.046, arp=[o], bass="long", lead=[(DREAM, "flute", .062, -12)])], "cave", lufs=-18., drums_at=-5., shine=-14.)
def herd():      # hooves
    k = dict(drum="x.xx..x.x.xx..x.", drum2="...x..x....x.xx.", kick="x...x...x...x...", snare="....x..-....x.--", hat="x-xox-xox-xox-xo"); C = [(49, 56, 61, 64, 68), (47, 54, 59, 63, 66), (45, 57, 61, 64, 69), (47, 54, 59, 63, 69)]; b = "x.xx..x.x.xx..x."; f = dict(fill=dict(drum="xxxxxxxxxxxxxxxx", snare="x.x.x.xxxxxxxxxx")); p = ("0232023202320242", pluck, .046, 0)
    return song("herd", 144, [dict(bars=4, ch=C, drums=dict(drum="x.xx..x.x.xx..x.", drum2="...x..x....x.xx.")), dict(bars=8, ch=C, arp=[p], bass=b, drums=k, lead=[(shift(FROLIC, -12), "horn", .066, 0)]) | f, dict(bars=8, ch=Em2, arp=[p], bass=b, strings=.028, drums=k, lead=[(DREAM, "lead", .084, 0), (low(DREAM), "horn", .040, 0)], turn=1.) | f, dict(bars=8, ch=C, air=.044, bass="long", drums=dict(drum="x.xx..x.x.xx..x."), lead=[(DREAM, "horn", .055, -12)]), dict(bars=16, ch=C, arp=[p], bass=b, strings=.030, drums=k | dict(open="..o...o...o...o."), lead=[(FROLIC, "lead", .080, 0), (shift(FROLIC, -12), "horn", .050, 0)], turn=1.2) | f], lufs=-14.8, drums_at=-.5)
def root():      # the lullaby turned inside out
    k = dict(kick="x.....x.x..x....", snare="....x.......x..x", drum="x..x..x...x..x..", drum2="......x..x....xx", hat="x.x.x.x.x.x.x.x."); C = [(49, 56, 61, 64, 68), (50, 57, 62, 66, 69), (49, 56, 61, 64, 71), (44, 56, 60, 63, 66)]; p = ("0320232003202420", pluck, .050, 0); b = "x..x..x.x..x..x."
    return song("root", 136, [dict(bars=8, ch=C, air=.040, bass="long", drums=dict(drum="x.....x...x.....", tick="..x..x..x..x..x.")), dict(bars=8, ch=C, arp=[p], bass=b, drums=k, strings=.030, lead=[(low(DREAM), "horn", .070, 0)], turn=1.), dict(bars=8, ch=C, arp=[p], bass="xxxxxxxxxxxxxxxx", drums=k, lead=[(DREAM, "lead", .084, 0)]), dict(bars=8, ch=C, air=.054, bass="long", drums=dict(drum="x.......x...x..."), lead=[(DREAM, "glass", .10, 0)]), dict(bars=16, ch=C, arp=[p], bass=b, strings=.034, air=.030, drums=k | dict(open="..o...o...o...o."), lead=[(DREAM, "lead", .080, 0), (low(DREAM), "horn", .055, 0)], turn=1.2)], tone=168., lufs=-14.6, drums_at=-.5, low_at=-5.)
def brink():      # the edge of everything, and very quiet
    a = dict(ch=Cm, bass="long"); g = ("0.....3.....2...", glassy, .042)
    return song("brink", 60, [a | dict(bars=8, air=.032, arp=[g]), a | dict(bars=8, arp=[g], lead=[(QUESTION, "horn", .046, 0)], strings=.016), a | dict(bars=8, ch=Cm2, air=.044, arp=[g], lead=[(QUESTION, "glass", .085, 12)]), a | dict(bars=8, strings=.026, air=.030, arp=[g, ("0..2..3..4..3..2", keys, .040)], lead=[(QUESTION, "bow", .040, 0)], drums=dict(kick="x...............", tick="........-......."), hit=.5)], "vast", lufs=-18.5, drums_at=-8., low_at=-7., shine=-15.)
def echoes():      # every phrase answered by itself, a little late
    late = lambda t: [(a + 1.5, d, m - 12) for a, d, m in t if a + 1.5 + d <= 32]; k = dict(kick="x.....x...x.....", clap="....x.......x...", hat="..x...x...x..xx.", tick="x..x..x..x..x..x", tick2="...x..x..x..x..x"); g = ("0.3.....2.4.....", pluck, .060); h = ("...0.3.....2.4..", glassy, .034); b = "x.....x...x....."
    return song("echo", 128, [dict(bars=4, ch=Cm, arp=[g, h]), dict(bars=8, ch=Cm, arp=[g, h], bass=b, drums=k, hit=.8, lead=[(QUESTION, "keys", .13, 0), (late(QUESTION), "glass", .07, 12)]), dict(bars=8, ch=Cm2, arp=[g, h], bass=b, strings=.022, drums=k, lead=[(FALL, "lead", .076, 0), (late(FALL), "flute", .046, 0)], turn=1.), dict(bars=8, ch=Cm, air=.044, arp=[h], bass="long", lead=[(QUESTION, "flute", .070, 12)]), dict(bars=8, ch=Cm, arp=[g, h], bass=b, strings=.026, drums=k | dict(open="......o.......o."), lead=[(FALL, "lead", .080, 0), (late(FALL), "horn", .046, 0)], turn=1.)], "vast", lufs=-15.6)
def heavy():      # breathing: four bars light, four bars that weigh a ton
    up = dict(ch=Cm2, air=.050, arp=[("0.2.4.5.7.5.4.2.", glassy, .046)], bass="long", drums=dict(tick="..-...-...-...-.")); dn = dict(ch=Cm, bass="x.......x.x.....", strings=.034, drums=dict(kick="x.......x.......", drum="x.......x.x.....", snare="............x...", tick="x...x...x...x..."))
    return song("heavy", 96, [up | dict(bars=4), dn | dict(bars=4), up | dict(bars=4), dn | dict(bars=4), up | dict(bars=8, lead=[(QUESTION, "flute", .072, 12)]), dn | dict(bars=8, lead=[(QUESTION, "horn", .064, 0)], turn=1.2), up | dict(bars=8, lead=[(FALL, "glass", .080, 0)]), dn | dict(bars=8, lead=[(FALL, "lead", .074, -12), (low(FALL), "horn", .045, 0)], turn=1.2)], "vast", lufs=-15.8, low_at=-5.)
def maw():      # it is behind you
    k = dict(kick="x..x..x.x..x.xx.", snare="....x.......x.xx", hat="xxoxxxoxxxoxxxox", drum="x..x..x...x.x...", drum2="..x..x..x..x..xx"); C = [(48, 55, 60, 63, 67), (49, 56, 61, 65, 68), (44, 56, 60, 63, 68), (43, 55, 59, 62, 65)]; p = ("0302030203020402", pluck, .050, 0); b = "xxx.xxx.xxx.xxxx"; f = dict(fill=dict(snare="xxxxxxxxxxxxxxxx"))
    return song("maw", 164, [dict(bars=4, ch=C, bass=b, drums=dict(drum="x..x..x...x.x...")), dict(bars=8, ch=C, arp=[p], bass=b, drums=k, strings=.030, lead=[(QUESTION, "horn", .072, 0)], turn=1.) | f, dict(bars=8, ch=C, arp=[p], bass=b, drums=k, air=.034, lead=[(FALL, "lead", .086, 0)]) | f, dict(bars=8, ch=Cm2, air=.056, bass="long", drums=dict(drum="x.......x.......", hat="x...x...x...x..."), lead=[(QUESTION, "horn", .058, -12)]), dict(bars=8, ch=C, arp=[p], bass="xxxxxxxxxxxxxxxx", drums=k, strings=.034, lead=[(MACHINE and shift(MACHINE, -2), "lead", .076, 12), (shift(DREAM, -4), "horn", .045, -12)]) | f, dict(bars=16, ch=C, arp=[p], bass=b, strings=.034, air=.034, drums=k | dict(open="..o...o...o...o."), lead=[(QUESTION, "lead", .080, 12), (low(FALL), "horn", .050, 0)], turn=1.4) | f], lufs=-14.3, drums_at=-.3, low_at=-5.)
def outro():      # going home, past everything: each world's tune in turn, all of them in one key
    M = [(50, 57, 62, 66, 69), (47, 59, 62, 66, 69), (43, 55, 59, 62, 69), (45, 57, 61, 64, 69)]; M2 = [(43, 55, 59, 62, 66), (45, 57, 61, 64, 69), (47, 59, 62, 66, 69), (43, 55, 59, 62, 71)]; k = dict(kick="x.....x.x.......", snare="....x.......x...", hat="x-o-x-o-x-o-x-o-", shake="-.o.-.o.-.o.-.o."); g = ("0.2.4.2.5.4.3.2.", keys, .060); b = "x.....x.x...x..."
    sun = [(a, d, {0: 62, 1: 62}.get(m, m) + (1 if m % 12 in (5, 0) else 0)) for a, d, m in MACHINE]      # the machine's tune, turned to the major
    return song("outro", 92, [dict(bars=8, ch=M, air=.030, arp=[g], bass="long"), dict(bars=8, ch=M, arp=[g], bass="long", lead=[(shift(DREAM, -2), "flute", .078, 0)]), dict(bars=8, ch=M2, arp=[g], strings=.024, bass="o.....o...o.....", drums=k, hit=.7, lead=[(COMET, "keys", .12, 0), (UNDER, "horn", .036, 0)]), dict(bars=8, ch=M, arp=[g], strings=.026, bass=b, drums=k, lead=[(sun, "horn", .056, 0), (sun, "lead", .064, 12)], turn=1.), dict(bars=8, ch=M2, air=.052, arp=[("0...2...4...5...", glassy, .05)], bass="long", lead=[(shift(DREAM, -2), "glass", .09, 0)]), dict(bars=16, ch=M, arp=[g], strings=.034, air=.036, bass=b, drums=k | dict(open="..............o.", drum="x.......x...x..."), lead=[(COMET, "lead", .080, 0), (shift(DREAM, -2), "horn", .046, -12)], turn=1.3), dict(bars=8, ch=M, air=.046, arp=[g], bass="long", lead=[(shift(DREAM, -2), "keys", .12, 0)])], "vast", lufs=-15.4)
ALL = dict(hub=hub, dawn=dawn, gold=gold, hollow=hollow, aurora=aurora, storm=storm,
           comet=comet, frost=frost, reef=reef, abyss=abyss, vein=vein, ember=ember, sun=sun, brass=brass, wind=solar, loom=loom, engine=engine, corona=corona,
           grove=grove, spore=spore, lantern=lantern, herd=herd, root=root, brink=brink, echo=echoes, heavy=heavy, maw=maw, outro=outro)
def run(n): return ALL[n]()
if __name__ == "__main__":
    with ProcessPoolExecutor(6) as ex:
        for r in ex.map(run, sys.argv[1:] or list(ALL)): print(r)
