"""Squeezes the scripts inside an exported exe as hard as zstd goes (Godot uses its lightest setting). Nothing in the file moves: each
script is written back where it was, shorter, with zeros after it, which the zip then packs away to nothing. Needs the zstandard module.
usage: squeeze_scripts.py build/JaxAndPipAdventures.exe"""
import hashlib, struct, sys
import zstandard

path = sys.argv[1]
f = open(path, "r+b")
f.seek(0, 2)
end = f.tell()
f.seek(end - 12)
size, magic = struct.unpack("<QI", f.read(12))
assert magic == 0x43504447, "no pck on the end of this file"
base = end - 12 - size
f.seek(base)
_, version, *_ = struct.unpack("<5I", f.read(20))
flags, files_at = struct.unpack("<IQ", f.read(12))
assert version == 3 and flags & 1 == 0, "a kind of pck this has not been tried on"
listing, = struct.unpack("<Q", f.read(8))
f.seek(base + listing)
count, = struct.unpack("<I", f.read(4))
todo = []
for _ in range(count):
    n, = struct.unpack("<I", f.read(4))
    name = f.read(n).rstrip(b"\0").decode()
    entry = f.tell()
    at, long = struct.unpack("<QQ", f.read(16))
    f.read(20)
    if name.endswith(".gdc"):
        todo.append((name, entry, at, long))
start = base + files_at if flags & 2 else files_at
saved = 0
for name, entry, at, long in todo:
    f.seek(start + at)
    old = f.read(long)
    f.seek(entry + 16)
    assert hashlib.md5(old).digest() == f.read(16), name
    assert old[:4] == b"GDSC", name
    plain, = struct.unpack("<I", old[8:12])
    if plain == 0:
        continue
    text = zstandard.ZstdDecompressor().decompress(old[12:], max_output_size=plain)
    new = old[:12] + zstandard.ZstdCompressor(level=22).compress(text)
    assert zstandard.ZstdDecompressor().decompress(new[12:], max_output_size=plain) == text and len(text) == plain, name
    if len(new) >= long:
        continue
    f.seek(start + at)
    f.write(new + b"\0" * (long - len(new)))
    f.seek(entry + 8)
    f.write(struct.pack("<Q", len(new)) + hashlib.md5(new).digest())
    saved += long - len(new)
f.close()
print("squeezed %d scripts, %d bytes smaller" % (len(todo), saved))
