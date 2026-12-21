"""Composes and renders the Gale Isles soundtrack to audio/*.wav (dev tool)."""
import numpy as np, wave, os

SR = 32000
OUT = os.path.join(os.path.dirname(__file__), "..", "audio")


def mtof(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


def env(n, a, d, s, r, length):
    t = np.arange(n) / SR
    e = np.ones(n) * s
    e[t < a] = t[t < a] / max(a, 1e-4)
    m = (t >= a) & (t < a + d)
    e[m] = 1 - (1 - s) * (t[m] - a) / max(d, 1e-4)
    rel = t >= length
    e[rel] = s * np.exp(-(t[rel] - length) / max(r, 1e-4))
    return e


def voice(kind, f, length, vel=1.0):
    tail = 0.6
    n = int((length + tail) * SR)
    t = np.arange(n) / SR
    if kind == "flute":
        vib = 1 + 0.004 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t / 0.3, 0, 1)
        ph = 2 * np.pi * f * np.cumsum(vib) / SR
        y = np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph)
        y += np.random.uniform(-1, 1, n) * 0.02
        y *= env(n, 0.03, 0.1, 0.8, 0.12, length)
    elif kind == "pluck":
        y = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(4 * np.pi * f * t) + 0.2 * np.sin(6 * np.pi * f * t)
        y *= np.exp(-t * 4.0) * env(n, 0.004, 0.05, 1.0, 0.08, length)
    elif kind == "pad":
        y = sum(np.sin(2 * np.pi * f * k * t + k) / (k * k) for k in (1, 2, 3, 4)) * 0.8
        y *= env(n, 0.35, 0.3, 0.7, 0.4, length)
    elif kind == "square":
        y = np.sign(np.sin(2 * np.pi * f * t)) * 0.5 + np.sin(2 * np.pi * f * t) * 0.5
        y *= env(n, 0.005, 0.08, 0.5, 0.05, length)
    elif kind == "bass":
        y = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(4 * np.pi * f * t)
        y *= env(n, 0.005, 0.12, 0.6, 0.06, length)
    elif kind == "kick":
        fr = 50 + 90 * np.exp(-t * 30)
        y = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t * 9)
    elif kind == "snare":
        y = np.random.uniform(-1, 1, n) * np.exp(-t * 18) * 0.7 + np.sin(2 * np.pi * 190 * t) * np.exp(-t * 25) * 0.4
    elif kind == "hat":
        y = np.diff(np.random.uniform(-1, 1, n + 1)) * np.exp(-t * 60) * 0.5
    else:
        raise ValueError(kind)
    return y * vel


def render(events, total):
    n = int(total * SR)
    out = np.zeros(n + SR * 2)
    for start, kind, f, length, vel in events:
        y = voice(kind, f, length, vel)
        i = int(start * SR)
        out[i:i + len(y)] += y
    # Wrap the tail back to the start so the loop is seamless.
    loop = out[:n].copy()
    loop[:len(out) - n] += out[n:]
    return loop


def write(name, y):
    y = y / max(np.max(np.abs(y)), 1e-6) * 0.85
    data = (y * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print(name, len(y) / SR, "s")


def sea_theme():
    e8 = 0.19
    bars = [
        ("D", [(66, 2), (69, 1), (74, 2), (73, 1)]), ("G", [(71, 3), (67, 2), (69, 1)]),
        ("D", [(66, 2), (69, 1), (74, 2), (76, 1)]), ("A", [(73, 4), (71, 1), (69, 1)]),
        ("D", [(66, 2), (69, 1), (74, 2), (73, 1)]), ("G", [(71, 2), (74, 1), (76, 2), (78, 1)]),
        ("A", [(76, 2), (73, 1), (69, 2), (71, 1)]), ("D", [(74, 6)]),
        ("Bm", [(71, 2), (74, 1), (78, 3)]), ("G", [(79, 2), (78, 1), (76, 3)]),
        ("D", [(74, 2), (76, 1), (78, 2), (74, 1)]), ("A", [(76, 3), (73, 3)]),
        ("Bm", [(71, 2), (74, 1), (78, 3)]), ("G", [(79, 2), (81, 1), (79, 2), (78, 1)]),
        ("A", [(76, 2), (78, 1), (76, 2), (73, 1)]), ("D", [(74, 4), (-1, 2)]),
    ]
    roots = {"D": 38, "G": 43, "A": 45, "Bm": 47}
    chords = {"D": (62, 66, 69), "G": (62, 67, 71), "A": (61, 64, 69), "Bm": (62, 66, 71)}
    ev = []
    for b, (ch, notes) in enumerate(bars * 2):
        t0 = b * 6 * e8
        second = b >= len(bars)
        pos = 0
        for m, ln in notes:
            if m > 0:
                ev.append((t0 + pos * e8, "flute" if not second else "pluck", mtof(m + (0 if not second else 0)), ln * e8 * 0.95, 0.32 if not second else 0.3))
                if second:
                    ev.append((t0 + pos * e8, "flute", mtof(m - 12), ln * e8 * 0.9, 0.12))
            pos += ln
        r = roots[ch]
        ev.append((t0, "bass", mtof(r), 2.5 * e8, 0.45))
        ev.append((t0 + 3 * e8, "bass", mtof(r + 7), 2.5 * e8, 0.35))
        for m in chords[ch]:
            ev.append((t0, "pad", mtof(m - 12), 6 * e8, 0.07))
        for k in range(6):
            ev.append((t0 + k * e8, "hat", 0, 0.05, 0.12 if k % 3 else 0.22))
        if second:
            ev.append((t0, "kick", 0, 0.2, 0.25))
            ev.append((t0 + 3 * e8, "kick", 0, 0.2, 0.18))
    return render(ev, len(bars) * 2 * 6 * e8)


def boss_theme():
    e8 = 0.2
    bars = [
        ("Dm", [(74, 1), (-1, 1), (74, 1), (77, 1), (76, 2), (74, 2)]),
        ("Dm", [(72, 1), (-1, 1), (72, 1), (74, 1), (69, 4)]),
        ("Bb", [(70, 2), (74, 2), (77, 2), (74, 2)]),
        ("C", [(72, 2), (76, 2), (79, 2), (76, 2)]),
        ("Dm", [(74, 1), (-1, 1), (74, 1), (77, 1), (81, 2), (79, 2)]),
        ("Dm", [(77, 1), (76, 1), (74, 2), (72, 2), (74, 2)]),
        ("Bb", [(70, 2), (74, 2), (77, 3), (-1, 1)]),
        ("A", [(73, 2), (76, 2), (73, 2), (69, 2)]),
    ]
    roots = {"Dm": 38, "Bb": 34, "C": 36, "A": 33}
    chords = {"Dm": (62, 65, 69), "Bb": (62, 65, 70), "C": (60, 64, 67), "A": (61, 64, 69)}
    ev = []
    for b, (ch, notes) in enumerate(bars):
        t0 = b * 8 * e8
        pos = 0
        for m, ln in notes:
            if m > 0:
                ev.append((t0 + pos * e8, "square", mtof(m), ln * e8 * 0.7, 0.22))
                ev.append((t0 + pos * e8, "pluck", mtof(m - 12), ln * e8 * 0.7, 0.15))
            pos += ln
        r = roots[ch]
        for k in range(8):
            ev.append((t0 + k * e8, "bass", mtof(r + (12 if k % 2 else 0)), e8 * 0.8, 0.4))
            ev.append((t0 + k * e8, "hat", 0, 0.05, 0.15))
        for k in (0, 3, 4):
            ev.append((t0 + k * e8, "kick", 0, 0.2, 0.55))
        for k in (2, 6):
            ev.append((t0 + k * e8, "snare", 0, 0.2, 0.4))
        for m in chords[ch]:
            ev.append((t0, "pad", mtof(m - 12), 8 * e8, 0.08))
    return render(ev, len(bars) * 8 * e8)


def cave_theme():
    e8 = 0.32
    prog = [("Am", 45, (57, 60, 64)), ("F", 41, (57, 60, 65)), ("Dm", 38, (57, 62, 65)), ("E", 40, (56, 59, 64)),
            ("Am", 45, (57, 60, 64)), ("C", 36, (55, 60, 64)), ("Dm", 38, (57, 62, 65)), ("E", 40, (56, 59, 64))]
    melody = [[(76, 3), (74, 1), (72, 4)], [(-1, 2), (72, 1), (74, 1), (76, 4)], [(77, 3), (76, 1), (74, 4)], [(71, 6), (-1, 2)],
              [(76, 3), (79, 1), (81, 4)], [(79, 2), (76, 2), (72, 4)], [(74, 3), (72, 1), (71, 2), (69, 2)], [(68, 6), (-1, 2)]]
    ev = []
    for b, (name, root, chord) in enumerate(prog):
        t0 = b * 8 * e8
        ev.append((t0, "bass", mtof(root - 12), 7 * e8, 0.35))
        for m in chord:
            ev.append((t0, "pad", mtof(m - 12), 8 * e8, 0.09))
        arp = [chord[0], chord[1], chord[2], chord[1] + 12, chord[2], chord[1], chord[0] + 12, chord[1]]
        for k, m in enumerate(arp):
            ev.append((t0 + k * e8, "pluck", mtof(m), e8 * 0.9, 0.12))
        pos = 0
        for m, ln in melody[b]:
            if m > 0:
                ev.append((t0 + pos * e8, "flute", mtof(m), ln * e8 * 0.9, 0.2))
                # Soft echo, like a voice in a cave.
                ev.append((t0 + pos * e8 + 3 * e8, "flute", mtof(m), ln * e8 * 0.6, 0.07))
            pos += ln
        ev.append((t0, "kick", 0, 0.2, 0.12))
    return render(ev, len(prog) * 8 * e8)


def sky_theme():
    # Bright and airy: D major with a lifted (lydian) E chord, harp arpeggios.
    e8 = 0.27
    prog = [("D", 38, (62, 66, 69)), ("E/D", 38, (64, 68, 71)), ("Bm", 35, (62, 66, 71)), ("G", 43, (62, 67, 71)),
            ("D", 38, (62, 66, 69)), ("E/D", 38, (64, 68, 71)), ("G", 43, (62, 67, 71)), ("A", 45, (61, 64, 69))]
    melody = [[(78, 3), (81, 1), (78, 2), (76, 2)], [(80, 4), (76, 2), (-1, 2)], [(74, 2), (76, 2), (78, 2), (81, 2)], [(79, 6), (-1, 2)],
              [(78, 3), (81, 1), (85, 2), (83, 2)], [(80, 4), (83, 2), (85, 2)], [(86, 3), (83, 1), (79, 2), (78, 2)], [(76, 6), (-1, 2)]]
    ev = []
    for b, (name, root, chord) in enumerate(prog):
        t0 = b * 8 * e8
        ev.append((t0, "bass", mtof(root - 12), 4 * e8, 0.22))
        ev.append((t0 + 4 * e8, "bass", mtof(root - 5), 4 * e8, 0.16))
        for m in chord:
            ev.append((t0, "pad", mtof(m), 8 * e8, 0.07))
        up = [chord[0], chord[1], chord[2], chord[0] + 12, chord[1] + 12, chord[2] + 12, chord[1] + 12, chord[0] + 12]
        for k, m in enumerate(up):
            ev.append((t0 + k * e8, "pluck", mtof(m), e8 * 1.6, 0.1))
        pos = 0
        for m, ln in melody[b]:
            if m > 0:
                ev.append((t0 + pos * e8, "flute", mtof(m), ln * e8 * 0.92, 0.19))
                ev.append((t0 + pos * e8 + 2 * e8, "flute", mtof(m + 12), ln * e8 * 0.5, 0.04))
            pos += ln
    return render(ev, len(prog) * 8 * e8)


np.random.seed(7)
write("sea_theme.wav", sea_theme())
write("boss_theme.wav", boss_theme())
write("cave_theme.wav", cave_theme())
write("sky_theme.wav", sky_theme())
