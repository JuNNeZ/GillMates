from pathlib import Path
import runpy

root = Path(__file__).parent
native = runpy.run_path(str(root / "render-gillmates-original.py"))
cat = runpy.run_path(str(root / "gillmates-catfish-and-armor.py"))
salmon = runpy.run_path(str(root / "gillmates-salmon-variants.py"))
Image, ImageDraw, centered, scaled, label = (
    native[k] for k in ("Image","ImageDraw","centered","scaled","label")
)
out = root.parent / "outputs/ti-fisk"
out.mkdir(exist_ok=True)

# Sprite coordinates, in native pixels. Each palette is local to the species.
# Spaces in the patch leave the original pixel untouched.
designs = {
    4603: ("Spotted Yellowtail", dict(d="#284857",m="#4e7783",q="#436b75",l="#b9d1c9",
               y="#d3cb5d",p="#e1e4d7",k="#243647"), [
        (14,26,"m  m    m   m  m    m    m    m"),(16,28,"q      q       q       q  q"),
        (18,29,"yyyyyyyyyyy yyyyyyyyyyy yyyyyyyyyyy yyyyyyyyyyy"),
        (19,42,"lllll   llll   lllll"),
        (17,86,"mmlmm"),(18,88,"lllllmmlm"),(19,87,"lk kkkkkkkk"),
        (20,88,"ppplppllpp"),(21,86,"ppllmm"),
    ]),
    6289: ("Longjaw Mud Snapper",dict(d="#31475c",t="#4e677e",l="#879caf",s="#b0bdc4",
                k="#243144",c="#d4d7ce"), [
        (11,22,"tlllt  tl"),(13,17,"d  ddd  d   d"),(14,15,"dt dddttdd dt"),
        (15,23,"ldd lldtll"),(16,22,"llsls"),
        (16,35,"st"),(17,34,"lk  s  ss"),(18,34,"s kkkk kkks"),(19,33,"lss sssscscc"),
        (20,33,"dt sccssss"),(21,45,"sck"),(22,33,"lsslc"),(22,45,"sk"),
    ]),
    6291: ("Brilliant Smallfish",dict(d="#436276",m="#6e9aab",l="#a8d1d2",s="#d3e6dc",
                a="#d59080",c="#f1b5a0",k="#2d4858"), [
        (10,28,"a c"),(12,21,"dmlm m"),(13,19,"mlmm  llmm  l"),
        (14,17,"mllmlsl  ssl  slm"),(15,18,"lsslssllslmlsl"),
        (16,29,"sllm"),(17,31,"m ssk"),(18,31,"s sssm"),
        (19,19,"lsss  ss  l"),(19,26,"a c"),
    ]),
    6358: ("Oily Blackmouth",dict(d="#29233e",m="#493b64",l="#74648c",s="#9c8fb0",
                k="#211d31",t="#c0ac8d",p="#514060"), [
        (13,24,"mmll  mm lll"),(15,22,"mllllll  lllll mm"),
        (17,19,"mmlll  lllllllm   m"),(18,22,"mssll  llllmm"),
        (19,37,"mmdk   m"),(20,36,"mm kkkkkk m"),
        (21,38,"mkkkkkkkkkkk"),(22,39,"kktkktkktkk"),(23,39,"kktkkkkkkkk"),
        (24,39,"kmkkkkpkkkk"),(25,38,"pmmpppppmm"),(26,39,"plmmmmmmp"),
        (27,39,"mmmmmmm"),
    ]),
    6362: ("Rockscale Cod",dict(d="#465638",m="#6a7850",l="#8e9867",c="#d3d5a5",
                s="#aab282",k="#3d482e",b="#a87d45"), [
        (13,38,"d  dl d   d  d   d"),(15,28,"mdd  dm dm  d  d  dm"),
        (17,28,"ldm   ldm  d m  d  lml  d"),(19,25,"m  m  d  m  d  m    m d"),
        (20,20,"ssssssssssssssccc   c"),(21,36,"sssssssssscccccc"),
        (22,48,"sc c"),(23,58,"lmll"),(24,60,"c  kk"),(25,60,"cc ss"),
        (26,62,"bc"),(27,63,"bk"),(28,64,"b"),(29,63,"b"),
    ]),
    6522: ("Deviate Fish",dict(d="#774727",m="#a45b2e",o="#cc733b",l="#edbd57",
                g="#fed483",r="#b34735",s="#ef9257"), [
        (9,18,"rs   rs"),(10,17,"ddr  m  ro   rr"),(11,16,"mddr  m  ro   rr"),
        (12,15,"mddro  m  ro  m  rr"),(13,14,"odmro g m  ro  d"),
        (14,14,"o dm  g m   r  d"),(15,13,"o  dm  g m    d"),
        (16,13,"l mdr  g  d  d"),(17,13,"l  dr  g  d  r"),
        (18,13,"ol  m  g  d  r"),(19,14,"l m  g  l  r"),
        (20,15,"l l   g    r"),(21,17,"lgg  g"),
    ]),
    8365: ("Mithril Head Trout",dict(d="#32677a",m="#629094",l="#8cbdba",s="#cadbcb",
                z="#517780",q="#294a60",g="#a99760"), [
        (13,49,"q  q"),(16,37,"q   q  q  q    q  q"),
        (17,30,"q   q  qq   q  q  q     q"),(18,26,"q      q     q   qq   q    qq  q"),
        (19,29,"dl    dl  dl   d    q   d"),(20,34,"lml   lmm   l  l   dl"),
        (21,37,"l l mlmml"),(22,57,"zll  lsllss"),(23,55,"ll  l    l"),
        (25,71,"ss  s"),(26,70,"s zl"),
    ]),
    13889: ("Whitescale Salmon",dict(m="#658a9d",l="#a3bfce",k="#374f60",s="#cbd8d4"), [
        (14,62,"mm  mm"),(15,62,"mlllm"),(16,61,"mm  lmm"),
        (17,69,"mmkkkkkkkkkkk"),(18,72,"lssssssss"),
        (19,73,"sssssss"),(20,70,"ls    ss"),
    ]),
    6308: ("Bristle Whisker Catfish | Gydehan",dict(k="#263348",d="#3c5264",m="#546d7c",
                t="#668392",b="#66555f",p="#9d8787",n="#776772",w="#a2aab0"), [
        (5,51,"kkk"),(6,48,"kkkdddkk"),(7,46,"kkdddddddmmm"),
        (8,45,"kdddmmdddttm"),(9,46,"ddmmm m  m"),
        (10,49,"mttt"),(11,49,"ttm"),
        (13,54,"dd  mm"),(14,53,"bdd  nn ppp"),
        (15,52,"bbdn nn pppnk"),(16,53,"b nn ppppnnkk"),
        (17,53,"n nppppnmmkk"),(18,54,"n ppnmmkk"),
        (19,57,"nppnk"),(20,59,"nk"),(14,65,"mww"),
    ]),
    13890: ("Plated Armorfish",dict(s="#345a46",d="#476a4c",m="#668e5f",l="#90aa6e",
                h="#b7c989",g="#527e55",a="#e7a54a"), [
        (7,26,"gggggggggggggggggg"),
        (8,24,"gggggddmlhlgggggggggg"),
        (9,23,"gggggdmlhhllggdmlhlggg"),
        (10,22,"gggddmlhhhllgdmlhhhllggg"),
        (11,21,"gggdmlhhlllgdmlhhhhllgggg"),
        (12,21,"ggdsdlllllggsdlllllmgggd"),
        (13,20,"gggdsllmgggggsdlmggggggg"),
        (14,20,"ggggggdddmlhlggdmlhlggg"),
        (15,21,"gggggddmlhhllgdmlhhllgg"),
        (16,21,"ggggdmlhhhllgdmlhhllggg"),
        (17,21,"gggdsdllllg sdlmllgggg"),
        (18,21,"gggggdsllgggggsggggg"),
        (19,21,"lggggggdgggggg"),
        (12,42,"gg"),(13,43,"g"),
    ]),
}

# New opaque pixels are restricted to the cod barbel and the spawning male brow.
def may_extend(item,x,y):
    return ((item==6362 and 62<=x<=65 and 26<=y<=29) or
            (item==6308 and ((46<=x<=59 and 5<=y<=9) or (57<=x<=61 and 19<=y<=20))) or
            (item==6289 and 45<=x<=47 and 21<=y<=22))

def source(item,pose):
    if item==6308:
        return cat["drawing"](2,pose)
    if item==13890:
        return cat["drawing"](3,pose)
    if item==13889:
        return salmon["drawing"](0,pose)
    return native["sprite"](item,pose+1)

def revised(item,pose):
    old=source(item,pose)
    new=old.copy()
    _,palette,strokes=designs[item]
    for y,x,stroke in strokes:
        for i,code in enumerate(stroke,x):
            if code==" " or i>=old.width or y>=old.height:
                continue
            pixel=old.getpixel((i,y))
            if pixel[3]<205 and not may_extend(item,i,y):
                continue
            tint=tuple(bytes.fromhex(palette[code][1:]))
            new.putpixel((i,y),(*tint,pixel[3] or 255))
    return new

def comparison(items, pose, scale=1, silhouette=False):
    col,row=(393,91) if scale==1 else (454,138)
    rows=(len(items)+1)//2
    canvas=Image.new("RGBA",(col*2+16,59+rows*row),"#253944")
    label(canvas,(13,10),f"GillMates | {scale}x",23,True)
    texture=native["texture"]("Bag_soe.tga")
    for number,item in enumerate(items):
        x=10+(number%2)*col
        y=56+(number//2)*row
        label(canvas,(x,y),designs[item][0],14,True)
        for side,fn in enumerate((source,revised)):
            width=col//2-9
            pos=x+side*(width+4)
            fish=fn(item,pose)
            if silhouette:
                shape=Image.new("RGBA",fish.size,"#efe1c0")
                shape.putalpha(fish.getchannel("A").point(lambda p:255 if p>=115 else 0))
                fish=shape
            image=texture.crop((44,47,44+width,47+(57 if scale==1 else 105))) if not silhouette else Image.new("RGBA",(width,105),"#394a51")
            centered(image,scaled(fish,scale),(width//2,image.height//2))
            canvas.alpha_composite(image,(pos,y+29))
            label(canvas,(pos+5,y+32),"F\u00f8r" if side==0 else "Efter",12,True)
    return canvas.convert("RGB")

def render():
    order=(6308,13890,4603,6289,6291,6358,6362,6522,8365,13889)
    frames=[comparison(order,p) for p in range(4)]
    frames[0].save(out/"ti-fisk-1x.png")
    frames[0].save(out/"ti-fisk-svommer.gif",save_all=True,append_images=frames[1:],
                   duration=(160,125,155,125),loop=0,disposal=2)
    comparison(order,0,2).save(out/"ti-fisk-2x.png")
    comparison(order,0,2,True).save(out/"silhuetter.png")
    comparison(order[:2],0,2).save(out/"malle-panser-2x.png")

if __name__=="__main__":
    render()
