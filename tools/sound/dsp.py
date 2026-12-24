"""Building blocks for the game's sound: oscillators, causal filters, noise shaping, struck objects,
stereo rooms and mastering. Everything is 48 kHz stereo, made from scratch with numpy."""
import numpy as np, os, subprocess, tempfile, wave
SR = 48000
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "art")
hz = lambda m: 440.0 * 2.0 ** ((m - 69) / 12.0)
T = lambda n: np.arange(n) / SR
S = lambda secs: int(round(secs * SR))

def smooth(n):
    """The nearest length that Fourier transforms like (a few thousandths of a second either way)."""
    ok = [2**a * 3**b * 5**c * 7**d for a in range(5, 24) for b in range(6) for c in range(5) for d in range(3) if .99 * n < 2**a * 3**b * 5**c * 7**d < 1.01 * n]; return min(ok, key=lambda k: abs(k - n))
# ---- shapes
def fade(n, a=.003, r=.01):
    e = np.ones(n); A, R = min(S(a), n), min(S(r), n)
    if A: e[:A] = np.sin(np.linspace(0, np.pi / 2, A)) ** 2
    if R: e[n-R:] *= np.cos(np.linspace(0, np.pi / 2, R)) ** 2
    return e
def adsr(n, a, d, s, r):
    t = T(n); e = np.where(t < a, t / max(a, 1e-5), s + (1 - s) * np.exp(-(t - a) / max(d, 1e-5) * 3)); return e * fade(n, 0, r)
def curve(n, pts):
    """Smooth line through (time 0..1, value) points."""
    x, y = zip(*pts); return np.interp(np.linspace(0, 1, n), x, y)
def drift(n, rng, period, lo=0., hi=1., loop=True):
    """A slow random wander that joins up with itself."""
    k = max(int(n / SR / period), 2); ph = rng.uniform(0, 2*np.pi, k); am = rng.uniform(.4, 1, k); t = np.arange(n) / n
    y = sum(am[i] * np.sin(2*np.pi*(i+1)*t + ph[i]) for i in range(k)); y = (y - y.min()) / (y.max() - y.min() + 1e-9)
    return lo + (hi - lo) * y

# ---- oscillators
def phase(f, n): return np.cumsum(np.broadcast_to(np.asarray(f, float), (n,))) / SR
def sine(f, n, ph=0.): return np.sin(2*np.pi*phase(f, n) + ph)
def saw(f, n, p0=0.):
    dt = np.broadcast_to(np.asarray(f, float), (n,)) / SR; p = (p0 + np.cumsum(dt)) % 1.0; v = 2*p - 1
    a = p < dt; x = p[a] / dt[a]; v[a] -= x + x - x*x - 1
    b = p > 1 - dt; x = (p[b] - 1) / dt[b]; v[b] -= x*x + x + x + 1
    return v
def supersaw(f, n, rng, voices=7, spread=.011, width=.9):
    out = np.zeros((2, n))
    for i in range(voices):
        k = (i / (voices - 1) - .5) * 2 if voices > 1 else 0; w = 1 - .35 * abs(k)
        out += pan(saw(np.asarray(f) * (1 + spread * k * (.8 + .4 * rng.random())), n, rng.random()) * w, k * width * (1 if i % 2 else -1))
    return out / voices ** .5
def noise(n, rng, ch=2): return rng.standard_normal((ch, n)) if ch > 1 else rng.standard_normal(n)

# ---- filters: real two-pole responses, so attacks stay sharp
def _fft(x, H, wrap=False):
    n = x.shape[-1]; m = n if wrap else int(2 ** np.ceil(np.log2(n + SR // 4)))
    f = np.fft.rfftfreq(m, 1 / SR); return np.fft.irfft(np.fft.rfft(x, m) * H(f), m)[..., :n]
def lp(x, fc, q=.707, poles=2, wrap=False): return _fft(x, lambda f: (1 / (1 - (f/fc)**2 + 1j*f/(fc*q))) ** (poles // 2), wrap)
def hp(x, fc, q=.707, poles=2, wrap=False): return _fft(x, lambda f: (-(f/fc)**2 / (1 - (f/fc)**2 + 1j*f/(fc*q))) ** (poles // 2), wrap)
def bp(x, fc, q=2., wrap=False): return _fft(x, lambda f: (1j*f/(fc*q)) / (1 - (f/fc)**2 + 1j*f/(fc*q)), wrap)
def shelf(x, fc, db, high=True, wrap=False):
    g = 10 ** (db / 20); return _fft(x, (lambda f: (1 + g*1j*f/fc) / (1 + 1j*f/fc)) if high else (lambda f: (g + 1j*f/fc) / (1 + 1j*f/fc)), wrap)
def bell_eq(x, fc, db, q=1., wrap=False):
    a = 10 ** (db / 40); return _fft(x, lambda f: (1 - (f/fc)**2 + 1j*f*a/(fc*q)) / (1 - (f/fc)**2 + 1j*f/(fc*q*a)), wrap)
def moving(x, fc, kind="lp", q=.8, bank=9):
    """A filter whose cutoff follows a curve: slides across a bank of fixed ones."""
    fc = np.clip(np.broadcast_to(fc, (x.shape[-1],)), 30, 19000); lo, hi = np.log(fc.min()), np.log(fc.max()) + 1e-6
    k = np.exp(np.linspace(lo, hi, bank)); at = (np.log(fc) - lo) / (hi - lo) * (bank - 1); out = 0
    for i, c in enumerate(k):
        w = np.clip(1 - np.abs(at - i), 0, 1)
        if w.any(): out = out + dict(lp=lp, hp=hp, bp=bp)[kind](x, c, q) * w
    return out

# ---- struck and rung things
def modes(n, freqs, amps, decays, rng, spread=.8, hit=.0005):
    """Glass, metal, stone: many ringing partials, each with its own place in the stereo picture."""
    out = np.zeros((2, n)); t = T(n)
    for f, a, d in zip(freqs, amps, decays):
        if f > 19000: continue
        k = rng.uniform(-spread, spread); w = 2*np.pi*f*t + rng.uniform(0, 6.28)
        both = np.stack([np.sin(w), np.sin(w * (1 + rng.uniform(-.0006, .0006)) + rng.uniform(0, .5))]) * a * np.exp(-t / d)
        out += both * np.array([np.cos((k+1)*np.pi/4), np.sin((k+1)*np.pi/4)])[:, None]
    return out * fade(n, hit, .02)
GLASS = [1, 2.32, 4.25, 6.63, 9.38, 12.2]; BAR = [1, 2.756, 5.404, 8.933, 13.34]; BOWL = [1, 2.71, 5.18, 8.16, 11.7, 15.4]; PLATE = [1, 1.48, 2.09, 2.64, 3.31, 3.97, 4.88, 5.70, 6.66, 7.9]
def ring(f, secs, rng, kind=GLASS, bright=.5, decay=.6, spread=.8):
    n = S(secs); k = np.arange(len(kind)); return modes(n, [f*r*(1+rng.uniform(-.002, .002)) for r in kind], bright ** k, decay / (1 + k * .75), rng, spread)
def boom(secs, f0, f1, drop=.08, decay=.35, drive=1.6):
    n = S(secs); t = T(n); f = f1 + (f0 - f1) * np.exp(-t / drop); x = np.tanh(drive * sine(f, n) * np.exp(-t / decay)) / np.tanh(drive); return np.stack([x, x]) * fade(n, .001, .03)
def whoosh(secs, rng, f, amp, q=1.1, kind="bp", air=.25):
    """Moving air. f and amp are (time, value) points."""
    n = S(secs); x = noise(n, rng); mid = noise(n, rng, 1); x = .62 * x + .62 * mid
    fc = np.exp(curve(n, [(a, np.log(b)) for a, b in f])); y = moving(x, fc, kind, q) * (3.2 if kind == "bp" else 1); y += air * hp(x, 6000) * .25
    return y * curve(n, amp) * fade(n, .002, .02)
def crackle(secs, rng, rate, lo, hi, decay=.004, env=None):
    n = S(secs); out = np.zeros((2, n + S(decay * 10) + 64)); k = rng.poisson(rate * secs)
    for _ in range(k):
        at = rng.random(); g = rng.random() ** 2.2 * (np.interp(at, *zip(*env)) if env else 1); m = int(rng.uniform(.5, 2) * decay * SR * 5) + 32
        x = bp_small(rng, np.exp(rng.uniform(np.log(lo), np.log(hi))), m, decay); i = int(at * n); out[:, i:i+m] += pan(x, rng.uniform(-.9, .9)) * g
    return out[:, :n]
def bp_small(rng, f, m, decay): t = T(m); return np.sin(2*np.pi*f*t + rng.random()*6) * np.exp(-t / decay) * (.6 + .4 * rng.standard_normal(m))

# ---- space
def pan(x, k):
    k = np.asarray(k, float); return np.stack([np.cos((k+1)*np.pi/4) * x, np.sin((k+1)*np.pi/4) * x])
def wide(x, amount=1.3):
    m, s = (x[0] + x[1]) / 2, (x[0] - x[1]) / 2 * amount; return np.stack([m + s, m - s])
_rooms = {}
def room(kind):
    """Impulse responses: (seconds of tail for lows, mids, highs), first gap, brightness."""
    if kind in _rooms: return _rooms[kind]
    lo, mi, hi, gap, seed = dict(small=(.35, .30, .18, .004, 1), open=(.9, .8, .35, .018, 2), hall=(2.6, 2.3, 1.1, .024, 3), cave=(4.6, 3.8, 1.5, .040, 4), plate=(1.5, 1.6, 1.2, .006, 5), vast=(7., 5.5, 2.4, .05, 6))[kind]
    rng = np.random.default_rng(seed); n = S(max(lo, mi) * 1.15); t = T(n); w = noise(n, rng); f = np.fft.rfftfreq(n, 1/SR); W = np.fft.rfft(w); out = 0; edges = [0, 250, 700, 2000, 5000, 9000, 24000]
    for i in range(6):
        band = np.fft.irfft(W * ((f >= edges[i]) & (f < edges[i+1])), n); d = np.interp(i, [0, 2, 5], [lo, mi, hi]); out = out + band * np.exp(-6.91 * t / d) * [1, 1, .9, .7, .45, .2][i]
    out *= np.minimum(1, t / .012 + .15); er = np.zeros((2, n))
    for _ in range(14): er[rng.integers(2), S(gap * .3 + rng.random() ** 1.4 * .07)] += rng.choice([-1, 1]) * rng.uniform(.3, 1)
    out = out / np.sqrt((out ** 2).sum()) * 1.41 + er * .16; out = np.concatenate([np.zeros((2, S(gap))), out], 1); _rooms[kind] = out; return out
def verb(x, kind="hall", wet=.3, wrap=False, dry=1.):
    ir = room(kind); n = x.shape[-1]
    if wrap:
        ir = ir[:, :n]; return dry * x + wet * np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(ir, n), n)
    m = n + ir.shape[-1]; m2 = int(2 ** np.ceil(np.log2(m))); y = np.fft.irfft(np.fft.rfft(x, m2) * np.fft.rfft(ir, m2), m2)[:, :m] * wet; y[:, :n] += dry * x; return y
def echo(x, secs, back=.4, wet=.35, wrap=False, dark=3500):
    """Ping-pong delay."""
    d = S(secs); src = np.stack([x.mean(0), np.zeros(x.shape[-1])]); out = x.copy(); g = wet; cur = src
    for i in range(9):
        cur = lp(cur[::-1], dark, wrap=wrap); cur = np.roll(cur, d, 1)
        if not wrap: cur[:, :d] = 0
        out += cur * g; g *= back
        if g < .004: break
    return out

# ---- finishing
def drive(x, k): return np.tanh(x * k) / np.tanh(k)
def mix(*parts):
    """parts: (sound, start in seconds, gain)"""
    n = max(S(a) + x.shape[-1] for x, a, g in parts); out = np.zeros((2, n))
    for x, a, g in parts: out[:, S(a):S(a)+x.shape[-1]] += x * g
    return out
def loudness(x):
    """Integrated loudness, BS.1770."""
    def k(f):
        z = np.exp(-2j*np.pi*f/SR); a = (1.53512485958697 - 2.69169618940638*z + 1.19839281085285*z*z) / (1 - 1.69065929318241*z + .73248077421585*z*z)
        return a * (1 - 2*z + z*z) / (1 - 1.99004745483398*z + .99007225036621*z*z)
    y = _fft(x, k); b, h = S(.4), S(.1)
    if y.shape[-1] < b: return -.691 + 10*np.log10((y**2).mean(1).sum() + 1e-12)
    c = np.cumsum(np.pad((y**2).sum(0), (1, 0))); p = (c[b::h] - c[:-b:h][:len(c[b::h])]) / b; l = -.691 + 10*np.log10(p + 1e-12)
    p = p[l > -70]; 
    if not len(p): return -99.
    g = -.691 + 10*np.log10(p.mean()) - 10; p = p[-.691 + 10*np.log10(p + 1e-12) > g]; return -.691 + 10*np.log10(p.mean())
def _slide_max(e, w):
    for s in (1 << np.arange(int(np.ceil(np.log2(w))))): e = np.maximum(e, np.roll(e, -s))
    return e
def limit_curve(x, ceil=.89, look=.004, wrap=False):
    """How far to turn down, moment by moment, so nothing goes over the ceiling."""
    pad_ = SR // 2; y = np.concatenate([x[:, -pad_:], x, x[:, :pad_]], 1) if wrap else np.pad(x, ((0, 0), (pad_, pad_)))
    up = np.maximum(np.abs(y).max(0), np.abs((y + np.roll(y, 1, 1)) / 2).max(0)); w = S(look); e = np.maximum(_slide_max(up, w), ceil); e = np.roll(_slide_max(e, S(.03)), S(.03)); g = ceil / e
    k = np.hanning(w * 2 + 1); k /= k.sum(); m = int(2 ** np.ceil(np.log2(len(g) + len(k)))); return np.fft.irfft(np.fft.rfft(g, m) * np.fft.rfft(k, m), m)[w:w+len(g)][pad_:-pad_]
def limit(x, ceil=.89, look=.004, wrap=False): return np.clip(x * limit_curve(x, ceil, look, wrap), -ceil, ceil)
def glue(x, thresh=-18., ratio=2., attack=.02, wrap=True):
    """Gentle bus compression on a smoothed level."""
    p = (x ** 2).mean(0); n = len(p); k = np.exp(-T(S(.25)) / attack / 3); k /= k.sum(); e = np.fft.irfft(np.fft.rfft(p, n if wrap else 2*n) * np.fft.rfft(k, n if wrap else 2*n), n if wrap else 2*n)[:n]
    db = 10 * np.log10(np.maximum(e, 1e-9)); over = np.maximum(db - thresh, 0); return x * 10 ** (-over * (1 - 1 / ratio) / 20)
def master(x, lufs, wrap=False, ceil=.89):
    for _ in range(3): x = limit(x * 10 ** ((lufs - loudness(x)) / 20), ceil, wrap=wrap)
    return x
def trim(x, db=-62):
    a = np.abs(x).max(0); k = np.nonzero(a > a.max() * 10 ** (db / 20))[0]; n = min(k[-1] + S(.02), x.shape[-1]); return x[:, :n] * fade(n, 0, .03)
def save(x, path, q=6):
    path = os.path.join(ROOT, path); os.makedirs(os.path.dirname(path), exist_ok=True); d = np.random.default_rng(0).uniform(-.5, .5, x.shape)
    with tempfile.NamedTemporaryFile(suffix=".wav") as f:
        with wave.open(f, "wb") as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x.T * 32766 + d.T).round().clip(-32768, 32767).astype("<i2").tobytes())
        f.flush(); subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", f.name, "-c:a", "libvorbis", "-q:a", str(q), "-map_metadata", "-1", path], check=True)
def bands(x):
    X = np.abs(np.fft.rfft(x.mean(0))) ** 2; f = np.fft.rfftfreq(x.shape[-1], 1/SR); tot = X.sum(); return [10*np.log10(X[(f >= a) & (f < z)].sum() / tot + 1e-9) for a, z in ((20, 120), (120, 500), (500, 2000), (2000, 6000), (6000, 20000))]
def balance(x):
    """Heavy sounds still need an edge to be heard on small speakers: ease the rumble, lift the detail."""
    for _ in range(2):
        b = bands(x)
        if b[0] > -3.5: x = shelf(x, 130, -3.5, high=False)
        if b[3] < -11: x = shelf(x, 1500, min(-11 - b[3], 7) * .9)
    return x
def report(name, x):
    c = np.corrcoef(x)[0, 1]; b = bands(x)
    return f"{name:14s} {x.shape[-1]/SR:6.2f}s {loudness(x):6.1f} LUFS peak {20*np.log10(np.abs(x).max()+1e-9):5.1f} same-in-both-ears {c:5.2f}  low..high " + " ".join(f"{v:5.0f}" for v in b)
