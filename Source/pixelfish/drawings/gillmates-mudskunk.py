from pathlib import Path
import runpy

root=Path(__file__).parent
gallery=runpy.run_path(str(root/"gillmates-full-shapes.py"))
Image, ImageDraw, centered, scaled, label=(
    gallery[key] for key in ("Image","ImageDraw","centered","scaled","label")
)
out=gallery["out"]/"mudskunk"
out.mkdir(exist_ok=True)
fish_id=19975
palette=dict(k="#302535",d="#4a2d32",m="#684138",b="#885338",
             o="#af693e",l="#cd8f50",p="#b38770",s="#d0a489",
             e="#bb9e56",i="#241e2a",h="#f0d093")

# The eyes sit just beyond the dorsal fin on a flat head. The near fin
# fans down from behind the cheek at a shared anchor in all four poses.
face={
 11: (57,"  kk      "),
 12: (56," kddk  kk"),
 13: (55,"kdeeekdmdkk"),
 14: (54,"kmdeiekddmdk"),
 15: (53,"kmmdeihkmbmkk"),
 16: (52,"mmmddeekmbbmmkk"),
 17: (52,"mmmoobbbbbbbbddkk"),
 18: (52,"moobbboooobbbbbmdkk"),
 19: (52,"mmbbooooolloobbbmdkk"),
 20: (52,"mbbooolllloooobbbmdkk"),
 21: (52,"mmbbollppppoooobbmdkk"),
 22: (52,"bmbbollpppooooolllbdkk"),
 23: (52,"bbmbolllppppollllbmmk"),
 24: (52,"bpmbolllpppppppppbbmk"),
 25: (52,"bpmbolllppppppsppbmmkk"),
 26: (52,"pbmdolllpppppppsppbbdk"),
 27: (52,"pbmdmollpppppppppmbdk"),
 28: (52,"sppdmollpdkkkkkkkkkkk"),
 29: (52,"sppdmolppsssssssspbbk"),
 30: (52,"sppdmblpppppppppbbdk"),
 31: (52,"sppdmblssppppppbbdk"),
 32: (52,"sppdmbolsssssppbdk"),
 33: (52,"spmdmbolssssppbdk"),
 34: (52,"pmmdmboolppbbdkk"),
 35: (52,"mmddmbbppbbdkk"),
 36: (52,"mdkkkdddddkk"),
 37: (52,"dkk"),
}
fin={
 28:(49,"dmb"),
 29:(48,"dmobb"),
 30:(47,"dmloobm"),
 31:(46,"dmlloobm"),
 32:(45,"dmooobbmd"),
 33:(44,"dmlmoobmd"),
 34:(44,"dmlloobmdk"),
 35:(43,"dmlloobmdk"),
 36:(43,"dmlobbbmdk"),
 37:(43,"kmobbbmdk"),
 38:(44,"kmbbmdk"),
 39:(45,"kddkk"),
}
def lay_row(fish,y,x,row):
    for i,code in enumerate(row,x):
        if code!=" ":
            rgb=tuple(bytes.fromhex(palette[code][1:]))
            fish.putpixel((i,y),(*rgb,255))

def revised(pose):
    old=gallery["before"]["form"](fish_id,pose)
    fish=gallery["before"]["change_section"](old,0,24,55,-10)
    fish.paste((0,0,0,0),(52,11,fish.width,fish.height))
    for y,(x,row) in face.items():
        lay_row(fish,y,x,row)
    for y,(x,row) in fin.items():
        lay_row(fish,y,x,row)
    return fish

def scene(pose):
    board=Image.new("RGBA",(941,311),"#223743")
    label(board,(15,13),"Zulian Mudskunk | Formprøve",25,True)
    texture=gallery["full"]["native"]["texture"]("Bag_sump.tga")
    cases=[
        (12,"Forrige Mudskunk",gallery["preview"](fish_id,pose)),
        (323,"Ny Mudskunk",revised(pose)),
        (634,"Longjaw Mud Snapper",gallery["preview"](6289,pose)),
    ]
    for x,name,fish in cases:
        label(board,(x,52),name,19,True)
        centered(board,scaled(fish,2),(x+145,127))
        panel=texture.crop((10,56,305,180))
        centered(panel,fish,(149,75))
        board.alpha_composite(panel,(x,180))
        label(board,(x+8,187),"1×",13,True)
    return board.convert("RGB")

if __name__=="__main__":
    frames=[scene(p) for p in (1,2,3,4)]
    frames[0].save(out/"mudskunk-foer-efter.png")
    gallery["save_motion"](frames,out/"mudskunk-svoemmer.gif")
