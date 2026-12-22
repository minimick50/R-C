"""Turns the chosen CC0 sound clips into small ogg files in assets/sfx and writes assets/sfx/index.json.

usage: python import_picks.py <picks_dir> <out_dir>     (needs ffmpeg)
index.json: id -> {"n": how many variants, "gain": dB to add so that everything sits at a similar loudness, "loop": bool}
"""
import json, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

src, out = sys.argv[1:3]
rows = json.load(open(src + "/manifest.json"))
rows = rows if isinstance(rows, list) else rows["files"]
by = {}
for r in rows:
    by.setdefault(r["id"], []).append(r)
jobs, index, credits = [], {}, set()
for sid, rs in sorted(by.items()):
    loop = rs[0]["kind"] != "one"
    rs = [r for r in rs if (r["dur"] or 0) <= (40 if loop else 7)][: 1 if loop else 4]
    if not rs:
        continue
    lufs = [r["lufs"] for r in rs if isinstance(r["lufs"], (int, float)) and r["lufs"] > -60]
    gain = max(-12.0, min(8.0, (-26.0 if loop else -19.0) - sum(lufs) / len(lufs))) if lufs else 0.0
    index[sid] = {"n": len(rs), "gain": round(gain, 1), "loop": loop}
    for i, r in enumerate(rs, 1):
        jobs.append((os.path.join(src, "..", r["file"]), f"{out}/{sid}_{i}.ogg", loop))
        credits.add((r["author"], r["pack"], r["licence"]))

def conv(j):
    a, b, loop = j
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", a, "-ac", "2" if loop else "1", "-ar", "44100", "-c:a", "libvorbis", "-q:a", "1.5" if loop else "2.5", b], check=True)
    imp = '[remap]\n\nimporter="oggvorbisstr"\ntype="AudioStreamOggVorbis"\n\n[params]\n\nloop=%s\nloop_offset=0\nbpm=0\nbeat_count=0\nbar_beats=4\n' % ("true" if loop else "false")
    open(b + ".import", "w").write(imp)

os.makedirs(out, exist_ok=True)
with ThreadPoolExecutor(4) as ex:
    list(ex.map(conv, jobs))
json.dump(index, open(out + "/index.json", "w"), indent=0, sort_keys=True)
open(out + "/CREDITS.txt", "w").write("Sound effects: all CC0 or public domain. Thank you to:\n" + "\n".join(sorted("%s (%s, %s)" % c for c in credits)) + "\n")
print(len(index), "sounds,", len(jobs), "files")
