"""Repacks the imported models in .godot/imported so that they take less room, without changing what is in them.

Godot saves an imported scene as many 4 KB pieces, each squeezed on its own, which finds little to squeeze. The format also
allows one big piece, and the ordinary engine reads it. Run after an import and before an export: python3 tools/dev/repack.py
Needs the zstandard package. Running it twice is harmless.
"""
import glob, hashlib, os, re, struct, sys
import zstandard

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def unpack(d):
    mode, block, total = struct.unpack("<III", d[4:16])
    assert mode == 2, "not zstd"
    n = total // block + 1
    sizes = struct.unpack("<%dI" % n, d[16:16 + 4 * n])
    at, out, z = 16 + 4 * n, [], zstandard.ZstdDecompressor()
    for i, s in enumerate(sizes):
        want = block if i < n - 1 else total % block
        if want:
            out.append(z.decompress(d[at:at + s], max_output_size=want))
        at += s
    raw = b"".join(out)
    assert len(raw) == total
    return raw


def pack(raw):
    body = zstandard.ZstdCompressor(level=19).compress(raw)
    return b"RSCC" + struct.pack("<IIII", 2, len(raw) + 1, len(raw), len(body)) + body + b"RSCC"


def main():
    before = after = changed = 0
    for imp in glob.glob(os.path.join(ROOT, "assets/**/*.import"), recursive=True):
        m = re.search(r'path="res://(\.godot/imported/[^"]+\.scn)"', open(imp).read())
        if not m:
            continue
        p = os.path.join(ROOT, m.group(1))
        old = open(p, "rb").read()
        if old[:4] != b"RSCC":
            continue
        before += len(old)
        block, total = struct.unpack("<II", old[8:16])
        if block > total:
            after += len(old)
            continue
        raw = unpack(old)
        new = pack(raw)
        assert unpack(new) == raw
        if len(new) >= len(old):
            after += len(old)
            continue
        tmp = p + ".tmp"
        open(tmp, "wb").write(new)
        os.replace(tmp, p)
        sums = os.path.splitext(p)[0] + ".md5"
        s = open(sums).read()
        open(sums, "w").write(re.sub(r'dest_md5="[0-9a-f]+"', 'dest_md5="%s"' % hashlib.md5(new).hexdigest(), s))
        after += len(new)
        changed += 1
    print("repacked %d files: %.1f MB -> %.1f MB" % (changed, before / 1e6, after / 1e6))


if __name__ == "__main__":
    main()
