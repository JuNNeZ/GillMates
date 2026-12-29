from collections import defaultdict
from functools import lru_cache
from pathlib import Path
import math
import re
import runpy

root=Path(__file__).parent
before=runpy.run_path(str(root/"gillmates-trophy-art.py"))
full=before["full"]
Image, ImageDraw, centered, scaled, label=(
    before[k] for k in ("Image","ImageDraw","centered","scaled","label")
)
out=full["out"]/"formrunde"
out.mkdir(exist_ok=True)
entries=before["entries"]
atlas=before["atlas"]
weights=before["weights"]
corrections=before["corrections"]
existing=set(before["comparison_ids"])

# Each range is anchored on the existing fin, head or trunk coordinates.
# Horizontal and vertical adjustments are independent and use native pixels.
plans={
 1467: (("shorter back, deeper chest",), ((0,13,28,-5),(1,12,25,6))),
 6289: (("thicker cheek and jaw",), ((1,15,23,4),(0,14,30,-3))),
 6291: (("narrow spindle and fine tail root",), ((1,12,20,-3),(0,14,32,5))),
 6299: (("slender tail and low flank",), ((1,7,17,-2),(0,12,29,6))),
 6303: (("longer mackerel barrel",), ((0,12,39,12),(1,10,19,-3))),
 6308: (("long low belly, wide head transition",), ((0,20,53,7),(1,9,20,-2))),
 6317: (("short swept body and convex belly",), ((0,13,28,-5),(1,16,28,5))),
 6358: (("broad head and very short rear body",), ((0,12,30,-6),(1,18,30,5))),
 6359: (("pointed snapper, higher fins",), ((0,17,42,10),(1,17,28,-3))),
 6360: (("heavy shield-like front body",), ((0,13,33,-7),(1,14,33,7))),
 6361: (("slim tuna and longer pectoral",), ((0,17,41,12),(1,13,24,-3))),
 6458: (("small streamlined back, compact head",), ((0,13,30,5),(1,10,19,-2))),
 6522: (("rounded high head and short body",), ((0,13,30,-5),(1,10,23,5))),
 12238: (("blunt, heavy grouper shoulder",), ((0,17,37,-1),(1,13,29,6))),
 13422: (("long lower eel silhouette",), ((0,19,66,21),(1,13,25,-4))),
 13754: (("broad upper face and short waist",), ((0,19,42,-8),(1,15,38,7))),
 13755: (("long tapered mantle and wider fins",), ((0,55,78,9),(1,15,35,3))),
 13756: (("shallower body and elongated bass flank",), ((0,19,49,10),(1,17,30,-4))),
 13757: (("thicker electric eel with a broad front",), ((0,23,62,11),(1,16,27,4))),
 13759: (("deep rear shoulder, fork kept wide",), ((0,20,51,-8),(1,15,32,6))),
 13760: (("long head-to-waist transition, broad golden tail",), ((0,21,55,8),(1,17,34,-3))),
 13888: (("low segmented torso and broader claws",), ((0,17,41,9),(1,11,20,2))),
 13893: (("heavy rounded forehead, compact blue body",), ((0,22,57,-12),(1,22,49,9))),
 16967: (("longer yellowfin-like flank",), ((0,20,57,15),(1,24,43,-5))),
 16968: (("thin barracuda-like flank",), ((0,21,62,13),(1,16,31,-5))),
 16969: (("elongated billfish and taller forward sail",), ((0,23,73,11),(1,13,32,8))),
 16970: (("long dorsal base and broad mahi forehead",), ((0,22,63,14),(1,12,28,4))),
 19803: (("long fast body with narrow tail root",), ((0,22,68,14),(1,19,34,-7))),
 19805: (("deep angelfish disk with extended trailing fin",), ((0,30,68,-11),(1,58,87,9))),
 19806: (("longer queenfish profile, striped belly",), ((0,24,56,11),(1,24,42,-7))),
 19807: (("short, high speckled body",), ((0,14,37,-6),(1,12,28,5))),
 19808: (("wide rockfish jaw and taller jagged shoulder",), ((0,19,49,-7),(1,16,39,8))),
 19975: (("long bowfin-like body and a flattened jaw",), ((0,20,57,15),(1,17,35,-4))),
 21071: (("slim narrow body and longer throat",), ((0,15,42,7),(1,12,27,-3))),
 21153: (("tall violet back and short flank",), ((0,18,48,-8),(1,14,35,7))),
 251524: (("high golden forehead over a plump belly",), ((0,22,40,-3),(1,17,27,3))),
}
assert set(plans)|existing==set(full["base"])
assert not (set(plans)&existing)
dc={
 1467:"Højere brystparti og kortere ryg.",
 6289:"Dybere kind og kraftigere underkæbe med mundvigen under øjet.",
 6291:"Smallere sølvflanke og længere, finere halerod.",
 6299:"Lav bug og forlænget, mager profil.",
 6303:"Længere, lavere makrelkrop med mørke mærker langs ryggen.",
 6308:"Længere lav bug og fladere overgang til panden.",
 6317:"Kortere profil med høj, afrundet bug.",
 6358:"Kortere bagkrop og dybere hoved med den smalle mundspalte fra kæbeprøven.",
 6359:"Længere snapperprofil og tydelig pigget ryg.",
 6360:"Tung, høj forkrop og kort bagkrop.",
 6361:"Længere tunprofil med slankere bug.",
 6458:"Smal rygflade og længere linje frem mod hovedet.",
 6522:"Kort, høj form med rundere forkrop og buede tværbånd.",
 12238:"Højere kind og bredere grouper-skulder.",
 13422:"Lang, lav åleprofil med smal overgang til hovedet.",
 13754:"Kompakt grøn krop med fyldigere pande.",
 13755:"Forlænget kappe og dybere kappefinner.",
 13756:"Lavere bug og længere, mere strømlinet flankelinje.",
 13757:"Fyldigere forkrop og en lang, mere massiv åleform.",
 13759:"Tydelig kropsdybde bag hovedet og bred halekløft.",
 13760:"Længere lakseflanke og bred gylden hale.",
 13888:"Længere leddelt bagkrop og bredere kløer.",
 13893:"Fyldigere pande og rund, kompakt blå krop.",
 16967:"Længere tunflanke med mindre bugdybde.",
 16968:"Længere og slankere flankeparti omkring den lange kæbe.",
 16969:"Længere sejlfiskekrop og højere sejl.",
 16970:"Længere rygfinnefæste og tydeligere mahi-pande.",
 19803:"Længere, smallere krop og tydelig kløftet hale.",
 19805:"Smallere høj kropsskive og længere bagudløbende finne.",
 19806:"Længere, fladere profil med de varme WoW-bånd.",
 19807:"Kortere, højere krop og mere samlet spættet flanke.",
 19808:"Tung kæbe, høj skulder og kompakt stenfiskeprofil.",
 19975:"Længere ferskvandsprofil og fladere underside omkring kæben.",
 21071:"Lav, lang sagefish-form med smal bug.",
 21153:"Høj, kortere sagefish-form med tydelig finnekam.",
 251524:"Høj, gylden pande, rund bug og lange lyseblå finner.",
}
assert set(dc)==set(plans)

def parent_for(item):
    return corrections.get(item, entries[item][2])

def apply_plan(fish,plan,reference=None):
    for axis,start,end,amount in plan:
        if reference is not None:
            span=fish.size[axis]
            ratio=span/reference[axis]
            start,end,amount=round(start*ratio),round(end*ratio),round(amount*ratio)
        span=fish.size[axis]
        start=max(0,min(start,span-2))
        end=min(span,max(start+2,end))
        amount=max(2-(end-start),amount)
        fish=before["change_section"](fish,axis,start,end,amount)
    return fish

@lru_cache(maxsize=400)
def form(item,pose):
    if item not in plans:
        return before["form"](item,pose)
    fish=apply_plan(before["form"](item,pose),plans[item][1])
    pen=ImageDraw.Draw(fish)
    if item==16969:
        # Keep the thick root of the bill. Step both edges toward its tip.
        pen.line((114,50,119,50),fill=(0,0,0,0))
        pen.line((114,54,119,54),fill=(0,0,0,0))
        pen.line((117,51,119,51),fill=(0,0,0,0))
        pen.line((117,53,119,53),fill=(0,0,0,0))
        pen.point((119,52),fill="#3e6578")
    elif item==6358:
        # A low-contrast cheek step keeps the iris and mouth separate.
        pen.line((38,20,38,22),fill="#514366")
    elif item==21071:
        # Darken the existing tail hinge and join the enlarged belly with one step.
        pen.point((16,21),fill="#385973")
        pen.line((25,23,29,24),fill="#697e76")
    return fish

@lru_cache(maxsize=None)
def adult_window(item):
    return before["range_for"](form,item)

by_family=defaultdict(list)
for item in weights:
    by_family[parent_for(item)].append(item)
for group in by_family.values():
    group.sort(key=weights.__getitem__)

def trophy_size(item,parent):
    group=by_family[parent]
    min_w,max_w=weights[group[0]],weights[group[-1]]
    progress=((weights[item]**(1/3)-min_w**(1/3))/(max_w**(1/3)-min_w**(1/3))
              if min_w!=max_w else 0)
    left,top,right,bottom=adult_window(parent)
    w,h=right-left,bottom-top
    # Reserve three native pixels between adjacent weights so the increase
    # stays visible even when the lightest trophies have nearly equal weights.
    step=group.index(item)
    target=round(w*(1.14+.24*progress))+step*3
    return (target,round(h*target/w))

@lru_cache(maxsize=400)
def preview(item,pose):
    parent=parent_for(item)
    if item in weights:
        sprite=form(parent,pose).crop(adult_window(parent))
        return sprite.resize(trophy_size(item,parent),Image.Resampling.NEAREST)
    if item==parent:
        return form(item,pose)
    previous=before["draft"](item,pose)
    if parent not in plans:
        # Keep the existing bloated silhouette in the case of the six earlier forms.
        return previous
    return apply_plan(previous,plans[parent][1],atlas(parent,pose).size)

def note(item):
    parent=parent_for(item)
    if item in weights:
        detail=f"Større {entries[parent][0]} med samme artsform. Tegnet størrelse følger vægten inden for denne art."
        if item in corrections:
            detail+=" Det originale atlas bruger "+entries[entries[item][2]][0]+"."
            if parent==13889:
                detail+=" Whitescale er valgt i denne prøve, fordi navnet kun siger Salmon."
        return detail
    if item==parent:
        return (dc[item]+" "+full["note_for"](item)) if item in dc else before["current_note"](item)
    return full["note_for"](item)

def gallery_setup():
    mapping=entries.copy()
    for item,parent in corrections.items():
        name,_,_,water,way,time,pattern,kind=entries[item]
        mapping[item]=(name,entries[parent][1],parent,water,way,time,pattern,kind)
    globals_=full["write_views"].__globals__
    globals_.update(out=out,revised=preview,note_for=note,entries=mapping)
    return mapping

def style_sample(items,pose=1,silhouette=False):
    col,row=405,131
    board=Image.new("RGBA",(col*2+16,57+((len(items)+1)//2)*row),"#223743")
    label(board,(13,12),"GillMates | Silhuetprøve | 1×" if silhouette else "GillMates | Udvalgte formændringer | 1×",23,True)
    backdrop=full["native"]["texture"]("Bag_soe.tga")
    for n,item in enumerate(items):
        x=10+(n%2)*col
        y=53+(n//2)*row
        label(board,(x,y),entries[item][0],14,True)
        for side,fn in enumerate((atlas,preview)):
            w,h=194,105
            pos=x+side*(w+5)
            sprite=fn(item,pose)
            if silhouette:
                sprite=before["visual"](sprite)
            panel=(Image.new("RGBA",(w,h),"#2b424d") if silhouette
                   else backdrop.crop((35,35,35+w,35+h)))
            if sprite.height>h-3:
                sprite=sprite.crop(sprite.getbbox())
            centered(panel,sprite,(w//2,h//2+2))
            board.alpha_composite(panel,(pos,y+22))
            label(board,(pos+5,y+26),"Før" if side==0 else "Efter",12,True)
    return board.convert("RGB")

samples=(6303,6358,12238,13755,16969,19805,21071,21153)
trophy_samples=(4603,13880,13889,13906,6308,6364,13893,13916)

def save_motion(frames,path):
    frames[0].save(path,save_all=True,append_images=frames[1:],
                   duration=(160,125,155,125),loop=0,disposal=2)

def render():
    gallery_setup()
    parts=full["write_views"]()
    full["write_index"](parts)
    style_sample(samples).save(out/"udvalg-1x.png")
    style_sample(samples,silhouette=True).save(out/"silhuetter-1x.png")
    save_motion([style_sample(samples,p) for p in (1,2,3,4)], out/"udvalg-svoemmer.gif")
    style_sample(trophy_samples).save(out/"trofaeer-1x.png")
    save_motion([style_sample(trophy_samples,p) for p in (1,2,3,4)], out/"trofaeer-svoemmer.gif")
    trophy_order=tuple(i for group in by_family.values() for i in group)
    trophy_pages=[]
    for number,start in enumerate(range(0,len(trophy_order),10),1):
        ids=trophy_order[start:start+10]
        title=f"Vægttrofæer | {number} | 1×"
        frames=[full["panels"](ids,p,title) for p in (1,2,3,4)]
        stem=f"vaegttrofaeer-{number}"
        frames[0].save(out/(stem+".png"))
        save_motion(frames,out/(stem+".gif"))
        trophy_pages.append(f'<section><h2>{title}</h2><img src="{stem}.png" loading="lazy" alt="Vægttrofæer, før og efter">'
                            f'<p><a href="{stem}.gif">Se før og efter i bevægelse</a></p></section>')
    links=("<nav><a href='udvalg-1x.png'>Tydeligere artsformer ved 1×</a> · "
           "<a href='silhuetter-1x.png'>Se silhuetterne</a> · "
           "<a href='udvalg-svoemmer.gif'>Se bevægelsen</a> · "
           "<a href='#alle-trofaeer'>Alle 35 vægttrofæer</a></nav>")
    path=out/"alle-arter.html"
    s=path.read_text(encoding="utf-8").replace("<nav><a href=",links+"\n<nav><a href=",1)
    s=s.replace('<h2 id="research">', '<h2 id="alle-trofaeer">Alle vægttrofæer</h2>'+"\n".join(trophy_pages)+'<h2 id="research">')
    path.write_text(s,encoding="utf-8")

if __name__=="__main__":
    render()
