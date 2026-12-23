"""Trims the pictures taken by portraits.gd and packs them for the rogues' gallery.

usage: python3 tools/dev/portraits.py <folder of rogue_*.png>      (needs Pillow)
"""
import glob
import os
import sys

from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "ui", "rogues")
SIDE = 400


def main(src):
    os.makedirs(OUT, exist_ok=True)
    for p in sorted(glob.glob(os.path.join(src, "rogue_*.png"))):
        im = Image.open(p).convert("RGBA")
        solid = im.getchannel("A").point(lambda a: 255 if a > 24 else 0)
        im = im.crop(solid.getbbox())
        k = (SIDE - 12) / max(im.size)
        im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
        card = Image.new("RGBA", (SIDE, SIDE), (0, 0, 0, 0))
        card.paste(im, ((SIDE - im.width) // 2, (SIDE - im.height) // 2))
        q = os.path.join(OUT, os.path.basename(p)[6:-4] + ".webp")
        card.save(q, quality=86, method=6)
        print(os.path.basename(q), os.path.getsize(q) // 1000, "KB")


if __name__ == "__main__":
    main(sys.argv[1])
