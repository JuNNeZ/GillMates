from pathlib import Path
import runpy

root = Path(__file__).parent
studio = runpy.run_path(str(root / "gillmates-rounds-6-10.py"))
Image, ImageDraw, species, centered, scaled, label = (
    studio[key] for key in ("Image", "ImageDraw", "species", "centered", "scaled", "label")
)
out = studio["out"].parent / "formproeve"
out.mkdir(exist_ok=True)

def baseline(item, pose):
    return studio["version"](item, pose, 10)

def salmon(fish, pose):
    # Compress the dorsal vertically, anchoring its base at y=16.
    dorsal = fish.crop((49, 5, 70, 16))
    shortened = dorsal.resize((21, 9), Image.Resampling.NEAREST)
    result = fish.copy()
    result.paste((0, 0, 0, 0), (49, 5, 70, 16))
    result.paste(shortened, (49, 7))
    if pose == 3:
        # Keep the notch and lower lobe fixed. Taper only the top corner.
        for y in range(14, 19):
            ray = fish.crop((12, y, 19, y + 1))
            result.paste((0, 0, 0, 0), (12, y, 19, y + 1))
            result.paste(ray, (13, y))
    return result

def catfish(fish):
    result = fish.copy()
    pen = ImageDraw.Draw(result)
    # Keep the eye on its original anchor. The silhouette derives from the lower lip.
    pen.rectangle((67, 16, 82, 35), fill=(0, 0, 0, 0))
    pen.polygon([(65,17),(67,18),(68,19),(69,20),(70,21),(71,22),(71,24),
                 (72,25),(72,26),(71,27),(70,28),(69,29),(67,30),(65,30)],
                fill="#263e4d")
    pen.polygon([(65,18),(67,19),(68,20),(69,21),(70,22),(70,24),
                 (67,25),(65,24)], fill="#506e72")
    pen.line([(66,21),(68,21),(69,22),(69,23)], fill="#658689")
    pen.polygon([(65,24),(68,24),(70,25),(71,26),(69,28),(66,29),(65,28)],
                fill="#b39794")
    pen.line([(65,27),(67,28),(68,28)], fill="#c6a9a4")
    pen.line([(67,25),(69,25),(70,24)], fill="#2b3d48")
    pen.point((71,26), fill="#a88c87")
    whiskers = [
        ([(70,24),(73,23),(75,23),(77,24)], [(72,23),(73,23),(75,23)]),
        ([(69,26),(71,28),(73,30),(73,31)], [(70,27),(71,28),(73,30)])
    ]
    for curve, root in whiskers:
        pen.line(curve[:-1], fill="#293f4c", width=3)
        pen.line(curve, fill="#68868a")
        pen.line(root, fill="#9ab3b1")
        pen.point(curve[-1], fill="#6e8d90")
    return result

def modified(item, pose):
    fish = baseline(item, pose)
    if item == 13889:
        return salmon(fish, pose)
    if item == 6308:
        return catfish(fish)
    return fish

def paired_sprites(scale, silhouettes=False):
    row = 153 if scale == 3 else 72
    sheet = Image.new("RGBA", (704, 66 + row * 3), "#253944")
    label(sheet, (14, 11), "GillMates | Silhouettes" if silhouettes else f"GillMates | {scale}x", 24, True)
    for x, name in [(140, "Before"), (478, "After")]:
        label(sheet, (x, 43), name, 16)
    for i, (item, name) in enumerate(species.items()):
        y = 69 + row * i
        label(sheet, (14, y), name, 14, True)
        for x, fish in [(178, baseline(item, 1)), (517, modified(item, 1))]:
            if silhouettes:
                shadow = Image.new("RGBA", fish.size, "#f7e9ca")
                shadow.putalpha(fish.getchannel("A").point(lambda p: 255 if p >= 120 else 0))
                fish = shadow
            centered(sheet, scaled(fish, scale), (x, y + row // 2 + 5))
    return sheet.convert("RGB")

def comparison(frame):
    sheet = Image.new("RGBA", (664, 224), "#253944")
    base = studio["base"]
    for x, edit, caption in [(8, False, "Westfall | Before"), (336, True, "Westfall | After")]:
        label(sheet, (x, 12), caption, 18, True)
        tank = base["aquarium"].__globals__["texture"]("Bag_t_n.tga").crop((0, 0, 320, 180))
        for name, anchor in [("d_lygte", (22, 169)), ("d_anker", (99, 158)),
                             ("d_kiste", (218, 172)), ("d_koral", (274, 164)),
                             ("b2", (60, 33)), ("b3", (53, 26))]:
            prop = base["ornament"](name)
            tank.alpha_composite(prop, (anchor[0], anchor[1] - prop.height))
        for i, (item, center, flip) in enumerate([(13889,(222,64),False),
                                                 (6308,(218,124),True),
                                                 (13890,(92,102),False)]):
            pose = (frame + i) % 4 + 1
            fish = modified(item, pose) if edit else baseline(item, pose)
            if flip:
                fish = fish.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            centered(tank, fish, center)
        sheet.alpha_composite(tank, (x, 38))
    return sheet.convert("RGB")

def render():
    paired_sprites(1).save(out / "foer-efter-1x.png")
    paired_sprites(3).save(out / "foer-efter-3x.png")
    paired_sprites(3, silhouettes=True).save(out / "silhuetter.png")
    frames = [comparison(i) for i in range(4)]
    frames[0].save(out / "westfall-1x.png")
    frames[0].save(out / "westfall-svoem.gif", save_all=True,
                   append_images=frames[1:], duration=160, loop=0)
    # Enlarged, pose-aligned material for reviewers without GIF playback.
    pose_sheet = Image.new("RGBA", (920, 420), "#253944")
    label(pose_sheet, (17,12), "GillMates | Four poses after the shape edits", 23, True)
    for row, (item, name) in enumerate(species.items()):
        y = 56 + row * 117
        label(pose_sheet, (17,y), name, 15, True)
        for pose in range(1,5):
            x = 119 + (pose - 1) * 224
            centered(pose_sheet, scaled(modified(item, pose), 2), (x,y+56))
    pose_sheet.convert("RGB").save(out / "fire-positurer.png")

if __name__ == "__main__":
    render()

