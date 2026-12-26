"""Makes the Linux program out of the finished Windows one: Godot's own Linux player with the very same pack of the game on its end. Both versions hold
the same game to the last byte that way, and the second part fits either of them.

usage: linux.py build/JaxAndPipAdventures.exe <linux_release.x86_64 of the same Godot version> build/JaxAndPipAdventures.x86_64
"""
import os, struct, sys

exe, player, out = sys.argv[1:4]
d = open(exe, "rb").read()
size, magic = struct.unpack("<QI", d[-12:])
assert magic == 0x43504447, "no pack on the end of the Windows program"
pack = d[len(d) - 12 - size:-12]
assert struct.unpack("<I", pack[:4])[0] == magic, "that is not where the pack begins"
p = open(player, "rb").read()
assert p[:4] == b"\x7fELF", "that is not a Linux program"
# The player looks for the pack from the end of the file, where its length stands, and wants it on a round place
p += b"\0" * (-len(p) % 16)
pack += b"\0" * (-(len(pack) + 12) % 8)
with open(out, "wb") as f:
    f.write(p + pack + struct.pack("<QI", len(pack), magic))
os.chmod(out, 0o755)
print("linux: %.1f MB, of which %.1f MB are the game" % (os.path.getsize(out) / 1e6, len(pack) / 1e6))
