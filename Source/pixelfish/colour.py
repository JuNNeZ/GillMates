"""Turns the drawings into grey layers the addon can tint, so skins and earned looks wear the hand-shaped fish too.

layers.lua draws every fish with measuring colours. What comes back tells how much light each part gives every pixel,
and from that the see-through layers are worked out so they add up to the same picture again.
Pixels painted in fixed colours are sorted by their neighbours, or by the same place on the old drawing when the whole fish was repainted.
"""
import numpy as np
import grow

FIN, LINE, BACK, BELLY = 0, 1, 2, 3 # in the order they are drawn
LUM = np.array((0.3, 0.59, 0.11))
MARKS = ("own", "koi", "bars", "spots", "vein", "scale", "star", "clown") # as ns.PATTERNS
lum = lambda a: a[..., :3] @ LUM


def near_index(mask):
    """For every pixel the closest one inside the mask."""
    ys, xs = np.nonzero(mask)
    h, w = mask.shape
    gy, gx = np.mgrid[:h, :w]
    best = ((gy[..., None] - ys) ** 2 + (gx[..., None] - xs) ** 2).argmin(2)
    return ys[best], xs[best]


def columns(new, old):
    """Where on the old fish a pixel of the new one lies: same share of the length, same share of the height there."""
    def spans(mask):
        xs = np.nonzero(mask.any(0))[0]
        x = np.arange(xs.min(), xs.max() + 1)
        top = np.array([np.nonzero(mask[:, i])[0].min() if mask[:, i].any() else np.nan for i in x])
        low = np.array([np.nonzero(mask[:, i])[0].max() if mask[:, i].any() else np.nan for i in x])
        ok = ~np.isnan(top)
        return x, np.interp(x, x[ok], top[ok]), np.interp(x, x[ok], low[ok])
    x, top, low = spans(new)
    ox, otop, olow = spans(old)
    ys, xs = np.nonzero(new)
    share = (xs - x[0]) / max(1, x[-1] - x[0])
    at = np.round(share * (ox[-1] - ox[0])).astype(int)
    high = (ys - top[xs - x[0]]) / np.maximum(1, low[xs - x[0]] - top[xs - x[0]])
    oy = np.round(otop[at] + high * (olow[at] - otop[at])).astype(int)
    fy, fx = near_index(old)
    return ys, xs, fy[oy, at + ox[0]], fx[oy, at + ox[0]]


def read(a, b, c, z, r):
    """Light from each part, light from the untinted details, what is visible, and which pixels were painted in fixed colours."""
    a, b, c, z, r = (q.astype(float) for q in (a, b, c, z, r))
    solid = r[..., 3] > 0
    gain = np.dstack([a[..., 2] - z[..., 2], b[..., 0] - z[..., 0], a[..., 0] - z[..., 0], a[..., 1] - z[..., 1]]).clip(0)
    gain[~solid] = 0
    detail = np.where(solid[..., None], c[..., :3], 0)
    fixed = solid & (r[..., 0] - z[..., 0] <= 20) & (gain.sum(2) < 12) & ((c - z)[..., :3].max(2) < 12) & (z[..., :3].max(2) > 10)
    return gain, detail, r[..., 3], fixed


def sort_fixed(gain, detail, alpha, fixed, tints, old):
    """Finds a part for the pixels that ignore the measuring colours."""
    if not fixed.any():
        return None
    solid, light, place = alpha > 100, lum(detail), None
    label = np.where(gain.sum(2) > 12, gain.argmax(2), -1)
    if fixed.sum() > 0.6 * solid.sum():
        ys, xs, oy, ox = place = columns(solid, old[2] > 100)
        was = np.where(old[0].sum(2) > 12, old[0].argmax(2), BACK)
        label[:] = -1
        label[ys, xs] = was[oy, ox]
        dark = light < 0.42 * np.median(light[solid])
        label[(label == LINE) & ~dark] = -1
        fy, fx = near_index((label >= 0) & (label != LINE))
        label = np.where(label < 0, label[fy, fx], label)
        _, paint = np.unique(detail.reshape(-1, 3), axis=0, return_inverse=True)
        paint = paint.reshape(light.shape)
        room = np.pad(solid, 1)
        edge = solid & ~(room[:-2, 1:-1] & room[2:, 1:-1] & room[1:-1, :-2] & room[1:-1, 2:])
        for i in np.unique(paint[solid]): # every paint belongs to one part, the one it covers most of
            m = solid & (paint == i)
            label[m] = (FIN, BACK, BELLY)[np.bincount(label[m], minlength=4)[[FIN, BACK, BELLY]].argmax()]
            if edge[m].mean() > 0.5 and light[m][0] < 0.8 * np.median(light[solid]):
                dark |= m # the paint of the outline
        dark |= edge & (light < 0.62 * np.median(light[solid]))
        spots, most = solid, 245
    else:
        fy, fx = near_index(solid & ~fixed & (label >= 0) & (label != LINE))
        dark = light < 0.5 * np.median(light[fixed])
        label = label[fy, fx]
        spots, most = fixed, 250
    label[dark] = LINE
    odd = spots & (light > 1.6 * np.median(light[spots])) & (detail.max(2) - detail.min(2) < 60) if place is None else np.zeros_like(spots)
    for part in (FIN, LINE, BACK, BELLY):
        m = spots & (label == part) & ~odd
        if m.any():
            if place is None and part != LINE:
                value = light[m] / max(lum(tints[(2, None, 0, 1)[part]]), 1) * 255
                value *= min(1, most / np.percentile(value, 90))
            else:
                value = light[m] / max(np.percentile(light[m], 88), 1) * most
            gain[m] = 0
            gain[m, part] = value.clip(170 if place and part == LINE else 60, 255)
    detail[spots & ~odd] = 0
    return place


def over(top, below, shown):
    """The see-through layer that turns one picture into the other. shown is what it adds by itself."""
    alpha = np.where(below[..., 0] > 30, 1 - top[..., 0] / np.maximum(below[..., 0], 1), np.where(shown.max(2) > 12, 1, 0))
    alpha = np.maximum(alpha.clip(0, 1), shown.max(2) / 255) * (below[..., 3] > 0)
    alpha[alpha < 0.08] = 0
    return np.dstack([shown / np.maximum(alpha, 1e-6)[..., None], alpha * 255]) * (alpha > 0)[..., None]


def measure(item, runs, before, facts, eye_colours):
    """Everything about one fish at full size."""
    tints, anim = facts
    poses, spots = [], []
    for p in range(4):
        gain, detail, alpha, fixed = read(*(runs[n][p] for n in "abczr"))
        place = sort_fixed(gain, detail, alpha, fixed, tints, read(*(before[n][p] for n in "abczr")))
        poses.append((gain, detail, alpha))
        spots.append((fixed, place))

    def cover(name): # own colours: once painted black, once shown alone
        q, own = runs[name + "c"][0].astype(float), runs[name + "n"][0].astype(float)
        z, r = runs["z"][0].astype(float), runs["r"][0].astype(float)
        added = np.where((np.abs(q - r).max(2) > 3)[..., None], own[..., :3], (own - z)[..., :3].clip(0))
        return over(q, r, np.where(added.max(2, keepdims=True) > 6, added, 0))

    def green(source, name, p=0):
        q, r = source[name][p].astype(float), source["r"][p].astype(float)
        g = (q[..., 1] - r[..., 1]).clip(0)
        return over(q, r, np.dstack([g] * 3))

    patterns = []
    for i in range(8):
        rows = []
        for p in range(4 if anim else 1):
            layer, was, (fixed, place) = green(runs, f"q{i}", p), green(before, f"q{i}", p), spots[p]
            if place:
                ys, xs, oy, ox = place
                layer = np.zeros_like(layer)
                layer[ys, xs] = was[oy, ox]
            elif fixed.any() and was.shape == layer.shape:
                layer[fixed] = was[fixed]
            layer[poses[p][0].argmax(2) == LINE] = 0
            rows.append(layer)
        patterns.append(rows)
    eyes, lids = [cover(f"e{i}") for i in range(1, 5)], [green(runs, f"l{i}") for i in (1, 2)]
    if eye_colours:
        own = runs["z"][0]
        hit = np.zeros(own.shape[:2], bool)
        for code in eye_colours.split():
            hit |= (own[..., :3] == list(bytes.fromhex(code))).all(2) & (own[..., 3] > 0) & (np.arange(own.shape[1]) > own.shape[1] / 2)
        eyes = [np.where(hit[..., None], own, 0).astype(float)] * 4
        lids = [np.where(hit[..., None], (225.0, 225, 225, 255), 0)] * 2
        for gain, detail, _ in poses[:1]:
            gain[hit], detail[hit] = (0, 0, 225, 0), 0
    mouths = [cover(f"m{i}") for i in range(1, 5)]
    pecs = [green(runs, "p1", p) for p in range(4)] if anim else [green(runs, f"p{i}") for i in range(1, 5)]
    fold = read(*(runs[n][0] for n in ("fa", "fb", "fc", "fz", "fa"))) if (runs["fa"][0] != runs["a"][0]).any() else None
    if fold: # the folded drawing has its own outline
        alpha = runs["fa"][0][..., 3].astype(float)
        fold = fold[0] * (alpha > 0)[..., None], fold[1], alpha
        for gain, detail, _ in poses: # spots on the sail belong to the sail, or they stay behind when it folds
            sail = (alpha == 0) & (gain[..., LINE] < 12)
            gain[sail, FIN] = (gain.sum(2) + lum(detail))[sail].clip(0, 255)
            gain[sail, BACK:] = 0
            detail[alpha == 0] = 0
    if not anim: # a fish that bends all over needs every layer in every pose
        body = [(g[..., BACK:].sum(2) - poses[0][0][..., BACK:].sum(2)) for g, _, _ in poses]
        if np.any([np.abs(b) > 40 for b in body], 0).sum() > 60 and spots[0][1] is None:
            print("bends:", item)
    return dict(poses=poses, patterns=patterns, eyes=eyes, lids=lids, mouths=mouths, pecs=pecs, fold=fold, anim=anim)


def scale(pose, factor, weights):
    """Young fish: every new pixel takes the part most of it covers, and the average light of just that part."""
    gain, detail, alpha = pose
    if factor == 1:
        return pose
    h, w = alpha.shape
    size = max(1, round(h * factor)), max(1, round(w * factor))
    ty, tx = weights(h, size[0]), weights(w, size[1])
    shrink = lambda m: ty @ m @ tx.T
    label = np.where(alpha > 100, np.where(gain.sum(2) > 12, gain.argmax(2), 4), 5)
    cover = np.dstack([shrink((label == i).astype(float)) for i in range(5)])
    best = (cover * (1, 1.15, 1, 1, 1)).argmax(2)
    new = np.zeros((*size, 7))
    full = np.dstack([gain, detail])
    for i in range(5):
        m = (label == i).astype(float)
        value = np.dstack([shrink(full[..., c] * m) for c in range(7)]) / np.maximum(cover[..., i], 1e-6)[..., None]
        new[best == i] = value[best == i]
    solid = cover.sum(2) >= 0.5
    new[~solid] = 0
    return new[..., :4], new[..., 4:], np.where(solid, 255.0, 0)


def nearest(layer, factor):
    if factor == 1:
        return layer
    h, w = layer.shape[:2]
    size = max(1, round(h * factor)), max(1, round(w * factor))
    iy = np.minimum(h - 1, ((np.arange(size[0]) + 0.5) * h / size[0]).astype(int))
    ix = np.minimum(w - 1, ((np.arange(size[1]) + 0.5) * w / size[1]).astype(int))
    return layer[iy][:, ix]


def image(layer):
    a = layer.round().clip(0, 255).astype(np.uint8)
    a[a[..., 3] < 6] = 0
    return a


def layers(pose):
    """Splits the light into stacked layers: fin, line, back, belly and details."""
    gain, detail, alpha = pose
    gain = np.where(gain < 0.04 * gain.sum(2, keepdims=True), 0, gain)
    total = gain.sum(2)
    shine = np.where(total < 6, 1, detail.max(2) / 255) * (alpha > 0)
    shine[(shine < 0.04)] = 0
    grey = (total / np.maximum(1 - shine, 0.05)).clip(0, 255)
    out, below = [], np.zeros_like(total)
    for part in range(4):
        below = below + gain[..., part]
        share = np.where(gain[..., part] > 0, gain[..., part] / np.maximum(below, 1e-6), 0)
        out.append(np.dstack([grey, grey, grey, share * alpha]))
    out.append(np.dstack([detail / np.maximum(shine, 1e-6)[..., None], shine * alpha]) * (shine > 0)[..., None])
    return out


def cells(fish, factor, weights, stage, item):
    """The layers of one size, in the order Fisk.lua reads them. None is an empty cell."""
    poses = [scale(p, factor, weights) for p in fish["poses"]]
    split = [layers(p) for p in poses]
    keep = lambda layer, where: image(np.where(where[..., None], layer, 0))
    out = []
    if fish["anim"]:
        out += [None] * 8
        for part in (FIN, LINE, BACK, BELLY, None, 4):
            out += [image(p[part]) if part is not None else None for p in split]
    else:
        first = np.dstack(poses[0])
        moving = np.any([(np.abs(np.dstack(p) - first) > 3).any(2) for p in poses[1:]], 0)
        for p in poses: # the tail: everything but the outline takes the colour of the fins
            light = p[0][..., [FIN, BACK, BELLY]].sum(2) + lum(p[1])
            out.append(keep(np.dstack([light, light, light, np.where(light > 6, p[2], 0)]), moving))
        out += [keep(p[LINE], moving) for p in split]
        for part in (FIN, LINE, BACK, BELLY, None, 4):
            out.append(keep(split[0][part], ~moving) if part is not None else None)
    out += [image(nearest(p, factor)) for p in fish["pecs"]]
    for number, rows in enumerate(fish["patterns"]):
        if number == 0 and item in grow.SPOTTED:
            spots = [grow.marking(grow.SPOTTED[item][0], pose, stage, item) for pose in poses]
            rows = [np.maximum(nearest(r, factor), s) for r, s in zip(rows, spots)] if fish["anim"] or len(rows) > 1 else [np.maximum(nearest(rows[0], factor), spots[0])]
            out += [keep(r, (pose[2] > 0) & (pose[0].argmax(2) != LINE)) for r, pose in zip(rows, poses)]
            continue
        if number == 0 and item in grow.GILLED:
            out += [keep(grow.marking("gill", pose, stage, item), pose[0].argmax(2) != LINE) for _, pose in zip(rows, poses)]
            continue
        if number: # all but the fish's own marking are drawn for this size and this body
            out += [image(grow.marking(MARKS[number], pose, stage, item)) for _, pose in zip(rows, poses)]
            continue
        out += [keep(nearest(r, factor), (pose[2] > 0) & (pose[0].argmax(2) != LINE)) for r, pose in zip(rows, poses)]
    out += [image(nearest(m, factor)) for m in fish["mouths"] + fish["eyes"] + fish["lids"]]
    if fish["fold"]:
        fold = layers(scale(fish["fold"], factor, weights))
        still = np.ones(poses[0][2].shape, bool) if fish["anim"] else ~moving
        out += [keep(fold[FIN], still), keep(fold[LINE], still)]
    return out
