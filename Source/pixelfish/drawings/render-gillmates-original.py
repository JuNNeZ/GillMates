from functools import lru_cache
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFont

work = Path(__file__).parent
media = work.parent / "GillMates/GillMates/Media"
out = work.parent / "outputs/GillMates-Original"
fontdir = Path("C:/Windows/Fonts")
nn = Image.Resampling.NEAREST
species = {13889: "Whitescale Salmon", 6308: "Bristle Whisker Catfish", 13890: "Plated Armorfish"}
atlas = {}
decor = {}
for row in (work / "gillmates-original-poses.tsv").read_text().splitlines():
    tag, *fields = row.split("\t")
    if tag == "fish":
        item, pose, sheet, w, h = fields
        parts = []
        atlas[int(item), int(pose)] = (sheet, int(w), int(h), parts)
    elif tag == "part":
        parts.append(tuple(map(int, fields)))
    elif tag == "decor":
        name, *coords = fields
        decor[name] = tuple(map(int, coords))

@lru_cache
def texture(filename):
    return Image.open(media / filename).convert("RGBA")

def sprite(item, pose):
    sheet, w, h, parts = atlas[item, pose]
    fish = Image.new("RGBA", (w, h))
    for x, y, cw, ch, dx, dy, r, g, b in parts:
        part = texture(sheet).crop((x, y, x + cw, y + ch))
        paint = ImageChops.multiply(part.convert("RGB"), Image.new("RGB", part.size, (r, g, b)))
        paint.putalpha(part.getchannel("A"))
        fish.alpha_composite(paint, (dx, dy))
    return fish

def label(canvas, position, msg, size=20, bold=False):
    path = fontdir / ("segoeuib.ttf" if bold else "segoeui.ttf")
    ImageDraw.Draw(canvas).text(position, msg, font=ImageFont.truetype(str(path), size),
                               fill="#e1ece9", anchor="lt")

def scaled(image, scale=1):
    return image.resize((image.width * scale, image.height * scale), nn)

def centered(canvas, layer, center):
    x, y = center
    canvas.alpha_composite(layer, (x - layer.width // 2, y - layer.height // 2))

def originals():
    sheet = Image.new("RGBA", (1250, 650), "#172e39")
    label(sheet, (30, 18), "GillMates   |   Original sprites", 30, True)
    label(sheet, (30, 56), "Natural colours, adult stage, original pixels and four swim poses.", 20)
    for row, (item, name) in enumerate(species.items()):
        y = 110 + row * 180
        label(sheet, (30, y), name, 23, True)
        centered(sheet, sprite(item, 1), (76, y + 78))
        for pose in range(1, 5):
            x = 170 + 252 * (pose - 1)
            label(sheet, (x, y + 144), f"Pose {pose}   /   3x", 15)
            centered(sheet, scaled(sprite(item, pose), 3), (x + 88, y + 78))
    sheet.convert("RGB").save(out / "originale-positurer.png")
    thumbs = Image.new("RGBA", (780, 750), "#172e39")
    for n, file in enumerate(sorted(media.glob("Bag*.tga"))):
        x, y = n % 4 * 195, n // 4 * 125
        thumbs.alpha_composite(texture(file.name).resize((190, 100), nn), (x, y))
        label(thumbs, (x + 4, y + 102), file.stem, 15)
    thumbs.convert("RGB").save(work / "gillmates-original-bg-contact.png")

if __name__ == "__main__":
    originals()


# Copy RGB from nearby pixels on the same fish. The original opacity is kept.
edits = {
    13889: {
        (34, 20): (34, 19), (35, 20): (34, 19),
        (57, 21): (56, 21), (58, 22): (56, 21),
        (63, 21): (56, 21), (64, 22): (56, 21),
    },
    6308: {
        (73, 24): (74, 23), (74, 23): (66, 23), (75, 23): (66, 23),
        (72, 28): (66, 23), (71, 32): (53, 23), (16, 24): (74, 23),
    },
    13890: {
        (41, 23): (43, 24), (42, 23): (42, 21), (42, 24): (42, 21),
        (42, 25): (46, 21), (46, 24): (48, 25), (47, 24): (47, 21),
        (47, 25): (47, 21),
    },
}

def revised(item, pose):
    original = sprite(item, pose)
    result = original.copy()
    for target, sample in edits[item].items():
        alpha = original.getpixel(target)[3]
        assert alpha > 0
        assert original.getpixel(target) == sprite(item, 1).getpixel(target)
        color = original.getpixel(sample)[:3]
        result.putpixel(target, (*color, alpha))

    assert result.getchannel("A").tobytes() == original.getchannel("A").tobytes()
    changed = {p for p, (old, new) in enumerate(zip(original.getdata(), result.getdata()))
               if old != new}
    assert changed == {x + y * original.width for x, y in edits[item]}
    return result

def ornament(name):
    x, y, w, h = decor[name]
    return texture("Ting.tga").crop((x, y, x + w, y + h))

def aquarium(version, pose):
    tank = texture("Bag_t_n.tga").crop((0, 0, 320, 180))
    for name, anchor in [("d_lygte", (22, 169)), ("d_anker", (99, 158)),
                         ("d_kiste", (218, 172)), ("d_koral", (274, 164)),
                         ("b2", (60, 33)), ("b3", (53, 26)), ("b2", (239, 57))]:
        prop = ornament(name)
        tank.alpha_composite(prop, (anchor[0], anchor[1] - prop.height))
    for item, x, y, flip in [(4603, 83, 47, True), (13889, 228, 64, False),
                             (13890, 103, 104, False), (6308, 226, 130, True)]:
        fish = revised(item, pose) if version and item in edits else sprite(item, pose)
        if flip:
            fish = fish.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        centered(tank, fish, (x, y))
    return tank

def tank_comparison(pose):
    board = Image.new("RGBA", (1336, 445), "#172e39")
    label(board, (18, 14), "GillMates   |   Westfall", 30, True)
    for i, caption in enumerate(("Original", "Retouched original")):
        x = 18 + i * 660
        label(board, (x, 54), caption, 20)
        board.alpha_composite(scaled(aquarium(i, pose), 2), (x, 80))
    return board.convert("RGB")

def sprite_comparison(pose):
    board = Image.new("RGBA", (1160, 690), "#172e39")
    label(board, (24, 16), "GillMates   |   Original sprites", 30, True)
    for x, caption in [(24, "Native size (1x)"), (266, "Original (4x)"), (715, "Retouched original (4x)")]:
        label(board, (x, 58), caption, 20)
    for row, (item, name) in enumerate(species.items()):
        y = 100 + row * 193
        label(board, (24, y), name, 19, True)
        before, after = sprite(item, pose), revised(item, pose)
        centered(board, before, (76, y + 71))
        centered(board, after, (187, y + 71))
        centered(board, scaled(before, 4), (459, y + 85))
        centered(board, scaled(after, 4), (908, y + 85))
    return board.convert("RGB")

if __name__ == "__main__":
    sprite_comparison(1).save(out / "original-foer-efter.png")
    tank_frames = [tank_comparison(pose) for pose in range(1, 5)]
    tank_frames[0].save(out / "westfall-foer-efter.png")
    tank_frames[0].save(out / "westfall-svoemmetest.gif", save_all=True,
                        append_images=tank_frames[1:], duration=160, loop=0)
