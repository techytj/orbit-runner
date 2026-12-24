#!/usr/bin/env python3
"""Compose and render the game's music into art/music (all original, made from scratch with numpy)."""
import numpy as np, subprocess, os, sys, wave
from concurrent.futures import ProcessPoolExecutor
SR = 44100; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "music")
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
def env(n, a, d, s, r):
    e = np.full(n, s, float); A, D, R = (int(x * SR) for x in (a, d, r)); A = min(A, n); e[:A] = np.linspace(0, 1, A)
    k = min(D, n - A); e[A:A+k] = np.linspace(1, s, D)[:k] if D else s; R = min(R, n); e[-R:] *= np.linspace(1, 0, R); return e
def saw(f, n, det=0.): t = np.arange(n) / SR; out = 0; K = max(int(9000 / f), 1); K = min(K, 24); return sum(np.sin(2*np.pi*f*(1+det)*k*t + k) / k for k in range(1, K + 1)) * .55
def low(x, cut):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(X / (1 + (f / cut) ** 4) ** .5, len(x))
def pad(m, n, rng): f = hz(m); x = sum(saw(f, n, d) for d in (-.004, .0, .0045)) / 3; return low(x, 1500) * env(n, .5, .4, .8, .7)
def strings(m, n, rng): t = np.arange(n) / SR; x = saw(hz(m) * 1, n, .002) + saw(hz(m), n, -.003); return low(x * (1 + .12 * np.sin(2*np.pi*5.3*t)), 2600) * env(n, .12, .2, .8, .25) * .5
def pluck(m, n, rng): t = np.arange(n) / SR; f = hz(m); return (np.sin(2*np.pi*f*t + 1.6*np.exp(-t*9)*np.sin(2*np.pi*f*3*t)) + .3*np.sin(4*np.pi*f*t)*np.exp(-t*5)) * np.exp(-t * 4.2) * env(n, .003, 0, 1, .03)
def bell(m, n, rng): t = np.arange(n) / SR; f = hz(m); return sum(a*np.sin(2*np.pi*f*r*t)*np.exp(-t*d) for r, a, d in ((1, 1, 2.2), (2.76, .45, 3.5), (5.4, .2, 6))) * env(n, .002, 0, 1, .05) * .7
def lead(m, n, rng): t = np.arange(n) / SR; f = hz(m); v = 2*np.pi*f*t + .10*np.sin(2*np.pi*5.5*t)*np.minimum(t*3, 1); return low(np.tanh(1.5*(np.sin(v) + .5*np.sin(2*v) + .3*np.sin(3*v))), 4200) * env(n, .015, .1, .75, .08) * .7
def bass(m, n, rng): t = np.arange(n) / SR; f = hz(m); return low(np.tanh(2.2*saw(f, n)) + .8*np.sin(2*np.pi*f*t), 700) * env(n, .006, .15, .7, .04)
def kick(n): t = np.arange(n) / SR; return np.sin(2*np.pi*(48*t + 26*(1-np.exp(-t*32))/6)) * np.exp(-t*7.5) * 1.25
def snare(n, rng): t = np.arange(n) / SR; w = rng.standard_normal(n); return (w - low(w, 1200)) * np.exp(-t*15) * .55 + np.sin(2*np.pi*185*t) * np.exp(-t*22) * .5
def hat(n, rng, d=60): t = np.arange(n) / SR; w = rng.standard_normal(n); return (w - low(w, 7000)) * np.exp(-t * d) * .4
def tom(n, f): t = np.arange(n) / SR; return np.sin(2*np.pi*(f*t + f*.05*(1-np.exp(-t*20)))) * np.exp(-t*6)
MIN, MAJ = [0, 3, 7, 10], [0, 4, 7, 11]
S = {  # tempo, key, chords (semitones from key, minor?), bars, feel
 "hub":     dict(bpm=84,  key=57, ch=[(0,0),(-3,1),(5,0),(-5,0)], bars=16, drums=0, lead="bell",  arp=8,  seed=3),
 "dawn":    dict(bpm=112, key=62, ch=[(0,0),(7,0),(-3,1),(5,0)], bars=32, drums=1, lead="lead",  arp=16, seed=11),
 "gold":    dict(bpm=144, key=64, ch=[(0,1),(-4,0),(3,0),(-2,0)], bars=40, drums=3, lead="lead",  arp=16, seed=21),
 "hollow":  dict(bpm=92,  key=57, ch=[(0,1),(5,1),(-4,0),(-5,1)], bars=24, drums=.5, lead="bell",  arp=8,  seed=33),
 "aurora":  dict(bpm=120, key=61, ch=[(0,1),(-4,0),(-9,0),(-2,0)], bars=32, drums=2, lead="pluck", arp=16, seed=47),
 "storm":   dict(bpm=150, key=50, ch=[(0,1),(1,0),(0,1),(-4,0)], bars=40, drums=3, lead="strings", arp=16, seed=52),
}
def tune(rng, scale, bars):
    """A two-bar idea, repeated and answered, so it is something to hum."""
    def phrase():
        out, b, k = [], 0., int(rng.integers(2, 6))
        while b < 8:
            d = float(rng.choice([.5, .5, 1, 1, 1.5, 2])); d = min(d, 8 - b); k = int(np.clip(k + rng.choice([-2, -1, -1, 1, 1, 2, 3]), 0, 10))
            if rng.random() > .14: out.append((b, d, k))
            b += d
        return out
    A, B, C = phrase(), phrase(), phrase(); return [A, B, A, C]
def song(name):
    s = S[name]; rng = np.random.default_rng(s["seed"]); beat = 60 / s["bpm"]; bar = beat * 4; N = int(round(s["bars"] * bar * SR)); tail = SR * 4
    L = {k: np.zeros((2, N + tail)) for k in ("dry", "wet")}
    def put(x, t, g, p=0., wet=.3):
        i = int(t * SR); a = np.array([np.cos((p + 1) * np.pi / 4), np.sin((p + 1) * np.pi / 4)])[:, None] * x * g; e = min(i + len(x), N + tail)
        L["dry"][:, i:e] += a[:, :e-i]; L["wet"][:, i:e] += a[:, :e-i] * wet
    n = lambda b: int(b * beat * SR); minor = s["ch"][0][1]; scale = [0, 2, 3, 5, 7, 8, 10] if minor else [0, 2, 4, 5, 7, 9, 11]
    note = lambda k: s["key"] + 12 * (k // 7) + scale[k % 7]; T = tune(rng, scale, s["bars"]); inst = dict(bell=bell, lead=lead, pluck=pluck, strings=strings)[s["lead"]]
    for b in range(s["bars"]):
        t = b * bar; r, m = s["ch"][(b // (2 if s["drums"] < 1 else 1)) % 4]; q = b / s["bars"]; full = q >= .25; brk = .5 <= q < .625
        tones = [s["key"] + r + x for x in (MIN if m else MAJ)]
        for i, x in enumerate(tones): put(pad(x if x < 66 else x - 12, n(4.3), rng), t, .085, (i - 1.5) * .5, .6)
        steps = s["arp"]
        for i in range(steps):
            if rng.random() < (.55 if brk else .9): x = tones[[0, 2, 1, 3, 2, 1, 3, 2][i % 8]] + 12 * (1 + (i // 4) % 2); put(pluck(x, n(.9), rng), t + i * bar / steps, .075 + .035 * (i % 4 == 0), np.sin(i * 1.7) * .7, .45)
        root = tones[0] - 24; root += 12 if root < 30 else 0
        pat = [(0, 3.8)] if s["drums"] < 1 or brk else [(0, .9), (1.5, .45), (2, .9), (3, .45), (3.5, .45)] if s["drums"] < 3 else [(k * .5, .42) for k in range(8)]
        for o, d in pat: put(bass(root + (12 if o in (1.5, 3.5) and s["drums"] < 3 else 0), n(d), rng), t + o * beat, .24, 0, .05)
        if s["drums"] and not brk:
            for k in ([0, 2] if s["drums"] == 1 else [0] if s["drums"] < 1 else [0, 1, 2, 3]): put(kick(n(1)), t + k * beat, .55, 0, .04)
            if s["drums"] >= 1 and (full or s["drums"] > 1):
                for k in (1, 3): put(snare(n(1), rng), t + k * beat, .30, 0, .3)
                for k in range(8 if s["drums"] < 3 else 16): put(hat(n(.5), rng, 60 if k % 4 != 2 else 18), t + k * bar / (8 if s["drums"] < 3 else 16), .12 + .05 * (k % 2 == 0), .3, .1)
            if b % 4 == 3:
                for k in range(4): put(tom(n(1), 150 - k * 24), t + (3 + k * .25) * beat, .4, k * .4 - .6, .3)
        elif s["drums"] and brk and b % 2: put(tom(n(2), 70), t, .5, 0, .5)
        if full and b % 2 == 0:
            for o, d, k in T[(b // 2) % 4]:
                x = note(k); put(inst(x + (12 if s["lead"] != "strings" else 24), n(d * (.95 if s["lead"] in ("lead", "strings") else 2)), rng), t + o * beat, .20, .1, .5)
                if q >= .625: put(strings(note(k + 2) + 12, n(d * .95), rng), t + o * beat, .09, -.4, .6)
        if q >= .75 and b % 2 == 0: put(strings(tones[2] + 12, n(8), rng), t, .07, .5, .7)
    # hall reverb from shaped noise, then wrap the tail round so it loops without a seam
    ir_n = int(SR * 2.6); ti = np.arange(ir_n) / SR; mix = L["dry"].copy()
    for c in range(2):
        ir = low(rng.standard_normal(ir_n) * np.exp(-ti * 2.5), 5200); ir /= np.sqrt((ir ** 2).sum()); size = 1 << int(np.ceil(np.log2(N + tail + ir_n)))
        mix[c] += np.fft.irfft(np.fft.rfft(L["wet"][c], size) * np.fft.rfft(ir, size), size)[:N + tail] * .85
    out = mix[:, :N]; out[:, :tail] += mix[:, N:]
    out = np.tanh(out / np.percentile(np.abs(out), 99.6) * .85) * .89
    os.makedirs(OUT, exist_ok=True); wav = f"{OUT}/{name}.wav"
    with wave.open(wav, "wb") as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((out.T * 32000).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "5", f"{OUT}/{name}.ogg"], check=True); os.remove(wav)
    rms = 20 * np.log10(np.sqrt((out ** 2).mean())); return f"{name}: {N / SR:.1f} s, loudness {rms:.1f} dB, seam {abs(out[:, 0] - out[:, -1]).max():.3f}"
if __name__ == "__main__":
    with ProcessPoolExecutor(6) as ex:
        for r in ex.map(song, sys.argv[1:] or list(S)): print(r)
