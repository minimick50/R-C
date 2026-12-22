#!/usr/bin/env python3
"""Compares a fast-regression run against recorded baselines.

usage: regcmp.py <new_dir> [mode ...]
Every stable line of the six baseline runs (numbers blurred, but "a -> b" kept as up/down/same, and quest
stages and true/false kept exactly) must appear in the new run. Prints what is missing and any script errors.
"""
import re, sys, os, glob
S = '/tmp/claude-0/s/798204228421/scratchpad'
BASES = [f'{S}/golden/{k}' for k in (1, 2, 3, 4, 5, 6)]
NOISE = re.compile(r'ALSA|^ERROR|^WARNING|^\s+at:|GDScript backtrace|^\s+\[\d+\]|^Godot Engine|^OpenGL|^Vulkan|^PROBE|built in|^t=\d|^\s*$|leaked|^Pages|^\s+dt |^\s+WAVE|^\s+vent|^\s*X \d')

def arrow(m):
    a, b = float(m.group(1)), float(m.group(2))
    return 'same' if abs(a - b) < 1e-3 else ('down' if b < a else 'up')

def norm(line):
    if line.startswith('['):
        head = line.split('| lvl')[0]
        return head.strip()
    line = re.sub(r'(-?\d+(?:\.\d+)?)\s*->\s*(-?\d+(?:\.\d+)?)', arrow, line)
    line = re.sub(r'@?[A-Za-z0-9]*@\d+', '@', line)
    line = re.sub(r'-?\d+\.\d+(?:e-?\d+)?', '#', line)
    line = re.sub(r'(?<![A-Za-z_])-?\d{2,}', '#', line)
    return line.strip()

def lines(path):
    if not os.path.exists(path):
        return None
    txt = open(path, 'rb').read().replace(b'\0', b'').decode('utf8', 'replace')
    return [norm(l) for l in txt.splitlines() if not NOISE.search(l)]

def raw_errors(path):
    txt = open(path, 'rb').read().replace(b'\0', b'').decode('utf8', 'replace')
    ls = txt.splitlines()
    return [ls[i] + ' || ' + (ls[i + 1].strip() if i + 1 < len(ls) else '') for i in range(len(ls)) if 'SCRIPT ERROR' in ls[i]]

new = sys.argv[1]
modes = sys.argv[2:] or sorted(os.path.basename(p)[:-4] for p in glob.glob(f'{BASES[0]}/*.log'))
bad = 0
for m in modes:
    base = [lines(f'{b}/{m}.log') for b in BASES]
    base = [b for b in base if b is not None]
    cur = lines(f'{new}/{m}.log')
    if cur is None:
        print(f'{m}: NO LOG'); bad += 1; continue
    stable = [l for l in base[0] if all(l in b for b in base[1:])]
    have = list(cur)
    missing = []
    for l in stable:
        if l in have:
            have.remove(l)
        else:
            missing.append(l)
    errs = raw_errors(f'{new}/{m}.log')
    uniq = sorted(set(errs))
    if missing or errs:
        bad += 1
        print(f'{m}: {len(missing)} of {len(stable)} expected lines missing, {len(errs)} script errors')
        for l in missing[:12]:
            print('   missing:', l[:230])
        for e in uniq[:6]:
            print('   error x%d: %s' % (errs.count(e), e[:300]))
    else:
        print(f'{m}: ok ({len(stable)} checks)')
print('RESULT:', 'ALL OK' if not bad else f'{bad} modes with differences')
sys.exit(1 if bad else 0)
