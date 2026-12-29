from pathlib import Path
import runpy

root=Path(__file__).parent
base=runpy.run_path(str(root/"gillmates-pixel-study.py"))
Image, centered, scaled, label=(base[k] for k in ("Image","centered","scaled","label"))
out=base["out"].with_name("maller-og-panser")
out.mkdir(exist_ok=True)
original=(root/"gillmates-pixel-study.txt").read_text().split("[catfish]")[1].split("[salmon]")[0].strip("\n").splitlines()
armor=(root/"gillmates-armorfish-plates.txt").read_text().split("]",1)[1].strip("\n").splitlines()

palettes=[
    dict(k="#293e45",d="#465f60",t="#5d7979",m="#78948e",c="#a0b0a1",
         r="#a0928a",n="#7e7774",p="#c9b8a8",b="#2c3039",e="#e3d3a9",w="#a2aaa0",q="#354c4e"),
    base["palettes"]["catfish"],
    dict(k="#202c3d",d="#2d4052",t="#3d5669",m="#556f7e",c="#788e96",
         r="#78676e",n="#544b5d",p="#a49393",b="#241e2a",e="#dbc4a4",w="#8395a1"),
    dict(k="#263e35",d="#315a49",g="#497c58",l="#79a66d",h="#aec28b",
         o="#b27835",a="#e6a544",b="#202833",e="#f1de9e"),
]
names=("Ung malle","Voksen malle","Gydehan","Plated Armorfish")
previews=("ung-malle","voksen-malle","gydehan-malle","plated-armorfish")

# These fin drawings share an anchor and keep the original open tail as pose one.
# Every row is an authored 13-pixel segment, aligned to the left of the body.
cat_tails=(
    None,
    ("", "      kk", "     kttmk", "     kttmkk", "      kttmkk", "      ktttdmk",
     "       ktttdm", "        kttmm", "         ktdt", "         ktmc",
     "        ktmnn", "       ktmkk", "      kttmk", "     kttmk",
     "     ktmk", "    ktmk", "    ktk", "    kk"),
    ("", "", "       kk", "       ktmk", "       kttmk", "        kttmk",
     "        kttmm", "         kttm", "          ktd", "          ktm",
     "         ktmn", "        ktmnk", "       kttmk", "       ktmk",
     "      ktmk", "      ktmk", "      ktk", "      kk"),
    ("", "     kk", "     ktmk", "      ktmk", "      kttmk", "       kttdm",
     "       ktttdm", "        kttmm", "         ktdt", "         ktmc",
     "        ktmnn", "       ktmkk", "      kttmk", "      kttmk",
     "     ktmk", "     ktmk", "    ktkk", "    kk"),
)
armor_tails=(
    None,
    ("", "     kk", "     koakk", "     koaokk", "      koaookk", "      koaaooo",
     "      koaoodd", "       koodgg", "       koodgg", "        kooad",
     "        koadg", "       koadll", "      koaodlh", "      koaodlh",
     "     koaooddk", "     koaookk", "     kooakk", "    kooakk", "    koakk", "    kk"),
    ("", "", "      kk", "      kook", "      koaok", "       koaook",
     "       kooadd", "       koodgg", "        koodg", "         koad",
     "        koadg", "       koadll", "       koaodh", "       koaodh",
     "      koaoodk", "      koaok", "      koakk", "      koak", "      kk", ""),
    ("", "    kk", "    koakk", "     koaokk", "     koaookk", "      koaaooo",
     "      koaoodd", "       koodgg", "        koodg", "         koad",
     "        koadg", "       koadll", "      koaodlh", "      koaodlh",
     "     koaooddk", "    koaookk", "    kooakk", "    koakk", "   koakk", "   kk"),
)

def set_pixels(rows, y, x, paint):
    row=rows[y]
    rows[y]=row[:x].ljust(x)+paint+row[x+len(paint):]

def drawing(variant, pose):
    rows=(armor if variant==3 else original).copy()
    tail=(armor_tails if variant==3 else cat_tails)[pose]
    if tail:
        for y, line in enumerate(tail, 6 if variant==3 else 4):
            rows[y]=line[:13].ljust(13)+rows[y][13:]
    if variant==0:
        # Keep the mottling irregular, with groups of one and two spots only.
        for y, x, paint in [(11,29,"q"),(12,37,"qq"),(10,43,"q"),
                             (11,49,"q"),(12,23,"q"),(13,33,"q"),(13,44,"q")]:
            set_pixels(rows,y,x,paint)
        rows=[row[:20]+row[26:] for row in rows]
    if variant==2:
        # Fill the brow above the fixed eye and thicken the lower lip.
        for y,x,paint in [(5,54,"kkkkkk"),(6,52,"kkdddddkk"),(7,50,"kkdddddddmkk"),
                           (8,50,"ddddddddmmm"),(9,53,"ddddmmcc"),
                           (14,59,"ccmmmccctc"),(15,60,"rppcnkk"),
                           (16,60,"ppcnkkm"),(17,61,"nncmk")]:
            set_pixels(rows,y,x,paint)
    sprite=Image.new("RGBA",(84,32))
    for y,row in enumerate(rows):
        for x,key in enumerate(row):
            if key!=" ":
                sprite.putpixel((x,y),tuple(bytes.fromhex(palettes[variant][key][1:]))+(255,))
    return sprite

def panels(pose, scale, silhouette=False):
    width=652
    canvas=Image.new("RGBA",(width,164 if scale==1 else 350),"#233842")
    label(canvas,(13,10),f"GillMates | {scale}x",24,True)
    texture=base["before"]["before"]["studio"]["base"]["texture"]
    water=texture("Bag_soe.tga")
    for v,name in enumerate(names):
        x=12+(v%(4 if scale==1 else 2))*(160 if scale==1 else 320)
        y=46+(0 if scale==1 else (v//2)*148)
        label(canvas,(x,y),name,14,True)
        fish=drawing(v,pose)
        if scale==1:
            pond=water.crop((20,45,171,139))
            centered(pond,fish,(pond.width//2,pond.height//2))
            canvas.alpha_composite(pond,(x,y+24))
        else:
            if silhouette:
                shape=Image.new("RGBA",fish.size,"#efe1c0")
                shape.putalpha(fish.getchannel("A"))
                fish=shape
            centered(canvas,scaled(fish,scale),(x+153,y+73))
    return canvas.convert("RGB")

def pose_sheet():
    sheet=Image.new("RGBA",(797,397),"#233842")
    label(sheet,(15,13),"GillMates | Four swim poses",23,True)
    for variant,name in enumerate(names):
        y=51+variant*85
        label(sheet,(15,y),name,14,True)
        for pose in range(4):
            centered(sheet,scaled(drawing(variant,pose),2),(107+pose*197,y+51))
    return sheet.convert("RGB")

def render():
    frames=[panels(p,1) for p in range(4)]
    frames[0].save(out/"fire-fisk-1x.png")
    panels(0,3).save(out/"fire-fisk-3x.png")
    panels(0,3,True).save(out/"silhuetter.png")
    pose_sheet().save(out/"fire-positurer.png")
    frames[0].save(out/"fire-fisk-svommer.gif",save_all=True,append_images=frames[1:],
                   duration=(160,125,155,125),loop=0,disposal=2)

if __name__=="__main__":
    render()

