"""Draws the sprig of leaves used on every leaf card (assets/fx/sprig.png). Usage: python make_sprig.py out.png"""
import sys, math, random
from PIL import Image, ImageDraw, ImageFilter
N = 1024
R = random.Random(4)
rgb = Image.new("L", (N, N), 120)
alpha = Image.new("L", (N, N), 0)
C = N / 2


def leaf(x, y, a, L, W, tone):
    pts, n = [], 18
    for side in (1, -1):
        row = []
        for i in range(n + 1):
            t = i / n
            w = W * math.sin(math.pi * t ** 0.8) ** 0.9 * (1 - 0.25 * t)
            bend = 0.12 * L * t * t
            px, py = t * L, side * w + bend
            row.append((x + px * math.cos(a) - py * math.sin(a), y + px * math.sin(a) + py * math.cos(a)))
        pts.append(row)
    poly = pts[0] + pts[1][::-1]
    lay = Image.new("L", (N, N), 0)
    ImageDraw.Draw(lay).polygon(poly, fill=255)
    shade = Image.new("L", (N, N), tone)
    d = ImageDraw.Draw(shade)
    half = pts[0] + [((p[0] + q[0]) / 2, (p[1] + q[1]) / 2) for p, q in zip(pts[0], pts[1])][::-1]
    d.polygon(half, fill=int(tone * 0.8))
    mid = [((p[0] + q[0]) / 2, (p[1] + q[1]) / 2) for p, q in zip(pts[0], pts[1])]
    d.line(mid, fill=min(255, tone + 45), width=7)
    for i in range(3, n - 2, 3):
        d.line([mid[i], pts[0][min(n, i + 3)]], fill=int(tone * 0.92) + 12, width=3)
        d.line([mid[i], pts[1][min(n, i + 3)]], fill=int(tone * 0.92) + 12, width=3)
    edge = Image.new("L", (N, N), 0)
    ImageDraw.Draw(edge).line(poly + [poly[0]], fill=110, width=12)
    soft = lay.filter(ImageFilter.GaussianBlur(16))
    rgb.paste(Image.eval(rgb, lambda v: int(v * 0.72)), (0, 0), soft)      # a leaf shades what is under it
    rgb.paste(shade, (0, 0), lay)
    alpha.paste(255, (0, 0), lay)


for ring, (n, r0, L, W) in enumerate(((11, 150, 330, 74), (8, 80, 300, 70), (6, 20, 250, 62))):
    for k in range(n):
        a = k * math.tau / n + ring * 0.4 + R.uniform(-0.2, 0.2)
        leaf(C + math.cos(a) * r0, C + math.sin(a) * r0, a + R.uniform(-0.35, 0.35), L * R.uniform(0.8, 1.05), W * R.uniform(0.85, 1.15), int([112, 146, 182][ring] * R.uniform(0.88, 1.12)))
Image.merge("LA", (rgb, alpha)).resize((256, 256), Image.LANCZOS).save(sys.argv[1])
