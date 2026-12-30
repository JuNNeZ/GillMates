#!/usr/bin/env python3
"""Builds Media/Nyfisk*.tga and Fiskeformer.lua: the hand-shaped fish in their natural colours, and
Media/Farvefisk*.tga and Farveformer.lua: the same fish as grey layers the addon tints (see colour.py).

drawings/ holds the approved drawing scripts. They run once per state (mouths, eyes, eyelids, side fins, folded sail),
and only the pixels that differ between states become moving parts. grow.py shapes the young fish and the weighed trophies. Needs Python 3 with Pillow and numpy, and Lua 5.1.
"""
import argparse, functools, pickle, shutil, subprocess, sys, tempfile
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor
from pathlib import Path
import numpy as np
import colour, grow

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
MEDIA = ROOT / "GillMates/Media"
FACTORS = {1: 0.66 / 1.2, 2: 0.83 / 1.2, 3: 1 / 1.2, 4: 1}
WIDTH = 1024
# Fully redrawn fish have no eyelids in the drawing: eye colours and the skin that covers them
BLINK = {6289: ("b4b37b 202c39 e5deae", "4e7184"), 6308: ("fff2c3 332b35", "68878a"), 13889: ("f7e6a3 1d2938", "527d9d"),
         13890: ("202833 f1de9e", "527e55"), 19975: ("bfaa67 2b2329 e2c986", "9a6344")}
BLINK[6645], BLINK[13891] = BLINK[6289], BLINK[13889]
GROUPS = (("E", ("e2", "e3", "e4", "l1", "l2")), ("M", ("m2", "m3", "m4")), ("P", ("p1", "p3", "p4")), ("F", ("fold",)))


def draw(lua, temp):
    states = temp / "states"
    states.mkdir()
    layers = temp / "layers"
    layers.mkdir()
    subprocess.run([lua, str(HERE / "export.lua"), states.as_posix()], cwd=ROOT, check=True)
    subprocess.run([lua, str(HERE / "layers.lua"), layers.as_posix()], cwd=ROOT, check=True)

    def one(table):
        key = f"{table.parent.name}-{table.stem}"
        stage = temp / key
        shutil.copytree(HERE / "drawings", stage / "work", ignore=shutil.ignore_patterns("__pycache__"))
        shutil.copytree(MEDIA, stage / "GillMates/GillMates/Media", ignore=shutil.ignore_patterns("Lyd", "Nyfisk*.tga", "Farvefisk*.tga", "Snegl.tga"))
        for folder in ("GillMates-Original/pixelstudie/laksehoved", "ti-fisk", "artsproeve-samtlige/formrunde"):
            (stage / "outputs" / folder).mkdir(parents=True)
        for name in ("gillmates-all-poses.tsv", "gillmates-original-poses.tsv"):
            shutil.copy(table, stage / "work" / name)
        target = temp / (key + ".pkl")
        subprocess.run([sys.executable, str(HERE / "render.py"), str(stage), str(target)], check=True)
        shutil.rmtree(stage)
        return key, pickle.loads(target.read_bytes())

    tables = [t for t in (*sorted(states.glob("*.tsv")), *sorted(layers.glob("*.tsv"))) if t.stem != "shapes"]
    with ThreadPoolExecutor(6) as pool:
        done = dict(pool.map(one, tables))
    drawn, runs = ({k.split("-")[1]: v for k, v in done.items() if k.startswith(kind)} for kind in ("states-", "layers-"))
    facts = {}
    for line in (layers / "facts.txt").read_text().splitlines():
        v = list(map(int, line.split()))
        facts[v[0]] = np.array(v[2:14], float).reshape(4, 3), v[1] == 1
    shapes = {}
    for line in (states / "shapes.tsv").read_text().splitlines():
        v = line.split("\t")
        shapes[int(v[0]), int(v[1])] = [float(x) for x in v[2:9]]
    return drawn, shapes, runs, facts


def pixels(entry):
    (w, h), raw = entry
    a = np.frombuffer(raw, np.uint8).reshape(h, w, 4).copy()
    a[a[..., 3] == 0] = 0
    return a


@functools.lru_cache(None)
def weights(n, size):
    t, step = np.zeros((size, n)), n / size
    for k in range(size):
        lo, hi = k * step, (k + 1) * step
        for j in range(int(lo), min(n, int(np.ceil(hi)))):
            t[k, j] = max(0, min(hi, j + 1) - max(lo, j)) / step
    return t


def small(a, factor, sharp, palette):
    """Young fish: averaged body in the colours the grown fish has, but eyes and mouth keep their own pixels."""
    if factor == 1:
        return a
    h, w = a.shape[:2]
    size = max(1, round(h * factor)), max(1, round(w * factor))
    ty, tx = weights(h, size[0]), weights(w, size[1])
    alpha = a[..., 3] / 255
    shrink = lambda m: ty @ m @ tx.T
    cover = shrink(alpha)
    rgb = np.dstack([shrink(a[..., c] * alpha) for c in range(3)]) / np.maximum(cover, 1e-6)[..., None]
    rgb = palette[(((rgb[:, :, None] - palette) ** 2) * (0.3, 0.59, 0.11)).sum(3).argmin(2)]
    iy = np.minimum(h - 1, ((np.arange(size[0]) + 0.5) * h / size[0]).astype(int))
    ix = np.minimum(w - 1, ((np.arange(size[1]) + 0.5) * w / size[1]).astype(int))
    near = a[iy][:, ix]
    solid = shrink((a[..., 3] > 0).astype(float)) >= 0.5
    out = np.zeros((*size, 4), np.uint8)
    out[..., :3] = rgb
    out[..., 3] = np.where(near[..., 3] > 0, near[..., 3], 255)
    keep = shrink(sharp.astype(float)) > 0.25
    out[keep & solid & (near[..., 3] > 0)] = near[keep & solid & (near[..., 3] > 0)]
    out[~solid] = 0
    return out


def blink(item, a):
    eyes, skin = BLINK[item]
    out, right = a.copy(), np.arange(a.shape[1]) > a.shape[1] / 2
    hit = np.zeros(a.shape[:2], bool)
    for code in eyes.split():
        hit |= (a[..., :3] == list(bytes.fromhex(code))).all(2) & (a[..., 3] > 0) & right
    assert 2 <= hit.sum() <= 14, (item, hit.sum())
    out[hit, :3] = list(bytes.fromhex(skin))
    return out


def differ(a, b):
    return (a != b).any(2)


def split(states, poses):
    """Every pixel goes to exactly one part, so the parts always add up to the drawing."""
    base = states["base"]
    free = np.ones(base.shape[:2], bool)
    masks = {}
    for name, members in GROUPS:
        masks[name] = np.any([differ(base, states[m]) for m in members if m in states] or [~free], 0) & free
        free &= ~masks[name]
    masks["S"] = np.any([differ(base, p) for p in poses], 0) & free
    masks["body"] = free & ~masks["S"]
    return masks


def part(image, mask):
    a = np.where(mask[..., None], image, 0).astype(np.uint8)
    ys, xs = np.nonzero(a[..., 3])
    if not len(ys):
        return None, 0, 0
    y, x = ys.min(), xs.min()
    return a[y:ys.max() + 1, x:xs.max() + 1], int(x), int(y)


class Sheet:
    def __init__(self):
        self.found, self.cells = {}, []

    def add(self, cut):
        key = (cut.shape, cut.tobytes())
        if key not in self.found:
            self.found[key] = len(self.cells)
            self.cells.append(cut)
        return self.found[key]

    def area(self):
        return sum((c.shape[0] + 1) * (c.shape[1] + 1) for c in self.cells)

    def pack(self):
        place, x, y, row = {}, 0, 0, 0
        for i in sorted(range(len(self.cells)), key=lambda i: (-self.cells[i].shape[0], -self.cells[i].shape[1])):
            h, w = self.cells[i].shape[:2]
            if x + w > WIDTH:
                x, y, row = 0, y + row + 1, 0
            place[i] = (x, y)
            x, row = x + w + 1, max(row, h)
        high = 256
        while high < y + row:
            high *= 2
        assert high <= 2048
        image = np.zeros((high, WIDTH, 4), np.uint8)
        for i, (x, y) in place.items():
            h, w = self.cells[i].shape[:2]
            image[y:y + h, x:x + w] = self.cells[i]
        return place, image


def bounds(images):
    solid = np.any([a[..., 3] > 0 for a in images], 0)
    ys, xs = np.nonzero(solid)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def eye_of(poses, states, grey):
    """The pixels that belong to the eye, whatever it looks at."""
    mask = split(states, poses)["E"]
    for layer in grey["eyes"] + grey["lids"]:
        mask = mask | (layer[..., 3] > 25)
    return mask


def cut(job):
    item, fish, raw, before, shapes, runs, was, facts, trophies = job
    stages, tinted = [], []
    grey = colour.measure(item, {n: [pixels(p) for p in v] for n, v in runs.items()}, {n: [pixels(p) for p in v] for n, v in was.items()},
                          facts, BLINK[item][0] if item in BLINK else None)
    poses = [pixels(p) for p in fish]
    states = {name: pixels(p) for name, p in raw.items()}
    if item in BLINK:
        states["l1"] = states["l2"] = blink(item, states["base"])
    if item in grow.SOURCE and grow.SOURCE[item][1]:
        poses, states = [grow.turned(a, grow.SOURCE[item][1]) for a in poses], {n: grow.turned(a, grow.SOURCE[item][1]) for n, a in states.items()}
    def shaped(poses, states, grey, **how):
        shape = grow.Shape(poses, grey["poses"], eye_of(poses, states, grey), **how)
        return [shape.natural(a, i) for i, a in enumerate(poses)], {n: shape.natural(a) for n, a in states.items()}, shape.grey(grey)

    if item in grow.FORM:
        how, spine = grow.FORM[item]
        poses, states, grey = shaped(poses, states, grey, spine=spine, **how)
    poses, states = grow.named(item, poses, states)
    adult = poses, states, grey
    palette = np.unique(np.concatenate([a[a[..., 3] > 200][:, :3] for a in (*poses, *states.values())]), axis=0).astype(float)
    old = bounds([pixels(p) for p in before])
    sizes = [(s, f, None) for s, f in FACTORS.items()] + [(5, 1, t) for t in trophies]
    for stage, factor, trophy in sizes:
        poses, states, grey = adult
        if trophy:
            poses, states, grey = shaped(*adult, **grow.giant(item, *trophy[1:]))
        elif stage < 4:
            poses, states, grey = shaped(*adult, **grow.child(item, stage))
        grown = split(states, poses)
        sharp = grown["E"] | grown["M"]
        grew = trophy[1] if trophy else factor
        p = [small(a, factor, sharp, palette) for a in poses]
        s = {n: small(a, factor, sharp, palette) for n, a in states.items()}
        if item in grow.SPOTTED:
            p, s = grow.spotted(item, stage, p, s, colour.scale(grey["poses"][0], factor, weights), split(s, p)["E"])
        m = split(s, p)
        for name, group in GROUPS: # a state must come back exactly from its parts
            for state in group:
                whole = np.where(m[name][..., None], s[state], s["base"])
                assert differ(whole, s[state]).sum() <= 24, (item, stage, state, differ(whole, s[state]).sum())
        for a in p:
            assert differ(np.where(m["S"][..., None], a, p[0]), a).sum() <= 16, (item, stage, differ(np.where(m["S"][..., None], a, p[0]), a).sum())
        # numbers for swimming and room: the old fish, stretched to the new outline
        w0, h0, half, up, down, mouth, length = shapes[item, 4]
        box = bounds(p + list(s.values()))
        wide, tall = (box[2] - box[0]) / (old[2] - old[0]), (box[3] - box[1]) / (old[3] - old[1])
        cx = (box[0] + box[2]) / 2 - ((old[0] + old[2]) / 2 - w0 / 2) * wide
        cy = (box[1] + box[3]) / 2 - ((old[1] + old[3]) / 2 - h0 / 2) * tall
        hw = int(np.ceil(max(cx - box[0], box[2] - cx))) + 1
        hh = int(np.ceil(max(cy - box[1], box[3] - cy))) + 1
        dx, dy = round(hw - cx), round(hh - cy)
        lip = box[2] + dx - hw - (old[2] - w0 / 2 - mouth) * grew
        head = [2 * hw, 2 * hh, *(max(1, round(v)) for v in (half * wide, up * tall, down * tall, lip, length * wide))]
        add = lambda image, name: (*part(image, m[name]), dx, dy)
        none = (None, 0, 0, 0, 0)
        body = add(s["base"], "body")
        cells = [add(a, "S") for a in p] + [none] * 4                          # tail, tail outline
        cells += [body, add(s["base"], "F"), none, none, none, none]           # fin, line, back, belly, nat, det
        cells += [add(s[n], "P") for n in ("p1", "base", "p3", "p4")] + [none] * 8
        cells += [add(s[n], "M") for n in ("base", "m2", "m3", "m4")]
        cells += [add(s[n], "E") for n in ("base", "e2", "e3", "e4", "l1", "l2")]
        if m["F"].any():
            cells += [body, add(s["fold"], "F")]
        name = trophy[0] if trophy else stage
        stages.append((name, head, cells))
        full = lambda a: a is not None and part(a, a[..., 3] > 0)
        layers = [full(a) for a in colour.cells(grey, factor, weights, stage, item)]
        tinted.append((name, head, [(*c, dx, dy) if c and c[0] is not None else none for c in layers]))
    return item, stages, tinted, facts[1]


def trophies(kin, zoom):
    """The weighed fish of one kind, lightest first. The heaviest and every second one below it carry the special part."""
    mine = sorted((size, item) for item, (parent, size) in zoom.items() if parent == kin)
    return [(item, size, (len(mine) - 1 - i) % 2 == 0) for i, (size, item) in enumerate(mine)]


def build(lua):
    with tempfile.TemporaryDirectory(prefix="gillmates-") as temp:
        drawn, shapes, runs, facts = draw(lua, Path(temp))
    fish, zoom, before = drawn["base"]
    for item, (kin, _) in grow.SOURCE.items():
        for d in (*drawn.values(), *runs.values()):
            d[0][item], d[2][item] = d[0][kin], d[2][kin]
        shapes.update({(item, s): v for (i, s), v in list(shapes.items()) if i == kin})
        facts[item] = facts[kin]
    jobs = [(i, fish[i], {n: d[0][i][0] for n, d in drawn.items()}, before[i], {k: v for k, v in shapes.items() if k[0] == i},
             {n: d[0][i] for n, d in runs.items()}, {n: d[2][i] for n, d in runs.items()}, facts[i], trophies(i, zoom)) for i in sorted(fish)]
    sheet, looks, grey, tints = [Sheet()], {}, [Sheet()], {}
    with ProcessPoolExecutor(6) as pool:
        for item, stages, tinted, anim in pool.map(cut, jobs):
            place = lambda s, rows: {name: (head, [(None if c[0] is None else s.add(c[0]), *c[1:]) for c in cells]) for name, head, cells in rows}
            for sheets, rows in ((sheet, stages), (grey, tinted)):
                if sheets[-1].area() + sum((c[0].shape[0] + 1) * (c[0].shape[1] + 1) for _, _, cells in rows for c in cells if c[0] is not None) > 1900 * WIDTH:
                    sheets.append(Sheet())
            looks[item] = len(sheet), False, place(sheet[-1], stages)
            tints[item] = len(grey), anim, place(grey[-1], tinted)
    return looks, zoom, sheet, tints, grey


def row(stage, place, sheet):
    head, cells = stage
    n = list(head)
    for i, x, y, dx, dy in cells:
        if i is None:
            n += [0] * 6
        else:
            h, w = sheet.cells[i].shape[:2]
            n += [*place[i], w, h, x + dx, y + dy]
    return '"' + " ".join(map(str, n)) + '"'


def texture(name, image):
    header = bytes([0, 0, 2]) + bytes(9) + WIDTH.to_bytes(2, "little") + image.shape[0].to_bytes(2, "little") + bytes([32, 0x28])
    (MEDIA / name).write_bytes(header + image[..., [2, 1, 0, 3]].tobytes())


def write(looks, zoom, sheet, tints, grey):
    top = ["-- Made by Source/pixelfish/build.py. Do not edit by hand.", "local _, ns = ...", "local looks = ns.looks"]
    for name, letter, fish, sheets, more in (("Nyfisk", "n", looks, sheet, "whole = true"), ("Farvefisk", "c", tints, grey, "anim = anim, split = true")):
        packed = [g.pack() for g in sheets]
        for i, (_, image) in enumerate(packed, 1):
            texture(f"{name}{i}.tga", image)
        lines = top + [
            "local high = { " + ", ".join(str(image.shape[0]) for _, image in packed) + " }",
            f'local function New(id, sheet, anim, a, b, c, d) looks["{letter}" .. id] = {{ file = "{name}" .. sheet .. ".tga", high = high[sheet], {more}, a, b, c, d }} end',
            "-- a weighed trophy: its own large drawing, on the same sheet as its kin",
            f'local function Trophy(id, kin, zoom, big) local k = looks["{letter}" .. kin]; looks["{letter}" .. id] = {{ kin = "{letter}" .. kin, zoom = zoom, file = k.file, high = k.high, anim = k.anim, whole = k.whole, split = k.split, big }} end']
        for item, (n, anim, stages) in fish.items():
            text = {key: row(stage, packed[n - 1][0], sheets[n - 1]) for key, stage in stages.items()}
            lines.append(f"New({item}, {n}, {str(anim).lower()},\n    " + ",\n    ".join(text[s] for s in FACTORS) + ")")
            lines += [f"Trophy({t}, {item}, {zoom[t][1]:.3f},\n    {text[t]})" for t in text if t > 4]
        (ROOT / "GillMates" / {"n": "Fiskeformer.lua", "c": "Farveformer.lua"}[letter]).write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
        print(f"{name}: {len(fish)} fish, {len(zoom)} trophies,", ", ".join(f"{len(g.cells)} parts in {WIDTH}x{image.shape[0]}" for g, (_, image) in zip(sheets, packed)))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lua", default=shutil.which("lua5.1") or "C:/Program Files (x86)/Lua/5.1/lua.exe")
    write(*build(parser.parse_args().lua))
