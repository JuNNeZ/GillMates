from pathlib import Path
import math
import re
import runpy

root=Path(__file__).parent
full=runpy.run_path(str(root/"gillmates-full-preview.py"))
Image, ImageDraw, centered, scaled, label=(
    full[k] for k in ("Image","ImageDraw","centered","scaled","label")
)
out=full["out"]/"revideret"
out.mkdir(exist_ok=True)
entries=full["entries"]
previous=full["revised"]
atlas=full["original"]

# The two mismatched groups retain their catch IDs and names. The plain
# Salmon trophy art uses Whitescale for this study, since the items specify no color.
corrections={**{i:4603 for i in range(13876,13881)},
             **{i:13889 for i in range(13901,13907)}}
weights={
    item:int(re.search(r"^([0-9]+) Pound ",entries[item][0]).group(1))
    for item in entries if re.match(r"^[0-9]+ Pound ",entries[item][0])
}
comparison_ids=(4603,13758,13889,8365,6362,13890)

def range_for(drawing,item):
    boxes=[drawing(item,p).getbbox() for p in (1,2,3,4)]
    return (min(b[0] for b in boxes),min(b[1] for b in boxes),
            max(b[2] for b in boxes),max(b[3] for b in boxes))

def change_section(img,axis,start,end,diff):
    w,h=img.size
    mid=end-start+diff
    if axis==0:
        canvas=Image.new("RGBA",(w+diff,h))
        pieces=[img.crop((0,0,start,h)),
                img.crop((start,0,end,h)).resize((mid,h),Image.Resampling.NEAREST),
                img.crop((end,0,w,h))]
        offsets=((0,0),(start,0),(end+diff,0))
    else:
        canvas=Image.new("RGBA",(w,h+diff))
        pieces=[img.crop((0,0,w,start)),
                img.crop((0,start,w,end)).resize((w,mid),Image.Resampling.NEAREST),
                img.crop((0,end,w,h))]
        offsets=((0,0),(0,start),(0,end+diff))
    for piece,offset in zip(pieces,offsets):
        canvas.paste(piece,offset)
    return canvas

def form(item,pose):
    fish=previous(item,pose).copy()
    if item==4603:
        # Keep the gold fork, two dorsals and long jaw. Slim the trunk vertically.
        fish=change_section(fish,1,16,24,-2)
    elif item==13758:
        # Redgill has a deep shoulder and a shorter lower profile than Yellowtail.
        fish=change_section(fish,1,17,32,5)
        fish=change_section(fish,0,20,45,-4)
        brush=ImageDraw.Draw(fish)
        brush.line([(54,25),(54,28),(53,30),(52,33)],fill="#9a3e38")
        brush.line([(55,26),(55,29),(54,31)],fill="#de7060")
    elif item==13889:
        # Preserve its narrow wrist and lower dorsal. Stretch the swimming barrel.
        fish=change_section(fish,0,19,57,6)
    elif item==8365:
        # Trout keeps a squarer tail, shorter muscular trunk and deep shoulder.
        fish=change_section(fish,0,24,53,-5)
        fish=change_section(fish,1,16,31,4)
    elif item==6362:
        # Lower, longer body on the cod with the three discrete dorsal lobes.
        fish=change_section(fish,0,15,54,10)
        fish=change_section(fish,1,17,31,-2)
    elif item==13890:
        # Keep the orange fin bases and the deep, convex armored flank.
        fish=change_section(fish,1,9,23,5)
        fish=change_section(fish,0,25,48,-3)
    return fish

def draft(item,pose):
    if item not in corrections:
        return form(item,pose)
    parent=corrections[item]
    fish=form(parent,pose).crop(range_for(form,parent))
    # Keep the trophys visibly larger at the same drawing scale. The nearest
    # sampling retains the native palette. The atlas and in-game scale stay untouched.
    weights_in_group=sorted(weights[i] for i in corrections if corrections[i]==parent)
    first,last=weights_in_group[0],weights_in_group[-1]
    fraction=(weights[item]-first)/(last-first)
    factor=1.13+0.18*fraction
    return fish.resize((round(fish.width*factor),round(fish.height*factor)),
                       Image.Resampling.NEAREST)

def current_note(item):
    if item in corrections:
        base=corrections[item]
        previous_parent=entries[entries[item][2]][0]
        return (f"Prøven bruger {entries[base][0]} som artsform og gør den større med trofæets vægt. "
                f"Før-panelet viser den oprindelige tilknytning til {previous_parent}. "
                "Salmon-navnet angiver ingen farveart." if base==13889 else
                f"Prøven bruger {entries[base][0]} som artsform og gør den større med trofæets vægt. "
                f"Før-panelet viser den oprindelige tilknytning til {previous_parent}.")
    notes={
      4603:"Længere og slankere profil med forked gul hale og flad snude.",
      13758:"Kortere, dybere krop og mere fremhævet rødt gællelåg end Yellowtail.",
      13889:"Lang, slank svømmekrop med smal halerod og lille fedtfinne.",
      8365:"Kortere, fyldigere profil, bredere halefæste og pletter omkring ryggen.",
      6362:"Længere, lavere krop med tre skarpt adskilte rygfinner og lys sidelinje.",
      13890:"Højere, mere kompakt form med bredt panserfelt og orange finner.",
    }
    return notes.get(item,full["note_for"](item))

def visual(fish):
    shape=Image.new("RGBA",fish.size,"#efe1c0")
    shape.putalpha(fish.getchannel("A").point(lambda p:255 if p>=108 else 0))
    return shape

def contrast(silhouette=False):
    col=362
    sheet=Image.new("RGBA",(1108,427),"#223743")
    label(sheet,(15,13),"GillMates | Artsform før og efter | 1×",24,True)
    texture=full["native"]["texture"]("Bag_soe.tga")
    for pos,item in enumerate(comparison_ids):
        x=14+(pos//2)*col
        y=63+(pos%2)*172
        label(sheet,(x,y),entries[item][0],15,True)
        for side,fn in enumerate((atlas,form)):
            fish=fn(item,1)
            if silhouette:
                fish=visual(fish)
            panel=Image.new("RGBA",(170,113),"#2b424d") if silhouette else texture.crop((30,32,200,145))
            centered(panel,fish,(85,58))
            px=x+side*174
            sheet.alpha_composite(panel,(px,y+24))
            label(sheet,(px+5,y+29),"Før" if side==0 else "Efter",12,True)
    return sheet.convert("RGB")

def prizes(pose):
    # The heaviest example of each incorrect group and its ordinary comparison.
    items=(4603,13880,13758,13889,13906,8365)
    keys=("Yellowtail","68 Pound Yellowtail","Redgill","Whitescale Salmon",
          "32 Pound Salmon","Mithril Head Trout")
    sheet=Image.new("RGBA",(1108,427),"#223743")
    label(sheet,(15,13),"Trofæprøve | Samme pixelstørrelse, større fisk",24,True)
    texture=full["native"]["texture"]("Bag_soe.tga")
    for n,item in enumerate(items):
        x=14+(n%3)*362
        y=63+(n//3)*172
        label(sheet,(x,y),keys[n],15,True)
        for side,fn in enumerate((atlas,draft)):
            panel=texture.crop((30,32,200,145))
            centered(panel,fn(item,pose),(85,58))
            px=x+side*174
            sheet.alpha_composite(panel,(px,y+24))
            label(sheet,(px+5,y+29),"Før" if side==0 else "Efter",12,True)
    return sheet.convert("RGB")

def render():
    globals_=full["write_views"].__globals__
    view_entries=entries.copy()
    for item,parent in corrections.items():
        name,_,_,water,way,time,pattern,kind=entries[item]
        parent_look=entries[parent][1]
        view_entries[item]=(name,parent_look,parent,water,way,time,pattern,kind)
    globals_.update(out=out,revised=draft,note_for=current_note,entries=view_entries)
    parts=full["write_views"]()
    full["write_index"](parts)
    contrast().save(out/"seks-artsformer-1x.png")
    contrast(True).save(out/"seks-silhuetter-1x.png")
    frames=[prizes(p) for p in range(1,5)]
    frames[0].save(out/"trofaeer-1x.png")
    frames[0].save(out/"trofaeer-svoemmer.gif",save_all=True,append_images=frames[1:],
                  duration=(160,125,155,125),loop=0,disposal=2)
    all_frames=[full["panels"](tuple(corrections),p,"11 rettede trofæer · 1×") for p in range(1,5)]
    all_frames[0].save(out/"alle-rettede-trofaeer.gif",save_all=True,append_images=all_frames[1:],
                      duration=(160,125,155,125),loop=0,disposal=2)
    gallery=out/"alle-arter.html"
    start='<nav><a href="seks-artsformer-1x.png">Seks artsformer</a> · <a href="trofaeer-1x.png">Trofæerne før og efter</a> · <a href="alle-rettede-trofaeer.gif">Alle 11 rettede trofæer i bevægelse</a></nav>'
    s=gallery.read_text(encoding="utf-8")
    gallery.write_text(s.replace("<nav><a href=",start+"\n<nav><a href=",1),encoding="utf-8")

if __name__=="__main__":
    render()
