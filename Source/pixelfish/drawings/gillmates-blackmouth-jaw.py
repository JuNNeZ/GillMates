from pathlib import Path
import runpy

root=Path(__file__).parent
studio=runpy.run_path(str(root/"gillmates-seven-shapes.py"))
Image, centered, scaled, label=(studio[k] for k in ("Image","centered","scaled","label"))
out=studio["out"]/"blackmouth"
out.mkdir(exist_ok=True)
colors=dict(k="#29233a",d="#3c3153",b="#4e406b",m="#5b4b78",p="#6e5c88",
            l="#83739b",h="#9a87a9",t="#baae9b")

# A low mouth slit and a lower lip one pixel ahead of the upper lip.
jaw = {
 19:"mmbmppplllppmkk__",
 20:"mbdmppplllppmkk__",
 21:"mbkdmmpppllppmk__",
 22:"mbbdkmmmpppppmk__",
 23:"bmmpdkkkkkkkkkk__",
 24:"mppmdkkktkktkkbmk",
 25:"mpppmblpppppppmk_",
 26:"bmmpppplllllllllk",
 27:" bmmpppllllllmmk_",
 28:"   kbbmmpppmmkk__",
 29:"     kkkkkkk_____",
}

def update(pose):
    old=studio["update"](6358,pose)
    result=old.copy()
    for y,row in jaw.items():
        for x,key in enumerate(row,37):
            if key==" ":
                continue
            if key=="_":
                result.putpixel((x,y),(0,0,0,0))
            else:
                result.putpixel((x,y),tuple(bytes.fromhex(colors[key][1:]))+(255,))
    return result

def panel(pose):
    sheet=Image.new("RGBA",(660,278),"#223742")
    label(sheet,(16,12),"Oily Blackmouth | Kæbeprøve",25,True)
    texture=studio["native"]["texture"]("Bag_soe.tga")
    for x,caption,fish in [(15,"Forrige prøve",studio["update"](6358,pose)),
                           (336,"Ny kæbe",update(pose))]:
        label(sheet,(x,47),caption,17,True)
        centered(sheet,scaled(fish,4),(x+149,130))
        tank=texture.crop((0,48,309,113))
        centered(tank,fish,(153,34))
        sheet.alpha_composite(tank,(x,200))
        label(sheet,(x+7,206),"1×",13,True)
    return sheet.convert("RGB")

if __name__=="__main__":
    frames=[panel(i) for i in range(4)]
    frames[0].save(out/"blackmouth-foer-efter.png")
    frames[0].save(out/"blackmouth-svoemmer.gif",save_all=True,append_images=frames[1:],
                  duration=(155,130,165,125),loop=0,disposal=2)
