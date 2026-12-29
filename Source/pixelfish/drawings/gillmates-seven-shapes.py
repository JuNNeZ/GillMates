from pathlib import Path
import runpy

root=Path(__file__).parent
native=runpy.run_path(str(root/"render-gillmates-original.py"))
Image, centered, scaled, label=(native[k] for k in ("Image","centered","scaled","label"))
out=root.parent/"outputs/ti-fisk/formproever-syv"
out.mkdir(exist_ok=True)

# These are hand-placed replacement rows in the coordinates of the native sprites.
# A space leaves the source pixel alone. An underscore clears the contour.
designs={
 4603: ("Spotted Yellowtail", dict(k="#253b4c",b="#547f86",m="#749a9d",l="#acc3bf",
                  s="#cfdad0",t="#e0e5d7",d="#3c6271"), [
   (14,81,"_______________"),
   (15,81,"bkk____________"),
   (16,81,"bbbbbkkkkk_________"),
   (17,81,"bmmmmmmmmmkkkkkk____"),
   (18,81,"mmmllllllllllllbk__"),
   (19,81,"lssssssssssllllllk_"),
   (20,81,"dkkkkkkkkkkkkkkkkkk"),
   (21,81,"lsssssssssssssssstk"),
   (22,81,"sssstttsskkkkkkk___"),
   (23,81,"ssskkk_____________"),
   (8,39,"_"),(9,39,"_"),
 ]),
 6289: ("Longjaw Mud Snapper",dict(k="#263a4d",b="#526b82",m="#70859a",
                  l="#9fb4c0",s="#c4d2d3",t="#aabdbf",d="#3c526a"),[
   (14,43,"bmk_"),(15,43,"mmmk_"),(16,43,"lmmk_"),
   (17,35,"dddbblmmslk"),(18,34,"lskkkkkkkbmk"),
   (19,35,"tssssslbbkkk"),(20,35,"lttsssslsmmkk"),
   (21,36,"ltsssssmmkk"),(22,38,"ltttmkk_"),(23,39,"lmmkk_"),
 ]),
 6291: ("Brilliant Smallfish",dict(d="#416e7b",m="#71a0ab",l="#a1c8cc",
                 s="#d0e3db",t="#e5eee3",a="#c98076",k="#355768"),[
   (12,19,"dmmmmlm   lm"),
   (13,17,"dmmmmlmlmmmlmmmlm"),
   (14,16,"mllmlslssllslmlsl"),
   (15,16,"mllssttsttssslsllms"),
   (16,18,"mlllllsslllsslm"),
   (17,19,"llsssslslls  ll"),
   (18,37,"lsk___"),(19,35,"lslkk___"),(20,35,"kk______"),
   (19,22,"a  aa"),
 ]),
 6358: ("Oily Blackmouth",dict(k="#242036",d="#362e50",m="#5b4b78",l="#786692",
                  s="#9685a2",t="#d3c4a4",p="#665477"),[
   (17,47,"lmmk____"),
   (18,45,"sllmmk__"),
   (19,39,"pmdmmllmmmk___"),
   (20,38,"pmdkkkkkmmlmk__"),
   (21,37,"pmkkkkkkkkkmmk__"),
   (22,37,"mkkktkktkktkpmk_"),
   (23,37,"mkktkkkkkkkkppmk"),
   (24,37,"mkkkkkkkkkkkpplk"),
   (25,38,"pkkkkkkkkkmmmpk"),
   (26,39,"mmppppppppppmk"),
   (27,39,"mllssssllllmk_"),
   (28,41,"mlllllmmkkk__"),
   (29,44,"mkkkk_______"),
 ]),
 6362: ("Rockscale Cod",dict(k="#394b31",d="#526443",m="#758057",l="#98a16d",
                 s="#c9d2a3",t="#e1dfaf",a="#cc8541",b="#ad743a"),[
   (12,42,"___"),(13,42,"___"),(14,32,"__"),(15,32,"_"),
   (12,43,"_"),(14,44,"k"),(15,44,"d"),(15,33,"k"),
   (16,31,"m  m l    l     ml l"),
   (20,21,"sssss ssssssss ssss"),(21,37,"ssssssssssstt"),
   (22,50,"sttss"),(23,54,"ss"),
   (27,63,"sk"),(28,63,"bk"),(29,63,"ak"),
   (30,63,"b"),(31,62,"bk"),(32,62,"k"),
 ]),
 6522: ("Deviate Fish",dict(d="#754021",m="#a15d2f",o="#ce773d",l="#efbc56",
                 g="#f5d477",r="#b34735",s="#ef9257",k="#574336"),[
   (5,29,"_____"),(6,29,"rrrk"),(7,28,"orrork"),
   (9,18,"rms  l"),(10,17,"mrr  dl  oo  rr"),(11,16,"omrr gdl  ro  rr"),
   (12,15,"lomr  gdl  rro rrr"),(13,14,"olmr   gdl  rro"),
   (14,13,"lomrr  gml mro"),(15,13,"lomr   gml mro"),
   (16,13,"lomr   gdl mro"),(17,14,"lmrr  gdl mrr"),
   (18,14,"olm   gdr lmr"),(19,15,"lm    gdr lmr"),
   (20,16,"lg  l  r  lmr"),(21,17,"lg l  l lr"),
   (22,37,"k_"),(23,36,"k__"),(24,35,"k__"),(25,34,"k__"),
 ]),
 8365: ("Mithril Head Trout",dict(d="#376679",m="#67959d",l="#a4c4bf",s="#c6d9cd",
                 q="#2e5265",a="#a09561",k="#2a4e5e"),[
   (13,28,"a"),(14,27,"qaa"),
   (15,32,"q    q      q    q  q"),(16,33,"q  q    q  q    q   q"),
   (17,30,"q   q    qq   q  q    q  q"),(18,25,"q    q    q      q   q    q"),
   (19,32,"m   m    d     d"),(20,52,"m l  l   dl"),
   (22,62,"mll   sss"),(23,64,"lllllss"),(25,72,"s kkkk"),(26,70,"slss"),
 ]),
}

def update(item,pose):
 old=native["sprite"](item,pose+1)
 new=old.copy()
 if item==8365:
    # Preserve the little rear fin. Lower the main dorsal with its base anchored.
    tile=old.crop((44,5,58,13)).resize((14,6),Image.Resampling.NEAREST)
    new.paste((0,0,0,0),(44,5,58,13))
    new.paste(tile,(44,7))
 for y,x,stamp in designs[item][2]:
    for ix,key in enumerate(stamp,x):
       if key==" " or ix>=new.width:
          continue
       if key=="_":
          new.putpixel((ix,y),(0,0,0,0))
       else:
          ink=tuple(bytes.fromhex(designs[item][1][key][1:]))
          new.putpixel((ix,y),(*ink,255))
 return new

order=tuple(designs)

def frame(pose, scale=1, silhouette=False):
 col=432 if scale==2 else 391
 height=119 if scale==2 else 88
 canvas=Image.new("RGBA",(col*2+18,60+4*height),"#223742")
 label(canvas,(13,12),f"GillMates | Formprøver | {scale}×",23,True)
 water=native["texture"]("Bag_soe.tga")
 for i,item in enumerate(order):
    x=11+(i%2)*col
    y=58+(i//2)*height
    label(canvas,(x,y),designs[item][0],15,True)
    w=col//2-8
    for side,fish in enumerate((native["sprite"](item,pose+1),update(item,pose))):
       pos=x+side*(w+6)
       h=89 if scale==2 else 56
       if silhouette:
          shape=Image.new("RGBA",fish.size,"#efe1c0")
          shape.putalpha(fish.getchannel("A").point(lambda p:255 if p>=108 else 0))
          fish=shape
       panel=Image.new("RGBA",(w,h),"#2b424d") if silhouette else water.crop((45,39,45+w,39+h))
       centered(panel,scaled(fish,scale),(w//2,h//2+2))
       canvas.alpha_composite(panel,(pos,y+23))
       label(canvas,(pos+5,y+29),"Før" if side==0 else "Efter",12,True)
 return canvas.convert("RGB")

def pose_sheet():
 sheet=Image.new("RGBA",(922,739),"#223742")
 label(sheet,(15,13),"GillMates | Fire positurer efter formændringer",24,True)
 for n,item in enumerate(order):
    y=54+n*97
    label(sheet,(15,y),designs[item][0],14,True)
    for pose in range(4):
       centered(sheet,scaled(update(item,pose),2),(116+pose*230,y+52))
 return sheet.convert("RGB")

def render():
 frames=[frame(p) for p in range(4)]
 frames[0].save(out/"syv-fisk-1x.png")
 frame(0,2).save(out/"syv-fisk-2x.png")
 frame(0,2,True).save(out/"silhuetter.png")
 pose_sheet().save(out/"svommepositurer.png")
 frames[0].save(out/"syv-fisk-svommer.gif",save_all=True,append_images=frames[1:],
                  duration=(155,130,165,125),loop=0,disposal=2)

if __name__=="__main__":
 render()

