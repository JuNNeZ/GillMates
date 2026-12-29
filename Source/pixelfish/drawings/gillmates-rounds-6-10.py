import argparse
from pathlib import Path
import runpy

root = Path(__file__).parent
studio = runpy.run_path(str(root / "gillmates-five-rounds.py"))
base = studio["art"]["base"]
Image = studio["Image"]
ImageDraw = studio["ImageDraw"]
species = studio["species"]
sprite = studio["sprite"]
label = studio["label"]
centered = studio["centered"]
scaled = studio["scaled"]
out = studio["out"].parent / "runder-6-10"
out.mkdir(exist_ok=True)

def light_shapes(item, fish, pose):
    pen = ImageDraw.Draw(fish)
    if item == 13889:
        pen.line([(28, 27), (34, 26), (50, 26), (57, 25)], fill="#98c2dc")
        pen.line([(37, 28), (49, 28), (52, 27), (61, 27)], fill="#aacde3")
        pen.line([(76, 33), (78, 35), (81, 35), (86, 33)], fill="#9ebaca")
    elif item == 6308:
        pen.polygon([(24, 21), (34, 20), (43, 19), (52, 19), (51, 21),
                     (43, 22), (32, 22), (24, 23)], fill="#628587")
        pen.line([(28, 21), (34, 21), (39, 20), (46, 20)], fill="#7d9d9c")
        pen.line([(55, 17), (57, 16), (62, 16), (65, 17)], fill="#547579")
    else:
        pen.polygon([(22, 21), (25, 19), (33, 17), (39, 15), (47, 14),
                     (49, 14), (48, 16), (40, 17), (34, 19), (27, 21)], fill="#74a783")
        pen.line([(21, 22), (24, 20), (27, 19)], fill="#78a581")
        pen.line([(54, 15), (56, 16), (59, 17)], fill="#6c9e78")

def split_lights(item, fish, pose):
    pen = ImageDraw.Draw(fish)
    if item == 13889:
        pen.line([(28, 27), (35, 27), (36, 28), (50, 28), (52, 27), (61, 27)],
                 fill="#81acd0")
        pen.line([(35, 26), (47, 26), (50, 25)], fill="#78a8ce")
        pen.line([(58, 25), (63, 25), (65, 24), (68, 24)], fill="#a5cbdf")
        pen.line([(62, 26), (65, 26), (67, 25), (68, 25)], fill="#8fb9d8")
    elif item == 6308:
        lower_hinge = [[(10, 28), (9, 29), (8, 30)], [(12, 29), (11, 30), (10, 31)],
                       [(14, 29), (13, 30), (12, 31)], [(11, 28), (10, 29), (9, 30)]]
        for point, tint in zip(lower_hinge[pose - 1], ("#729292", "#6b898b", "#617e81")):
            pen.point(point, fill=tint)


def fin_attachments(item, fish, pose):
    pen = ImageDraw.Draw(fish)
    if item == 6308:
        fork_root = [(12, 27), (13, 28), (14, 28), (13, 27)]
        pen.point(fork_root[pose - 1], fill="#648688")
    elif item == 13890:
        pen.line([(49, 28), (48, 29)], fill="#66865f")
        pen.point((47, 29), fill="#87a579")
        pen.point((46, 30), fill="#94ac7e")


def focal_points(item, fish, pose):
    if item != 6308:
        return
    pen = ImageDraw.Draw(fish)
    pen.line([(49, 7), (50, 9), (50, 12)], fill="#3f5d62")
    pen.line([(52, 9), (53, 12)], fill="#48686e")
    pen.polygon([(50, 8), (51, 8), (53, 11), (52, 11), (51, 9)], fill="#6c8c8f")
    pen.point((52, 10), fill="#77999b")
    pen.point((64, 18), fill="#cfb6a4")
    pen.point((65, 19), fill="#dec4ac")


def last_taper(item, fish, pose):
    pen = ImageDraw.Draw(fish)
    if item == 13889:
        pen.point((72, 33), fill=fish.getpixel((73, 33))[:3])
    elif item == 13890 and pose == 3:
        pen.point((11, 12), fill=fish.getpixel((10, 12))[:3])


stages = [light_shapes, split_lights, fin_attachments, focal_points, last_taper]

def version(item, pose, number):
    previous = studio["version"](item, pose, 5)
    result = previous.copy()
    for change in stages[:max(0, number - 5)]:
        change(item, result, pose)
    result.putalpha(previous.getchannel("A"))
    return result

def triptych(number, pose=1):
    water = ["Bag_t_n.tga", "Bag_soe.tga", "Bag_vin.tga"]
    w, h = 294, 134
    panel = Image.new("RGBA", (920, 63 + 2 * h), "#172e39")
    label(panel, (12, 12), f"GillMates   |   Runde 5 og {number}   |   1x", 23, True)
    for i, (filename, name) in enumerate(zip(water, ("Westfall", "S\u00f8", "Vinter"))):
        x = 12 + i * (w + 7)
        label(panel, (x, 43), name, 15)
        for row, current in enumerate((5, number)):
            tank = base["texture"](filename).crop((13, 30, 13 + w, 30 + h))
            for item, center in zip(species, ((174, 42), (211, 99), (86, 73))):
                fish = version(item, pose, current)
                if item == 6308:
                    fish = fish.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
                centered(tank, fish, center)
            y = 62 + h * row
            panel.alpha_composite(tank, (x, y))
            label(panel, (x + 8, y + 6), f"Runde {current}", 13, True)
    return panel.convert("RGB")

def render(number):
    studio["panel"].__globals__["version"] = version
    studio["panel"].__globals__["out"] = out
    # In the previous-versus-latest sheet, the baseline advances by one.
    studio["render_round"](number)
    triptych(number).save(out / f"runde-{number}-tre-vande.png")

def overview():
    column_width, row_height = 122, 85
    captions = ("Original", *(f"Runde {i}" for i in range(5, 11)))
    panel = Image.new("RGBA", (16 + len(captions) * column_width, 82 + 3 * row_height),
                      "#172e39")
    label(panel, (15, 13), "GillMates   |   Runde 6-10 ved 1x", 25, True)
    for i, caption in enumerate(captions):
        label(panel, (14 + i * column_width, 54), caption, 15, i == len(captions) - 1)
    for row, (item, name) in enumerate(species.items()):
        y = 81 + row * row_height
        label(panel, (15, y), name, 13, True)
        for i in range(len(captions)):
            fish = sprite(item, 1) if i == 0 else version(item, 1, i + 4)
            centered(panel, fish, (62 + i * column_width, y + 44))
    return panel.convert("RGB")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("round", type=int, choices=range(6, 6 + len(stages)))
    number = parser.parse_args().round
    render(number)
    if number == 10:
        overview().save(out / "oversigt-1x.png")






