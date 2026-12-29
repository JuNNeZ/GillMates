from pathlib import Path
import runpy

root=Path(__file__).parent
native=runpy.run_path(str(root/"render-gillmates-original.py"))
Image, ImageDraw, ImageChops, centered, scaled, label=(
    native[k] for k in ("Image","ImageDraw","ImageChops","centered","scaled","label")
)
out=root.parent/"outputs/artsproeve-samtlige"
out.mkdir(exist_ok=True)
entries={}
for line in (root/"gillmates-full-species.tsv").read_text(encoding="utf-8-sig").strip("\r\n").splitlines():
    item,name,look,kin,water,way,time,pattern,kind=line.split("\t")
    entries[int(item)]=(name,look,int(kin),water,way,time,pattern,kind)
atlas={}
for line in (root/"gillmates-all-poses.tsv").read_text().splitlines():
    tag,*fields=line.split("\t")
    if tag=="fish":
        item,pose,sheet,w,h=fields
        parts=[]
        atlas[int(item),int(pose)]=(sheet,int(w),int(h),parts)
    elif tag=="part":
        parts.append(tuple(map(int,fields)))
native["sprite"].__globals__["atlas"]=atlas
original=native["sprite"]
base=tuple(i for i,row in entries.items() if row[2]==i)
def input_board():
    sheet=Image.new("RGBA",(1100,1190),"#223743")
    for n,item in enumerate(base):
        x=14+(n%5)*219
        y=7+(n//5)*130
        a=original(item,1)
        label(sheet,(x,y),f"{item}  {a.width}x{a.height}",13)
        label(sheet,(x,y+17),entries[item][0],14,True)
        centered(sheet,scaled(a,2),(x+100,y+80))
    sheet.convert("RGB").save(root/"gillmates-full-input.png")

if __name__=="__main__":
    input_board()


from functools import lru_cache
from html import escape
import json

prior=runpy.run_path(str(root/"gillmates-seven-shapes.py"))
blackmouth=runpy.run_path(str(root/"gillmates-blackmouth-jaw.py"))
ten=runpy.run_path(str(root/"gillmates-ten-fish.py"))
malle=runpy.run_path(str(root/"gillmates-catfish-and-armor.py"))
profiles={}
for line in (root/"gillmates-full-profiles.txt").read_text(encoding="utf-8-sig").strip("\r\n").splitlines():
    item,reference,note,encoded=line.split("|")
    stamps=[]
    for stamp in encoded.split(";") if encoded else ():
        xy,ink=stamp.split(":")
        x,y=map(int,xy.split(","))
        stamps.append((x,y,ink))
    profiles[int(item)]=(reference,note,stamps)
references={}
for row in (root/"gillmates-full-sources.txt").read_text(encoding="utf-8-sig").strip("\r\n").splitlines():
    code,title,url=row.split("|")
    references[code]=(title,url)
assert set(base)==set(profiles)
assert {value[0] for value in profiles.values()}<=set(references)
water_names={"F":"Ferskvand","S":"Saltvand","B":"Fersk- og saltvand"}
way_names={
    "stime":"Stime","lur":"Lurer på bytte","bund":"Ved bunden","nat":"Rolig / natprofil",
    "nys":"Nysgerrig","sten":"Ved sten","jag":"Aktiv jæger","top":"Øvre vandlag",
    "revir":"Territorie","hule":"Søger skjul","puls":"Pulserende","plante":"Ved planter",
    "klo":"Klobevægelse","ro":"Rolig",
}

# The few contour changes below layer over the atlas and keep the original mounts.
edge_cuts={
 1467:{17:1,18:1}, 6299:{12:1}, 6303:{15:1}, 6317:{19:1}, 6359:{24:1},
 6360:{25:1}, 6361:{18:1}, 6458:{16:1}, 12238:{22:1}, 13754:{26:1},
 13756:{23:1},13758:{25:1},13759:{28:1},13760:{28:1},13893:{36:1},
 16967:{37:1},16968:{29:1},16970:{22:1},19806:{34:1},19807:{21:1},
 19808:{30:1},19975:{29:1},21071:{24:1},21153:{28:1},
}

def normalized_points(item,parent,pose,stamps):
    a=original(parent,pose).getbbox()
    b=original(item,pose).getbbox()
    for x,y,ink in stamps:
        for i,key in enumerate(ink,x):
            tx=round(b[0]+(i-a[0])*(b[2]-b[0])/(a[2]-a[0]))
            ty=round(b[1]+(y-a[1])*(b[3]-b[1])/(a[3]-a[1]))
            yield tx,ty,key

def paint(img,x,y,key):
    if not (0<=x<img.width and 0<=y<img.height):
        return
    r,g,b,a=img.getpixel((x,y))
    if a<215:
        return
    rgb=(r,g,b)
    if key=="l":
        color=tuple(min(255,round(v+(255-v)*.26)) for v in rgb)
    else:
        color=tuple(round(v*.75) for v in rgb)
    img.putpixel((x,y),(*color,a))

def cut_front(img,rows):
    for y,count in rows.items():
        edge=next((x for x in range(img.width-1,img.width//2,-1)
                   if img.getpixel((x,y))[3]>=115),None)
        if edge is None:
            continue
        border=img.getpixel((edge,y))
        for x in range(edge-count+1,edge+1):
            img.putpixel((x,y),(0,0,0,0))
        img.putpixel((edge-count,y),border)

# Color and silhouette drafts from the preceding private rounds.
def earlier(item,pose):
    if item==6358:
        return blackmouth["update"](pose-1)
    if item in prior["designs"]:
        return prior["update"](item,pose-1)
    if item==6308:
        return malle["drawing"](1,pose-1)
    if item in (13889,13890):
        return ten["revised"](item,pose-1)
    return None

# For shared catches a family mark is only transferred onto existing opaque
# pixels. Trophy and bloated outlines, colors and the source layers stay intact.
family_stamps={
 6289:[(23,15,"dllld"),(35,18,"ddddll"),(33,21,"llll")],
 6291:[(18,14,"llldll"),(28,16,"llll"),(33,17,"ll")],
 6308:[(47,22,"ddd"),(54,24,"ddlll"),(56,27,"llll")],
 8365:[(36,16,"d d d"),(47,17,"d  dd"),(58,22,"llll")],
 13889:[(40,24,"d  d"),(55,25,"lll"),(66,27,"llll"),(70,30,"ddll")],
}

@lru_cache(maxsize=400)
def revised(item,pose):
    name,look,parent,*fields=entries[item]
    if item==parent and (previous:=earlier(item,pose)) is not None:
        return previous
    src=original(item,pose)
    result=src.copy()
    stamps=profiles[parent][2] or family_stamps.get(parent,[])
    if not stamps:
        raise ValueError(f"No family form notes for {item}")
    points=normalized_points(item,parent,pose,stamps) if parent!=item else (
        (x+i,y,key) for x,y,ink in stamps for i,key in enumerate(ink)
    )
    marks={(x,y):key for x,y,key in points if key in "dl"}
    for (x,y),key in marks.items():
        paint(result,x,y,key)
    if item==parent:
        cut_front(result,edge_cuts.get(item,{}))
    return result

def grouped(sequence,width):
    return [sequence[i:i+width] for i in range(0,len(sequence),width)]

def panels(items,pose,title, enlargement=1, names=True):
    col,row=(393,134) if enlargement==1 else (480,220)
    board=Image.new("RGBA",(col*2+16,57+((len(items)+1)//2)*row),"#223743")
    label(board,(13,12),title,25,True)
    backdrop=native["texture"]("Bag_soe.tga")
    for n,item in enumerate(items):
        x=10+(n%2)*col
        y=53+(n//2)*row
        label(board,(x,y),entries[item][0],14,True)
        for side,fn in enumerate((original,revised)):
            width=col//2-9
            pos=x+side*(width+4)
            h=row-28
            surface=backdrop.crop((35,35,35+width,35+h)) if h<=130 else Image.new("RGBA",(width,h),"#2b424d")
            sprite=fn(item,pose)
            if sprite.height*enlargement>h-4:
                sprite=sprite.crop(sprite.getbbox())
            centered(surface,scaled(sprite,enlargement),(width//2,h//2+2))
            board.alpha_composite(surface,(pos,y+22))
            label(board,(pos+5,y+26),"Før" if side==0 else "Efter",12,True)
    return board.convert("RGB")

def write_views():
    variants=tuple(i for i in entries if i not in base)
    parts=[]
    for section,items,group_size in (("Arter",base,10),("Fangstvarianter",variants,10)):
        for n,chunk in enumerate(grouped(items,group_size),1):
            key=("arter" if section=="Arter" else "varianter")+f"-{n}"
            title=f"{section} · {n} · 1×"
            frames=[panels(chunk,p,title) for p in (1,2,3,4)]
            frames[0].save(out/(key+".png"))
            frames[0].save(out/(key+".gif"),save_all=True,append_images=frames[1:],
                           duration=(160,125,155,125),loop=0,disposal=2)
            parts.append((section,key,chunk))
    return parts

def note_for(item):
    name,look,parent,water,way,time,pattern,kind=entries[item]
    ref,note,_=profiles[parent]
    if item!=parent:
        note=f"Arver formtrækket fra {entries[parent][0]}. " + (
            "Den oppustede profil bevares." if kind=="bloated" else "Trofæets proportioner bevares.")
        if name.endswith("Yellowtail") and parent==13758:
            note+=" Navnet siger Yellowtail. Det er Redgill-grundtegningen i det nuværende atlas."
        if name.endswith("Salmon") and parent==8365:
            note+=" Navnet siger Salmon. Det er Mithril Head Trout-grundtegningen i det nuværende atlas."
    return note

def write_index(parts):
    page=['''<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>GillMates · Artsprøver</title>
<style>
body{margin:0 auto;padding:24px;max-width:980px;background:#172a35;color:#e8f2ea;font:16px/1.5 system-ui,sans-serif}
h1,h2{line-height:1.15} p{max-width:72ch} nav a,summary, a{color:#a7e4c9}
img{max-width:100%;height:auto;vertical-align:middle;border-radius:6px}
figure{margin:12px 0 30px} details{border-top:1px solid #587482;padding:8px 0}
summary{cursor:pointer} .pilot{margin-bottom:20px} 
</style>
<h1>GillMates · Artsprøver</h1>
<p>41 artslinjer, 41 fangstvarianter og 53 eksisterende grundtegninger. Original til venstre og prøve til højre. Samme vandfelt og samme positur på begge sider. Animerede sammenligninger bruger fire atlaspositurer.</p>
<p>Prøverne viser de voksne sprites ved 1×. Den virkelige fisk er en anatomisk reference. Vandtype og adfærd nedenfor er hentet fra GillMates, og enkelte katalogfund kan afvige.</p>
<nav><a href="#arter-1">Artslinjer</a> · <a href="#varianter-1">Fangstvarianter</a> · <a href="#research">Artsnoter og kilder</a></nav>''']
    for section,key,items in parts:
        page.append(f'<section id="{key}"><h2>{section} · {key.split("-")[1]}</h2>'
                    f'<figure><img src="{key}.png" loading="lazy" alt="Før og efter ved 1×">'
                    f'<figcaption><a href="{key}.gif">Se før og efter i bevægelse</a></figcaption>'
                    '</figure></section>')
    page.append('<h2 id="research">Artsnoter og kilder</h2>')
    for item,(name,look,parent,water,way,time,pattern,kind) in entries.items():
        source,url=references[profiles[parent][0]]
        page.append(f'<details><summary>{escape(name)} · {item}</summary>'
                    f'<p>{escape(note_for(item))}</p>'
                    f'<p>GillMates · {water_names[water]} · {escape(way_names[way])}'
                    f'{(" · Dagprofil" if time=="D" else " · Natprofil" if time=="N" else "")}</p>'
                    f'<p><a href="{escape(url,quote=True)}">{escape(source)}</a> · '
                    f'<a href="https://www.wowhead.com/forever/item={item}">WoW-item {item}</a></p></details>')
    (out/"alle-arter.html").write_text("\n".join(page),encoding="utf-8")
    (out/"artsindeks.json").write_text(json.dumps({i:{"name":data[0],"parent":data[2],
        "look":data[1],"note":note_for(i)} for i,data in entries.items()},ensure_ascii=False,indent=2),
        encoding="utf-8")

def validate():
    failures=[]
    for item in entries:
        previous=[]
        frames=[]
        for pose in (1,2,3,4):
            a=original(item,pose)
            b=revised(item,pose)
            if a.size==b.size and a.tobytes()==b.tobytes():
                failures.append((item,pose))
            previous.append(a.tobytes())
            frames.append(b.tobytes())
        if len(set(frames))<min(2,len(set(previous))):
            failures.append((item,"pose repetition"))
    assert not failures,failures
    assert len(entries)==82 and len(base)==41
    assert len({data[1] for data in entries.values()})==53
    print(f"{len(entries)} entries, {len(base)} species lines, {len(entries)*4} compared poses")

if __name__=="__main__":
    validate()
    parts=write_views()
    panels((1467,6303,13422,13755,13888,16969,19805,19808),1,"GillMates · Udvalgte arter · 1×").save(out/"udvalg-1x.png")
    write_index(parts)


