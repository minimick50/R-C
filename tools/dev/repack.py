"""Repacks the imported models in .godot/imported so that they take less room, without changing what is in them.

Godot saves an imported scene as many 4 KB pieces, each squeezed on its own with zstd, which finds little to squeeze. The format
also allows one big piece, and Brotli, which packs a mesh about an eighth smaller; the ordinary engine reads both. Every file is
unpacked again and compared before it is kept. Run after an import and before an export: python3 tools/dev/repack.py
Needs the zstandard and brotli packages. Running it twice is harmless.
"""
import glob, hashlib, os, re, struct
from concurrent.futures import ProcessPoolExecutor
import brotli, zstandard

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


ZSTD, BROTLI = 2, 4


def unpack(d):
    mode, block, total = struct.unpack("<III", d[4:16])
    assert mode in (ZSTD, BROTLI), "packed in some other way"
    n = total // block + 1
    sizes = struct.unpack("<%dI" % n, d[16:16 + 4 * n])
    at, out, z = 16 + 4 * n, [], zstandard.ZstdDecompressor()
    for i, s in enumerate(sizes):
        want = block if i < n - 1 else total % block
        if want:
            piece = d[at:at + s]
            out.append(brotli.decompress(piece) if mode == BROTLI else z.decompress(piece, max_output_size=want))
        at += s
    raw = b"".join(out)
    assert len(raw) == total
    return raw


def pack(raw):
    body = brotli.compress(raw, quality=11, lgwin=24)
    return b"RSCC" + struct.pack("<IIII", BROTLI, len(raw) + 1, len(raw), len(body)) + body + b"RSCC"


def repack(p):
    """Returns the size before and after."""
    old = open(p, "rb").read()
    if old[:4] != b"RSCC" or struct.unpack("<I", old[4:8])[0] == BROTLI:
        return len(old), len(old)
    raw = unpack(old)
    new = pack(raw)
    assert unpack(new) == raw, p
    if len(new) >= len(old):
        return len(old), len(old)
    open(p + ".tmp", "wb").write(new)
    os.replace(p + ".tmp", p)
    sums = os.path.splitext(p)[0] + ".md5"
    s = open(sums).read()
    open(sums, "w").write(re.sub(r'dest_md5="[0-9a-f]+"', 'dest_md5="%s"' % hashlib.md5(new).hexdigest(), s))
    return len(old), len(new)


def main():
    paths = []
    for imp in glob.glob(os.path.join(ROOT, "assets/**/*.import"), recursive=True):
        m = re.search(r'path="res://(\.godot/imported/[^"]+\.scn)"', open(imp).read())
        if m:
            paths.append(os.path.join(ROOT, m.group(1)))
    with ProcessPoolExecutor() as pool:
        done = list(pool.map(repack, paths, chunksize=4))
    print("repacked %d files: %.1f MB -> %.1f MB" % (sum(a != b for a, b in done), sum(a for a, _ in done) / 1e6, sum(b for _, b in done) / 1e6))


if __name__ == "__main__":
    main()
