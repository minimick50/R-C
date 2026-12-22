"""Takes a needless copy of every point's position out of the rigid models, which makes them about a third smaller.

The surface shader places its patterns by each point's rest position. Models that bend need that written into them (as UV and
UV2); models that never bend do not, because the point itself is still where it was. shaders/surf.gdshader knows which is which:
UV2.y is 1 where the copy is there and 0 where it is not.

Run on a COPY of the project just before an export, never on the project itself:  python3 slim.py <copy of the project>
Needs numpy. Running it twice is harmless.
"""
import glob, json, os, struct, sys
import numpy as np

COMP = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
SIZE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def read(j, b, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    n, t = SIZE[a["type"]], np.dtype(COMP[a["componentType"]])
    at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    stride = v.get("byteStride", 0) or n * t.itemsize
    assert stride == n * t.itemsize, "interleaved"
    return np.frombuffer(b, t, a["count"] * n, at).reshape(a["count"], n)


def slim(path):
    d = open(path, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    b = d[28 + n:28 + n + struct.unpack("<I", d[20 + n:24 + n])[0]]
    bends = {x["mesh"] for x in j["nodes"] if "mesh" in x and "skin" in x}
    done = 0
    for k, m in enumerate(j["meshes"]):
        if k in bends or m.get("weights"):
            continue
        for p in m["primitives"]:
            at = p["attributes"]
            if p.get("targets") or "TEXCOORD_0" not in at or "TEXCOORD_1" not in at:
                continue
            pos, u, w = read(j, b, at["POSITION"]), read(j, b, at["TEXCOORD_0"]), read(j, b, at["TEXCOORD_1"])
            gap = np.stack([u[:, 0], 1.0 - u[:, 1], w[:, 0]], axis=1) - pos
            if np.abs(gap - gap.mean(axis=0)).max() > 2e-3 * max(1.0, np.abs(pos).max()) or np.abs(w[:, 1] - 1.0).max() > 1e-3:
                continue
            for q in ("TEXCOORD_0", "TEXCOORD_1", "TANGENT"):
                at.pop(q, None)
            done += 1
    if not done:
        return len(d), len(d), 0
    # Keep only what is still asked for
    used = {}

    def keep(i):
        if i not in used:
            used[i] = len(used)
        return used[i]
    for m in j["meshes"]:
        for p in m["primitives"]:
            p["attributes"] = {q: keep(i) for q, i in p["attributes"].items()}
            if "indices" in p:
                p["indices"] = keep(p["indices"])
            for t in p.get("targets", []):
                for q in t:
                    t[q] = keep(t[q])
    for s in j.get("skins", []):
        if "inverseBindMatrices" in s:
            s["inverseBindMatrices"] = keep(s["inverseBindMatrices"])
    for a in j.get("animations", []):
        for s in a["samplers"]:
            s["input"], s["output"] = keep(s["input"]), keep(s["output"])
    assert not j.get("images"), "pictures inside"
    acc, views, out = [None] * len(used), [], bytearray()
    for i, to in used.items():
        a = dict(j["accessors"][i])
        v = j["bufferViews"][a["bufferView"]]
        size = SIZE[a["type"]] * np.dtype(COMP[a["componentType"]]).itemsize * a["count"]
        at = v.get("byteOffset", 0) + a.pop("byteOffset", 0)
        while len(out) % 4:
            out.append(0)
        view = {"buffer": 0, "byteOffset": len(out), "byteLength": size}
        if "target" in v:
            view["target"] = v["target"]
        out += b[at:at + size]
        a["bufferView"] = len(views)
        views.append(view)
        acc[to] = a
    while len(out) % 4:
        out.append(0)
    j["accessors"], j["bufferViews"], j["buffers"] = acc, views, [{"byteLength": len(out)}]
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    new = struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(t) + 8 + len(out)) + struct.pack("<I4s", len(t), b"JSON") + t + struct.pack("<I4s", len(out), b"BIN\0") + bytes(out)
    open(path, "wb").write(new)
    return len(d), len(new), done


def main():
    root = os.path.abspath(sys.argv[1])
    assert not os.path.exists(os.path.join(root, ".git")), "that is the project itself: give me a copy"
    a = b = n = 0
    for p in sorted(glob.glob(os.path.join(root, "assets/models/**/*.glb"), recursive=True)):
        x, y, k = slim(p)
        a, b, n = a + x, b + y, n + (k > 0)
        if not k:
            print("kept whole:", os.path.relpath(p, root))
    print("slimmed %d models: %.1f MB -> %.1f MB" % (n, a / 1e6, b / 1e6))


if __name__ == "__main__":
    main()
