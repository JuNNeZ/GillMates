from pathlib import Path
import runpy

root=Path(__file__).parent
before=runpy.run_path(str(root/"gillmates-mudsnapper.py"))
gallery=before["gallery"]
Image, centered, scaled, label=(before[k] for k in ("Image","centered","scaled","label"))
out=before["out"]/"formstudie"
out.mkdir(exist_ok=True)
palette=dict(k="#263849",d="#3c556a",m="#4d7486",c="#5d8596",l="#7798a6",
             b="#39495e",v="#5d6e8b",p="#909fb1",s="#aabdb9",q="#557b77",
             e="#bbba7d",i="#202c39",h="#e5deae",t="#d2cdbc")

# Original side-view drawing. The long back and low snout are the shape study.
body = {
 2:(30,"kk"),
 3:(29,"kvbk"),
 4:(28,"kvvbbk"),
 5:(28,"kvpvbbk"),
 6:(27,"kvvvbbbk"),
 7:(26,"kvpvvbbbk"),
 8:(14,"kbvbkk      kvvvvbvbk        kkmmmkk"),
 9:(14,"kbvvvbbkk  kvpvvvbbbk     kkkmmmmhbk"),
 10:(14,"kbvbvbbbkkbbbbbbdbbbkkkkkdmmbmmecik  kk"),
 11:(14,"mbbbbbbbdddddmmmmmmmddddmmmbmmehickkmbkk"),
 12:(14,"mmddddddddddmmdmmmmmmmmmmmmmmmmeemmmmbdbkk"),
 13:(14,"mmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmdkk"),
 14:(14,"mmmmmmmmmmmmmmqqmmmmmmmqqmmmdmmmmmccccmmmdk"),
 15:(14,"mmmcmmmmmmmcmmqqmmmcmmmqmmmmdmmcccccccmmmdk"),
 16:(14,"cmmccmmmmccmmcmmmmqqmmccmmmdmmcccccccllmmdk"),
 17:(15,"kmmcccccmmmccmmccqqccccccmddmmmclllllllllmdk"),
 18:(17,"kbmmccccccccccccccccccccccmdmmmcllllllllcmdk"),
 19:(19,"kkbmmcccccccclllcccccccccdmmmlcllllllcccbdk"),
 20:(22,"kkbmmmcccllllllllccccccmmmdmmmmmcccmmmmdbk"),
 21:(24,"kkbmmmmcllllllllllccccmmddmmbddddkkkkkkk"),
 22:(27,"kkbbbmmmclllllllccccmmmmddmmmbpppptpppsk"),
 23:(26,"kbvbvvbmmmmccllccccmmmbvbdbmbvppppppppvk"),
 24:(26,"kbvbbvvkbmmmmmmmmbbbkbbvbbdbbvvpppppvk"),
 25:(24,"kbvbvvvvkbbbbbbbbbkbbvvvbdbbvvvvvvvk"),
 26:(24,"kbvbvvbbk      kkkkk vvbbbkkkkkkkk"),
 27:(25,"kbvvbbk            kbbbkk"),
 28:(25,"kbvbbk              kk"),
 29:(26,"kbkk"),
}

# The head sits forward on the trunk and ends in a blunt, low mouth.
head={
 8:(48,"kkmmkk"),
 9:(46,"kkmmmmkk"),
 10:(43,"   kmmmehikkk"),
 11:(43,"mbmmmmehiemkdk"),
 12:(43,"mmmmmmmeemmmddkk"),
 13:(43,"mmmmmmmmcccmmmdk"),
 14:(43,"mmmmccccccmmmddkk"),
 15:(43,"mmcccccllllmmddkk"),
 16:(43,"mcccccllllllmmddk"),
 17:(43,"mmccccccclllllmdk"),
 18:(43,"mmccllllllllllmdk"),
 19:(43,"mmcclllllmmmmmbdk"),
 20:(43,"mmcccmmdddddkkk"),
 21:(43,"mmcmmddkkkkkkkk"),
 22:(43,"mccmmmbvpptpppskk"),
 23:(43,"cmmbvbbvppppppvk"),
 24:(43,"mmbbvbvvppppvkk"),
 25:(43,"bbvvbbvvvvvkk"),
 26:(43,"vbbbkkkk"),
}
for y,(x,foreground) in head.items():
    bx,background=body[y]
    body[y]=(bx,background[:43-bx].ljust(43-bx)
               +foreground.rjust(x-43+len(foreground)))

# Rear fin poses are keyed to the same body join at x=14.
tails=(
 (" kk","  kbkk","   kbvbbkk","    kbvvbbkk", "     kbvvbbbbk",
  "      kbbbbbbm","       kbdddmm","        kddmmm","        kbmmmc",
  "        kbmccc","         kmmcc","          kmmc","           kbk","            k"),
 ("","   kk","    kbkk","      kbvbbkk","       kbvvbbk",
  "       kbbbbbm","        kbddmm","         kddmm","         kbmmc",
  "         kbccc","          kmcc","           kmc","            kk","            k"),
 ("","","     kk","      kbvbbkk","       kbvvbbk",
  "        kbbbbm","         kbmmm","          kdmm","          kbmc",
  "          kbcc","           mcc","           kmc","            kk","            k"),
 ("","  kk","    kbkk","     kbvbbkk","      kbvvbbk",
  "       kbbbbbm","        kbdmmm","         kdmmm","        kbmmmc",
  "        kbcccc","         kmmcc","          kmmc","           kbk","            k"),
)

def put_row(fish,y,x,row):
    for i,code in enumerate(row,x):
        if code!=" ":
            fish.putpixel((i,y),tuple(bytes.fromhex(palette[code][1:]))+(255,))

def adult(pose):
    fish=Image.new("RGBA",(max(x+len(row) for x,row in body.values()),32))
    for y,(x,row) in body.items():
        put_row(fish,y,x,row)
    for y,row in enumerate(tails[pose-1],6):
        put_row(fish,y,0,row)
    return fish

def bounds():
    boxes=[adult(p).getbbox() for p in (1,2,3,4)]
    return (min(b[0] for b in boxes),min(b[1] for b in boxes),
            max(b[2] for b in boxes),max(b[3] for b in boxes))

def new(item,pose):
    fish=adult(pose)
    if item==6289:
        return fish
    if item==6645:
        return gallery["before"]["change_section"](fish,1,18,24,4)
    factor={6292:1.16,6294:1.30,6295:1.45}[item]
    crop=fish.crop(bounds())
    return crop.resize((round(crop.width*factor),round(crop.height*factor)),
                       Image.Resampling.NEAREST)

def frame(pose):
    board=Image.new("RGBA",(941,311),"#223743")
    label(board,(15,13),"Longjaw Mud Snapper | Lang bagkrop",25,True)
    texture=gallery["full"]["native"]["texture"]("Bag_sump.tga")
    for x,name,fish in (
        (12,"Forrige Mud Snapper",before["adult"](pose)),
        (323,"Ny formprøve",adult(pose)),
        (634,"Zulian Mudskunk",before["mudskunk"]["revised"](pose)),
    ):
        label(board,(x,52),name,19,True)
        centered(board,scaled(fish,3),(x+148,127))
        panel=texture.crop((10,56,305,180))
        centered(panel,fish,(149,75))
        board.alpha_composite(panel,(x,180))
        label(board,(x+8,187),"1×",13,True)
    return board.convert("RGB")

if __name__=="__main__":
    frames=[frame(p) for p in (1,2,3,4)]
    frames[0].save(out/"mudsnapper-foer-efter.png")
    gallery["save_motion"](frames,out/"mudsnapper-svoemmer.gif")


