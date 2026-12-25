"""Composes and renders the game's music to looping ogg files. Needs numpy and ffmpeg.
usage: python make_music.py <out_dir> [track ...]

Melodies are written in scale degrees, so the hero's theme (THEME) can return in any world's mode. In a melody: 1 to 7 are
degrees, ' is an octave up, , an octave down, r a rest, :n a length in beats (1 if missing), | only marks bars.
"""
import os
import subprocess
import sys
import wave
import numpy as np
from synth import *  # noqa: F401,F403
import synth

MODES = {"major": [0, 2, 4, 5, 7, 9, 11], "minor": [0, 2, 3, 5, 7, 8, 10], "dorian": [0, 2, 3, 5, 7, 9, 10], "lydian": [0, 2, 4, 6, 7, 9, 11],
         "mixo": [0, 2, 4, 5, 7, 9, 10], "phrygdom": [0, 1, 4, 5, 7, 8, 10], "harm": [0, 2, 3, 5, 7, 8, 11]}

# Leaps up, falls back, sets off again: a courier who keeps going
THEME = "1:1.5 2:.5 3 5 | 6:1.5 5:.5 3:2 | 4:1.5 3:.5 2 4 | 5:3 5,:1 | 1:1.5 2:.5 3 5 | 1':1.5 7:.5 6 5 | 4 6 5 2 | 1:3 r:1"
THEME_CH = [1, 6, 4, 5, 1, 4, 5, 1]


def parse(txt):
    out, t = [], 0.0
    for w in txt.replace("|", " ").split():
        n, _, d = w.partition(":")
        d = float(d or 1)
        if n != "r":
            out.append((t, d, int(n[0]) - 1 + 7 * n.count("'") - 7 * n.count(",")))
        t += d
    return out, t


class Song:
    size = 16           # how many bars a piece has unless it says; the worlds' own are made with 64 (see grow)

    def __init__(s, bpm, key, mode, chords, bars=None, room=2.0, wet=0.22):
        bars = bars or Song.size
        s.L = Loop(bars, bpm)
        s.drums = Loop(bars, bpm)
        s.tune = Loop(bars, bpm)
        s.log = []      # what was laid over the first sixteen bars, for grow() to lay again
        s.bpm, s.key, s.sc, s.bars, s.beat = bpm, key, MODES[mode], bars, 60 / bpm
        s.ch = [chords[i % len(chords)] for i in range(bars)]
        s.room, s.wet, s.cache = room, wet, {}

    def m(s, deg, octave=0):
        return s.key + 12 * octave + 12 * (deg // 7) + s.sc[deg % 7]

    def tones(s, bar):
        c = s.ch[bar % s.bars]
        return [c - 1, c + 1, c + 3]

    def play(s, inst, midi, beat, dur, gain, pan=0.0, loop=None):
        k = (inst.__name__, round(midi, 2), round(dur, 3))
        if k not in s.cache:
            s.cache[k] = inst(hz(midi), dur * s.beat)
        (loop or s.L).add(s.cache[k], beat % (s.bars * 4), gain, pan)

    def melody(s, txt, inst, bar, octave=0, gain=0.5, pan=0.0, echo=0.0, harmony=None):
        s.log.append(("melody", bar, txt, inst, octave, gain, pan, echo, harmony))
        notes, _ = parse(txt)
        for t, d, g in notes:
            s.play(inst, s.m(g, octave), bar * 4 + t, d * 0.96, gain, pan, s.tune)
            if harmony is not None:
                s.play(inst, s.m(g + harmony, octave), bar * 4 + t, d * 0.96, gain * 0.55, -pan, s.tune)
            if echo:
                for e in (1, 2):
                    s.play(inst, s.m(g, octave), bar * 4 + t + 0.75 * e, d * 0.7, gain * echo ** e, 0.6 if e % 2 else -0.6, s.tune)

    def pad(s, inst, bars, octave=0, gain=0.2):
        s.log.append(("pad", bars, inst, octave, gain))
        for b in bars:
            for i, g in enumerate(s.tones(b)):
                while s.m(g, octave) > s.key + 12 * octave + 9:
                    g -= 7
                s.play(inst, s.m(g, octave), b * 4, 4.0, gain, (i - 1) * 0.35)

    def arp(s, inst, bars, pattern, step, octave=0, gain=0.2, dur=None, spread=0.5):
        """pattern: indexes into the chord (0 1 2, 3 = root an octave up ...), None for a rest."""
        s.log.append(("arp", bars, inst, pattern, step, octave, gain, dur, spread))
        for b in bars:
            tn = s.tones(b)
            n = int(round(4 / step))
            for i in range(n):
                p = pattern[i % len(pattern)]
                if p is None:
                    continue
                acc = 1.0 if i % 4 == 0 else 0.78
                s.play(inst, s.m(tn[p % 3] + 7 * (p // 3), octave), b * 4 + i * step, dur or step * 1.6, gain * acc, spread * np.sin(i * 1.7))

    def bass(s, inst, bars, rhythm, octave=-2, gain=0.5):
        """rhythm: (beat, length, semitone-free chord step) triples; step 0 root, 2 fifth, 3 octave."""
        s.log.append(("bass", bars, inst, rhythm, octave, gain))
        for b in bars:
            tn = s.tones(b)
            for t, d, p in rhythm:
                s.play(inst, s.m(tn[p % 3] + 7 * (p // 3), octave), b * 4 + t, d, gain)

    def beat16(s, bars, **lanes):
        """kick="x...x..." etc., 16 steps a bar. Capital letters are accents."""
        s.log.append(("beat16", bars, lanes))
        for name, pat in lanes.items():
            fn, g, pan = KIT[name]
            for b in bars:
                p = pat[(b % (len(pat) // 16)) * 16:][:16]
                for i, c in enumerate(p):
                    if c != ".":
                        s.drums.add(fn(), b * 4 + i * 0.25, g * (1.25 if c.isupper() else 0.85) * rng.uniform(0.9, 1.06), pan)

    def fill(s, bar, fn, gain=0.4):
        for i in range(8):
            s.drums.add(fn(), bar * 4 + 2 + i * 0.25, gain * (0.4 + i * 0.09), (i % 2 - 0.5) * 0.6)

    def render(s, target=-18.0):
        x = reverb(s.L.buf + s.tune.buf, impulse(s.room, 5500), s.wet) + reverb(s.drums.buf, impulse(min(s.room, 1.2), 5000), s.wet * 0.5)
        x = balance(fft_eq(x, hp(34)))
        return master(tape(x, 1.15, 2), target)


def balance(x, most=0.46):
    """Trims the bottom and lifts the middle until the tune would still carry on small speakers."""
    for step in range(12):
        sp = (np.abs(np.fft.rfft(x.mean(1))) ** 2)
        f = np.fft.rfftfreq(len(x), 1 / SR)
        if sp[f < 150].sum() / sp.sum() <= most:
            break
        x = fft_eq(x, lambda q: 10 ** (-1.5 / 20 / (1 + (q / 170) ** 3)) * 10 ** (0.35 / 20 * np.exp(-(np.log2(q / 2200) * 0.7) ** 2)))
    return x


# ------------------------------------------------------------ instruments
def strings(f, d): return saws(f, d + 0.5, 5, 13, 1500, 0.0, 0.45, 0.7)
def fiddles(f, d): return saws(f, d + 0.12, 5, 10, 2100, 0.15, 0.07, 0.16) * 0.95
def warm(f, d): return saws(f, d + 0.6, 5, 9, 700, 0.0, 0.7, 0.9)
def glass(f, d): return saws(f, d + 0.5, 5, 16, 3200, 0.3, 0.5, 0.8) * 0.7
def saw_bass(f, d): return saws(f, d, 3, 8, 420, 0.8, 0.008, 0.05, False)[:, 0] * 1.5
def growl(f, d): return np.tanh(saws(f, d, 3, 14, 900, 1.2, 0.006, 0.05, False)[:, 0] * 2.6) * 0.75
def stab(f, d): return saws(f, d, 5, 12, 2600, 0.6, 0.006, 0.08) * 1.1
def round_bass(f, d): return (fm(f, d, 1.0, 0.9, 0.12, 0.9, 0.004) + 0.25 * fm(f * 2, d, 1.0, 0.5, 0.1, 0.3)) * 0.9
def guitar(f, d): return pluck(f, max(d, 0.7), 0.42, 0.996) * 1.5
def oud(f, d): return pluck(f, max(d, 0.5), 0.75, 0.992, 0.09) * 1.5
def harp(f, d): return pluck(f, max(d, 1.4), 0.3, 0.998, 0.3) * 1.4
def kalimba(f, d): return modal([f, f * 2.76, f * 5.4], [1, 0.22, 0.08], [0.5, 0.12, 0.05], 1.0, 0.03) * 0.8
def box(f, d): return bell_note(f, 1.8) * 0.8
def bells(f, d): return bell_note(f, 3.2)
def keys(f, d): return epiano(f, max(d, 0.5) + 0.25, 0.7)
def lead_flute(f, d): return flute(f, d + 0.06, 0.75)
def horns(f, d): return brass(f, d + 0.04, 0.8, 0.06, 3)
def big_horns(f, d): return brass(f, d + 0.04, 1.0, 0.03, 4) * 1.1
def whistle(f, d):
    n = int((d + 0.05) * SR); t = np.arange(n) / SR
    return np.sin(2 * np.pi * np.cumsum(f * (1 + 0.006 * np.sin(2 * np.pi * 5.6 * t) * np.clip((t - 0.15) / 0.3, 0, 1))) / SR) * adsr(n, 0.04, 0.3, 0.85, 0.08) * 0.55


def clap(): return norm(sum(np.pad(noise(0.12, 900, 6000) * np.exp(-np.arange(5292) / 900), (d, 900 - d)) for d in (0, 380, 800)), 0.8)
def shaker(): return norm(noise(0.07, 5200, 12000) * np.hanning(3087), 0.5)
def frame_drum(): return norm(modal([92, 148, 205], [1, 0.4, 0.2], [0.35, 0.16, 0.1], 0.7, 0.2), 0.9)
def tek(): return norm(modal([420, 910, 1500], [0.6, 0.5, 0.4], [0.05, 0.04, 0.03], 0.2, 0.5), 0.6)
def tick(): return norm(modal([1900, 3300], [1, 0.5], [0.018, 0.012], 0.08, 0.3), 0.6)
def tock(): return norm(modal([1150, 2300], [1, 0.5], [0.03, 0.018], 0.1, 0.25), 0.6)
def crash(): return norm(noise(2.4, 2500, 14000) * np.exp(-np.arange(int(round(2.4 * SR))) / (0.7 * SR)), 0.7)
def anv(): return anvil(rng.choice([520, 560])) * 0.5
def big_hit(): return norm(np.concatenate([taiko(58), np.zeros(1000)]) + 0.5 * np.concatenate([kick(40, 160, 0.04, 0.4), np.zeros(int(1.2 * SR) + 1000 - int(0.6 * SR))]), 1.0)


KIT = {"kick": (kick, 0.62, 0), "soft": (lambda: kick(46, 120, 0.03, 0.2, 1.2), 0.5, 0), "snare": (snare, 0.42, 0.05), "clap": (clap, 0.3, -0.05), "hat": (hat, 0.2, 0.3), "ohat": (lambda: hat(0.12), 0.17, 0.3), "shaker": (shaker, 0.2, -0.35),
       "taiko": (lambda: taiko(rng.choice([66, 72])), 0.6, 0), "tom": (lambda: taiko(108), 0.45, 0.35), "drum": (frame_drum, 0.6, -0.1), "tek": (tek, 0.3, 0.3), "anvil": (anv, 0.34, 0.4), "tick": (tick, 0.3, 0.45), "tock": (tock, 0.3, -0.45), "crash": (crash, 0.3, 0), "hit": (big_hit, 0.75, 0)}
ALL = range(16)


# ------------------------------------------------------------ the worlds
def explore():      # Verdance: curious, sunny, a spring in the step
    s = Song(108, 62, "major", THEME_CH, room=1.8)
    s.pad(warm, ALL, 0, 0.13)
    s.arp(kalimba, ALL, [0, 2, 3, 1, 2, 4, 3, 2], 0.5, 1, 0.24)
    s.bass(round_bass, ALL, [(0, 1.4, 0), (1.5, 0.5, 2), (2, 1.0, 3), (3, 1.0, 2)], -1, 0.42)
    s.beat16(ALL, soft="x.....x.x.......", shaker="x.xxx.xxx.xxx.xx", tek="....x.......x..x")
    s.melody(THEME, lead_flute, 0, 1, 0.42, 0.1, 0.22)
    s.melody("5':2 3' 2' | 1':3 6 | 4:1.5 5:.5 6 1' | 7:2 5:2 | 5':2 6' 5' | 4':1.5 3':.5 1':2 | 2' 1' 7 2' | 1':4", whistle, 8, 0, 0.3, -0.25, 0.3)
    s.melody(THEME, guitar, 8, 0, 0.3, 0.3)
    return s


def city():         # Port Halcyon: a busy harbour in the clouds, all swagger
    s = Song(114, 58, "mixo", [1, 1, 7, 4, 1, 1, 7, 5], room=1.4, wet=0.18)
    s.arp(keys, ALL, [None, 1, None, 2, 3, None, 1, 2], 0.5, 1, 0.26, 0.45)
    s.pad(warm, ALL, 0, 0.1)
    s.bass(saw_bass, ALL, [(0, 0.7, 0), (0.75, 0.4, 0), (1.5, 0.4, 3), (2.5, 0.4, 2), (3, 0.4, 0), (3.5, 0.4, 3)], -1, 0.42)
    s.beat16(ALL, kick="x...x...x...x...", clap="....x.......x...", hat="..x...x...x...x.", shaker="x.xxx.xxx.xxx.xx")
    s.melody("5 r:.5 5:.5 6 1' | 5:2 3 r | 7,:1.5 1:.5 2 4 | 3:3 r | 5 r:.5 5:.5 6 1' | 3':2 1' 6 | 7:1.5 6:.5 5 4 | 5:4", horns, 0, 0, 0.36, -0.15)
    s.melody(THEME, keys, 8, 1, 0.4, 0.1, 0.25, 2)
    s.arp(stab, range(8, 16), [None, None, None, 0, None, None, 1, None], 0.5, 0, 0.13, 0.25)
    return s


def ice():          # Tessaly: enormous, still, glittering
    s = Song(78, 60, "minor", [1, 6, 3, 7, 1, 6, 4, 5], room=4.2, wet=0.42)
    s.pad(glass, ALL, 0, 0.16)
    s.pad(warm, ALL, -1, 0.12)
    s.arp(box, ALL, [0, 2, 4, 3, 5, 4, 2, 3], 0.5, 1, 0.15)
    s.melody("5:3 1' | 3':2 2':2 | 5':3 4' | 2':4 | 3':3 2' | 1':2 6:2 | 1':1.5 7:.5 6:2 | 5:4", bells, 0, 1, 0.24, 0.2)
    s.melody(THEME, lead_flute, 8, 1, 0.34, -0.1, 0.3)
    s.beat16(range(4, 16), soft="x...............", tick="..........x.....")
    return s


def desert():       # Solenne: heat, bargaining, a long horizon
    s = Song(102, 57, "phrygdom", [1, 1, 2, 1, 1, 7, 2, 1], room=1.6)
    s.pad(warm, ALL, -1, 0.16)
    s.arp(oud, ALL, [0, 0, 2, 0, 1, 2, 0, 1], 0.5, 0, 0.24)
    s.bass(round_bass, ALL, [(0, 1.5, 0), (2.5, 0.5, 0), (3, 0.8, 2)], -1, 0.42)
    s.beat16(ALL, drum="x.....x.x.......", tek="...x....x..xx.x.", shaker="x.x.x.x.x.x.x.x.")
    s.melody("5:1.5 6:.25 5:.25 4 3 | 2:1.5 3:.5 1:2 | 2 3:.5 4:.5 5 6 | 5:4 | 1':1.5 7:.5 6 5 | 4:1.5 5:.25 4:.25 3:2 | 2 4:.5 3:.5 2 7, | 1:4", oud, 0, 1, 0.44, 0.15, 0.2)
    s.melody(THEME, lead_flute, 8, 1, 0.36, -0.2, 0.25)
    s.melody("1:4 | 6,:4 | 4:4 | 5:4 | 1:4 | 4:4 | 2:4 | 1:4", strings, 8, 0, 0.14)
    return s


def forge():        # Embrys: heavy work, hot metal
    s = Song(106, 50, "minor", [1, 1, 6, 7, 1, 1, 4, 5], room=1.7)
    s.bass(growl, ALL, [(0, 0.45, 0), (0.75, 0.3, 0), (1.5, 0.45, 0), (2, 0.45, 3), (2.75, 0.3, 0), (3.5, 0.4, 2)], -1, 0.34)
    s.pad(strings, ALL, 0, 0.13)
    s.beat16(ALL, taiko="X.....x.X...x...", anvil="....X.......X..x", shaker="x.xxx.xxx.xxx.xx")
    s.melody("1:2 5:2 | 4:1.5 3:.5 1:2 | 6,:2 1:2 | 2:4 | 1:2 5:2 | 1':1.5 7:.5 5:2 | 6 5 4 3 | 2:4", horns, 0, 1, 0.38, 0, 0.0)
    s.melody(THEME, big_horns, 8, 1, 0.32, 0.1)
    s.arp(guitar, range(8, 16), [0, 2, 3, 2], 0.5, 1, 0.2)
    return s


def tide():         # Oriel: pearl light on shallow water
    s = Song(86, 55, "lydian", [1, 2, 1, 5, 6, 2, 4, 5], room=3.0, wet=0.34)
    s.pad(warm, ALL, 0, 0.16)
    s.arp(harp, ALL, [0, 1, 2, 3, 4, 3, 2, 1], 0.5, 0, 0.25)
    s.bass(round_bass, ALL, [(0, 2.4, 0), (2.5, 1.4, 2)], -1, 0.36)
    s.melody("5:3 6 | 2':2 1' 7 | 5:3 3 | 2:4 | 3:1.5 5:.5 7 1' | 6:2 4:2 | 5:1.5 4:.5 3 2 | 5:4", keys, 0, 1, 0.36, 0.1, 0.35)
    s.melody(THEME, lead_flute, 8, 1, 0.38, -0.1, 0.25)
    s.beat16(ALL, soft="x.........x.....", shaker="..x...x...x...x.")
    return s


def foundry():      # Kaldra: something ancient still at the bellows
    s = Song(92, 50, "dorian", [1, 1, 4, 1, 7, 4, 1, 5], room=2.4, wet=0.28)
    s.pad(strings, ALL, 0, 0.15)
    s.bass(round_bass, ALL, [(0, 1.9, 0), (2, 0.9, 2), (3, 0.9, 3)], -1, 0.45)
    s.arp(guitar, ALL, [0, None, 2, 3, None, 2, 1, None], 0.5, 1, 0.26)
    s.beat16(ALL, taiko="X.......x.x.....", anvil="........X.......", tek="..x...x...x..xx.")
    s.melody("1:3 2 | 3:2 2 1 | 6,:3 1 | 5,:4 | 7,:2 2:2 | 4:1.5 3:.5 1:2 | 3 2 1 7, | 5,:4", horns, 0, 1, 0.34, -0.1)
    s.melody(THEME, horns, 8, 1, 0.34, 0.1, 0.0, 2)
    return s


def meridian():     # Meridian: campfires on the line between day and night
    s = Song(94, 52, "minor", [1, 1, 3, 7, 6, 3, 4, 5], room=2.0)
    s.pad(warm, ALL, 0, 0.15)
    s.arp(guitar, ALL, [0, 2, 3, 2, 4, 3, 2, 1], 0.5, 0, 0.32)
    s.bass(round_bass, ALL, [(0, 1.4, 0), (1.5, 1.0, 0), (3, 0.9, 2)], -1, 0.4)
    s.beat16(ALL, drum="x.......x..x....", shaker="x.x.x.x.x.x.x.x.", tek="....x.......x...")
    s.melody("5:1.5 4:.5 3 1 | 3:3 r | 5:1.5 7:.5 1' 7 | 5:4 | 1':1.5 7:.5 6 5 | 3:3 1 | 4 5 6 4 | 5:4", whistle, 0, 1, 0.34, 0.2, 0.3)
    s.melody(THEME, guitar, 8, 1, 0.5, 0.1, 0.2, 2)
    s.melody(THEME, lead_flute, 8, 1, 0.18, -0.3)
    return s


def seren():        # Seren: a garden above the weather
    s = Song(90, 55, "lydian", [1, 5, 2, 6, 1, 5, 4, 5], room=3.4, wet=0.36)
    s.pad(glass, ALL, 0, 0.12)
    s.pad(warm, ALL, -1, 0.11)
    s.arp(box, ALL, [3, 2, 1, 2, 4, 2, 1, 2], 0.5, 1, 0.17)
    s.bass(round_bass, ALL, [(0, 2.8, 0), (3, 0.9, 2)], -1, 0.34)
    s.melody("3':1.5 2':.5 1' 5 | 7:3 5 | 6:1.5 7:.5 2' 1' | 6:4 | 5 1' 3' 5' | 4':1.5 2':.5 7:2 | 1' 6 4 6 | 5:4", lead_flute, 0, 1, 0.36, 0.1, 0.3)
    s.melody(THEME, box, 8, 2, 0.26, -0.2, 0.25)
    s.melody(THEME, harp, 8, 1, 0.34, 0.2)
    s.beat16(range(4, 16), soft="x.........x.....", shaker="..x...x...x...x.")
    return s


def haven():        # Haven: the theme where it came from
    s = Song(104, 55, "major", THEME_CH, room=1.6)
    s.arp(guitar, ALL, [0, 2, 3, 2, 1, 2, 3, 2], 0.5, 0, 0.34)
    s.pad(warm, ALL, 0, 0.12)
    s.bass(round_bass, ALL, [(0, 1.4, 0), (2, 1.4, 2)], -1, 0.44)
    s.beat16(ALL, soft="x.......x.......", clap="....x.......x...", shaker="x.xxx.xxx.xxx.xx")
    s.melody(THEME, whistle, 0, 1, 0.4, 0.1, 0.2)
    s.melody(THEME, lead_flute, 8, 1, 0.34, 0.15, 0.0, 2)
    s.melody("3:4 | 1:4 | 6:2 4:2 | 7:4 | 5:4 | 6:4 | 4:2 7,:2 | 1:4", strings, 8, 0, 0.16)
    return s


def home():         # The end of the road
    s = Song(74, 55, "major", THEME_CH, room=3.4, wet=0.34)
    s.pad(strings, ALL, 0, 0.15)
    s.arp(keys, ALL, [0, 2, 3, 4], 1.0, 0, 0.26, 1.4)
    s.bass(round_bass, ALL, [(0, 3.6, 0)], -1, 0.36)
    s.melody(THEME, keys, 0, 1, 0.42, 0, 0.2)
    s.melody(THEME, lead_flute, 8, 1, 0.34, 0.1, 0.0, -2)
    s.melody(THEME, bells, 8, 1, 0.12, -0.3)
    return s


def vesper():       # Vesper: a storm three hundred years old
    s = Song(124, 50, "minor", [1, 1, 7, 6, 1, 1, 7, 5], room=2.2, wet=0.26)
    s.arp(saw_bass, ALL, [0, 0, 3, 0, 2, 0, 3, 2], 0.25, 0, 0.17, 0.22, 0.3)
    s.pad(strings, ALL, 0, 0.15)
    s.bass(growl, ALL, [(0, 1.4, 0), (1.5, 0.9, 0), (3, 0.8, 2)], -1, 0.27)
    s.beat16(ALL, taiko="X..x..x.X..x..x.", tom="..........x...xx", shaker="x.x.x.x.x.x.x.x.")
    s.melody("5:3 1' | 7:2 5:2 | 4:3 7 | 6:1.5 5:.5 3:2 | 5:3 1' | 3':2 2' 1' | 7 6 5 4 | 5:4", horns, 0, 0, 0.36)
    s.melody(THEME, big_horns, 8, 0, 0.34, 0, 0.0, 2)
    return s


def farthing():     # Farthing: a brass band on its morning round
    s = Song(112, 53, "mixo", [1, 4, 1, 5, 6, 4, 2, 5], room=1.8)
    s.bass(round_bass, ALL, [(0, 0.8, 0), (2, 0.8, 2)], -1, 0.46)
    s.arp(guitar, ALL, [None, 2, None, 3, None, 2, None, 4], 0.5, 0, 0.3)
    s.pad(warm, ALL, 0, 0.1)
    s.beat16(ALL, soft="x.......x.......", clap="....x.......x...", shaker="x.x.x.x.x.xxx.x.", tick="..x...x...x...x.")
    s.melody("5:.5 5:.5 6 5 3 | 4:1.5 3:.5 2:2 | 3:.5 3:.5 5 1' 7 | 6:3 r | 6:.5 6:.5 1' 7 6 | 5:1.5 4:.5 3:2 | 2 4 6 1' | 7:2 5:2", whistle, 0, 1, 0.38, 0.15, 0.2)
    s.melody(THEME, horns, 8, 1, 0.32, -0.1)
    s.melody(THEME, box, 8, 2, 0.2, 0.25, 0.25, 2)
    s.fill(15, snare, 0.22)
    return s


def organ(f, d):      # a steam organ: stopped pipes, a little out of tune with themselves
    a, b = flute(f, d + 0.04, 0.5) * 0.8, flute(f * 2.004, d + 0.04, 0.3) * 0.35
    n = min(len(a), len(b))
    return a[:n] + b[:n]


def jubilee():      # Jubilee: a fairground organ at ten past eight in the evening
    s = Song(152, 60, "major", [1, 1, 4, 5, 6, 2, 5, 1], room=2.0)
    s.bass(round_bass, ALL, [(0, 0.45, 0), (2, 0.45, 2)], -2, 0.5)
    s.arp(keys, ALL, [None, 2, None, 2, None, 2, None, 3], 0.5, 0, 0.26, 0.2, 0.3)
    s.arp(organ, ALL, [None, 0, None, 0, None, 0, None, 0], 0.5, 0, 0.13, 0.16, 0.2)
    s.beat16(ALL, kick="x.......x.......", clap="....x.......x...", shaker="..x...x...x...x.", tick="x...x...x...x...")
    s.melody("5:.5 6:.5 5:.5 4:.5 3 1' | 5:1.5 4:.5 3:2 | 6:.5 7:.5 6:.5 5:.5 4 1' | 7:2 5:2 | 1':.5 7:.5 6:.5 5:.5 6 3' | 2':1.5 1':.5 6:2 | 5:.5 6:.5 7:.5 1':.5 2' 7 | 1':3 r", organ, 0, 1, 0.42, 0.1, 0.15)
    s.melody(THEME, organ, 8, 1, 0.4, -0.12, 0.1, 2)
    s.melody(THEME, box, 8, 2, 0.22, 0.25, 0.25)
    s.pad(glass, range(8, 16), 0, 0.09)
    s.fill(7, snare, 0.2)
    s.fill(15, snare, 0.24)
    return s


# ------------------------------------------------------------ fights
def fight(bpm, key, mode, chords, riff, hook, kit, lead=big_horns, bass=growl, swing_theme=True, pads=strings, room=1.4, arp=None):
    s = Song(bpm, key, mode, chords, room=room, wet=0.18)
    s.bass(bass, ALL, riff, -1, 0.3)
    s.pad(pads, ALL, 0, 0.13)
    s.arp(stab, range(4, 16), arp or [0, None, 1, None, 2, None, 1, 3], 0.5, 1, 0.11, 0.3)
    s.beat16(ALL, **kit)
    s.beat16([0, 8], crash="x...............")
    s.fill(7, lambda: taiko(100))
    s.fill(15, snare, 0.3)
    s.melody(hook, lead, 0, 0, 0.34)
    s.melody(THEME if swing_theme else hook, lead, 8, 0, 0.32, 0, 0.0, 2)
    return s


ROCK = {"kick": "x.....x.x.....x.", "snare": "....X.......X...", "hat": "x.x.x.x.x.x.x.x."}
DRIVE = {"kick": "x..x..x.x..x..x.", "snare": "....X.......X...", "hat": "xxx.xxx.xxx.xxx.", "taiko": "X.......X......."}


def battle(): return fight(142, 57, "minor", [1, 1, 6, 7, 1, 1, 4, 5], [(i * 0.5, 0.42, 0 if i % 4 else 0) for i in range(6)] + [(3, 0.4, 2), (3.5, 0.4, 3)], "1 r:.5 1:.5 3 5 | 4:1.5 3:.5 1:2 | 6, 1 3 6 | 5:3 r | 1 r:.5 1:.5 3 5 | 1':1.5 7:.5 5:2 | 6 5 4 3 | 2:4", ROCK)
def finale(): return fight(150, 57, "harm", [1, 6, 4, 5, 1, 3, 4, 5], [(0, 0.7, 0), (0.75, 0.6, 0), (1.5, 0.4, 0), (2, 0.7, 3), (2.75, 0.6, 2), (3.5, 0.4, 0)], "5:2 1':2 | 3':1.5 2':.5 1':2 | 6:2 4' 3' | 2':4 | 5:2 1':2 | 3' 5' 4' 3' | 2' 1' 7 6 | 7:4", DRIVE, pads=glass, room=2.2)


def titan():        # slow, enormous
    s = Song(96, 43, "minor", [1, 1, 6, 5, 1, 1, 4, 5], room=3.0, wet=0.3)
    s.bass(growl, ALL, [(0, 1.8, 0), (2, 0.8, 0), (3, 0.8, 2)], 0, 0.36)
    s.pad(strings, ALL, 1, 0.17)
    s.beat16(ALL, hit="X.......x...x...", anvil="............X...", taiko="..x..x....x..x..")
    s.melody("1:3 2 | 3:3 1 | 6:2 5:2 | 5:4 | 1':3 7 | 5:3 3 | 4:2 6:2 | 5:4", big_horns, 0, 1, 0.42)
    s.melody(THEME, big_horns, 8, 1, 0.38, 0, 0.0, 2)
    return s


def executor(): return fight(128, 57, "harm", [1, 1, 4, 5, 1, 6, 5, 1], [(0, 0.4, 0), (1, 0.4, 2), (2, 0.4, 0), (2.5, 0.3, 0), (3, 0.4, 2)], "1:.75 1:.25 1 5 5 | 6:.75 5:.25 4 3:2 | 4:.75 4:.25 4 6 1' | 7:4 | 1':.75 1':.25 1' 5 3 | 6 5 4 3 | 2 4 7, 2 | 1:4", {"snare": "x.xxx.x.x.xxX.x.", "kick": "x...x...x...x...", "taiko": "X.......X......."}, lead=horns, bass=saw_bass)
def liquidator(): return fight(134, 54, "minor", [1, 7, 6, 5, 1, 7, 4, 5], [(i * 0.25, 0.2, 0 if i % 3 else 3) for i in range(16)], "5:1.5 4:.5 3:2 | 2:1.5 1:.5 7,:2 | 1:1.5 3:.5 6:2 | 5:4 | 1':1.5 7:.5 5:2 | 4:1.5 5:.5 7:2 | 6 4 1' 6 | 5:4", {"kick": "x...x...x...x...", "clap": "....X.......X...", "hat": "..x...x...x...x.", "shaker": "xxxxxxxxxxxxxxxx"}, bass=saw_bass)
def receiver(): return fight(120, 57, "minor", [1, 1, 2, 1, 6, 4, 2, 5], [(0, 0.9, 0), (1.5, 0.4, 0), (2, 0.9, 0), (3.5, 0.4, 2)], "1:2 r:2 | 3:1.5 2:.5 1:2 | 2:2 4:2 | 1:4 | 6:2 5 3 | 4:1.5 6:.5 1':2 | 7 6 4 2 | 5:4", {"tick": "x...x...x...x...", "tock": "..x...x...x...x.", "kick": "x.......x.......", "snare": "....X.......X...", "taiko": "X.........x....."}, lead=horns)
def sorter(): return fight(132, 53, "minor", [1, 1, 4, 5, 6, 4, 2, 5], [(0, 0.45, 0), (1, 0.45, 2), (2, 0.45, 0), (3, 0.3, 2), (3.5, 0.3, 3)], "5:.5 5:.5 5 1' 7 | 6:.5 6:.5 4 2:2 | 5:.5 5:.5 6 7 2' | 1':3 r | 3':.5 3':.5 1' 6 4 | 2':1.5 1':.5 7:2 | 4 6 1' 2' | 7:4", {"kick": "x.......x.......", "snare": "....X..x....X.xx", "tick": "x.x.x.x.x.x.x.x.", "anvil": "............X..."}, lead=horns)


def wheel(): return fight(158, 55, "harm", [1, 1, 4, 5, 6, 4, 5, 1], [(0, 0.4, 0), (1, 0.4, 2), (2, 0.4, 0), (3, 0.4, 2)], "5:.5 6:.5 5:.5 4:.5 3 1' | 7:1.5 6:.5 5:2 | 4:.5 5:.5 6:.5 1':.5 4':2 | 2':4 | 3':.5 2':.5 1':.5 7:.5 6 3' | 4' 1' 6 4 | 5:.5 6:.5 7:.5 2':.5 7:2 | 1':4", {"kick": "x...x...x...x...", "snare": "....X..x....X.x.", "tick": "x.x.x.x.x.x.x.x.", "crash": "................"}, lead=organ)
def thunderhead(): return fight(146, 50, "minor", [1, 1, 7, 7, 6, 6, 4, 5], [(0, 0.4, 0), (0.75, 0.4, 0), (1.5, 0.4, 0), (2.25, 0.4, 3), (3, 0.4, 2), (3.5, 0.4, 0)], "1' r:.5 1':.5 7 5 | 3':2 1':2 | 2':1.5 7:.5 4:2 | 2':4 | 1':1.5 6:.5 3:2 | 6 1' 3' 6' | 4' 3' 1' 6 | 2':4", DRIVE, pads=glass)


# ------------------------------------------------------------ short pieces for big moments
def once(bpm, key, mode, sec, fn, target=-15.0):
    s = Song(bpm, key, mode, [1], bars=int(np.ceil(sec * bpm / 240)) + 1, room=1.8)
    fn(s)
    x = s.render(target)[: int(sec * SR)]
    return x * np.clip((sec - np.arange(len(x)) / SR) / 0.8, 0, 1)[:, None]


def st_mission():
    def f(s):
        s.melody("5,:.5 1:.5 2:.5 3:.5 5:2.5", horns, 0, 1, 0.4, 0, 0.0, 2)
        s.melody("5,:.5 1:.5 2:.5 3:.5 5:2.5", box, 0, 2, 0.24)
        s.arp(stab, [0], [None, None, None, None, 0, None, None, None], 0.5, 0, 0.2, 2.0)
        s.beat16([0], kick="x.x.x.x.X.......", crash="........x.......")
    return once(120, 62, "major", 3.2, f)


def st_victory():
    def f(s):
        s.melody("5,:.5 1:.25 1:.25 1:.5 3:.5 2:.5 5:.5 | 6:1 5:.5 7:.5 1':4", big_horns, 0, 0, 0.42, 0, 0.0, 2)
        s.melody("5,:.5 1:.25 1:.25 1:.5 3:.5 2:.5 5:.5 | 6:1 5:.5 7:.5 1':4", bells, 0, 1, 0.14)
        s.pad(strings, [0, 1, 2], 0, 0.2)
        s.beat16([0], taiko="X.xxx.x.x.x.....", snare="..........xxxxxx")
        s.beat16([1], kick="x...x...X.......", crash="........X.......")
    return once(132, 62, "major", 6.0, f)


def st_area():
    def f(s):
        s.melody("1:.5 2:.5 3:.5 5:.5 6:3", bells, 0, 1, 0.3, 0.1, 0.3)
        s.pad(glass, [0, 1], 0, 0.2)
        s.melody("1:4", round_bass, 0, -1, 0.4)
    return once(100, 62, "major", 5.0, f, -19.0)


def st_item():
    def f(s):
        s.melody("1:.25 3:.25 5:.25 1':.25 3':.25 5':2.5", box, 0, 1, 0.34, 0, 0.25)
        s.melody("r:1.25 1:2.5", horns, 0, 1, 0.3, 0, 0.0, 2)
        s.beat16([0], clap=".....x..........", crash=".....x..........")
    return once(124, 65, "major", 3.0, f)


def st_death():
    def f(s):
        s.melody("5:.75 4:.75 3:.75 1:3", horns, 0, 0, 0.36)
        s.melody("5:.75 4:.75 3:.75 1:3", round_bass, 0, -1, 0.4)
    return once(96, 57, "minor", 4.0, f, -18.0)


def undermail():    # The Undermail: clockwork that has kept its own company for forty years, and what it was humming
    s = Song(96, 50, "minor", [1, 1, 4, 1, 6, 4, 5, 5], room=2.8, wet=0.3)
    s.bass(round_bass, ALL, [(0, 0.7, 0), (1.5, 0.35, 0), (2, 0.7, 2)], -1, 0.42)
    s.arp(guitar, ALL, [None, 2, 3, 2, None, 2, 4, 2], 0.5, 1, 0.2, 0.4, 0.4)
    s.arp(kalimba, range(4, 16), [3, None, None, 4, None, 5, None, None], 0.25, 1, 0.13, 0.4, 0.6)
    s.pad(warm, ALL, 0, 0.1)
    s.beat16(ALL, tick="x...x...x...x...", tock="..x...x...x...x.", soft="x.......x.......", shaker="....x.......x..x")
    s.beat16(range(8, 16), anvil="............x...")
    s.melody("5:1.5 1':.5 7 5 | 3:3 r | 4:1.5 6:.5 5 4 | 5:4 | 1':1.5 7:.5 6 4 | 6:1.5 5:.5 4:2 | 2 4 7 6 | 5:4", box, 0, 1, 0.34, -0.15, 0.3)
    s.melody(THEME, box, 8, 1, 0.3, 0.2, 0.25)
    s.melody(THEME, lead_flute, 8, 1, 0.2, -0.1)
    return s


# ------------------------------------------------------------ from sixteen bars to sixty-four
# What the first sixteen bars do not have, for each world: the chords and tune of a quiet passage, then those of a middle part, and who plays the
# quiet one, who takes over the first tune, and who leads the middle. On the first and third beat of a bar a tune is on a note of its chord
# (check() says where it is not).
MORE = {
    "explore": ([4, 1, 5, 6, 4, 1, 2, 5], "6:2 1' 6 | 5:3 r | 7:1.5 6:.5 5 2 | 3:3 r | 1':1.5 7:.5 6 4 | 5:2 3:2 | 2 4 6 4 | 5:2 7:2",
                [6, 3, 4, 1, 6, 3, 2, 5], "3':1.5 2':.5 1' 6 | 7:2 5:2 | 6:1.5 5:.5 4 6 | 5:3 5 | 1' 2' 3' 1' | 7:1.5 1':.5 7 5 | 6 4 2 4 | 5:4", "harp", "keys", "fiddles"),
    "city": ([6, 4, 1, 7, 6, 4, 7, 5], "1':1.5 7:.5 6 3 | 4:2 6:2 | 5:3 3 | 4:1.5 3:.5 2:2 | 3 6 1' 6 | 1':1.5 2':.5 1' 6 | 7:2 4:2 | 5:4",
             [4, 1, 7, 1, 4, 1, 7, 5], "6 r:.5 6:.5 1' 6 | 5:1.5 3:.5 1:2 | 2 r:.5 2:.5 4 2 | 3:3 r | 6 r:.5 6:.5 1' 2' | 3':1.5 2':.5 1':2 | 7 2' 7 4 | 5:4", "keys", "whistle", "fiddles"),
    "ice": ([4, 1, 6, 7, 4, 1, 7, 5], "4:3 6 | 5:4 | 1':3 6 | 7:2 4:2 | 6:3 1' | 3':2 1':2 | 2':2 7:2 | 5:4",
            [6, 7, 3, 1, 6, 7, 5, 1], "3':2 1':2 | 2':3 7 | 5:2 7:2 | 1':4 | 6:2 1':2 | 2':2 4':2 | 5':3 2' | 3':4", "harp", "lead_flute", "strings"),
    "desert": ([2, 1, 2, 1, 4, 6, 2, 1], "4:1.5 3:.5 2:2 | 1:3 r | 6:1.5 5:.5 4 2 | 3:2 1:2 | 4:1.5 5:.5 6 1' | 6:1.5 5:.5 3:2 | 4 3:.5 4:.5 2:2 | 1:4",
               [4, 1, 4, 2, 6, 2, 7, 1], "1':2 6:2 | 5:1.5 6:.5 5:2 | 4 6 1' 6 | 4:1.5 3:.5 2:2 | 3' 1' 6 3 | 4:1.5 5:.5 6:2 | 7 2' 7 4 | 5:4", "whistle", "lead_flute", "fiddles"),
    "forge": ([6, 7, 1, 1, 6, 7, 5, 5], "6:3 1' | 7:3 4 | 5:2 3:2 | 1:4 | 3:1.5 4:.5 6:2 | 4:1.5 5:.5 7:2 | 5:2 7:2 | 2':4",
              [1, 4, 1, 5, 6, 3, 4, 5], "1 1 3 5 | 4:1.5 6:.5 4:2 | 1 1 5 3 | 2:4 | 1':1.5 7:.5 6:2 | 5 7 5 3 | 4 6 1' 6 | 5:4", "lead_flute", "fiddles", "big_horns"),
    "tide": ([6, 5, 1, 2, 6, 5, 2, 5], "3':2 1':2 | 2':3 7 | 5:2 3:2 | 6:4 | 1':1.5 2':.5 3':2 | 2':2 5:2 | 4:2 6:2 | 7:4",
             [1, 2, 5, 6, 1, 2, 3, 5], "5 3:.5 5:.5 1':2 | 2':1.5 1':.5 6:2 | 7:1.5 6:.5 5:2 | 3:4 | 5 1' 3' 1' | 2' 6 4' 2' | 7:2 5:2 | 2':4", "box", "harp", "fiddles"),
    "foundry": ([3, 7, 4, 1, 3, 7, 4, 5], "5:3 3 | 4:2 2:2 | 6:1.5 5:.5 4:2 | 1:4 | 3:2 5:2 | 7:3 4 | 6:2 1':2 | 2':4",
                [4, 1, 7, 1, 4, 3, 7, 5], "4:1.5 4:.5 6 1' | 5:2 1:2 | 2 4 2 7, | 1:4 | 1':1.5 7:.5 6 4 | 5:1.5 3:.5 5:2 | 4 2 4 7 | 5:4", "lead_flute", "guitar", "fiddles"),
    "meridian": ([6, 3, 7, 1, 6, 3, 4, 5], "1':1.5 7:.5 6 3 | 5:3 r | 4:1.5 5:.5 7 4 | 5:4 | 6 1' 3' 1' | 7:1.5 6:.5 5:2 | 4:1.5 5:.5 6 4 | 7:2 5:2",
                 [4, 7, 3, 6, 4, 7, 5, 1], "6:1.5 5:.5 4 6 | 7:2 4:2 | 5:1.5 4:.5 3 5 | 6:4 | 1' 6 4 6 | 2':1.5 1':.5 7:2 | 2' 7 5 2 | 1:4", "harp", "lead_flute", "fiddles"),
    "seren": ([6, 2, 5, 1, 6, 2, 4, 5], "1':3 3' | 2':2 6:2 | 7:1.5 1':.5 2':2 | 5:4 | 3':1.5 2':.5 1' 6 | 4:2 6:2 | 1':2 6:2 | 7:4",
              [1, 3, 2, 5, 1, 3, 6, 5], "3' 5' 3' 1' | 7:2 5:2 | 6:1.5 7:.5 2':2 | 5:4 | 1':1.5 2':.5 3' 5' | 7:1.5 1':.5 7 5 | 6 1' 3' 1' | 2':4", "bells", "harp", "fiddles"),
    "haven": ([4, 1, 5, 6, 4, 3, 2, 5], "1':2 6:2 | 5:1.5 4:.5 3:2 | 2 5 7 5 | 6:4 | 4:1.5 5:.5 6 1' | 7:1.5 6:.5 5:2 | 4 6 2' 6 | 7:2 5:2",
              [6, 4, 1, 5, 6, 4, 5, 1], "6:1.5 7:.5 1' 3' | 1':1.5 6:.5 4:2 | 3 5 1' 5 | 7:3 r | 3':1.5 2':.5 1' 6 | 4 6 1' 6 | 7 2' 7 5 | 1':4", "keys", "guitar", "fiddles"),
    "home": ([4, 1, 6, 3, 4, 1, 2, 5], "6:2 4:2 | 5:3 3 | 1':2 6:2 | 7:4 | 1':1.5 7:.5 6 4 | 5:2 3:2 | 4:2 2:2 | 5:4",
             [6, 3, 4, 1, 2, 6, 4, 5], "3':2 1':2 | 7:3 5 | 6:1.5 7:.5 1':2 | 5:4 | 4:2 6:2 | 1':3 3' | 4':2 1':2 | 2':4", "box", "fiddles", "horns"),
    "vesper": ([6, 7, 1, 4, 6, 7, 4, 5], "1':3 6 | 7:3 2 | 3:2 5:2 | 6:4 | 1':1.5 2':.5 3':2 | 2':1.5 1':.5 7:2 | 6:2 4:2 | 5:4",
               [1, 3, 7, 4, 1, 6, 7, 5], "5 5 1' 5 | 7:1.5 5:.5 3:2 | 2' 7 4 7 | 6:1.5 5:.5 4:2 | 3' 1' 5 1' | 6:1.5 7:.5 1':2 | 2':2 4':2 | 5':4", "lead_flute", "fiddles", "big_horns"),
    "farthing": ([4, 1, 2, 6, 4, 1, 7, 5], "6:1.5 5:.5 4 1' | 5:3 r | 4:1.5 6:.5 2' 6 | 3:3 r | 1':1.5 7:.5 6 4 | 3 5 1' 5 | 4:2 7:2 | 2':2 7:2",
                 [1, 7, 4, 1, 1, 7, 4, 5], "5:.5 5:.5 3 5 1' | 2':1.5 1':.5 7:2 | 6:.5 6:.5 4 6 1' | 5:3 r | 3':.5 3':.5 1' 3' 5' | 4':1.5 2':.5 7:2 | 6 1' 6 4 | 5:4", "box", "horns", "big_horns"),
    "jubilee": ([6, 2, 5, 1, 6, 2, 5, 5], "1':2 3':2 | 2':1.5 1':.5 6:2 | 7:2 5:2 | 3:4 | 6:.5 7:.5 1' 3' 1' | 2':1.5 1':.5 6 4 | 5:.5 6:.5 7 2' 7 | 5:4",
                [4, 1, 5, 1, 4, 1, 2, 5], "1':.5 7:.5 6 4 6 | 5:.5 4:.5 3 1' 5 | 7:.5 6:.5 5 2 5 | 3:3 r | 6:.5 7:.5 1' 4' 1' | 3':1.5 2':.5 1':2 | 6 4 2' 6 | 7:2 5:2", "box", "whistle", "horns"),
    "undermail": ([6, 4, 1, 5, 6, 4, 7, 5], "3':1.5 1':.5 6:2 | 4:2 6:2 | 5:1.5 3:.5 1:2 | 2:3 r | 6 1' 3' 1' | 4':1.5 1':.5 6:2 | 7 4 2 4 | 5:4",
                  [1, 6, 4, 5, 1, 3, 4, 5], "1' 5 3 5 | 6:1.5 3:.5 1':2 | 1':1.5 6:.5 4:2 | 7:2 5:2 | 3' 1' 5 1' | 7:1.5 5:.5 3:2 | 4 6 1' 4' | 2':2 7:2", "lead_flute", "kalimba", "fiddles"),
}


def check(name, chords, txt):
    """Every bar four beats long, and a note of the chord wherever a note starts on the first or third beat."""
    bad = []
    for b, bar in enumerate(txt.split("|")):
        notes, t = parse(bar)
        if abs(t - 4) > 1e-6:
            bad.append("%s bar %d has %.2f beats" % (name, b + 1, t))
        c = chords[b % len(chords)] - 1
        bad += ["%s bar %d beat %d: %d is not in chord %d" % (name, b + 1, on + 1, g % 7 + 1, c + 1) for on, _, g in notes if on in (0, 2) and (g - c) % 7 not in (0, 2, 4)]
    return bad


def arranger(s):
    """Two hands for grow() and press(): lay() repeats the parts of the first sixteen bars over other bars, and sing() puts tunes over them as loud
    against what is under them as the first tune is."""
    layers = [q for q in s.log if q[0] != "melody" and len(list(q[1])) >= 8]

    def lay(bars, kinds, k=1.0, lanes=None, most=9):
        n = {}
        for q in layers:
            n[q[0]] = n.get(q[0], 0) + 1
            if q[0] not in kinds or n[q[0]] > most:
                continue
            if q[0] == "pad":
                s.pad(q[2], bars, q[3], q[4] * k)
            elif q[0] == "arp":
                s.arp(q[2], bars, q[3], q[4], q[5], q[6] * k, q[7], q[8])
            elif q[0] == "bass":
                s.bass(q[2], bars, q[3], q[4], q[5] * k)
            else:
                s.beat16(bars, **{x: y for x, y in q[2].items() if lanes is None or x in lanes})

    def band(buf, bars):
        """How strong a buffer is over some bars, where a tune lives."""
        i, j = [int(q * 4 * s.beat * SR) for q in (bars[0], bars[-1] + 1)]
        x = buf[i:j].mean(1)
        sp, f = np.abs(np.fft.rfft(x)) ** 2, np.fft.rfftfreq(len(x), 1 / SR)
        return np.sqrt(sp[(f > 300) & (f < 5000)].sum() / len(x)) + 1e-9

    stands = band(s.tune.buf, range(0, 8)) / band(s.L.buf + s.drums.buf, range(0, 8))        # how far the first tune stands out from the rest

    def sing(bars, parts, more=1.0):
        """Tunes over some bars, as loud against what is under them as the first tune is."""
        keep, s.tune = s.tune, Loop(s.bars, s.bpm)
        for p in parts:
            s.melody(*p)
        g = more * stands * band(s.L.buf + s.drums.buf, bars) / band(s.tune.buf, bars)
        keep.buf += s.tune.buf * g
        s.tune = keep
    return lay, sing


def grow(s, name):
    """The rest of a world's piece: a quiet passage, the first tune in other hands, a middle part, the theme in thirds, a stretch of rhythm
    with calls and answers, and a climb back to the beginning. The players and their parts are those of the first sixteen bars."""
    c_ch, c_tune, d_ch, d_tune, soft, other, big = MORE[name]
    soft, other, big = globals()[soft], globals()[other], globals()[big]
    a, b = s.ch[:8], s.ch[8:16]
    first = [q for q in s.log if q[0] == "melody" and q[1] == 0][0]
    themes = [q for q in s.log if q[0] == "melody" and q[1] == 8]
    s.ch = (a + b + c_ch + a + d_ch + b + [a[0], a[1], a[0], a[1], a[2], a[3], a[2], a[3]] + c_ch)[:64]
    lay, sing = arranger(s)
    _, _, a_tune, a_inst, a_oct, a_gain, a_pan, a_echo, _ = first
    cut = [q.strip() for q in a_tune.split("|")]
    # Quiet: no drums and no bass, only the chords and one line
    q = range(16, 24)
    lay(q, ("pad",), 1.35)
    lay(q, ("arp",), 0.75, most=1)
    sing(q, [(c_tune, soft, 16, 1, 0.3, 0.1, 0.3)], 1.0)
    s.fill(23, tek, 0.2)
    # The first tune in other hands, a third under it from half way
    q = range(24, 32)
    lay(q, ("pad", "arp", "bass", "beat16"))
    sing(q, [(" | ".join(cut[:4]), other, 24, a_oct, 0.35, -a_pan, a_echo), (" | ".join(cut[4:]), other, 28, a_oct, 0.35, -a_pan, 0.0, -2)])
    # The middle
    q = range(32, 40)
    lay(q, ("pad", "bass", "beat16"))
    lay(q, ("arp",), 0.8, most=1)
    sing(q, [(d_tune, big, 32, a_oct if big in (horns, big_horns) else max(a_oct, 0), 0.35, 0.05)], 1.1)
    s.fill(39, lambda: taiko(100), 0.3)
    # The theme again, in thirds, with a line of long notes over it that moves as little as it can
    q = range(40, 48)
    lay(q, ("pad", "arp", "bass", "beat16"))
    held, line = 7, []
    for c in b:
        held = min((d for d in range(2, 12) if (d - (c - 1)) % 7 in (0, 2, 4)), key=lambda d: (abs(d - held), d))
        line.append("%d%s:4" % (held % 7 + 1, "'" * (held // 7)))
    t = themes[0]
    sing(q, [(t[2], other, 40, t[4], 0.35, 0.12, 0.0, 2), (t[2], t[3], 40, t[4], 0.2, -0.2, 0.0), (" | ".join(line), strings, 40, 1, 0.1, 0.0)])
    # Rhythm: two bars called, two bars answered
    q = range(48, 56)
    lay(q, ("arp", "bass", "beat16"))
    call, reply = " | ".join(cut[:2]), " | ".join(cut[2:4])
    sing(q, [(call, a_inst, 48, a_oct, 0.35, 0.3), (call, soft, 50, a_oct, 0.3, -0.3, 0.2), (reply, a_inst, 52, a_oct, 0.35, 0.3), (reply, soft, 54, a_oct, 0.3, -0.3, 0.2)], 0.85)
    # And back
    lay(range(56, 64), ("pad",), 1.25)
    lay(range(56, 64), ("arp",), 0.9)
    lay(range(58, 64), ("bass",), 0.85)
    lay(range(60, 64), ("beat16",))
    sing(range(56, 64), [(c_tune, a_inst, 56, a_oct, 0.35, a_pan, 0.2)], 0.95)
    s.fill(63, snare, 0.2)
    return s


# The same for fights, in 48 bars: chords and tune of a hush, then of a second attack.
FIGHTS = {
    "battle": ([6, 7, 1, 1, 6, 7, 5, 5], "6:2 1':2 | 7:2 2':2 | 3':3 1' | 1':4 | 6:1.5 7:.5 1':2 | 2':1.5 1':.5 7:2 | 5:2 7:2 | 2':4",
               [4, 1, 7, 3, 4, 6, 5, 5], "4 r:.5 4:.5 6 1' | 5:1.5 3:.5 1:2 | 2 4 7 2' | 3':3 r | 4' r:.5 4':.5 1' 6 | 6:1.5 1':.5 3':2 | 2' 7 5 7 | 5:4"),
    "finale": ([6, 4, 1, 5, 6, 4, 5, 5], "3':2 1':2 | 6:2 4':2 | 5':3 3' | 2':4 | 1':2 3':2 | 4':2 1':2 | 7:2 2':2 | 5':4",
               [1, 4, 5, 1, 6, 4, 5, 5], "1' 5 3' 1' | 4':1.5 3':.5 1':2 | 2' 7 5 7 | 1':3 r | 3' 1' 6 1' | 4' 6' 4' 1' | 5':1.5 4':.5 2':2 | 7:4"),
    "titan": ([6, 7, 1, 1, 4, 6, 5, 5], "6:4 | 7:4 | 5:3 3 | 1:4 | 4:2 6:2 | 1':2 3':2 | 2':2 7:2 | 5:4",
              [1, 6, 4, 5, 1, 3, 4, 5], "1':2 5:2 | 6:3 1' | 4:2 1':2 | 7:4 | 3':2 1':2 | 5:2 7:2 | 6:2 4:2 | 5:4"),
    "executor": ([4, 1, 5, 1, 4, 1, 5, 5], "6:1.5 5:.5 4:2 | 5:3 3 | 7:1.5 6:.5 5:2 | 1':4 | 4':1.5 3':.5 1':2 | 3':2 5:2 | 2':2 7:2 | 5:4",
                 [6, 4, 1, 5, 6, 4, 5, 1], "1':.75 1':.25 1' 3' 1' | 4':.75 3':.25 1' 6:2 | 5:.75 5:.25 5 3' 1' | 7:4 | 6:.75 6:.25 6 1' 3' | 4' 3' 1' 6 | 7 2' 5' 2' | 1':4"),
    "liquidator": ([6, 3, 7, 5, 6, 3, 4, 5], "1':2 6:2 | 7:2 5:2 | 4:2 2:2 | 5:4 | 3':2 1':2 | 5':1.5 3':.5 7:2 | 6:2 1':2 | 2':4",
                   [1, 3, 7, 4, 1, 3, 6, 5], "1' 3' 5 1' | 7:1.5 5:.5 3:2 | 2':1.5 4':.5 7:2 | 6:4 | 3':1.5 2':.5 1':2 | 7 5 3' 7 | 6:1.5 1':.5 3':2 | 2':4"),
    "receiver": ([6, 6, 1, 1, 4, 4, 5, 5], "6:2 r:2 | 1':1.5 7:.5 6:2 | 5:2 r:2 | 3:4 | 4:2 6:2 | 1':1.5 6:.5 4:2 | 2:2 7:2 | 5:4",
                 [1, 7, 6, 5, 1, 7, 4, 5], "1' 1' 5 3 | 2':1.5 1':.5 7:2 | 6 1' 3' 1' | 2':4 | 5':1.5 3':.5 1':2 | 4' 2' 7 4 | 6 4' 1' 6 | 5:4"),
    "sorter": ([6, 4, 1, 5, 6, 4, 5, 5], "1':.5 1':.5 6 3':2 | 4':1.5 3':.5 1':2 | 5:.5 5:.5 3 1':2 | 7:4 | 3':1.5 1':.5 6:2 | 4 6 1' 4' | 2':2 7:2 | 5:4",
               [4, 7, 3, 6, 4, 7, 5, 5], "6:.5 6:.5 4 1' 6 | 7:.5 7:.5 4 2':2 | 5:.5 5:.5 3 7 5 | 1':3 r | 4':.5 4':.5 1' 6 4 | 4':1.5 2':.5 7:2 | 2' 5 7 2' | 5':4"),
    "wheel": ([4, 1, 5, 1, 4, 1, 5, 5], "6:2 4:2 | 5:2 3:2 | 2':1.5 7:.5 5:2 | 1':4 | 4':.5 3':.5 1' 6:2 | 5:.5 3':.5 1' 5:2 | 7 2' 5 7 | 5:4",
              [1, 4, 5, 1, 6, 4, 5, 5], "3':.5 2':.5 1' 5 3' | 4':.5 3':.5 1' 6 4' | 2':.5 1':.5 7 5 2' | 3':3 r | 6:.5 7:.5 1' 3' 6 | 4':1.5 1':.5 6:2 | 5' 2' 7 5 | 2':2 7:2"),
    "thunderhead": ([6, 7, 1, 1, 6, 7, 5, 5], "1':3 6 | 2':3 7 | 3':2 5':2 | 1':4 | 6:1.5 1':.5 3':2 | 4':1.5 2':.5 7:2 | 5:2 2':2 | 7:4",
                    [4, 1, 6, 7, 4, 1, 7, 5], "4' r:.5 4':.5 1' 6 | 5:1.5 1':.5 3':2 | 1' 6 3' 1' | 2':3 r | 6 1' 4' 6' | 5':1.5 3':.5 1':2 | 7 2' 4' 2' | 5':4"),
}
HUSH = ("taiko", "tick", "tock", "shaker", "hit", "anvil", "kick")


def press(s, name):
    """The rest of a piece for a fight: it drops to a murmur, the first tune comes back with fiddles in thirds, a second attack on chords of its own,
    and the hero's theme over everything."""
    c_ch, c_tune, d_ch, d_tune = FIGHTS[name]
    a, b = s.ch[:8], s.ch[8:16]
    first = [q for q in s.log if q[0] == "melody" and q[1] == 0][0]
    theme = [q for q in s.log if q[0] == "melody" and q[1] == 8][0]
    s.ch = a + b + c_ch + a + d_ch + b
    lay, sing = arranger(s)
    _, _, tune, lead, octave = first[:5]
    everything = ("pad", "arp", "bass", "beat16")
    q = range(16, 24)
    lay(q, ("pad",), 1.3)
    lay(q, ("bass",), 0.6)
    lay(q, ("beat16",), lanes=HUSH[:4])
    sing(q, [(c_tune, fiddles, 16, octave, 0.3, 0.15)], 0.9)
    s.fill(23, snare, 0.3)
    q = range(24, 32)
    lay(q, everything)
    sing(q, [(tune, fiddles, 24, octave + (1 if octave < 1 else 0), 0.3, -0.15, 0.0, 2), (tune, lead, 24, octave, 0.22, 0.15)])
    s.fill(31, lambda: taiko(100))
    q = range(32, 40)
    lay(q, everything)
    sing(q, [(d_tune, lead, 32, octave, 0.35)], 1.05)
    s.fill(39, lambda: taiko(100))
    q = range(40, 48)
    lay(q, everything)
    sing(q, [(theme[2], lead, 40, theme[4], 0.35, 0.0, 0.0, 2), (theme[2], fiddles, 40, theme[4] + 1, 0.14, -0.3)], 1.05)
    s.fill(47, snare, 0.32)
    s.beat16([24, 32, 40], crash="x...............")
    return s


TRACKS = [explore, city, ice, desert, forge, tide, foundry, meridian, seren, haven, home, vesper, battle, finale, titan, executor, liquidator, receiver, thunderhead, farthing, sorter, jubilee, wheel]
STINGS = [st_mission, st_victory, st_area, st_item, st_death]
LATER = [undermail]             # after the rest, so that the dice of the older tunes stay as they were


def save(x, path, loop):
    tmp = path[:-4] + ".wav"
    with wave.open(tmp, "wb") as w:
        w.setnchannels(2), w.setsampwidth(2), w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp, "-c:a", "libvorbis", "-q:a", "2.5", path], check=True)
    os.remove(tmp)
    open(path + ".import", "w").write('[remap]\n\nimporter="oggvorbisstr"\ntype="AudioStreamOggVorbis"\n\n[params]\n\nloop=%s\nloop_offset=0\nbpm=0\nbeat_count=0\nbar_beats=4\n' % ("true" if loop else "false"))


if __name__ == "__main__":
    out, only = sys.argv[1], sys.argv[2:]
    for i, fn in enumerate(TRACKS + STINGS + LATER):
        if only and fn.__name__ not in only:
            continue
        synth.rng = globals()["rng"] = np.random.default_rng(100 + i)
        Song.size = 64 if fn.__name__ in MORE else 48 if fn.__name__ in FIGHTS else 16
        r = fn()
        loop = isinstance(r, Song)
        more = MORE.get(fn.__name__) or FIGHTS.get(fn.__name__)
        if more:
            m = more
            for bad in check(fn.__name__ + " quiet", m[0], m[1]) + check(fn.__name__ + " middle", m[2], m[3]):
                print("  CHECK", bad)
            (grow if fn.__name__ in MORE else press)(r, fn.__name__)
        x = r.render() if loop else r
        save(x, os.path.join(out, fn.__name__ + ".ogg"), loop)
        spec = np.abs(np.fft.rfft(x.mean(1))) ** 2
        f = np.fft.rfftfreq(len(x), 1 / SR)
        print("%-11s %5.1f s  %6.1f LUFS  peak %.2f  low<150 %.0f%%  mid %.0f%%  high>2k %.1f%%  seam %.3f" % (fn.__name__, len(x) / SR, lufs(x), np.abs(x).max(), 100 * spec[f < 150].sum() / spec.sum(), 100 * spec[(f >= 150) & (f < 2000)].sum() / spec.sum(), 100 * spec[f >= 2000].sum() / spec.sum(), np.abs(x[0] - x[-1]).max()), flush=True)
