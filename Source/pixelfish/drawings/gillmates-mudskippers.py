from functools import lru_cache
from pathlib import Path
import runpy
from PIL import Image, ImageDraw, ImageFont, ImageOps

root=Path(__file__).parent
before=runpy.run_path(str(root/"gillmates-mudsnapper-form.py"))
gallery=before["gallery"]
centered,scaled,label=(before[k] for k in ("centered","scaled","label"))
out=gallery["out"]/"mudderspringere"
out.mkdir(exist_ok=True)
fish_ids=(6289,19975)
names=("Longjaw Mud Snapper","Zulian Mudskunk")
palette={
 6289:dict(k="#263849",d="#3c5368",b="#4e7184",m="#628895",c="#7799a4",l="#839ea9",
           s="#aabad0",p="#c0cbcc",q="#557974",e="#b4b37b",i="#202c39",h="#e5deae",t="#d2cdbc"),
 19975:dict(k="#372b31",d="#50383b",b="#72453a",m="#9a6344",o="#ac6c42",l="#c08955",
            s="#b08b78",p="#c9a497",e="#bfaa67",i="#2b2329",h="#e2c986"),
}
# Hand-placed pectoral fin shapes at two different neutral shoulder anchors.
fin_pos={6289:(46,17),19975:(60,18)}
fins={
 6289:(
  ("   dmmk","  dmcmmk"," dmclmmk"," dmclmk","dmclmk","dmcmk","dmbk","kkk"),
  ("   dmmkk","  dmcmmmk"," dmclllmk","dmcllmmk","dmclmmk","dmmmbk","kkbkk"),
  ("   dmmk","  dmcmmk"," dmclmmk","dmclmk","dmcmk","dmmk","kkk"),
 ),
 19975:(
  ("    dbmk","   dbmmmk","  dbmllmk"," dbmllmbk","dbmllmbk","dbmlmbk","dbmmbk","kbbkk"," kk"),
  ("    dbmkk","   dbmllmk","  dbmlmllmk"," dbmlmllmbk","dbmlmllbk","dbmmllbk","kbbmkk"),
  ("    dbmk","   dbmmmk","  dbmllmk"," dbmllmbk","dbmlmbk","dbmlbk","kbbkk"," kk"),
 ),
}
raw=(root/"gillmates-mudskippers-pixels.txt").read_text(encoding="utf-8-sig")
shapes={}
for item,block in zip(fish_ids,raw.split("[")[1:]):
    namestr,rows=block.split("]",1)
    assert namestr==names[fish_ids.index(item)]
    shapes[item]=tuple(rows.strip("\n").splitlines())

# Small rear-only motion for the underwater study. Head and front trunk stay
# registered. Each tuple is the displacement for the five rear bands.
flow=((0,0,0,0,0),(-2,-1,-1,0,0),(-1,-1,0,0,0),
      (1,1,1,0,0),(2,1,0,0,0),(1,0,0,0,0))
fin_cycle=(0,1,1,0,2,2)

def put(img,item,x,y,key):
    img.putpixel((x,y),tuple(bytes.fromhex(palette[item][key][1:]))+(255,))

@lru_cache(maxsize=60)
def adult(item,pose):
    rows=shapes[item]
    width=max(map(len,rows))+4
    fish=Image.new("RGBA",(width,len(rows)+14))
    for y,row in enumerate(rows,3):
        for x,key in enumerate(row,2):
            if key!=" ":
                i=min(4,(x-2)*9//width)
                put(fish,item,x,y+flow[pose][i],key)
    x0,y0=fin_pos[item]
    for y,row in enumerate(fins[item][fin_cycle[pose]],y0+3):
        for x,key in enumerate(row,x0+2):
            if key!=" ":
                put(fish,item,x,y,key)
    if item==19975:
        # Keep the front and attenuated tail intact as the low midbody grows.
        fish=gallery["before"]["change_section"](fish,0,23,52,10)
    return fish

bucket=(6289,6292,6294,6295,6645,19975)
def draft(item,pose):
    if item in fish_ids:
        return adult(item,pose)
    fish=adult(6289,pose)
    if item==6645:
        return gallery["before"]["change_section"](fish,1,20,27,4)
    boxes=[adult(6289,p).getbbox() for p in range(6)]
    union=(min(k[0] for k in boxes),min(k[1] for k in boxes),
           max(k[2] for k in boxes),max(k[3] for k in boxes))
    fish=fish.crop(union)
    ratio={6292:1.16,6294:1.30,6295:1.45}[item]
    return fish.resize((round(fish.width*ratio),round(fish.height*ratio)),
                       Image.Resampling.NEAREST)

def legacy(item,pose):
    return before["adult"](pose%4+1) if item==6289 else before["before"]["mudskunk"]["revised"](pose%4+1)

def comparison(pose):
    canvas=Image.new("RGBA",(909,520),"#223743")
    label(canvas,(17,13),"GillMates | To mudderspringere",25,True)
    texture=gallery["full"]["native"]["texture"]("Bag_sump.tga")
    for row,item in enumerate(fish_ids):
        y=59+row*230
        label(canvas,(17,y),names[row],17,True)
        for x,caption,art in ((16,"Sidste prøve",legacy(item,pose)),(461,"Ny mudderspringerform",adult(item,pose))):
            label(canvas,(x+7,y+28),caption,13)
            centered(canvas,scaled(art,3),(x+206,y+92))
            tank=texture.crop((3,106,316,174))
            centered(tank,art,(156,40))
            canvas.alpha_composite(tank,(x+43,y+143))
            label(canvas,(x+49,y+148),"1×",13,True)
    return canvas.convert("RGB")

def write_gif(frames,path,time=(180,120,130,165,100,165)):
    frames[0].save(path,save_all=True,append_images=frames[1:],
                  duration=time,loop=0,disposal=2)

def research_board():
    canvas=Image.new("RGB",(1076,584),"#f2f5ee")
    pen=ImageDraw.Draw(canvas)
    font_dir=Path("C:/Windows/Fonts")
    ink="#182d2b"
    def text(x,y,value,size,bold=False):
        font=ImageFont.truetype(str(font_dir/("segoeuib.ttf" if bold else "segoeui.ttf")),size)
        pen.text((x,y),value,font=font,fill=ink,anchor="lt")
    text(32,23,"Mudderspringere | Form og bevægelse",35,True)
    photos=root/"gillmates-mud-photos"
    items=(
      ("barbarus.jpg",(260,305,2390,1070),"Atlantisk mudderspringer","Vassil · CC0",
       "Lang, lav krop","Øjnene sidder højt. Halen smalner ind."),
      ("boddarti.jpg",(90,730,5700,2410),"Blåplettet mudderspringer","Beta Mahatvaraj · CC BY-SA 4.0",
       "Bred brystfinne","Et tydeligt fæste bærer finnen frem under hovedet."),
    )
    for n,(name,box,title,credit,feature,description) in enumerate(items):
        x=32+n*524
        photo=ImageOps.exif_transpose(Image.open(photos/name)).convert("RGB").crop(box)
        photo=ImageOps.contain(photo,(488,192),Image.Resampling.LANCZOS)
        pen.rectangle((x,85,x+488,278),fill="#dbe4dc")
        canvas.paste(photo,(x+(488-photo.width)//2,85+(193-photo.height)//2))
        text(x,288,title,18,True)
        text(x,313,credit+" · beskåret",13)
        text(x,354,feature,25,True)
        text(x,390,description,17)
    pen.line((32,430,1044,430),fill="#c9d6ce",width=2)
    text(32,454,"I vandet",21,True)
    text(32,485,"Krop og hale arbejder med brystfinnerne.",17)
    text(556,454,"På fast underlag",21,True)
    text(556,485,"Brystfinnerne støtter kroppen i korte skridt.",17)
    text(32,549,"Bevægelsesstudie: Pace & Gibb (2009), Journal of Experimental Biology.",15)
    canvas.save(out/"mudderspringere-referencer.png")

if __name__=="__main__":
    frames=[comparison(p) for p in range(6)]
    frames[0].save(out/"mudderspringere-foer-efter.png")
    write_gif(frames,out/"mudderspringere-svoemmer.gif")

    research_board()
