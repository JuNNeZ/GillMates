"""Growth: every part of a fish grows at its own rate, and markings are measured along the body instead of across the screen.

A change of shape is only a table of which old pixel every new pixel takes, so the natural drawing, the grey layers,
the eyes and every pose follow each other exactly. Reasons and sources for the numbers: VAEKST.md.
"""
import numpy as np

FIN, LINE, BACK, BELLY = 0, 1, 2, 3
YOUNG = {1: 1, 2: 0.62, 3: 0.3} # how much of the child is left at each size

# A one day old fish beside the adult: larger eye and head, slimmer body, and the special part of its kind still small
CHILD = {
    "perch": dict(head=1.08, eye=1.35, depth=0.87, fin=0.95), "salmon": dict(head=1.08, eye=1.4, depth=0.88, snout=0.8),
    "swift": dict(head=1.1, eye=1.35, depth=0.9, fin=0.8), "small": dict(head=1.05, eye=1.2, depth=0.92),
    "bill": dict(head=1.08, eye=1.3, depth=0.92, snout=0.75), "sail": dict(eye=1.3, depth=0.92, snout=0.75, back=0.65),
    "mahi": dict(head=1.05, eye=1.35, depth=0.86, hump=-0.1), "lobster": dict(eye=1.2, snout=0.72, claw=0.68),
    "cat": dict(eye=1.35, depth=0.88), "eel": dict(head=0.95, eye=1.2, depth=0.92), "squid": dict(eye=1.2, depth=0.94),
    "snapper": dict(head=1.06, eye=1.15, depth=0.87, back=0.9),
    "mud": dict(head=1.05, eye=1.2, depth=0.92, back=0.8), "armour": dict(head=1.08, eye=1.25, depth=0.92),
}
KIND = {i: kind for kind, ids in {
    "salmon": (8365, 8366, 13760, 13889, 13891, 21071, 21153), "swift": (6303, 6361, 16967, 16968, 19803, 19806),
    "small": (6291, 6317, 6522, 6643), "bill": (4603,), "sail": (16969,), "mahi": (16970,), "lobster": (13888,),
    "cat": (6308, 6647), "eel": (13422, 13757), "squid": (13755,), "mud": (6289, 6645, 19975), "armour": (13890,), "snapper": (13758, 13759, 13881),
}.items() for i in ids}

# Weighed trophies: what all of them have, and what only every second one carries on top of it, so they do not look alike
GIANT = {
    4603: (dict(depth=1.12, fin=1.05), dict(snout=1.18, fin=1.35)), 6289: (dict(depth=1.12, head=1.06), dict(back=1.45, head=1.1)),
    6308: (dict(depth=1.14, head=1.08, belly=0.05), dict(hump=0.2, belly=0.14)), 13758: (dict(depth=1.08), dict(hump=0.2, depth=1.12)),
    13889: (dict(depth=1.14), dict(hump=0.22, snout=1.25)), 13888: (dict(claw=1.18, snout=1.12), dict(claw=1.42, snout=1.35)),
    13893: (dict(depth=1.12, head=1.04), dict(hump=0.24, fin=1.15)),
}

# Fish whose first redrawing stayed too close to the old one: new body, and a long spiny back fin instead of the small one.
# fin: where it starts and ends along the body (0 tail, 1 nose), height as a share of the length, which end is highest
FORM = {
    13758: (dict(depth=1.16, hump=0.2, tail=0.72, snout=0.78), (0.13, 0.76, 0.17, 0.35)),
    13881: (dict(depth=1.12, hump=0.12, belly=0.12, tail=0.7, snout=0.78), (0.13, 0.76, 0.15, 0.35)),
    13759: (dict(depth=0.94, head=1.28, tail=1.05, trunk=0.98, snout=1.2, eye=1.2), (0.16, 0.74, 0.25, 0.85)),
    # Bloated fish are blown up like a balloon: the belly and back are pushed out to a round shape, with small fins and a small tail.
    # puff: how far the belly and the back reach from the middle, as shares of the length
    6643: (dict(puff=(0.34, 0.25), tail=0.8, fin=0.85), None), 6645: (dict(puff=(0.27, 0.15), fin=0.8), None),
    6647: (dict(puff=(0.35, 0.24), tail=0.85, fin=0.8), None), 8366: (dict(puff=(0.36, 0.27), tail=0.75, fin=0.8), None),
    13891: (dict(puff=(0.30, 0.20), tail=0.95, fin=0.85), None),
    # Greater Sagefish: the same animal as Sagefish, larger and deeper, with a tall crest all along the back
    21153: (dict(depth=1.3, size=1.22, hump=0.1, belly=0.1), (0.16, 0.86, 0.2, 0.72)),
}
FORM[13881][0].update(puff=(0.52, 0.44), fin=0.85)

# Fish drawn from the drawing of their kin, so it shows that they are the same animal. The second number turns the colours (degrees).
SOURCE = {13891: (13889, 0), 21153: (21071, -48)}
# Redgill is painted with its red gill. Skins need it as a marking of its own.
GILLED = (13758, 13881)
# Spots and speckles that the name promises: marking, colour and how strongly it covers the skin
SPOTTED = {4603: ("spots", (214, 168, 30), 0.8), 1467: ("freckle", (24, 44, 60), 0.75), 19807: ("speckle", (250, 226, 160), 0.85)}


def geometry(pose):
    """The back and belly line of the body, and the ends of it."""
    gain, _, alpha = pose
    body = (gain[..., BACK:].sum(2) > 12) & (alpha > 100)
    if body.sum() < 0.25 * (alpha > 100).sum():
        body = alpha > 100
    xs = np.nonzero(body.sum(0) > 1)[0]
    x = np.arange(xs.min(), xs.max() + 1)
    part = body[:, x]
    some = part.any(0)
    top = np.interp(x, x[some], part.argmax(0)[some])
    low = np.interp(x, x[some], (part.shape[0] - 1 - part[::-1].argmax(0))[some])
    n = max(1, round(len(x) / 45)) * 2 + 1
    even = lambda v: np.convolve(np.pad(v, n // 2, "edge"), np.ones(n) / n, "valid")
    return x[0], x[-1], even(top), even(low) + 1


def closest(mask, ys, xs, reach=1e9):
    """The pixel inside the mask nearest to each point, and whether it is within reach."""
    my, mx = np.nonzero(mask)
    if not len(my) or not len(ys):
        return ys, xs, np.zeros(len(ys), bool)
    far = (ys[:, None] - my) ** 2 + (xs[:, None] - mx) ** 2
    best = far.argmin(1)
    return my[best], mx[best], far.min(1) <= reach ** 2


def edges(solid):
    p = np.pad(solid, 1)
    return solid & ~(p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:])


def finer(paint):
    """Which old pixel each quarter of a pixel shows, with slanted edges kept slanted (the Scale2x rule, twice)."""
    index = np.arange(paint.size).reshape(paint.shape)
    flat = paint.ravel()
    for _ in range(2):
        p = np.pad(index, 1, "edge")
        up, down, left, right = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
        U, D, L, R = flat[up], flat[down], flat[left], flat[right]
        new = np.repeat(np.repeat(index, 2, 0), 2, 1)
        sharp = (U != D) & (L != R)
        for y, x, a, b, take in ((0, 0, U, L, up), (0, 1, U, R, up), (1, 0, D, L, down), (1, 1, D, R, down)):
            new[y::2, x::2] = np.where(sharp & (a == b), take, index)
        index = new
    return index


class Shape:
    """One new shape for a fish: tables from new pixels to old ones."""

    def __init__(self, naturals, poses, spot, size=1, head=1, trunk=1, tail=1, depth=1, fin=1, back=1, claw=1, eye=1, snout=1, hump=0, belly=0, puff=None, spine=None):
        grow, eye = eye, spot
        x0, x1, top, low = geometry(poses[0])
        h, w = eye.shape
        length = x1 + 1 - x0
        ys, xs = np.nonzero(eye)
        front = min(x1, xs.max() + 1) if len(xs) and xs.mean() > x0 + 0.6 * length else x0 + 0.88 * length
        cuts = np.array((0, x0, x0 + 0.18 * length, min(x0 + 0.72 * length, front - 1), front, w), float)
        rates = np.array((1, tail, trunk, head, snout), float)
        if not spine: # parts take room from each other, the whole keeps its length
            solid = np.nonzero((poses[0][2] > 0).any(0))[0]
            ends = np.array((solid[0], solid[-1] + 1), float)
            place = np.concatenate(([0], np.cumsum(np.diff(cuts) * rates)))
            rates = rates * (ends[1] - ends[0]) / np.diff(np.interp(ends, cuts, place))[0]
        place = np.concatenate(([0], np.cumsum(np.diff(cuts) * rates * size)))
        W = int(np.ceil(place[-1]))
        ox = np.interp(np.arange(W) + 0.5, place, cuts)
        column = np.arange(x0, x1 + 1) + 0.5
        T, B = np.interp(ox, column, top), np.interp(ox, column, low)
        middle, u = (T + B) / 2, (ox - x0) / length
        rise = np.clip(u / 0.45, 0, 1)
        inside = (u >= 0) & (u <= 1)
        deep = np.where(inside, 1 + (depth - 1) * rise * rise * (3 - 2 * rise), 1) * size
        deep = np.where(u > 1, (1 + (depth - 1)) * size if depth < 1 else size, deep)
        over = (middle - T) * deep * np.where(inside, 1 + hump * np.exp(-((u - 0.72) / 0.13) ** 2), 1)
        under = (B - middle) * deep * np.where(inside, 1 + belly * np.exp(-((u - 0.5) / 0.2) ** 2), 1)
        if puff:
            arc = length * size * np.sqrt(np.clip(1 - ((u - 0.52) / 0.44) ** 2, 0, None))
            under, over = np.maximum(under, puff[0] * arc), np.maximum(over, puff[1] * arc)
        base = np.median(middle)
        reach = max(fin, back, claw, depth, 1) * (1 + abs(hump) * 0.6) * size
        if puff:
            reach = max(reach, 1.2 * (puff[0] + puff[1]) * length * size / h + 0.6)
        H = int(np.ceil(h * reach)) + 12
        axis = H / 2 + (middle - base) * size
        dy = np.arange(H)[:, None] + 0.5 - axis
        side = np.where(u < 0, 1, np.where(u > 0.93, claw, fin)) * size
        above = np.where((u >= 0) & (u <= 0.93), fin * back * size, side)
        oy = np.where(dy < -over, T + (dy + over) / above, np.where(dy > under, B + (dy - under) / side,
            middle + dy * np.where(dy < 0, (middle - T) / np.maximum(over, 0.1), (B - middle) / np.maximum(under, 0.1))))
        self.fine = np.floor(oy * 4).astype(int), np.broadcast_to(np.floor(ox * 4).astype(int), (H, W))
        self.old, self.new = (h, w), (H, W)
        self.eye = np.full((H, W), -1)
        self.under = np.arange(h * w).reshape(h, w) # the skin behind the eye, for the drawings where eye and skin are one
        if len(xs):
            ey, ex = closest(~eye & (poses[0][2] > 100) & (poses[0][0].argmax(2) != LINE), ys, xs)[:2]
            self.under[ys, xs] = ey * w + ex
            y, x, hh, ww = ys.min(), xs.min(), np.ptp(ys) + 1, np.ptp(xs) + 1
            if grow > 1: # an eye may not outgrow the head it sits in, but there is always room for two pixels more
                j = min(W - 1, int(np.interp(x + ww / 2, cuts, place)))
                grow = min(grow, max((hh + 2) / hh, 0.5 * (over[j] + under[j]) / size / hh))
            nh, nw = max(1, round(hh * grow * size)), max(1, round(ww * grow * size))
            cx, cy = np.interp(x + ww / 2, cuts, place), y + hh / 2
            j = min(W - 1, int(cx))
            v = cy - middle[j]
            cy = axis[j] + (v * over[j] / max(middle[j] - T[j], 0.1) if v < 0 else v * under[j] / max(B[j] - middle[j], 0.1))
            ay, ax = round(cy - nh / 2), min(round(cx - nw / 2), W - nw)
            sy, sx = y + ((np.arange(nh) + 0.5) * hh / nh).astype(int), x + ((np.arange(nw) + 0.5) * ww / nw).astype(int)
            block = sy[:, None] * w + sx
            self.eye[ay:ay + nh, ax:ax + nw] = np.where(eye[sy][:, sx], block, -1)
        self.maps = [self.table(n, p, spine, (u, axis, over, length * size)) for n, p in zip(naturals, poses)]

    def table(self, natural, pose, spine, body):
        h, w = self.old
        code = natural.astype(np.int64) @ (1 << 24, 1 << 16, 1 << 8, 1)
        fy, fx = self.fine
        ok = (fy >= 0) & (fy < 4 * h) & (fx >= 0) & (fx < 4 * w)
        index = np.where(ok, finer(code)[fy.clip(0, 4 * h - 1), fx.clip(0, 4 * w - 1)], -1)
        solid = natural[..., 3] > 0
        label = np.where(pose[0].sum(2) > 12, pose[0].argmax(2), -1)
        index[~solid.ravel()[index] | (index < 0)] = -1
        if spine:
            index = self.spines(index, pose, label, spine, body)
        # the stretch makes the outline thick in some places and thin in others: one clean pixel all the way round
        rim, was = edges(index >= 0), edges(solid) & (label == LINE)
        bare = (edges(solid) & (label != LINE)).ravel() # barbels and the like have no outline and keep it that way
        lines, plain = (label == LINE).ravel(), ((label >= 0) & (label != LINE)).ravel()
        p = np.pad(rim, 1)
        beside = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
        thick = (index >= 0) & ~rim & beside & was.ravel()[index]
        for spot, good, reach in ((thick, (index >= 0) & plain[index] & ~rim, 4), (rim & ~lines[index] & (bool(spine) | ~bare[index]), (index >= 0) & lines[index], 1.5 if not spine else 3)):
            ys, xs = np.nonzero(spot)
            gy, gx, near = closest(good, ys, xs, reach)
            index[ys[near], xs[near]] = index[gy[near], gx[near]]
        return index

    def spines(self, index, pose, label, spine, body):
        """Swaps the back fin for a long one with rays."""
        start, end, high, peak = spine
        u, axis, over, length = body
        H, W = index.shape
        y = np.arange(H)[:, None] + 0.5
        back = axis - over
        old = (y < back - 0.2) & (u > 0.03) & (u < 0.93)
        light = pose[0][..., FIN]
        spare = np.unique(index[old & (index >= 0)])
        spare = spare[label.ravel()[spare] == FIN]
        spare = spare[light.ravel()[spare].argsort()]
        dark, mid, pale = (spare[int(q * (len(spare) - 1))] for q in (0.15, 0.55, 0.9))
        index = np.where(old, -1, index)
        t = (u - start) / (end - start)
        rays = 5.0
        arch = np.where(t < peak, np.clip(t / peak, 0, 1) ** 0.75, np.clip((1 - t) / (1 - peak), 0, 1) ** 0.6)
        along = (np.arange(W) + 0.35 * (back - y)) / rays # the rays lean towards the tail
        notch = 1 - 0.22 * (along % 1)
        fin = (t > 0) & (t < 1) & (y < back + 0.5) & (y > back - high * length * arch * notch) & (index < 0)
        shade = np.where(along % 1 < 0.22, dark, np.where(y < back - high * length * arch * 0.45, pale, mid))
        return np.where(fin, shade, index)

    def take(self, image, index):
        flat = image.reshape(-1, *image.shape[2:])
        out = flat[index.clip(0)]
        out[index < 0] = 0
        return out

    def natural(self, image, pose=0):
        index = self.maps[pose]
        out = self.take(image, np.where(index < 0, -1, self.under.ravel()[index.clip(0)]))
        return np.where((self.eye >= 0)[..., None], self.take(image, self.eye), out)

    def layer(self, image, pose=0):
        return self.take(image, self.maps[pose])

    def grey(self, fish):
        """Every layer of a measured fish (see colour.measure) in the new shape."""
        many = fish["anim"]
        pose = lambda p, i: tuple(self.layer(q, i) for q in p)
        return dict(fish, poses=[pose(p, i) for i, p in enumerate(fish["poses"])],
            patterns=[[self.layer(r, i) for i, r in enumerate(rows)] for rows in fish["patterns"]],
            eyes=[self.take(e, self.eye) for e in fish["eyes"]], lids=[self.take(e, self.eye) for e in fish["lids"]],
            mouths=[self.layer(m) for m in fish["mouths"]], pecs=[self.layer(p, i if many else 0) for i, p in enumerate(fish["pecs"])],
            fold=fish["fold"] and self.folded(fish["fold"]))

    def folded(self, fold):
        gain, detail, alpha = fold
        rgb = np.dstack([gain[..., :3] + gain[..., 3:], alpha]).round().clip(0, 255).astype(np.uint8)
        index = self.table(rgb, fold, None, None)
        return tuple(self.take(q, index) for q in fold)


def child(item, stage):
    left = YOUNG[stage]
    return {k: v * left if k == "hump" else 1 + (v - 1) * left for k, v in CHILD[KIND.get(item, "perch")].items()}


def giant(kin, zoom, special):
    """Smaller eyes the larger it is. Only some have the special part."""
    common, extra = GIANT[kin]
    return dict(common, **(extra if special else {}), size=zoom, eye=1 - 0.4 * (zoom - 1))


# How many of each marking: more on larger fish, not just larger ones. Stage 5 is a trophy.
COUNT = {"koi": (2, 3, 3, 3, 4), "bars": (4, 5, 5, 6, 8), "spots": (4, 5, 5, 6, 8)}


def marking(kind, pose, stage, item):
    """A marking measured along the fish: u from tail to nose, v from back (-1) to belly (1)."""
    x0, x1, top, low = geometry(pose)
    h, w = pose[2].shape
    length = x1 + 1 - x0
    gy, gx = np.mgrid[:h, :w] + 0.5
    column = np.arange(x0, x1 + 1) + 0.5
    T, B = np.interp(gx[0], column, top), np.interp(gx[0], column, low)
    half = np.maximum((B - T) / 2, 0.5)
    u, v = (gx - x0) / length, (gy - (T + B) / 2) / half
    gain = pose[0]
    body = (gain[..., BACK:].sum(2) > 12) & (gain.argmax(2) != LINE) & (pose[2] > 100)
    face = u > 0.77
    deepest = half.max() if not len(top) else ((low - top) / 2).max()
    rng = np.random.default_rng(item)
    n = COUNT.get(kind, (0,) * 5)[stage - 1]
    on = np.zeros((h, w), bool)
    if kind == "bars": # bent with the body, thinner towards the belly, and none on the face
        n = min(n, max(3, round(2.7 * length / deepest))) # a tall short fish has room for fewer
        for i in range(n):
            c = 0.08 + 0.66 * (i + 0.5) / n
            wide = np.maximum(0.21 / n * (1.15 - 0.7 * np.clip(v + 0.2, 0, 1.2)), 0.45 / length * (v < 0.5))
            on |= np.abs(u - c + 0.07 * (v * v - 0.3) * (0.4 + c)) < wide
        on &= (v < 0.72) & ~face
    elif kind == "koi": # a crown on the head and round patches on the back, free belly and tail root
        size = min(0.5 * length / n, 1.25 * deepest) * 0.62
        spots = [(0.84, -0.8, 0.055 * length, 0.55 * deepest)]
        for i in range(n):
            r = size * (1.15, 0.72, 0.95, 0.65)[i % 4]
            spots.append((0.69 - 0.52 * i / max(1, n - 1), (-0.55, -0.15, -0.7, -0.3)[(i + item) % 4], r * 1.15, r * min(1.5, max(1, 0.6 * deepest / size))))
        wave = 0.2 * np.sin(gx * 9 / size + item) * np.cos(gy * 7 / size) + 0.12 * np.sin(gy * 5 / size + item)
        for a, b, rx, ry in spots:
            on |= ((u - a) * length / max(rx, 1.3)) ** 2 + ((v - b) * half / max(ry, 1.1)) ** 2 < 1 + wave
        on &= (u > 0.12) & (v < 0.62)
    elif kind == "spots": # rows along the body, largest on the flank
        rows = max(4 if deepest > 7 else 3 if deepest > 4 else 2, min(7, round(1.1 * deepest / (0.6 * length / (n + 1)))))
        for r in range(rows):
            line = -0.72 + 1.1 * r / (rows - 1)
            for i in range(n + 1):
                a = 0.12 + 0.68 * (i + (r % 2) * 0.5) / (n + 1) + rng.uniform(-0.012, 0.012)
                here = half[min(w - 1, int(x0 + a * length))]
                wide = min(0.29 * length / (n + 1), 1.5 * here / rows) * (1 - 0.35 * abs(line + 0.2))
                on |= ((u - a) * length) ** 2 + ((v - line) * half) ** 2 < max(wide * 0.8, 0.72) ** 2
        on &= u < 0.82
    elif kind in ("speckle", "freckle"): # small and scattered, never touching. Freckles are larger and fewer
        size = 2 if kind == "freckle" and stage > 2 else 1
        for _ in range(int((0.2 if size == 1 else 0.09) * body.sum())):
            a, b = rng.uniform(0.04, 0.8), rng.uniform(-0.95, 0.75)
            x = min(w - 1, int(x0 + a * length))
            y = min(h - 1, int((T + B)[x] / 2 + b * half[x]))
            if not on[max(0, y - 1):y + size + 1, max(0, x - 1):x + size + 1].any():
                on[y:y + size, x:x + size] = True
    elif kind == "scale": # rows that follow the back, the same number of scales all through life where there is room for it
        step = max(4, 5 * length / 90)
        row = np.floor((gy - T) / (step * 0.5)).astype(int)
        along = (gx + 0.5 * step * (row % 2) + step * 0.35 * v * v) % step
        on = (along < max(1, step / 5)) & (u > 0.06) & ~face & (v < 0.6) & (v > -0.8)
    elif kind == "vein": # cracks across the body, a little wider apart on large fish
        step = 4.5 * max(1, length / 90) ** 0.5
        on = (np.abs(np.sin(np.pi * u * length / step + 1.6 * np.sin(v * 2.6 * max(1, deepest / 9) + item))) < 0.27) & (u < 0.88)
    elif kind == "gill": # one curved cover behind the head
        on = (np.abs(u - 0.6 + 0.07 * v * (0.4 - v)) < max(0.022, 0.8 / length)) & (np.abs(v) < 0.68)
    elif kind == "clown": # three bands, always in the same places: behind the head, the middle and the root of the tail
        near = [np.abs(u - 0.75 + 0.05 * (1 - v * v)) - 0.045, np.abs(u - 0.45 + 0.036 * np.abs(v) * np.sign(v)) - 0.055 - 0.03 * np.abs(v), np.abs(u - 0.08) - 0.04]
        on = np.min(near, 0) < 0
    elif kind == "star": # more stars, never larger ones
        for _ in range(int(0.11 * body.sum())):
            a, b = rng.uniform(0.02, 0.98), rng.uniform(-0.95, 0.95)
            x = min(w - 1, int(x0 + a * length))
            on[min(h - 1, int((T + B)[x] / 2 + b * half[x])), x] = True
    on &= body
    light = np.minimum(gain.sum(2) * (1 if kind != "star" else 1.15), 255)
    light[on] = np.maximum(light[on], 70)
    return np.dstack([light, light, light, np.full((h, w), 0.88 * 255)]) * on[..., None]


def turned(image, degrees):
    """The same drawing with its colours turned around the colour wheel. White and grey stay as they are."""
    a = np.radians(degrees)
    c, s = np.cos(a), np.sin(a)
    r, g, b = 0.299, 0.587, 0.114
    m = np.array([[r + (1 - r) * c + 0.168 * s, g * (1 - c) + 0.330 * s, b * (1 - c) - 0.497 * s],
                  [r * (1 - c) - 0.328 * s, g + (1 - g) * c + 0.035 * s, b * (1 - c) + 0.292 * s],
                  [r * (1 - c) + 1.250 * s, g * (1 - c) - 1.050 * s, b + (1 - b) * c - 0.203 * s]])
    out = image.copy()
    out[..., :3] = (image[..., :3] @ m.T).round().clip(0, 255)
    return out


def spotted(item, stage, poses, states, pose, eye):
    """Paints the promised spots on the natural drawing at the size it is shown."""
    kind, colour, cover = SPOTTED[item]
    on = marking(kind, pose, stage, item)[..., 3] > 0
    for a in states.values(): # never on the eye, the mouth or a fin that moves
        on &= ~(a != states["base"]).any(2)
    on &= ~eye & (states["base"][..., 3] > 0)
    def paint(a):
        out = a.copy()
        out[on, :3] = (a[on, :3] * (1 - cover) + np.array(colour) * cover * (0.55 + 0.45 * a[on, :3].mean(1, keepdims=True) / 160)).clip(0, 255).round()
        return out
    return [paint(a) for a in poses], {n: paint(a) for n, a in states.items()}


# Fish that must look like their name. The grown fish is recoloured before the sizes are made, so young fish and trophies follow.
def ramp(light, *stops):
    """Light from 0 to 1 as a colour between the stops."""
    at = np.linspace(0, 1, len(stops))
    return np.dstack([np.interp(light, at, [bytes.fromhex(c)[i] for c in stops]) for i in range(3)])


def rainbow(at):
    """Red, orange, yellow, green, blue and violet, in clear bands."""
    bands = np.array([list(bytes.fromhex(c)) for c in ("ff4c4c", "ff9a35", "ffe14d", "57d863", "46a8ff", "a765f0")], float)
    return bands[np.clip((at * 6).astype(int), 0, 5)]


def named(item, poses, states):
    def paint(a, box):
        x0, y0, x1, y1 = box
        out, rgb = a.copy(), a[..., :3].astype(float)
        gy, gx = np.mgrid[:a.shape[0], :a.shape[1]] + 0.5
        u, v = (gx - x0) / (x1 - x0), (gy - y0) / (y1 - y0)
        light = rgb @ (0.3, 0.59, 0.11) / 255
        strong = rgb.max(2) - rgb.min(2)
        if item == 6358: # Oily Blackmouth: lips, jaw and throat as black as oil, the teeth stay
            on = (u > 0.7 - 0.12 * (v > 0.74)) & (v > 0.54 + 0.28 * np.clip(0.86 - u, 0, 1)) & (light < 0.62)
            new = ramp(np.clip(light * 1.7, 0, 1), "07080d", "12141f", "262b3d", "4a5470")
        elif item in (8365, 8366): # Mithril Head Trout: a polished silver-blue head
            on = (u > 0.79 + 0.035 * np.cos((v - 0.5) * 5)) & (light > 0.13)
            new = ramp(np.clip((light - 0.13) / 0.85, 0, 1), "33466b", "6582b4", "9fbce6", "d5e6ff", "ffffff")
            seam = on & (u < 0.805 + 0.035 * np.cos((v - 0.5) * 5))
            new[seam] = new[seam] * 0.55
        elif item == 13888: # Darkclaw Lobster: the claws are nearly black
            on = u > 0.8
            new = ramp(np.clip(light * 1.9, 0, 1), "0b0a10", "1e1a26", "3b3445", "6d6378")
        elif item == 6361: # Rainbow Fin Albacore: every fin runs through the colours
            on = (rgb[..., 0] - rgb[..., 1] > 45) & (strong > 60)
            new = rainbow((gx * 0.8 + gy) / 26 % 1) * np.clip(0.35 + 1.45 * light, 0, 1.1)[..., None]
        elif item == 6360: # Steelscale Crushfish: plates of steel, the fins stay orange
            on = (rgb[..., 0] - rgb[..., 2] < 40) & (light > 0.13)
            new = ramp(np.clip(light * 1.08, 0, 1), "1c2733", "43566a", "7389a0", "a9bccd", "e4edf4")
            plate = (((gx + 3 * (np.floor(gy / 4) % 2)) % 6 < 1) | (gy % 4 < 1)) & (v < 0.66) & (u > 0.24) & (u < 0.76)
            new[plate] *= 0.8
        on = on & (a[..., 3] > 0)
        out[on, :3] = new[on].round().clip(0, 255)
        return out

    if item not in NAMED:
        return poses, states
    solid = states["base"][..., 3] > 0
    ys, xs = np.nonzero(solid)
    box = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    return [paint(a, box) for a in poses], {n: paint(a, box) for n, a in states.items()}


NAMED = (6358, 8365, 8366, 13888, 6360, 6361)
