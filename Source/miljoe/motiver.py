"""Three decorations whose picture must match their name: the raptor nest, the kodo ribs and the murloc statue.

Drawn in the same style as the rest of ting/: dark uneven outline, few large colour areas, light from the upper left.
Run once; the results are ting/d_s_d.png, ting/d_s_e.png and ting/d_murloc.png.
"""
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).parent / "ting"
INK = (37, 36, 45, 255)


def c(h):
    return tuple(bytes.fromhex(h)) + (255,)


def outline(im, ink=INK):
    out = im.copy()
    for y in range(im.height):
        for x in range(im.width):
            if im.getpixel((x, y))[3] == 0 and any(
                    0 <= x + a < im.width and 0 <= y + b < im.height and im.getpixel((x + a, y + b))[3]
                    for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out.putpixel((x, y), ink)
    return out


def ribs():
    im = Image.new("RGBA", (48, 28))
    d = ImageDraw.Draw(im)
    dark, mid, light, high = c("6f6353"), c("a39377"), c("cdbf9c"), c("ebe1c2")
    # ribs hang from the spine, each with its own bend; the fourth is broken and the last lies low
    for x, pts in enumerate((((7, 8), (4, 12), (3, 17), (5, 22)), ((13, 6), (10, 11), (9, 18), (12, 25)),
                             ((20, 5), (17, 11), (17, 19), (20, 26)), ((27, 5), (25, 10), (25, 15)),
                             ((33, 6), (32, 12), (33, 19), (36, 24)), ((39, 8), (39, 13), (41, 19)))):
        d.line(pts, fill=mid, width=3)
        d.line([(a - 1, b) for a, b in pts], fill=light)
        d.line([(a + 1, b + 1) for a, b in pts], fill=dark)
        a, b = pts[1]
        im.putpixel((a - 1, b), high)
    d.line([(3, 8), (10, 5), (20, 3), (31, 3), (39, 6), (45, 11)], fill=mid, width=4)
    d.line([(3, 7), (10, 4), (20, 2), (31, 2), (39, 5)], fill=high)
    for x, y in ((6, 6), (12, 3), (18, 2), (25, 1), (32, 2), (38, 4), (43, 8)):  # the vertebrae
        d.rectangle((x, y, x + 1, y + 1), fill=light)
        im.putpixel((x + 2, y + 2), dark)
        im.putpixel((x + 1, y + 4), dark)
    for x, y in ((25, 15), (26, 15)):
        im.putpixel((x, y), high)
    return outline(im)


def nest():
    im = Image.new("RGBA", (36, 21))
    d = ImageDraw.Draw(im)
    wood = [c(h) for h in ("4b3329", "6e4a33", "946543", "b98650")]
    d.ellipse((3, 7, 32, 14), fill=wood[0])
    for x, y, w, h, lean in ((8, 3, 6, 10, 0), (15, 1, 7, 12, 0), (23, 4, 6, 9, 0)):  # three eggs
        d.ellipse((x, y, x + w, y + h), fill=c("a9a184"))
        d.ellipse((x, y, x + w - 2, y + h - 2), fill=c("d8d0ad"))
        d.line((x + 2, y + 2, x + 2, y + 4), fill=c("f4eccd"))
        for a, b in ((3, 5), (5, 3), (4, 7)):
            im.putpixel((x + a, y + b), c("7f7759"))
    d.polygon(((2, 11), (7, 13), (18, 14), (29, 13), (33, 11), (30, 17), (24, 19), (11, 19), (5, 17)), fill=wood[1])
    for i, line in enumerate(((1, 12, 12, 15), (6, 17, 19, 13), (14, 18, 27, 14), (22, 13, 34, 10), (4, 14, 16, 18),
                              (19, 18, 32, 14), (9, 13, 20, 16), (25, 17, 31, 12), (2, 10, 8, 14), (12, 19, 22, 17))):
        d.line(line, fill=wood[2 + (i % 3 == 0)] if i % 2 == 0 else wood[0])
    d.line((33, 9, 31, 13), fill=wood[3])
    d.line((4, 9, 6, 13), fill=wood[2])
    return outline(im)


MURLOC = """
.........................
....kkk...........kkk....
...khyyk..kkkkk..kyyyk...
..khyyyykkmmmmmkkhyyyyk..
..kyykkykmhhmmmmkykkyyk..
..kyykkykhhmmmmbkykkybk..
..kbyyybkhmmmmmbkbyyybk..
...kbbbkhmmmmmmmbkbbbk...
...kkmhhhmmmmmmmmmmbkk...
..kmhhmmmmmmmmmmmmmbbdk..
..khmkkkkkkkkkkkkkkkbdk..
..kmmkwkrrwkrrrkwkrkbdk..
..kmmbkkrrrrrrrrrkkbbdk..
...kmmmbkkkkkkkkkbbbdk...
...kkmmmmmmbbbbbbbbdkk...
..kkbkhhmmmmmbbbbddkkbk..
.kmmbkhmlllllllbbbdkbbdk.
.khmbkhmlllllllbbbdkbbdk.
.kmmbkmmlllgglbbbbdkbbdk.
.kmbdkmmllggllbbbbdkbddk.
.kmbkkmmlllllllbbbdkkbdk.
.kmmbkkmblllllbbbdkkbbdk.
..kmbbkmmbbbbbbbddkbbdk..
..kkkbkhmmbbbbbbbdkbkkk..
...khmkkmmbkkkmbbdkmdk...
....kkkmmbdk.kmbbdkkk....
.....khmmbdk.khmbddk.....
....khmmmbdkkhmmbbddk....
....kkkkkkkkkkkkkkkkk....
...kshhsssssssssssddk....
..kshsssssstsssssssddk...
..kssssstssssssssgsddk...
..kkkkkkkkkkkkkkkkkkkkk..
.kshhssssssssssssstsddk..
.kssgsssssssstsssssssdkk.
kshgggssssssssssssggsddk.
kssggssssssssssssgggsddk.
.kkkkkkkkkkkkkkkkkkkkkk..
"""


def murloc():
    ink = dict(k="25282f", h="7fae9f", m="5b8f86", b="44736f", d="315657", l="8aa58c", g="5f7a4b", y="d9b458",
               w="e4dcc0", r="6e3a42", s="7b8488", t="5b6468")
    rows = MURLOC.strip("\n").split("\n")
    im = Image.new("RGBA", (25, 38))
    for y, row in enumerate(rows):
        for x, key in enumerate(row):
            if key != ".":
                im.putpixel((x, y), c(ink[key]))
    return im


if __name__ == "__main__":
    ribs().save(OUT / "d_s_e.png")
    nest().save(OUT / "d_s_d.png")
    murloc().save(OUT / "d_murloc.png")
