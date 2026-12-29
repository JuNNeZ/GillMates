from pathlib import Path
import runpy

root = Path(__file__).parent
head = runpy.run_path(str(root / "gillmates-salmon-head.py"))
Image, centered, scaled, label = (head[key] for key in ("Image","centered","scaled","label"))
out = head["out"].with_name("laksevarianter")
out.mkdir(exist_ok=True)
original = head["matrix"]
palette = head["study"]["palettes"]["salmon"]
variants = ("Blank havlaks", "Nyopg\u00e5et laks", "Gydehan")
colors = [
    dict(palette, s="#4b7696", b="#527d9d", a="#82acc2", f="#b6ccda",
         i="#e7e9df", o="#8da8b2", m="#54778a", q="#314e6f"),
    dict(palette, k="#303c50", s="#5f7893", b="#6f859c", a="#a2b3c5",
         f="#c5d1d9", i="#efede5", o="#929f9d", v="#8899a6", m="#687c8b", q="#3d516c", h="#7e8e91"),
    dict(k="#3b3634", s="#665d49", v="#86805b", b="#82644d", q="#513b39",
         f="#b2916f", a="#a37b58", i="#c2a77e", t="#69554e", m="#755849",
         o="#9b8a5e", j="#241e20", e="#e7c878"),
]

# The sea and new-run fish share the same body and jaw. The spawning male
# has a longer upper jaw and a lower-jaw hook with a narrow cutout.
spawn_head = {
    8:  "kkkkkkkkk",
    9:  "sssssbbbbkkkkkk",
    10: "sbbbbbbbbssssbkkkkk",
    11: "bbbbbbsbbbbbbbsbbbbbkk",
    12: "bbbsbbboejsbbbbbbsbbbbkk",
    13: "abbsbboojjsoaaaaabbbssskk",
    14: "aaambbooossoaaaaaaaaabbbskk",
    15: "aaamabaaaoaaaaaaffffaaassbk",
    16: "aaaabaaaaaaafffffaaakkkkkk k",
    17: "faabaaaaaaaaaffffkkkk   kak",
    18: "fmmaaaaaaffffffffkkkkkkkask",
    19: "mmaaaffffffffiiiiiaaaaasbk",
    20: "aaafffffiiiiiiiiiiasskkk",
    21: "afffffiiiiiiiiikkkkk",
    22: "iiiifiikkkkk",
    23: "",
}

# Each table is the left eleven pixels of the caudal fin, y=4..25.
# The tail base stays in place. The lobes change width and angle independently.
tails = (
    None,
    ("", "   kk", "   kfk", "   kffkk", "    ksffsk", "    ksbffsk",
     "    ksabbff", "     ksfbss", "     ksfbss", "      ksbss",
     "        ksb", "       ksba", "      ksfba", "     ksffba",
     "    ksffbsk", "    ksffsk", "   ksffsk", "   ksfkk",
     "   ksk", "   kk", "", ""),
    ("", "", "     kk", "     ksk", "     ksffk", "      ksfsk",
     "      ksbss", "      ksfbss", "       ksbss", "       ksbss",
     "        ksb", "        ksba", "        ksfa", "       ksfba",
     "      ksfbk", "      ksfs", "     ksfs", "     ksfk",
     "     ksk", "     kk", "", ""),
    ("", "   kk", "   kfk", "    kfskk", "    ksfssk", "     ksbssk",
     "     ksbffs", "     ksbbss", "      ksfbs", "       ksss",
     "        ksb", "       ksba", "      ksffa", "      ksffa",
     "     ksffbk", "    ksffsk", "    ksffk", "   ksffk",
     "   kssk", "   ksk", "  ksk", "  kk"),
)

def drawing(variant, pose):
    rows = original.copy()
    if variant == 1:
        for y, x, cluster in [(13,51,"bhhhbb"),(14,48,"bhhhhhhaab"),
                               (15,51,"ahhha")]:
            row = rows[y]
            rows[y] = row[:x] + cluster + row[x+len(cluster):]
    if variant == 2:
        for y, suffix in spawn_head.items():
            rows[y] = rows[y][:59] + suffix
        for y, x, cluster in [(11,43,"ssqbs"),(12,48,"bbq"),
                               (13,38,"bqb"),(14,54,"asqa"),(15,31,"aqaa")]:
            row = rows[y]
            rows[y] = row[:x] + cluster + row[x+len(cluster):]
    if pose:
        for y, tail in enumerate(tails[pose], 4):
            rows[y] = tail[:11].ljust(11) + rows[y][11:]
    if variant == 2 and pose == 2:
        rows[18] = rows[18][:8] + "a" + rows[18][9:]
    fish = Image.new("RGBA", (90, 29))
    for y, row in enumerate(rows):
        for x, code in enumerate(row):
            if code != " ":
                hexcolor = colors[variant][code]
                fish.putpixel((x,y),tuple(bytes.fromhex(hexcolor[1:]))+(255,))
    return fish

def scene(pose, scale=1, silhouette=False):
    col = 192 if scale == 1 else 290
    height = 152 if scale == 1 else 162
    board = Image.new("RGBA", (col * 3 + 24,height), "#253944")
    label(board,(12,10),f"Whitescale Salmon   |   {scale}x",23,True)
    texture=head["study"]["before"]["before"]["studio"]["base"]["texture"]
    water=texture("Bag_soe.tga")
    for v, name in enumerate(variants):
        x=12+v*col
        label(board,(x,44),name,16,True)
        fish=drawing(v,pose)
        if scale == 1:
            pond=water.crop((20,45,20+col-7,124))
            centered(pond, fish, (pond.width//2,pond.height//2))
            board.alpha_composite(pond,(x,66))
        else:
            if silhouette:
                shape=Image.new("RGBA",fish.size,"#efe1c0")
                shape.putalpha(fish.getchannel("A"))
                fish=shape
            centered(board,scaled(fish,scale),(x+col//2,107))
    return board.convert("RGB")

def pose_sheet():
    width=920
    sheet=Image.new("RGBA",(width,380),"#253944")
    label(sheet,(15,13),"Whitescale Salmon | Four swim poses",23,True)
    for variant, name in enumerate(variants):
        y=58+variant*106
        label(sheet,(15,y),name,14,True)
        for pose in range(4):
            centered(sheet,scaled(drawing(variant,pose),2),(112+pose*230,y+57))
    return sheet.convert("RGB")

if __name__=="__main__":
    frames=[scene(pose) for pose in range(4)]
    frames[0].save(out/"tre-laks-1x.png")
    scene(0,3).save(out/"tre-laks-3x.png")
    scene(0,3,True).save(out/"silhuetter.png")
    pose_sheet().save(out/"svommepositur.png")
    frames[0].save(out/"tre-laks-svommer.gif",save_all=True,append_images=frames[1:],
                   duration=(160,125,155,125),loop=0,disposal=2)



