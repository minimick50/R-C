"""The star whales that drift through some of the flying levels (assets/models/space/star_whale.glb). Run: python starwhale.py <out_dir> [preview_dir]

One field, melted together like the people and the rocks. Godot axes in the notes: the nose is at -Z, some ninety metres from the tail.
Vertex colour: R = open to the sky, G = how far under the belly, B = where the lights are thickest."""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F403
from sculpt import V, ball, blade, chain, ell, noise, points, smax, smin, solid, step, colour, read_ao  # noqa: E402
import numpy as np  # noqa: E402

OUT, PREV = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else "")
os.makedirs(OUT, exist_ok=True)
reset()
paint(whale_skin=((0.16, 0.2, 0.42), 0.55, 0), whale_eye=((0.02, 0.02, 0.05), 0.1, 0))
SPINE = [(0, 41, 1), (0, 34, 0), (0, 24, -0.5), (0, 11, 0), (0, -3, 0.5), (0, -17, 1.5), (0, -29, 2.5), (0, -38, 3), (0, -45, 3.2)]
ROUND = [6.5, 11.5, 14.8, 16.2, 14.6, 10.6, 6.6, 3.8, 2.4]


def whale(P):
    m = np.stack([np.abs(P[:, 0]), P[:, 1], P[:, 2]], axis=1)
    d = chain(m * V(1.0, 1.0, 1.06), SPINE, ROUND, 6.0)
    # The throat, let down and pleated, and a brow over each eye
    throat = ell(m, V(0, 25, -8.5), (11.0, 21.0, 9.5))
    pleat = 0.55 * np.cos(m[:, 0] * 1.9) * step(-3.0, -8.0, m[:, 2]) * step(-4.0, 6.0, m[:, 1])
    d = smin(d, throat + pleat, 3.0)
    mouth = np.abs(m[:, 2] + 3.2 + 0.05 * (m[:, 1] - 24) + 0.012 * (m[:, 1] - 30) ** 2 * (m[:, 1] < 30)) - 0.34
    d = smax(d, -np.maximum(mouth, np.maximum(18.0 - m[:, 1], np.abs(d) - 0.9)), 0.4)
    d = smin(d, ball(m, V(12.0, 20.5, 1.2), 2.6), 2.0)
    fin, _ = blade(m, [(11.0, 12.0, -6.0), (24.0, 5.0, -11.0), (38.0, -8.0, -13.0), (47.0, -21.0, -11.0)], [6.6, 6.2, 4.4, 1.0], [2.4, 1.7, 1.25, 0.95], (0, 0.1, 1))
    d = smin(d, fin, 3.4)
    fluke, _ = blade(m, [(0.0, -43.0, 3.2), (8.0, -47.5, 3.8), (18.0, -53.0, 4.6), (25.0, -61.0, 5.0)], [4.4, 5.6, 4.6, 0.8], [2.0, 1.5, 1.15, 0.95], (0, 0.05, 1))
    d = smin(d, fluke, 2.2)
    ridge = np.minimum.reduce([ell(P, V(0, y, 15.4 - 0.012 * (y - 8) ** 2), (1.2, 3.2, 2.6 - 0.05 * abs(y + 4))) for y in (4, -3, -10, -17, -23)])
    d = smin(d, ridge, 1.8)
    return d + 0.28 * noise(P, 0.35) + 0.7 * noise(P, 0.09)


body = solid("whale", whale, (-52, -66, -24), (52, 52, 24), 0.72, 9000, "whale_skin", settle_it=False)
eyes = [solid("eye%d" % s, lambda Q, s=s: ball(Q, V(13.7 * s, 21.2, 0.6), 1.25), (13.7 * s - 2, 19, -2), (13.7 * s + 2, 23.4, 3), 0.3, 160, "whale_eye", False) for s in (1, -1)]
finish([body] + eyes, samples=20, distance=12.0)
for ob in [body] + eyes:
    p = points(ob)
    c = ob.data.color_attributes["Col"]
    raw = np.zeros(len(p) * 4, dtype=np.float32)
    c.data.foreach_get("color", raw)
    raw = raw.reshape(-1, 4)
    raw[:, 1] = step(1.0, -9.0, p[:, 2])
    raw[:, 2] = step(-4.0, 5.0, p[:, 2]) * step(-58.0, -20.0, p[:, 1])
    c.data.foreach_set("color", raw.ravel())
for o in bpy.data.objects:
    o.select_set(o in [body] + eyes)
bpy.context.view_layer.objects.active = body
bpy.ops.object.join()
if PREV:
    preview(os.path.join(PREV, "star_whale.png"), target=G(0, 0, 0), dist=190, yaw=-140, height=0.2, res=(760, 480))
export(f"{OUT}/star_whale.glb", [body])
print("whale DONE", len(body.data.polygons))
