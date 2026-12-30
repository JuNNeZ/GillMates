"""Puts the hand-placed backgrounds and decorations into the addon.

Run after Source/art/build.js, which draws everything else:
    python Source/miljoe/build.py
bag/   the 21 backgrounds, 320 x 180      vand/  the same water without its sand, seen where somebody digs
ting/  decorations, plants and equipment, same size as the pictures they replace
Writes Media/Bag_*.tga, Media/Ting.tga and Miljoe.lua.
"""
import json
import re
import struct
from pathlib import Path

from PIL import Image

import gaester

HERE = Path(__file__).parent
ADDON = HERE.parents[1] / "GillMates"
FREE = 160  # Ting.tga is empty below this line
DIG = 110   # the water below this line is kept twice


def tga(path, im):
    deep = im.mode == "RGBA"
    raw = im.transpose(Image.Transpose.FLIP_TOP_BOTTOM).tobytes("raw", "BGRA" if deep else "BGR")
    path.write_bytes(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, im.width, im.height, 32 if deep else 24, 8 if deep else 0) + raw)


def picture(name):
    return Image.open(HERE / "ting" / f"{name}.png").convert("RGBA")


def lid(lift):
    """The chest with its lid raised around the hinge in the back, one column at a time."""
    chest, roof = picture("d_kiste"), 10
    out = Image.new("RGBA", (26, 28))
    out.alpha_composite(chest.crop((0, roof, 26, 20)), (0, 8 + roof))
    for x in range(26):
        rise = round(lift * max(0, (22 - x) / 18)) if 3 <= x < 22 else lift if x < 3 else 0
        top = chest.crop((x, 0, x + 1, roof))
        if 3 <= x < 22:
            for y in range(rise + 1):
                out.putpixel((x, 8 + roof - 1 - y if y else 8 + roof - 1), (46, 36, 41, 255))
        out.alpha_composite(top, (x, 8 - rise))
        if 4 <= x < 18 and rise > 1:
            out.putpixel((x, 8 + roof - rise), (184, 135, 83, 255) if (x + 1) % 7 < 4 else (131, 86, 56, 255))
    return out


KOMPAS = """
.......kkkkkkkk.......
.....kkyhhhhyyykk.....
....kyhhyyyyyyyydk....
...kyhykkkkkkkkydbk...
..kyhkkttaaaattkkydk..
..khykttaaaaaattkybk..
.kyhkttaaawraaattkydk.
.khykttaaawraaattkybk.
.khyktaaawwrraaatkybk.
.khykttaawwrraattkybk.
.kyykttaaqqooaattkydk.
.kyykttaaqqooaattkybk.
..kyykttaaqoaattkydk..
..kyykkttaqoattkkybk..
...kyykkkttttkkkydk...
....kyyykkkkkkyydk....
.....kkbyyyyyybkk.....
......kkbyyyybkk......
.....kssbbbbbbssk.....
....kshssssssssddk....
...kshsssgssssssddk...
...kkkkkkkkkkkkkkkk...
"""
SHELL = """
...kk...
.kkhhkk.
khmhmhmk
khmhmhmk
kmbmbmbk
.kkbbkk.
"""
SHELLS = {
    "blaa": (""".......kk.
....kkkhbk
..kkmmmmbk
.kmhhmmbk.
kmhhmmbbk.
kbmmbbkk..
.kkkkk....""", dict(k="1b2338", h="8fa9d0", m="4a6297", b="2f3f6b")),
    "kam": (""".kkkkkkk.
khmhmhmhk
kmhmhmhmk
khmbmbmhk
.kmhmhmk.
..kbmbk..
.kkhmbkk.
..kkkkk..""", dict(k="5a2f33", h="ffd9c4", m="e88f7d", b="b9575a")),
    "taarn": (""".........kk
......kkkhk
...kkkhmbk.
kkkhmbkmbk.
khbkhmkbbk.
kmbkkbbkk..
.kkk.kk....""", dict(k="4a3527", h="f3dcae", m="c9995c", b="916238")),
    "oesters": ("""..kkkkk..
.khhmmbk.
khwwhmmbk
kmwwwhmbk
kbmhhmmk.
.kbbbkk..
..kkk....""", dict(k="3c4246", h="c9cfc8", w="f7f0ec", m="98a19c", b="6d7673")),
    "dollar": ("""..kkkkk..
.khhwhhk.
khwhhhwhk
khhwhwhhk
kmhhwhhmk
khmwhwmhk
.kmmhmmk.
..kkkkk..""", dict(k="6a5a4c", h="f1e6cf", w="b79f82", m="d8c6a6")),
    "konk": ("""....kk.....
..kkhhkk...
kkhmhmmhkk.
khmmmhmmmhk
.kmpppppmbk
..kwppppbk.
...kkwpbk..
.....kkk...""", dict(k="5b3a3a", h="fff0d8", m="eebf92", p="f08f93", w="ffc6bd", b="c26a6a")),
    "nautil": ("""...kkkkk...
..khrhrhhk.
.khrhhhrhhk
khrhkkhhrhk
khhkmbkhhrk
khrkbkkhrhk
.khhhhhrhk.
.kkhrhhhkk.
..kkkkkk...""", dict(k="4b332c", h="fbeeda", r="cf7a45", m="e9c79a", b="9c6a48")),
}
HOSE = """
..khhk..
.khmmbk.
kkkkkkkk
"""


def painted(rows, ink):
    rows = rows.strip("\n").split("\n")
    im = Image.new("RGBA", (len(rows[0]), len(rows)))
    for y, row in enumerate(rows):
        for x, key in enumerate(row):
            if key != ".":
                im.putpixel((x, y), tuple(bytes.fromhex(ink[key])) + (255,))
    return im


def hose():
    ink = dict(k="213c45", h="b8c5a1", m="71978a", b="4d6e68")
    bit, out = painted(HOSE, ink), Image.new("RGBA", (72, 5))
    for i in range(9):
        out.alpha_composite(bit, (i * 8, 1 if i % 4 in (1, 2) else 2))
    return out


def lines(w, h, *spots):
    im = Image.new("RGBA", (w, h))
    for x, y, v, a in spots:
        im.putpixel((x, y), (v, v, v, a))
    return im


NEW = {
    "d_kompas": painted(KOMPAS, dict(k="25262f", y="c69a4c", h="f0d489", b="80592f", d="9c7238", t="2f6a6b", a="7fd3c2", w="fff6d6",
                                     r="d8584a", q="d9cfa9", o="8f2f33", s="78838a", g="5f7a4b")),
    "skal_hjerte": painted(SHELL, dict(k="4d3f3f", h="ecdcb8", m="cfae8c", b="a57f6b")),
    **{"skal_" + n: painted(rows, ink) for n, (rows, ink) in SHELLS.items()},
    "spor": lines(2, 2, (0, 0, 40, 255), (1, 0, 40, 200), (0, 1, 235, 150), (1, 1, 235, 210)),
    "krus": lines(9, 3, *[(x, 1 if x < 3 else 0 if x < 6 else 1, 70, 150) for x in range(9)], *[(x, 2 if x < 3 else 1 if x < 6 else 2, 255, 130) for x in range(9)]),
    "d_slange": hose(),
    "d_drivtoemmer": picture("d_drivtoemmer").crop(picture("d_drivtoemmer").getbbox()),
    "d_flaskeskib": picture("d_flaskeskib").crop(picture("d_flaskeskib").getbbox()),
    "kiste1": lid(3), "kiste2": lid(5), "kiste3": lid(7),
    **gaester.pictures(),
}


EXTRA = [("drivtoemmer", "Drivtømmer", 12, 1, ""), ("flaskeskib", "Flaskeskib", 35, 3, ""), ("slange", "Bobleslange", 28, 2, ""),
         ("kompas", "Tidevandskompas", 0, 1, ', glow = true, souvenir = "-", rare = true')]


def main():
    source = (ADDON / "Billeder.lua").read_text(encoding="utf-8")
    art = {n: tuple(map(int, v)) for n, *v in re.findall(r"\n  (\w+) = \{ (\d+), (\d+), (\d+), (\d+) \}", source)}
    sheet = Image.open(ADDON / "Media/Ting.tga").convert("RGBA")
    assert max(y + h for _, y, _, h in art.values()) < FREE
    for path in sorted((HERE / "ting").glob("*.png")):
        if path.stem in art:
            x, y, w, h = art[path.stem]
            im = picture(path.stem)
            assert im.size == (w, h), path.name
            sheet.paste(im, (x, y))
    sheet.paste(Image.new("RGBA", (512, 512 - FREE)), (0, FREE))
    out, x, y, high = [], 0, FREE, 0
    for name, im in sorted(NEW.items(), key=lambda e: (-e[1].height, e[0])):
        if x + im.width > 512:
            x, y, high = 0, y + high + 1, 0
        sheet.paste(im, (x, y))
        out.append(f"ns.art.{name} = {{ {x}, {y}, {im.width}, {im.height} }}")
        x, high = x + im.width + 1, max(high, im.height)
    tga(ADDON / "Media/Ting.tga", sheet)

    beds = json.loads((HERE / "sand.json").read_text(encoding="utf-8"))
    out.append("-- Decorations that belong to the sand and the current")
    for name, da, price, level, more in EXTRA:
        w, h = NEW["d_" + name].size
        out.append(f'table.insert(ns.decor, {{ key = "{name}", da = "{da}", price = {price}, level = {level}, w = {w}, h = {h}{more} }})')
    out.append("-- The sand of every water: its line from left to right, how strong the current is, how easily it clouds, and three colours")
    out.append("ns.beds = {")
    for theme, bed in beds.items():
        name = theme[2:] if theme.startswith("t_") else theme
        im = Image.new("RGB", (512, 256))
        im.paste(Image.open(HERE / f"bag/{name}.png").convert("RGB"), (0, 0))
        water = Image.open(HERE / f"vand/{name}.png").convert("RGB")
        assert im.crop((0, 0, 320, 180)).size == water.size
        im.paste(water.crop((0, DIG, 320, 180)), (0, 180))
        tga(ADDON / f"Media/Bag_{theme}.tga", im)
        line = ", ".join(f"{a}, {b}" for a, b in bed["contour"])
        sand = ", ".join("{ " + ", ".join(f"{v / 255:.3f}" for v in s) + " }" for s in bed["sand"])
        out.append(f'  {theme} = {{ flow = {bed["flow"]}, silt = {bed["silt"]}, line = {{ {line} }}, sand = {{ {sand} }} }},')
    out.append("}")
    (ADDON / "Miljoe.lua").write_text("-- Made by Source/miljoe/build.py. Do not edit by hand.\nlocal _, ns = ...\n" + "\n".join(out) + "\n", encoding="utf-8", newline="\n")
    print(len(beds), "waters,", len(NEW), "new pictures")


if __name__ == "__main__":
    main()
