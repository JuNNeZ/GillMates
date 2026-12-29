import argparse
from pathlib import Path
import runpy

art = runpy.run_path(str(Path(__file__).with_name("refine-gillmates-original.py")))
sprite, scaled, centered, label, aquarium, species, Image, ImageDraw = (
    art[name] for name in ("sprite", "scaled", "centered", "label", "aquarium",
                           "species", "Image", "ImageDraw")
)
out = art["out"] / "fem-runder"
out.mkdir(exist_ok=True)

def details(item, fish, pose):
    pen = ImageDraw.Draw(fish)
    if item == 13889:
        pen.line([(88, 26), (89, 26), (89, 27)], fill="#fbf3d9")
        pen.line([(70, 25), (69, 28), (69, 31), (68, 34)], fill="#a2c0d0")
        pen.line([(72, 26), (72, 29), (73, 31), (72, 33)], fill="#466780")
        pen.line([(91, 30), (93, 30), (94, 29)], fill="#a1bccd")
    elif item == 6308:
        pen.line([(62, 18), (64, 18), (65, 19)], fill="#b09a91")
        pen.point((63, 19), fill="#e1c4ab")
        pen.line([(55, 21), (55, 24), (54, 27)], fill="#3f5b62")
        pen.line([(56, 23), (56, 25), (55, 27)], fill="#829596")
        pen.line([(65, 24), (67, 25), (68, 25)], fill="#a98f86")
    elif item == 13890:
        pen.line([(58, 18), (60, 18), (61, 19)], fill="#b7c893")
        pen.point((59, 19), fill="#e6ebc4")
        pen.line([(51, 17), (50, 20), (50, 23), (49, 25)], fill="#335b4d")
        pen.line([(52, 19), (52, 22), (51, 24)], fill="#9ab98d")
        pen.line([(55, 26), (57, 26), (59, 25)], fill="#afd2a0")

def fins(item, fish, pose):
    pen = ImageDraw.Draw(fish)
    if item == 13889:
        pen.line([(57, 8), (57, 11), (60, 14)], fill="#b9d1e4")
        pen.line([(60, 8), (62, 11), (63, 14)], fill="#6688a1")
        pen.line([(42, 37), (47, 40), (49, 40)], fill="#8fadc4")
    elif item == 6308:
        pen.line([(49, 7), (50, 9), (50, 12)], fill="#729397")
        pen.line([(51, 8), (52, 10), (53, 12)], fill="#3e656d")
        pen.point((71, 24), fill="#a6babc")
        pen.point((72, 23), fill="#a6babc")
        pen.point((79, 24), fill="#607e82")
    elif item == 13890:
        pen.line([(47, 9), (49, 8), (51, 9)], fill="#f3bd62")
        pen.line([(43, 10), (47, 10), (50, 11)], fill="#946524")
        pen.line([(38, 29), (40, 29), (41, 28)], fill="#e9b05a")
        pen.point((50, 23), fill="#567f60")
        pen.point((49, 25), fill="#729773")


def clusters(item, fish, pose):
    pen = ImageDraw.Draw(fish)
    if item == 13889:
        pen.line([(43, 26), (49, 26), (51, 25), (60, 25)], fill="#89b5d7")
        pen.line([(47, 26), (49, 26), (50, 25), (53, 25)], fill="#b1d0e7")
        pen.line([(53, 27), (55, 27), (56, 26), (60, 26)], fill="#99c3e3")
    elif item == 6308:
        pen.line([(70, 24), (71, 24), (73, 23), (75, 23)], fill="#9eb6b7")
        pen.line([(76, 23), (77, 23), (78, 24)], fill="#809d9f")
        pen.point((79, 24), fill="#58757c")
        pen.line([(70, 26), (71, 28), (72, 29)], fill="#95afb0")
        pen.line([(73, 30), (74, 31)], fill="#799599")
        pen.point((74, 32), fill="#5c787e")
    elif item == 13890:
        pen.line([(24, 23), (27, 24), (30, 22)], fill="#608e6b")
        pen.line([(30, 19), (32, 18), (34, 18)], fill="#9bc392")
        pen.line([(38, 17), (40, 16), (42, 16)], fill="#9bc392")
        pen.line([(46, 16), (48, 15), (50, 15)], fill="#8bb68a")
        pen.line([(40, 22), (42, 22), (44, 20)], fill="#386e54")


def water_readability(item, fish, pose):
    pen = ImageDraw.Draw(fish)
    if item == 13889:
        pen.line([(51, 15), (54, 14), (56, 14)], fill="#678ba8")
        pen.line([(56, 15), (59, 15), (62, 16)], fill="#567d9d")
        pen.line([(79, 33), (82, 33), (84, 32)], fill="#bfd3da")
    elif item == 6308:
        upper_fork = [[(6, 14), (7, 15)], [(8, 15), (9, 16)],
                      [(11, 13), (12, 14)], [(8, 13), (9, 14)]]
        for point in upper_fork[pose - 1]:
            pen.point(point, fill="#7fa2a4")
        pen.line([(51, 28), (50, 29), (49, 30)], fill="#688f91")
    elif item == 13890:
        pen.line([(28, 15), (30, 13), (32, 13)], fill="#bb873b")
        pen.line([(35, 29), (37, 30), (39, 29)], fill="#ffca69")
        pen.line([(38, 31), (42, 30), (44, 28)], fill="#a16b20")


def polish(item, fish, pose):
    pen = ImageDraw.Draw(fish)
    if item == 13889:
        pen.point((89, 26), fill="#a5a58e")
        pen.point((89, 27), fill="#566477")
    elif item == 6308:
        upper_fork = [[(6, 14), (7, 15)], [(8, 15), (9, 16)],
                      [(11, 13), (12, 14)], [(8, 13), (9, 14)]]
        for point in upper_fork[pose - 1]:
            pen.point(point, fill="#709394" if pose == 3 else "#789b9c")
    elif item == 13890:
        pen.line([(30, 19), (32, 18), (34, 18)], fill="#78a583")
        pen.line([(38, 17), (40, 16), (42, 16)], fill="#7eab87")
        pen.line([(46, 16), (48, 15), (50, 15)], fill="#7eab87")
        pen.point((50, 15), fill="#95ba8f")


stages = [details, fins, clusters, water_readability, polish]

def version(item, pose, round_number):
    previous = art["pixelwork"](item, pose)
    result = previous.copy()
    for change in stages[:round_number]:
        change(item, result, pose)
    alpha = previous.getchannel("A")
    result.putalpha(alpha)
    return result

def panel(round_number, before, enlarged):
    scale = 3 if enlarged else 1
    row_h = 150 if enlarged else 65
    width = 704
    canvas = Image.new("RGBA", (width, 71 + row_h * 3), "#172e39")
    label(canvas, (17, 12), f"GillMates  |  Runde {round_number}  |  {scale}x", 25, True)
    label(canvas, (120, 45), "Forrige version" if before else "Original", 16)
    label(canvas, (457, 45), f"Runde {round_number}", 16)
    for row, (item, name) in enumerate(species.items()):
        y = 70 + row_h * row
        label(canvas, (17, y), name, 13, True)
        lhs = version(item, 1, round_number - 1) if before else sprite(item, 1)
        for x, fish in [(178, lhs), (518, version(item, 1, round_number))]:
            centered(canvas, scaled(fish, scale), (x, y + row_h // 2 + 5))
    return canvas.convert("RGB")

def tank_frame(round_number, pose):
    canvas = Image.new("RGBA", (664, 224), "#172e39")
    aquarium.__globals__["revised"] = lambda item, frame: version(item, frame, round_number)
    for x, edit, caption in [(8, False, "Westfall  |  Original"),
                             (336, True, f"Westfall  |  Runde {round_number}")]:
        label(canvas, (x, 11), caption, 18, True)
        canvas.alpha_composite(aquarium(edit, pose), (x, 38))
    return canvas.convert("RGB")

def swim_sheet(round_number):
    sheet = Image.new("RGBA", (924, 451), "#172e39")
    label(sheet, (15, 12), f"Runde {round_number}  |  Alle fire positurer", 22, True)
    for row, (item, name) in enumerate(species.items()):
        y = 57 + 130 * row
        label(sheet, (15, y), name, 15, True)
        for pose in range(1, 5):
            x = 119 + 224 * (pose - 1)
            centered(sheet, scaled(version(item, pose, round_number), 2), (x, y + 59))
            label(sheet, (x - 26, y + 105), f"Pose {pose}", 13)
    return sheet.convert("RGB")


def render_round(round_number):
    swim_sheet(round_number).save(out / f"runde-{round_number}-positurer.png")
    panel(round_number, True, True).save(out / f"runde-{round_number}-kritik.png")
    panel(round_number, False, True).save(out / f"runde-{round_number}-original.png")
    frames = [tank_frame(round_number, pose) for pose in range(1, 5)]
    frames[0].save(out / f"runde-{round_number}-westfall.png")
    frames[0].save(out / f"runde-{round_number}-svoem.gif", save_all=True,
                   append_images=frames[1:], duration=160, loop=0)

def overview():
    column_width, row_height = 122, 85
    captions = ("Original", "Sidste prove", "Runde 1", "Runde 2", "Runde 3",
                "Runde 4", "Runde 5")
    sheet = Image.new("RGBA", (16 + column_width * len(captions), 82 + 3 * row_height),
                      "#172e39")
    label(sheet, (15, 14), "GillMates   |   Fem runder ved 1x", 25, True)
    for column, caption in enumerate(captions):
        x = 14 + column * column_width
        label(sheet, (x, 54), caption, 15, column == len(captions) - 1)
    for row, (item, name) in enumerate(species.items()):
        y = 81 + row * row_height
        label(sheet, (15, y), name, 13, True)
        for column in range(len(captions)):
            x = 14 + column * column_width + 48
            fish = sprite(item, 1) if column == 0 else version(item, 1, column - 1)
            centered(sheet, fish, (x, y + 44))
    return sheet.convert("RGB")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("round", type=int, choices=range(1, len(stages) + 1))
    round_number = parser.parse_args().round
    render_round(round_number)
    if round_number == 5:
        overview().save(out / "oversigt-1x.png")






