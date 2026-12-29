import itertools
from pathlib import Path
import runpy

base = runpy.run_path(str(Path(__file__).with_name("render-gillmates-original.py")))
sprite, scaled, centered, label, aquarium, species, Image, ImageDraw = (
    base[name] for name in ("sprite", "scaled", "centered", "label", "aquarium",
                            "species", "Image", "ImageDraw")
)
out = base["out"]

def pixelwork(item, pose):
    original = sprite(item, pose)
    result = original.copy()
    ink = ImageDraw.Draw(result)

    if item == 13889:
        # Long stepped silver-blue reflection under the original scale markings.
        ink.polygon([(29, 27), (42, 26), (50, 26), (50, 25), (62, 25), (62, 24),
                     (69, 24), (69, 26), (64, 26), (64, 27), (51, 27), (51, 29),
                     (35, 29), (35, 28), (29, 28)], fill="#99c3e3")
        ink.line([(33, 28), (45, 28), (46, 27), (52, 27)], fill="#b9d8e9")
        ink.line([(55, 27), (62, 27), (64, 26), (67, 26)], fill="#b9d8e9")
        # A few darker, distinct scale clusters in the blue back.
        for x, y in [(43, 23), (49, 21), (55, 22), (60, 20), (66, 21)]:
            ink.line([(x, y), (x + 1, y), (x + 2, y + 1)], fill="#42729d")
        ink.line([(32, 21), (34, 19), (35, 20)], fill="#a5c7dc")
        ink.line([(72, 22), (71, 24), (71, 26), (70, 27)], fill="#4c7598")
    elif item == 6308:
        # A readable teal shoulder and steady gill edge, above the rose belly.
        ink.polygon([(22, 23), (28, 22), (38, 22), (43, 21), (52, 21), (51, 23),
                     (44, 23), (43, 24), (31, 24), (30, 25), (24, 24)], fill="#628589")
        ink.line([(28, 22), (37, 22), (39, 21), (46, 21)], fill="#7a9a9b")
        ink.line([(55, 18), (54, 20), (54, 22), (53, 24)], fill="#38575e")
        ink.line([(56, 19), (55, 21), (55, 23)], fill="#759599")
        ink.line([(49, 6), (50, 8), (51, 11), (52, 12)], fill="#52777d")
        # Two separate curves, with ink underneath to work over light water.
        whiskers = [
            [(70, 24), (74, 23), (77, 23), (79, 24)],
            [(70, 26), (71, 28), (73, 30), (74, 32)],
        ]
        for curve in whiskers:
            ink.line(curve, fill="#233d4a", width=3)
            ink.line(curve, fill="#849e9e")
        # Lift the coloured interior of each native tail pose, leaving its outline intact.
        for x, y in itertools.product(range(4, 17), range(11, 35)):
            red, green, blue, alpha = original.getpixel((x, y))
            if alpha > 220 and green >= 61 and green > red + 10:
                result.putpixel((x, y), (red + 12, green + 19, blue + 21, alpha))
    elif item == 13890:
        # Four stepped overlaps in the existing green torso, above the orange side fin.
        for x, y in [(22, 20), (29, 17), (37, 15), (45, 14)]:
            ink.polygon([(x, y + 3), (x + 3, y + 1), (x + 8, y),
                         (x + 8, y + 5), (x + 6, y + 7), (x + 2, y + 7),
                         (x, y + 6)], fill="#518f6b")
            ink.line([(x + 1, y + 3), (x + 3, y + 2), (x + 6, y + 2)], fill="#85b58a")
            ink.line([(x + 2, y + 6), (x + 5, y + 6), (x + 7, y + 4)],
                     fill="#2f644c")

    for x, y in itertools.product(range(original.width), range(original.height)):
        before = original.getpixel((x, y))
        after = result.getpixel((x, y))
        if before == after:
            continue
        if item == 6308 and x >= 70 and 23 <= y <= 33:
            continue
        if before[3] < 210 or (item == 13890 and not before[1] > before[0] + 8):
            result.putpixel((x, y), before)
        else:
            result.putpixel((x, y), (*after[:3], before[3]))
    return result

def sheet(scale):
    width, row = (710, 83) if scale == 1 else (910, 191)
    canvas = Image.new("RGBA", (width, 60 + row * 3), "#172e39")
    left, right = (332, 550) if scale == 1 else (239, 675)
    label(canvas, (20, 13), f"GillMates  |  {scale}x", 23, True)
    label(canvas, (left-46, 40), "Original", 17)
    label(canvas, (right-46, 40), "Revideret", 17)
    for i, (item, name) in enumerate(species.items()):
        y = 60 + i * row
        label(canvas, (20, y + (26 if scale == 1 else 0)), name, 16, True)
        for center, fish in [(left, sprite(item, 1)), (right, pixelwork(item, 1))]:
            centered(canvas, scaled(fish, scale), (center, y + (41 if scale == 1 else 98)))
    return canvas.convert("RGB")

def tank(pose, scale):
    board = Image.new("RGBA", (320 * 2 * scale + 24, 180 * scale + 46), "#172e39")
    for version, x in [(False, 8), (True, 16 + 320 * scale)]:
        label(board, (x, 13), "Westfall  |  Revideret" if version else "Westfall  |  Original", 18, True)
        board.alpha_composite(scaled(aquarium(version, pose), scale), (x, 38))
    return board.convert("RGB")

if __name__ == "__main__":
    aquarium.__globals__["revised"] = pixelwork
    sheet(1).save(out / "original-tydelig-1x.png")
    sheet(4).save(out / "original-tydelig-4x.png")
    frames = [tank(pose, 1) for pose in range(1, 5)]
    frames[0].save(out / "westfall-tydelig-1x.png")
    frames[0].save(out / "westfall-tydelig-svoemmetest.gif", save_all=True,
                   append_images=frames[1:], duration=160, loop=0)
