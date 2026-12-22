"""Packs tileable surface textures into one small image per surface for shaders/surf.gdshader and shaders/ground.gdshader.

Channels: R, G = normal map (OpenGL, +Y up), B = brightness variation (0.5 = no change), A = roughness variation (0.5 = no
change), or height for the ground surfaces. Colour always comes from the material's own tint, so photo sources stay clean and
bright. Sources: CC0 sets by ambientCG and Poly Haven, plus surfaces generated here (skin, fur, chitin, glyph).

usage: python pack_textures.py <source_dir> <out_dir>
"""
import os
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

# name: (source set, size, normal strength (rms slope), brightness contrast, softening in pixels, alpha is height)
SETS = {
    "grain": ("plaster_white", 512, 0.055, 0.30, 0.8, False),
    "plaster": ("plaster_white", 512, 0.10, 0.45, 0.9, False),
    "concrete": ("concrete_cracked", 512, 0.09, 0.60, 0.8, False),
    "slabs": ("concrete_panels", 512, 0.10, 0.80, 0.6, False),
    "metal": ("metal_brushed", 512, 0.030, 0.55, 0.4, False),
    "steel": ("metal_worn_steel", 512, 0.030, 0.90, 0.6, False),
    "paint": ("painted_metal_white_chipped", 512, 0.050, 0.30, 1.0, False),
    "hull": ("hull_panels_mixed", 512, 0.110, 0.55, 0.4, False),
    "plates": ("hull_riveted", 512, 0.120, 0.60, 0.4, False),
    "deck": ("deck_plate", 512, 0.140, 0.60, 0.4, False),
    "grate": ("deck_grate", 512, 0.200, 0.80, 0.4, False),
    "hexmesh": ("mesh_hex", 512, 0.180, 0.70, 0.4, False),
    "corrugated": ("corrugated_painted", 512, 0.260, 0.40, 0.6, False),
    "rust": ("metal_rust_full", 512, 0.080, 0.90, 0.8, False),
    "copper": ("metal_copper_patina", 512, 0.040, 0.80, 1.0, False),
    "planks": ("planks_grey", 512, 0.130, 0.80, 0.8, False),
    "planks_dark": ("planks_brown", 512, 0.180, 0.80, 0.9, False),
    "planks_pale": ("planks_pale", 512, 0.110, 0.70, 0.7, False),
    "bark": ("bark_rough", 512, 0.260, 0.90, 1.0, False),
    "bark_pale": ("bark_pale", 512, 0.260, 0.70, 1.0, False),
    "rock": ("rock_chunky_grey", 1024, 0.200, 0.70, 1.4, True),
    "rock_blue": ("rock_chunky_blue", 1024, 0.200, 0.70, 1.4, True),
    "rock_dark": ("rock_dark_blue", 1024, 0.260, 0.60, 1.4, True),
    "cliff": ("cliff_strata_grey", 1024, 0.270, 0.75, 1.3, True),
    "cliff_red": ("cliff_strata_red", 1024, 0.230, 0.80, 1.3, True),
    "sandstone": ("cliff_sandstone", 1024, 0.260, 0.70, 1.4, True),
    "cliff_white": ("cliff_strata_white", 1024, 0.200, 0.60, 1.3, True),
    "basalt": ("lava_crust", 1024, 0.280, 0.60, 1.4, True),
    "lava": ("lava_molten", 512, 0.120, 1.00, 1.0, True),
    "cracks": ("lava_cracks", 1024, 0.210, 0.90, 1.0, True),
    "sand": ("sand_dune_ripples", 1024, 0.130, 0.60, 1.0, True),
    "sand_fine": ("sand_dimpled", 512, 0.130, 0.55, 1.0, True),
    "beach": ("sand_smooth", 512, 0.080, 0.55, 1.0, True),
    "snow": ("snow_soft", 1024, 0.080, 0.40, 1.2, True),
    "snow_rock": ("snow_patchy_rock", 1024, 0.140, 0.80, 1.2, True),
    "ice": ("ice_cracked_large", 1024, 0.030, 0.90, 0.8, True),
    "grass": ("grass_lawn", 512, 0.120, 0.80, 0.8, True),
    "clover": ("grass_clover", 512, 0.150, 0.90, 0.8, True),
    "moss": ("moss", 512, 0.150, 0.80, 1.0, True),
    "dirt": ("dirt_brown", 512, 0.140, 0.80, 1.0, True),
    "soil": ("soil_dark", 512, 0.160, 0.80, 1.0, True),
    "red_ground": ("ground_red", 1024, 0.120, 0.70, 1.0, True),
    "forest": ("forest_floor", 1024, 0.160, 0.80, 1.0, True),
    "mud": ("mud_cracked", 1024, 0.180, 0.80, 1.0, True),
    "pebbles": ("pebbles", 512, 0.250, 0.80, 0.8, True),
    "rubble": ("rubble_blue", 512, 0.200, 0.80, 0.8, True),
    "paving": ("paving_stone", 512, 0.180, 0.70, 0.7, True),
    "cobble": ("cobble_rough", 512, 0.260, 0.70, 0.8, True),
    "bricks": ("cobble_blue", 512, 0.300, 0.70, 0.8, True),
    "canvas": ("fabric_canvas", 512, 0.160, 0.50, 0.7, False),
    "weave": ("fabric_weave", 512, 0.170, 0.50, 0.6, False),
    "quilt": ("fabric_quilted", 512, 0.170, 0.70, 0.7, False),
    "leather": ("leather_brown", 512, 0.080, 0.60, 0.7, False),
    "rubber": ("rubber", 512, 0.090, 0.50, 0.6, False),
    "plastic": ("plastic_scuffed", 512, 0.035, 0.35, 0.8, False),
    "tiles": ("roof_tiles_terracotta", 512, 0.220, 0.60, 0.5, False),
    "slate": ("roof_scales_slate", 512, 0.200, 0.70, 0.7, False),
    "thatch": ("thatch", 512, 0.180, 0.80, 0.8, False),
    "solar": ("solar_panel", 512, 0.040, 1.00, 0.4, False),
}


def lin(x):
    return np.where(x <= 0.04045, x / 12.92, ((x + 0.055) / 1.055) ** 2.4)


def blur(a, s):
    if s <= 0:
        return a
    if a.ndim == 2:
        return ndi.gaussian_filter(a, s, mode="wrap")
    return np.stack([ndi.gaussian_filter(a[..., k], s, mode="wrap") for k in range(a.shape[2])], -1)


def load(path, size, mode):
    im = Image.open(path).convert(mode)
    im = im.resize((size, size), Image.LANCZOS)
    return np.asarray(im, np.float32) / 255.0


def centred(a, contrast, keep=0.18):
    """Rescales a map to mean 0.5 with a set spread, softly limiting the extremes."""
    a = a - a.mean()
    s = a.std() + 1e-6
    a = np.tanh(a / s * 0.8) / 0.8
    return np.clip(0.5 + a * keep * contrast, 0.0, 1.0)


def finish(nx, ny, lum, aux, strength):
    rms = np.sqrt((nx ** 2 + ny ** 2).mean()) + 1e-6
    k = strength / rms
    nx, ny = nx * k, ny * k
    m = np.sqrt(nx ** 2 + ny ** 2)
    lim = np.where(m > 0.9, 0.9 / np.maximum(m, 1e-6), 1.0)
    nx, ny = nx * lim, ny * lim
    aux = 0.08 + np.clip(aux, 0, 1) * 0.92      # never fully transparent, so no tool throws the colour away
    out = np.stack([nx * 0.5 + 0.5, ny * 0.5 + 0.5, lum, aux], -1)
    return Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype("uint8"), "RGBA")


def pack(src, size, strength, contrast, soft, height):
    n = load(src + "/NormalGL.jpg", size, "RGB") * 2.0 - 1.0
    c = lin(load(src + "/Color.jpg", size, "RGB"))
    lum = c @ np.array([0.2126, 0.7152, 0.0722], np.float32)
    lum = np.log(lum + 0.02)
    lum = lum - blur(lum, size * 0.22)          # even out large light and dark blotches so that tiling does not show
    med = ndi.median_filter(lum, size=5, mode="wrap")
    lum = blur(med * 0.65 + lum * 0.35, soft * 0.6)
    n = blur(n, soft * 0.8)
    n = n - n.mean((0, 1), keepdims=True) * np.array([1, 1, 0])
    if height and os.path.exists(src + "/Displacement.jpg"):
        a = load(src + "/Displacement.jpg", size, "L")
        a = a - blur(a, size * 0.2)
        lo, hi = np.percentile(a, [1, 99])
        aux = np.clip((a - lo) / max(hi - lo, 1e-5), 0, 1)
    else:
        r = load(src + "/Roughness.jpg", size, "L")
        aux = centred(blur(r, soft * 0.6), 1.0, 0.16)
    if not height and os.path.exists(src + "/AmbientOcclusion.jpg"):
        ao = load(src + "/AmbientOcclusion.jpg", size, "L")
        lum = lum + np.log(np.clip(ao, 0.2, 1.0)) * 0.8
    return finish(n[..., 0], n[..., 1], centred(lum, contrast), aux, strength)


# ---------------------------------------------------------------- surfaces made from scratch

def tile_noise(size, freq, seed, octaves=1, stretch=(1, 1)):
    rng = np.random.default_rng(seed)
    f = np.fft.fft2(rng.standard_normal((size, size)))
    ky = np.fft.fftfreq(size)[:, None] * size / stretch[1]
    kx = np.fft.fftfreq(size)[None, :] * size / stretch[0]
    k = np.sqrt(kx * kx + ky * ky)
    out = np.zeros((size, size))
    for o in range(octaves):
        fr = freq * 2 ** o
        band = np.exp(-((k - fr) / (fr * 0.45)) ** 2)
        a = np.real(np.fft.ifft2(f * band))
        out += a / (a.std() + 1e-9) * 0.5 ** o
    return out


def cells(size, count, seed, jitter=0.85):
    """Distances to the nearest and second nearest point on a wrapped, jittered grid (Worley noise)."""
    rng = np.random.default_rng(seed)
    pts = (np.stack(np.meshgrid(np.arange(count), np.arange(count)), -1) + 0.5 + (rng.random((count, count, 2)) - 0.5) * jitter) / count
    ids = rng.random((count, count))
    yy, xx = np.meshgrid(np.arange(size), np.arange(size), indexing="ij")
    u = (xx + 0.5) / size
    v = (yy + 0.5) / size
    ci = np.floor(u * count).astype(int)
    cj = np.floor(v * count).astype(int)
    d1 = np.full((size, size), 9.0)
    d2 = np.full((size, size), 9.0)
    idm = np.zeros((size, size))
    for dj in (-2, -1, 0, 1, 2):
        for di in (-2, -1, 0, 1, 2):
            p = pts[(cj + dj) % count, (ci + di) % count]
            px = p[..., 0] + np.floor((ci + di) / count)
            py = p[..., 1] + np.floor((cj + dj) / count)
            d = np.hypot(px - u, py - v) * count
            near = d < d1
            d2 = np.where(near, d1, np.minimum(d2, d))
            idm = np.where(near, ids[(cj + dj) % count, (ci + di) % count], idm)
            d1 = np.minimum(d1, d)
    return d1, d2, idm


def from_height(h, lum, aux, strength):
    ny = -(np.roll(h, -1, 0) - np.roll(h, 1, 0))
    nx = -(np.roll(h, -1, 1) - np.roll(h, 1, 1))
    return finish(nx, -ny * -1.0 if False else ny * -1.0, lum, aux, strength)


def made_skin(size=512):
    d1, d2, idm = cells(size, 46, 11)
    bump = np.clip(1.0 - d1 * 1.25, 0, 1) ** 0.7
    e1, e2, idb = cells(size, 13, 12)
    big = np.clip(1.0 - e1 * 1.5, 0, 1) ** 1.2 * (idb > 0.55)
    h = bump * 0.6 + big * 1.6 + tile_noise(size, 5, 13, 2) * 0.12
    lum = centred(bump * 0.5 + big * 0.6 + tile_noise(size, 4, 14, 2) * 0.25, 0.55)
    return from_height(h, lum, centred(-bump, 1.0, 0.14), 0.085)


def made_fur(size=512):
    a = tile_noise(size, 34, 21, 2, (1.0, 0.16))
    b = tile_noise(size, 9, 22, 2, (1.0, 0.3))
    h = a * 0.7 + b * 1.1
    return from_height(h, centred(h, 1.0), centred(-h, 1.0, 0.1), 0.20)


def made_chitin(size=512):
    d1, d2, idm = cells(size, 9, 31, 0.6)
    ridge = np.clip((d2 - d1) * 2.2, 0, 1)
    f1, f2, _ = cells(size, 40, 32)
    h = np.sqrt(ridge) * 2.2 + np.clip(1 - f1, 0, 1) * 0.25
    return from_height(h, centred(np.sqrt(ridge) + idm * 0.35, 0.8), centred(-ridge, 1.0, 0.12), 0.17)


def made_scales(size=512, rows=16):
    yy, xx = np.meshgrid(np.arange(size), np.arange(size), indexing="ij")
    best = np.full((size, size), -9.0)
    shade = np.zeros((size, size))
    s = size / rows
    rng = np.random.default_rng(41)
    tint = rng.random((rows, rows))
    for r in range(-1, rows + 2):
        for sgn in (0,):
            cy = r * s
            off = 0.5 * s if r % 2 else 0.0
            u = ((xx - off) / s) % 1.0 - 0.5
            col = (np.floor((xx - off) / s).astype(int)) % rows
            v = (yy - cy) / s
            inside = (np.hypot(u * 1.05, v * 0.62 - 0.02) < 0.55) & (v > -0.1) & (v < 1.1)
            hgt = (1.0 - np.hypot(u * 1.3, (v - 0.35) * 0.9)) + r * 0.0 - v * 0.55
            take = inside & (hgt > best)
            best = np.where(take, hgt, best)
            shade = np.where(take, tint[r % rows, col] * 0.4 + (1 - np.clip(v, 0, 1)) * 0.6, shade)
    best = np.where(best < -5, 0, best)
    best = blur(best, 1.0)
    return from_height(best, centred(shade, 0.7), centred(-shade, 1.0, 0.12), 0.20)


def made_glyph(size=512):
    """Builder stonework: bands of rounded, interlocking circuits cut into smooth slabs."""
    rng = np.random.default_rng(51)
    g = 16
    c = size // g
    img = np.zeros((size, size))

    def bar(x0, y0, x1, y1, w=0.16):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * c) + 1
        for k in range(n + 1):
            t = k / max(n, 1)
            cx, cy = (x0 + (x1 - x0) * t + 0.5) * c, (y0 + (y1 - y0) * t + 0.5) * c
            r = w * c
            ys = np.arange(int(cy - r - 1), int(cy + r + 2))
            xs = np.arange(int(cx - r - 1), int(cx + r + 2))
            yy, xx = np.meshgrid(ys, xs, indexing="ij")
            m = np.clip(r + 0.5 - np.hypot(yy + 0.5 - cy, xx + 0.5 - cx), 0, 1)
            img[yy % size, xx % size] = np.maximum(img[yy % size, xx % size], m)

    for _ in range(46):
        x, y = rng.integers(0, g, 2)
        for _ in range(rng.integers(2, 5)):
            if rng.random() < 0.5:
                nx, ny = x + rng.integers(-3, 4), y
            else:
                nx, ny = x, y + rng.integers(-3, 4)
            bar(x, y, nx, ny)
            x, y = nx, ny
        bar(x, y, x, y, 0.30)
    groove = blur(img, 0.8)
    joint = np.zeros((size, size))
    joint[: 3], joint[size // 2: size // 2 + 3] = 1, 1
    joint[:, : 3] = 1
    h = -groove * 1.0 - blur(joint, 1.0) * 1.4 + tile_noise(size, 30, 52, 2) * 0.03
    lum = np.clip(0.55 - groove * 0.22 - joint * 0.2 + tile_noise(size, 5, 53, 2) * 0.02, 0, 1)
    return from_height(h, lum, np.clip(groove, 0, 1), 0.14)      # alpha = the grooves, so they can be lit up


MADE = {"skin": made_skin, "fur": made_fur, "chitin": made_chitin, "scales": made_scales, "glyph": made_glyph}

IMPORT = '''[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=2
compress/high_quality=true
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map=2
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=0
process/fix_alpha_border=false
process/premult_alpha=false
process/normal_map_invert_y=false
process/size_limit=0
detect_3d/compress_to=0
'''

if __name__ == "__main__":
    src, out = sys.argv[1:3]
    only = set(sys.argv[3:])
    os.makedirs(out, exist_ok=True)
    for name, (folder, size, strength, contrast, soft, height) in SETS.items():
        if only and name not in only:
            continue
        im = pack(os.path.join(src, folder), size, strength, contrast, soft, height)
        im.save(os.path.join(out, name + ".png"), optimize=True)
        if not os.path.exists(os.path.join(out, name + ".png.import")):
            open(os.path.join(out, name + ".png.import"), "w").write(IMPORT)
        print(name, im.size)
    for name, fn in MADE.items():
        if only and name not in only:
            continue
        im = fn()
        im.save(os.path.join(out, name + ".png"), optimize=True)
        if not os.path.exists(os.path.join(out, name + ".png.import")):
            open(os.path.join(out, name + ".png.import"), "w").write(IMPORT)
        print(name, im.size, "made")
