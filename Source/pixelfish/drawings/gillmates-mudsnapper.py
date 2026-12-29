from pathlib import Path
import math
import runpy

root=Path(__file__).parent
gallery=runpy.run_path(str(root/"gillmates-full-shapes.py"))
mudskunk=runpy.run_path(str(root/"gillmates-mudskunk.py"))
Image, centered, scaled, label=(gallery[k] for k in ("Image","centered","scaled","label"))
out=gallery["out"]/"mudsnapper"
out.mkdir(exist_ok=True)
mudsnapper=6289
family=(6289,6292,6294,6295,6645)
colors=dict(k="#263546",d="#3c5269",b="#4e6981",m="#65889a",l="#82a2b1",
            s="#a6bdc2",p="#c4d2cc",q="#42657a",i="#202735",e="#c2bc82",h="#e5deae")

# The central fin rises behind the eyes; the lower lip projects one step.
# Each replacement row preserves the source tail to the left of column 14.
rows={
 7:(21,"kk"),
 8:(20,"kbbkk"),
 9:(19,"kbmbbk           kk"),
 10:(18,"kbmmmbbk        kkbbk"),
 11:(17,"kbmbbbmbbk   kkmmmbbkk  kk"),
 12:(16,"kbbbbbbbdbkkkkmbbledbbkkbbkk"),
 13:(15,"kddbbbmmmbbmmmbmlehimbmbmbbkk"),
 14:(14,"kdbbbmmmmmmmmmmblleiiemmmmmbbkk"),
 15:(14,"dbbbmmmmmbbmmmmmmmeemmmlllllbbkk"),
 16:(14,"bbbmmmqqmmmmqqmmmmmmmmllllllmmbbk"),
 17:(14,"bmmlllmmmmmllmmmlmmmmmlllllllmmmbk"),
 18:(14,"lmmlllmmllmmmllmmmllmmmmmmmmmlmmmk"),
 19:(14,"lmmmsaallllllmmmmllmmmbbbmmmmllllk".replace("aa","ss")),
 20:(14,"lsssslllllllmmlllmmmllmdkkkkkkkmmk"),
 21:(14,"klllssssllsllmmmbbbmmlldsssssllmmbk"),
 22:(15,"kkkllllsssllmmddbbblmmmlssssssllmk"),
 23:(18,"kkkllsssmmdbbbmmllmmllssssllmk"),
 24:(20,"kkkllssmdbbmmllmmllssssllmkk"),
 25:(22,"kkdmmddbbmmllmmlssssllkk"),
 26:(23,"kdbbbmbmllmmlsssllkk"),
 27:(22,"kdbbmmllmllskkkkk"),
 28:(21,"kdbmmllmmkkkk"),
 29:(21,"kdbmmmbkk"),
 30:(21,"kkbbbkk"),
 31:(22,"kkkkk"),
}
def adult(pose):
    tail=gallery["atlas"](mudsnapper,pose).crop((0,0,14,31))
    fish=Image.new("RGBA",(51,33))
    fish.paste(tail,(0,0))
    for y,(x,row) in rows.items():
        for i,key in enumerate(row,x):
            if key!=" ":
                fish.putpixel((i,y),tuple(bytes.fromhex(colors[key][1:]))+(255,))
    return fish

def bounds():
    boxes=[adult(p).getbbox() for p in (1,2,3,4)]
    return (min(b[0] for b in boxes),min(b[1] for b in boxes),
            max(b[2] for b in boxes),max(b[3] for b in boxes))

def new(item,pose):
    fish=adult(pose)
    if item==mudsnapper:
        return fish
    if item==6645:
        # Keep the head of the same species and swell only the rear belly.
        return gallery["before"]["change_section"](fish,1,20,27,5)
    crop=fish.crop(bounds())
    ratio={6292:1.16,6294:1.30,6295:1.45}[item]
    return crop.resize((round(crop.width*ratio),round(crop.height*ratio)),
                       Image.Resampling.NEAREST)

def frame(pose):
    board=Image.new("RGBA",(941,311),"#223743")
    label(board,(15,13),"Longjaw Mud Snapper | Mudderspringer-prøve",25,True)
    texture=gallery["full"]["native"]["texture"]("Bag_sump.tga")
    cases=[
        (12,"Forrige Mud Snapper",gallery["preview"](mudsnapper,pose)),
        (323,"Ny Mud Snapper",adult(pose)),
        (634,"Zulian Mudskunk",mudskunk["revised"](pose)),
    ]
    for x,name,fish in cases:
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
