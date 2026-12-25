"""Every sound effect measured: how long until it is there at all, silence after it has ended (waste), clipping, how loud it is. Which of them swell up too slowly for
a blow or a shot, and where they are begun instead, is tools/audio/start_sfx.py.
usage: sounds.py [--all]   needs ffmpeg and numpy"""
import glob, os, subprocess, sys
import numpy as np
RATE = 44100
rows = []
for p in sorted(glob.glob('assets/sfx/**/*.*', recursive=True)):
    if not p.endswith(('.ogg', '.wav', '.mp3')):
        continue
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', p, '-ac', '1', '-ar', str(RATE), '-f', 'f32le', '-'], capture_output=True).stdout
    a = np.abs(np.frombuffer(raw, dtype=np.float32))
    if not a.size or a.max() < 1e-4:
        print('EMPTY', p)
        continue
    peak = a.max()
    heard = np.nonzero(a > peak * 0.05)[0]                 # 26 dB below the loudest moment
    n = RATE // 100
    blocks = np.sqrt((a[:a.size // n * n].reshape(-1, n) ** 2).mean(1)) if a.size >= n else np.array([peak])
    loud = 20 * np.log10(np.sort(blocks)[-max(1, len(blocks) // 5):].mean() + 1e-9)
    rows.append((p, heard[0] / RATE * 1000, (a.size - np.nonzero(a > peak * 0.003)[0][-1]) / RATE * 1000, a.size / RATE, 20 * np.log10(peak), int((a > 0.999).sum()), loud, os.path.getsize(p)))
late = [r for r in rows if r[1] > 25]
print('%d sounds; %d begin more than 25 ms late, %d end in more than 150 ms of silence (%d KB), %d clip' % (len(rows), len(late), sum(r[2] > 150 for r in rows),
    sum(r[7] * r[2] / 1000 / r[3] for r in rows if r[2] > 150) / 1024, sum(r[5] > 20 for r in rows)))
for r in sorted(rows if '--all' in sys.argv else late, key=lambda r: -r[1])[:400]:
    print('%6.0f ms late  %5.2f s  loud %6.1f dB  %s' % (r[1], r[3], r[6], r[0]))
