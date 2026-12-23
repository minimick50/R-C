"""Wraps the very long lines of the game's scripts, and changes nothing else.

A line is only broken after a comma inside brackets, where GDScript takes no notice of a new line, and never inside a function
written on the spot. Where there is a choice it breaks between whole items rather than in the middle of one, and
where a break would not help, as with one long sentence, it leaves the line alone. Afterwards the
pieces of every line are laid end to end and compared with what it was.

usage: python3 tools/dev/wrap.py [--try]        from the project folder; --try only counts
"""
import glob, re, sys

LONG, WIDE, TAB = 160, 140, 4
OPEN, SHUT = "([{", ")]}"


def width(s):
    return sum(TAB if c == "\t" else 1 for c in s)


def scan(line):
    """Every comma that may be broken after, as (position, depth); the depth at the end; whether a function is left open; where a comment starts."""
    commas, depth, i, n = [], 0, 0, len(line)
    spot = []                       # depths at which a function written on the spot is open
    comment = -1
    while i < n:
        c = line[i]
        if c in "\"'":
            j = i + 1
            while j < n and line[j] != c:
                j += 2 if line[j] == "\\" else 1
            i = j + 1
            continue
        if c == "#":
            comment = i
            break
        if c in OPEN:
            depth += 1
        elif c in SHUT:
            depth -= 1
            while spot and spot[-1] > depth:
                spot.pop()
        elif c == "," and spot and spot[-1] == depth:
            spot.pop()
            commas.append((i + 1, depth))
        elif c == "," and not spot:
            commas.append((i + 1, depth))
        elif line.startswith("func", i) and depth and re.match(r"func\s*\(", line[i:]) and (i == 0 or not line[i - 1].isalnum()):
            # past its own brackets, so that the commas between its inputs are left alone
            j, d = line.index("(", i), 0
            while j < n:
                d += (line[j] in OPEN) - (line[j] in SHUT)
                j += 1
                if d == 0:
                    break
            spot.append(depth)
            i = j
            continue
        i += 1
    return commas, depth, bool(spot), comment


def wrap(line, table):
    commas, end, spot, comment = scan(line)
    if spot or comment >= 0:
        return [line]
    floor = 0 if table else 1
    commas = [(p, d) for p, d in commas if d >= floor and p < len(line)]
    lead = re.match(r"\t*", line).group(0)
    more = lead if table else lead + ("\t\t" if line.endswith(":") else "\t")
    out, at, first = [], 0, True
    while True:
        rest = line[at:].lstrip(" ") if not first else line
        lay = rest if first else more + rest
        if width(lay) <= WIDE:
            out.append(lay)
            return out
        skip = at + (len(line[at:]) - len(line[at:].lstrip(" ")) if not first else 0)
        room = WIDE - (0 if first else width(more))
        fit = [(p, d) for p, d in commas if p > skip and width(line[skip:p]) <= room]
        if not fit:
            later = [(p, d) for p, d in commas if p > skip]
            if not later:
                out.append(lay)
                return out
            fit = later[:1]
        good = [c for c in fit if width(line[skip:c[0]]) >= room * 0.5] or fit
        low = min(d for _, d in good)
        cut = max(p for p, d in good if d == low)
        # Not worth it where hardly anything goes on the first line and the rest is too long all the same, nor inside a small call in a condition
        after = min([p for p, _ in commas if p > cut] + [len(line)])
        if cut - skip < room * 0.35 and width(line[cut:after]) > room or line.endswith(":") and cut - skip < room * 0.5:
            out.append(lay)
            return out
        out.append(("" if first else more) + line[skip:cut])
        at, first = cut, False


def same(line, new):
    """The pieces, end to end, are the line: only the spaces where it was broken are gone."""
    at = 0
    for piece in new:
        core = piece if at == 0 else piece.lstrip("\t")
        while at and line[at] == " ":
            at += 1
        assert line.startswith(core, at), line
        at += len(core)
    assert at == len(line), line


def main():
    dry = "--try" in sys.argv
    broken = left = files = 0
    for p in sorted(glob.glob("scripts/**/*.gd", recursive=True) + glob.glob("autoload/*.gd")):
        text = open(p).read()
        out, depth, before, quote = [], 0, "", False
        for line in text.split("\n"):
            # A long text over several lines is none of our business
            if quote or line.count('"""') % 2:
                quote = quote != bool(line.count('"""') % 2)
                out.append(line)
                continue
            table = depth > 0 and before.rstrip().endswith((",", "[", "{", "("))
            new = [line]
            if width(line) > LONG and not line.lstrip().startswith("#") and not before.endswith("\\") and not line.endswith("\\"):
                new = wrap(line, table)
                same(line, new)
                broken += len(new) > 1
                left += len(new) == 1
            out += new
            code = line
            _, d, _, comment = scan(line)
            depth = max(depth + d, 0)
            if comment >= 0:
                code = line[:comment]
            if code.strip():
                before = code
        fresh = "\n".join(out)
        assert re.sub(r"\s", "", fresh) == re.sub(r"\s", "", text), p
        if fresh != text:
            files += 1
            if not dry:
                open(p, "w").write(fresh)
    print("%d long lines wrapped in %d files, %d left as they are" % (broken, files, left))


if __name__ == "__main__":
    main()
