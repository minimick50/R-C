"""Lists functions, variables, constants and signals in the game's scripts whose name turns up nowhere else.

usage: python3 tools/dev/unused.py      A name that only the tests use is marked. Read what it finds before taking anything out.
"""
import collections
import os
import re

ENGINE = set("_ready _process _physics_process _input _unhandled_input _draw _init _notification _exit_tree _enter_tree _gui_input _static_init _to_string "
             "_get_minimum_size _unhandled_key_input _make_custom_tooltip".split())


def texts(top, kinds):
    for r, d, fs in os.walk(top):
        d[:] = [x for x in d if not x.startswith(".") and x not in ("build", "dist", "assets", "docs")]
        for f in fs:
            if f.endswith(kinds):
                p = os.path.join(r, f)
                yield p, open(p, encoding="utf-8").read()


game = {p: s for t in ("scripts", "autoload") for p, s in texts(t, ".gd")}
rest = "\n".join(s for t in ("scenes",) for _, s in texts(t, (".tscn", ".gd"))) + open("project.godot").read()
tests = "\n".join(s for _, s in texts("tools", ".gd")) + open("_test.gd").read()
names = collections.Counter(re.findall(r"\w+", "\n".join(game.values()) + rest))
for p, s in sorted(game.items()):
    for m in re.finditer(r"^\s*(?:static )?(func|var|const|signal) (\w+)", s, re.M):
        if m[2] not in ENGINE and names[m[2]] == 1:
            print(p, m[1], m[2], "(a test uses it)" if re.search(r"\b%s\b" % m[2], tests) else "")

# A private name may be used in another file that has one of the same name: these turn up once in their own file and nobody reaches for them from outside
every = "\n".join(game.values()) + rest
for p, s in sorted(game.items()):
    mine = collections.Counter(re.findall(r"\w+", s))
    for m in re.finditer(r"^\s*(?:static )?(func|var|const) (_\w+)", s, re.M):
        n = m[2]
        if n not in ENGINE and mine[n] == 1 and names[n] > 1 and not re.search(r'[.]%s\b|"%s"' % (n, n), every):
            kids = [q for q, t in game.items() if q != p and re.search(r"^extends (%s)\b" % (re.search(r"class_name (\w+)", s) or [0, "-"])[1], t, re.M) and n in t]
            if not kids:
                print(p, m[1], n, "(private)", "(a test uses it)" if re.search(r"\b%s\b" % n, tests) else "")
