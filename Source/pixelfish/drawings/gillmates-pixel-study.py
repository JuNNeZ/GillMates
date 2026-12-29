from pathlib import Path
import runpy

root = Path(__file__).parent
before = runpy.run_path(str(root / "gillmates-shape-round-2.py"))
studio = before["before"]
Image, centered, scaled, label = (studio[k] for k in ("Image","centered","scaled","label"))
out = before["out"].with_name("pixelstudie")
out.mkdir(exist_ok=True)
palettes = {
    "catfish": dict(k="#243543", d="#344a50", t="#496469", m="#68878a", c="#809c9a",
                    r="#a2827e", n="#78666d", p="#cfaba0", b="#332b35", e="#fff2c3", w="#9caaa8"),
    "salmon": dict(k="#293d56", s="#5b83a6", v="#769bb6", b="#537ca0", q="#385f88",
                   f="#a7bbce", a="#7fabc9", i="#dce0d4", t="#576b84", m="#567e99",
                   o="#83a6b0", j="#1d2938", e="#f7e6a3"),
}
fish = {}
for block in (root / "gillmates-pixel-study.txt").read_text().split("[")[1:]:
    name, matrix = block.split("]", 1)
    rows = matrix.strip("\n").splitlines()
    canvas = Image.new("RGBA", (max(map(len, rows)), len(rows)))
    for y, row in enumerate(rows):
        for x, code in enumerate(row):
            if code != " ":
                canvas.putpixel((x, y), tuple(bytes.fromhex(palettes[name][code][1:])) + (255,))
    fish[name] = canvas

def study(scale):
    row = 153 if scale == 3 else 82
    canvas = Image.new("RGBA", (664, 64 + 2 * row), "#253944")
    label(canvas,(14,12),f"GillMates | Pixel study | {scale}x",24,True)
    label(canvas,(114,44),"Previous study",16)
    label(canvas,(461,44),"New drawing",16)
    for i, (item, key, name) in enumerate([(6308,"catfish","Bristle Whisker Catfish"),(13889,"salmon","Whitescale Salmon")]):
        y=64+i*row
        label(canvas,(14,y+3),name,14,True)
        centered(canvas,scaled(before["update"](item, 1), scale),(160,y+row//2+7))
        centered(canvas,scaled(fish[key],scale),(495,y+row//2+7))
    return canvas.convert("RGB")

for scale in (1,3):
    study(scale).save(out / f"ny-pixeltegning-{scale}x.png")

def aquarium():
    # Keep both studies on their native drawing grids in the same scene.
    scene = studio["studio"]["base"]
    tank = scene["texture"]("Bag_t_n.tga").crop((0,0,320,180))
    for name, anchor in [("d_lygte",(25,168)),("d_anker",(107,158)),
                         ("d_kiste",(206,172)),("d_koral",(271,166))]:
        prop = scene["ornament"](name)
        tank.alpha_composite(prop, (anchor[0],anchor[1]-prop.height))
    board = Image.new("RGBA",(664,224),"#253944")
    for x, name, revised in [(8,"Previous study",False),(336,"New drawing",True)]:
        image = tank.copy()
        for item, key, center, flip in [(6308,"catfish",(207,119),True),
                                         (13889,"salmon",(223,55),False),
                                         (13890,"armorfish",(99,96),False)]:
            sprite = fish[key] if revised and key in fish else before["update"](item,1)
            if flip:
                sprite = sprite.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            centered(image,sprite,center)
        label(board,(x,11),f"Westfall | {name}",18,True)
        board.alpha_composite(image,(x,38))
    return board.convert("RGB")

aquarium().save(out/"westfall-1x.png")
