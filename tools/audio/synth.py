"""Tested building blocks for the offline renderer. numpy only."""
import numpy as np
SR = 44100
rng = np.random.default_rng(7)

def hz(m): return 440.0 * 2 ** ((m - 69) / 12)

class Loop:
    """A circular stereo buffer: notes and tails that run past the end wrap to the start, so it loops with no seam."""
    def __init__(s, bars, bpm, beats=4):
        s.beat = 60 / bpm
        s.n = int(round(bars * beats * s.beat * SR))
        s.buf = np.zeros((s.n, 2))
    def add(s, x, beat, gain=1.0, pan=0.0):
        i = int(round(beat * s.beat * SR))
        a = (pan + 1) * np.pi / 4
        st = x[:, None] * [np.cos(a), np.sin(a)] if x.ndim == 1 else x
        idx = (i + np.arange(len(st))) % s.n
        np.add.at(s.buf, idx, st * gain)

def fft_eq(x, resp):
    """Circular filter: resp(f) returns the gain at each frequency. Keeps loops seamless."""
    n = len(x); f = np.fft.rfftfreq(n, 1 / SR)
    g = resp(np.maximum(f, 1e-3))
    return np.fft.irfft(np.fft.rfft(x, axis=0) * (g[:, None] if x.ndim > 1 else g), n, axis=0)
def lp(fc, order=2): return lambda f: 1 / np.sqrt(1 + (f / fc) ** (2 * order))
def hp(fc, order=2): return lambda f: 1 / np.sqrt(1 + (fc / f) ** (2 * order))
def bell(fc, q, db): return lambda f: 10 ** (db / 20 * np.exp(-(np.log2(f / fc) * q) ** 2))

def adsr(n, a, d, s, r):
    t = np.arange(n) / SR; L = n / SR
    e = np.minimum(t / max(a, 1e-4), 1.0) * (s + (1 - s) * np.exp(-np.maximum(t - a, 0) / max(d, 1e-4)))
    return e * np.clip((L - t) / max(r, 1e-4), 0, 1)

def pluck(f, dur, bright=0.5, damp=0.996, pos=0.13):
    """Karplus-Strong, one numpy block per period, then resampled to exact pitch."""
    N = int(SR / f); n = int(dur * SR * 1.02) + N
    b = rng.uniform(-1, 1, N)
    b = fft_eq(b, lp(800 + 9000 * bright, 1)); b -= np.roll(b, int(N * pos)); b /= np.abs(b).max() + 1e-9
    y = np.zeros(n + N); y[:N] = b
    for k in range(1, len(y) // N):
        p = y[(k - 1) * N:k * N]
        y[k * N:(k + 1) * N] = damp * (0.5 + 0.5 * bright) * p + damp * (0.5 - 0.5 * bright) * np.roll(p, 1)
    true = SR / (N + (0.5 - 0.5 * bright))
    m = int(dur * SR); y = np.interp(np.arange(m) * f / true, np.arange(len(y)), y)
    return y * np.clip((m - np.arange(m)) / (0.02 * SR), 0, 1)

def fm(f, dur, ratio=1.0, index=2.0, idec=0.4, adec=1.2, attack=0.002, fb=0.0):
    t = np.arange(int(dur * SR)) / SR
    mod = np.sin(2 * np.pi * f * ratio * t) * index * np.exp(-t / idec)
    return np.sin(2 * np.pi * f * t + mod) * np.exp(-t / adec) * np.minimum(t / attack, 1) * np.clip((dur - t) / 0.02, 0, 1)
def bell_note(f, dur=3.0): return 0.7 * fm(f, dur, 3.5, 1.4, 0.5, dur / 3) + 0.3 * fm(f * 2.0, dur, 1.41, 0.8, 0.2, dur / 5)
def epiano(f, dur, vel=0.7): return 0.8 * fm(f, dur, 1.0, 1.1 * vel, 0.6, 1.1) + 0.25 * fm(f, dur, 14.0, 0.9 * vel, 0.05, 0.25)

def saws(f, dur, voices=7, cents=12, fc=1800, reso=0.0, a=0.6, r=0.8, stereo=True):
    """Detuned saw stack built from harmonics (alias free), filter drawn straight onto the harmonic amplitudes."""
    n = int(dur * SR); t = np.arange(n) / SR; out = np.zeros((n, 2))
    for v in range(voices):
        fv = f * 2 ** ((v - (voices - 1) / 2) * 2 / max(voices - 1, 1) * cents / 1200)
        pan = (v / max(voices - 1, 1) * 2 - 1) if stereo else 0
        K = max(1, min(int(16000 / fv), int(fc * 5 / fv)))
        k = np.arange(1, K + 1); amp = lp(fc, 2)(k * fv) / k
        amp *= 1 + reso * np.exp(-((k * fv - fc) / (0.2 * fc)) ** 2)
        s = np.zeros(n); ph = rng.uniform(0, 2 * np.pi, K)
        for kk, aa, pp in zip(k, amp, ph): 
            if aa > 1e-4: s += aa * np.sin(2 * np.pi * kk * fv * t + pp)
        g = (pan * 0.8 + 1) * np.pi / 4
        out += s[:, None] * [np.cos(g), np.sin(g)]
    return out / voices * adsr(n, a, 1.0, 0.85, r)[:, None]

def brass(f, dur, vel=0.8, a=0.06, players=3):
    """Brightness follows loudness: each harmonic rises later and steeper than the one below it."""
    n = int(dur * SR); t = np.arange(n) / SR
    e = adsr(n, a, 0.25, 0.75, 0.12) * vel; out = np.zeros(n)
    for p in range(players):
        c = rng.uniform(-6, 6); scoop = -35 * np.exp(-t / 0.035); vib = 6 * np.sin(2 * np.pi * 5.1 * t + p) * np.clip((t - 0.3) / 0.4, 0, 1)
        ph = 2 * np.pi * np.cumsum(f * 2 ** ((c + scoop + vib) / 1200)) / SR
        for k in range(1, min(18, int(12000 / f)) + 1):
            out += np.sin(k * ph + k * p) * e ** (1 + 0.22 * k) / k ** 0.7
    return out / players * 0.6

def flute(f, dur, vel=0.7):
    n = int(dur * SR); t = np.arange(n) / SR; e = adsr(n, 0.05, 0.4, 0.8, 0.09)
    vib = 0.0045 * np.sin(2 * np.pi * 5.3 * t) * np.clip((t - 0.25) / 0.35, 0, 1)
    ph = 2 * np.pi * np.cumsum(f * (1 + vib)) / SR
    tone = np.sin(ph) + 0.28 * vel * np.sin(2 * ph) + 0.12 * vel * np.sin(3 * ph)
    br = rng.normal(0, 1, n); br = fft_eq(br, lambda q: np.exp(-(np.log2(q / (f * 2)) * 1.6) ** 2)); br /= np.abs(br).max()
    chiff = np.exp(-t / 0.03) * 0.5 + 0.10
    return (tone * (1 + 1.5 * vib / 0.0045 * 0.06) + br * chiff) * e * vel * 0.6

def modal(freqs, amps, decs, dur, click=0.0):
    t = np.arange(int(dur * SR)) / SR
    y = sum(a * np.sin(2 * np.pi * f * t + 1.3 * i) * np.exp(-t / d) for i, (f, a, d) in enumerate(zip(freqs, amps, decs)))
    if click: y += rng.normal(0, 1, len(t)) * np.exp(-t / 0.002) * click
    return y * np.minimum(t / 0.0008, 1)
def anvil(f=540): return modal([f * r for r in (1, 2.76, 5.40, 8.93, 1.51, 3.9)], [1, .7, .45, .25, .4, .3], [.5, .35, .2, .1, .4, .25], 1.4, .4)
def kick(f0=48, f1=190, drop=.028, dec=.28, drive=1.8):
    t = np.arange(int(.6 * SR)) / SR; ph = 2 * np.pi * np.cumsum(f0 + (f1 - f0) * np.exp(-t / drop)) / SR
    y = np.sin(ph) * np.exp(-t / dec) + fft_eq(rng.normal(0, 1, len(t)), hp(2500)) * np.exp(-t / .004) * .25
    return np.tanh(y * drive) / np.tanh(drive)
def snare(f=185, dec=.16):
    t = np.arange(int(.45 * SR)) / SR
    nz = fft_eq(rng.normal(0, 1, len(t)), lambda q: hp(900)(q) * lp(9000)(q)) * np.exp(-t / dec) * .55
    return np.tanh((np.sin(2 * np.pi * f * t) + .6 * np.sin(2 * np.pi * f * 1.62 * t)) * np.exp(-t / .07) * .7 + nz)
def taiko(f=72): return np.tanh(1.4 * modal([f, f * 1.59, f * 2.14, f * 2.65], [1, .5, .3, .2], [.5, .25, .18, .12], 1.2, .25))
def hat(dec=.035):
    t = np.arange(int(.2 * SR)) / SR; return fft_eq(rng.normal(0, 1, len(t)), hp(7500, 3)) * np.exp(-t / dec) * .5

def impulse(t60=2.2, bright=6000, pre=.018, size=1.0):
    """Synthetic stereo room: a few early taps, then noise whose highs die faster than its lows."""
    n = int((t60 * 1.1 + pre) * SR); t = np.arange(n) / SR; ir = np.zeros((n, 2))
    edges = [0, 250, 1000, 3000, 7000, 20000]
    for lo, hi in zip(edges[:-1], edges[1:]):
        rt = t60 * (1.15 if hi <= 250 else 1.0 if hi <= 1000 else .8 if hi <= 3000 else .5 if hi <= 7000 else .28)
        g = lp(bright, 1)((lo + hi) / 2)
        for c in (0, 1): ir[:, c] += fft_eq(rng.normal(0, 1, n), lambda f: ((f >= lo) & (f < hi)).astype(float)) * np.exp(-6.91 * t / rt) * g
    ir *= np.clip((t - pre) / .01, 0, 1)[:, None]
    for d in (.011, .017, .023, .031, .042): ir[int((d * size) * SR), int(rng.integers(2))] += 6 * rng.uniform(.4, 1)
    return ir / np.sqrt((ir ** 2).sum(0)).max()
def reverb(x, ir, wet=.25, lowcut=180):
    """Circular convolution over the whole loop."""
    n = len(x); h = np.zeros((n, 2)); m = np.arange(len(ir)) % n; np.add.at(h, m, ir)
    w = np.fft.irfft(np.fft.rfft(x, axis=0) * np.fft.rfft(h, axis=0), n, axis=0)
    return x + fft_eq(w, hp(lowcut)) * wet
def tape(x, drive=1.3, wow_cents=3, cycles=9):
    """Soft saturation plus a slow pitch drift with a whole number of cycles per loop."""
    n = len(x); i = np.arange(n); w = 2 * np.pi * cycles / n
    d = (2 ** (wow_cents / 1200) - 1) / w
    src = (i + d * np.sin(w * i)) % n; a = src.astype(int); fr = (src - a)[:, None]
    y = x[a] * (1 - fr) + x[(a + 1) % n] * fr
    return np.tanh(y * drive) / drive
def lufs(x):
    """BS.1770 K-weighted loudness (ungated), measured with FFT filters."""
    k = lambda f: hp(38, 2)(f) * 10 ** (4.0 / 20 * (1 / (1 + (1500 / f) ** 4)))
    y = fft_eq(x, k); return -0.691 + 10 * np.log10((y ** 2).mean(0).sum())
def master(x, target=-18.0, ceil=.89):
    x = x * 10 ** ((target - lufs(x)) / 20)
    pk = np.abs(x).max(1); k = int(.004 * SR)
    g = np.minimum(1, ceil / np.maximum(pk, 1e-9))
    g = np.min([np.roll(g, s) for s in range(-k, k + 1, 8)], 0)
    ker = np.hanning(2 * k + 1); ker /= ker.sum()
    G = np.fft.irfft(np.fft.rfft(g) * np.fft.rfft(np.roll(np.pad(ker, (0, len(g) - len(ker))), -k)), len(g))
    return np.clip(x * G[:, None], -ceil, ceil)

# ---- one-shot effects: call several times for round-robin variations, every call differs ----
def noise(dur, lo, hi): return fft_eq(rng.normal(0, 1, int(round(dur * SR))), lambda f: hp(lo)(f) * lp(hi)(f))
def sweep(f_from, f_to, dur, curve=6.0):
    """Correct glide: integrate the frequency (the old code used sin(f(t)*t), which glides twice as far and folds)."""
    t = np.arange(int(round(dur * SR))) / SR
    return 2 * np.pi * np.cumsum(f_to + (f_from - f_to) * np.exp(-t * curve / dur)) / SR, t
def norm(y, pk=.9): return y / (np.abs(y).max() + 1e-9) * pk
def mix(*parts):
    """mix((signal, gain, start seconds), ...)"""
    n = max(int(s * SR) + len(y) for y, g, s in parts); o = np.zeros(n)
    for y, g, s in parts: i = int(s * SR); o[i:i + len(y)] += y * g
    return o
def fx_blaster():
    r = rng.uniform(.94, 1.06); ph, t = sweep(1900 * r, 240 * r, .20, 5)
    body = np.tanh(2.2 * (np.sin(ph) + .5 * np.sin(1.007 * ph))) * np.exp(-t / .055)
    return norm(mix((body, .6, 0), (kick(70 * r, 320, .012, .06)[:6000], .55, 0), (noise(.02, 2500, 9000) * np.exp(-np.arange(882) / 170), .35, 0),
                    (noise(.25, 500, 3500) * np.exp(-np.arange(11025) / 3000), .25, .01)))
def fx_explosion(size=1.0):
    d = 1.8 * size; t = np.arange(int(round(d * SR))) / SR; ph, _ = sweep(150 / size, 36, d, 14)
    y = mix((np.sin(ph) * np.exp(-t / (.32 * size)), .34, 0), (norm(noise(d, 140, 2200), 1) * np.exp(-t / (.30 * size)), 1.1, 0),
            (norm(noise(.4, 1200, 9000), 1) * np.exp(-np.arange(17640) / 2600), .8, 0))
    y = np.tanh(1.7 * y)
    for _ in range(int(22 * size)):
        g = norm(noise(.03, 1200, 8000), 1) * np.exp(-np.arange(1323) / 180); i = int((.10 + rng.exponential(.25 * size)) * SR)
        if i + 1323 < len(y): y[i:i + 1323] += g * rng.uniform(.05, .25)
    return norm(y * np.clip((d - t) / .1, 0, 1))
def fx_step(kind="grass"):
    lo, hi, dec, thud, grit = {"grass": (300, 3500, .045, .5, 2), "dirt": (150, 2200, .04, .7, 2), "stone": (500, 5000, .018, .6, 1), "metal": (400, 6000, .03, .5, 1),
        "sand": (700, 6000, .075, .25, 3), "snow": (900, 5000, .09, .3, 5), "wood": (150, 1600, .03, .9, 1), "glass": (1500, 9000, .03, .3, 1), "water": (300, 4000, .12, .3, 4)}[kind]
    parts = [(modal([rng.uniform(70, 95), rng.uniform(140, 190)], [1, .4], [.035, .02], .15), thud * .28, 0)]
    for g in range(grit): parts.append((norm(noise(.25, lo, hi), 1) * np.exp(-np.arange(11025) / (dec * SR)), .6 / grit ** .5, g * rng.uniform(.008, .022)))
    if kind == "metal": parts.append((modal([310, 742, 1290], [.5, .3, .2], [.09, .06, .04], .3), .35, 0))
    if kind == "glass": parts.append((bell_note(rng.uniform(1800, 2300), .5), .18, 0))
    return norm(mix(*parts))
