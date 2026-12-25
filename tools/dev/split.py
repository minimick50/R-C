"""Takes part of the game out of the exported program and puts it in a pack of its own, so that neither download passes the 100 MB that
GitHub allows a file. Not one file is changed: every byte that was in the program is in one of the two afterwards, and that is checked.

usage: split.py build/JaxAndPipAdventures.exe build/JaxAndPipAdventures_Part2.pck

What goes: the models of places, the bosses, and the music of the worlds. Everything the title screen needs stays, and so does anything
that a script loads with preload(), because scripts are read before the second pack is. Each half carries a mark made from what is in the
second one, so that autoload/parts.gd can tell when the two do not belong together.
"""
import glob, hashlib, os, re, struct, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MOVES = re.compile(r"assets/(models/(outlands|space|krell|devices|ruins|farm|gloom|fair|makers|golf|post|town|undermail|cabin|sky|wrecks)/|models/(boss_|colossus)|music/(?!st_|explore\.))")
STEP = 16


def read(d, base):
    """The files of a pack, as [name, bytes, flags]."""
    magic, version, *_ = struct.unpack("<5I", d[base:base + 20])
    flags, files_at, listing = struct.unpack("<IQQ", d[base + 20:base + 40])
    assert magic == 0x43504447 and version == 3 and flags & 1 == 0, "a kind of pack this has not been tried on"
    start = base + files_at if flags & 2 else files_at
    p = base + listing
    n, = struct.unpack("<I", d[p:p + 4])
    p += 4
    out = []
    for _ in range(n):
        k, = struct.unpack("<I", d[p:p + 4])
        name = d[p + 4:p + 4 + k].rstrip(b"\0").decode()
        p += 4 + k
        at, long = struct.unpack("<QQ", d[p:p + 16])
        md5, fl = d[p + 16:p + 32], struct.unpack("<I", d[p + 32:p + 36])[0]
        p += 36
        body = d[start + at:start + at + long]
        assert hashlib.md5(body).digest() == md5, name
        out.append([name, body, fl])
    return out


def write(head, files):
    """A pack with the same header as the one it came from. Places are counted from its own start."""
    top = 112
    body, rows = bytearray(), []
    for name, b, fl in files:
        body += b"\0" * (-len(body) % STEP)
        rows.append((name, len(body), len(b), hashlib.md5(b).digest(), fl))
        body += b
    body += b"\0" * (-len(body) % STEP)
    listing = struct.pack("<I", len(rows))
    for name, at, long, md5, fl in rows:
        n = name.encode()
        n += b"\0" * (-len(n) % 4)
        listing += struct.pack("<I", len(n)) + n + struct.pack("<QQ", at, long) + md5 + struct.pack("<I", fl)
    return head[:20] + struct.pack("<IQQ", 2, top, top + len(body)) + b"\0" * (top - 40) + bytes(body) + listing


exe, pack = sys.argv[1:3]
d = open(exe, "rb").read()
size, magic = struct.unpack("<QI", d[-12:])
assert magic == 0x43504447, "no pack on the end of this file"
base = len(d) - 12 - size
files = read(d, base)
have = {f[0] for f in files}

stay = set()
for f in glob.glob(ROOT + "/**/*.gd", recursive=True) + glob.glob(ROOT + "/**/*.tscn", recursive=True) + glob.glob(ROOT + "/**/*.gdshader", recursive=True):
    if "/tools/" not in f and "/.godot" not in f:
        t = open(f).read()
        stay |= set(re.findall(r'preload\("res://(assets/[^"]+)"', t))
        if not f.endswith(".gd"):
            stay |= set(re.findall(r'res://(assets/[^"]+)"', t))
going = set()
for name, b, _ in files:
    if name.endswith(".import") and MOVES.match(name) and name[:-7] not in stay:
        made = re.search(r'path(?:\.\w+)?="res://([^"]+)"', b.decode()).group(1)
        assert made in have, made
        going |= {name, made}
two = [f for f in files if f[0] in going]
one = [f for f in files if f[0] not in going]
mark = hashlib.sha256(b"".join(f[0].encode() + hashlib.md5(f[1]).digest() for f in sorted(two))).hexdigest()[:16].encode()
head = d[base:base + 40]
new_two = write(head, two + [["part2.txt", mark, 0]])
new_one = write(head, one + [["part2_wanted.txt", mark, 0]])
new_one += b"\0" * (-(base + len(new_one) + 12) % 8)

# Windows finds the pack through a section of the program called "pck", which says where it starts and how long it is
prog = bytearray(d[:base])
pe, = struct.unpack("<I", prog[0x3C:0x40])
count, = struct.unpack("<H", prog[pe + 6:pe + 8])
opt, = struct.unpack("<H", prog[pe + 20:pe + 22])
rows = [pe + 24 + opt + 40 * k for k in range(count)]
row = [r for r in rows if prog[r:r + 8].rstrip(b"\0") == b"pck"]
assert len(row) == 1 and struct.unpack("<I", prog[row[0] + 20:row[0] + 24])[0] == base
prog[row[0] + 16:row[0] + 20] = struct.pack("<I", len(new_one) + 12)
out = bytes(prog) + new_one + struct.pack("<QI", len(new_one), 0x43504447)

again = {n: b for n, b, _ in read(out, base)}
again.update({n: b for n, b, _ in read(new_two, 0)})
assert again.pop("part2.txt") == mark and again.pop("part2_wanted.txt") == mark
assert again == {n: b for n, b, _ in files}, "something was lost"
open(exe, "wb").write(out)
open(pack, "wb").write(new_two)
print("split: %d files stay (%.1f MB), %d go to the second part (%.1f MB), mark %s" % (len(one), len(out) / 1e6, len(two), len(new_two) / 1e6, mark.decode()))
