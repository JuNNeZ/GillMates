from pathlib import Path
import runpy

root=Path(__file__).parent
study=runpy.run_path(str(root/"gillmates-pixel-study.py"))
Image, centered, scaled, label=(study[k] for k in ("Image","centered","scaled","label"))
out=study["out"]/"laksehoved"
out.mkdir(exist_ok=True)
original=study["fish"]["salmon"]
# Hand-placed replacement rows for the forebody, eye, operculum and jaw.
head = {
    7:  "",
    8:  "kkkkkkkkk",
    9:  "sssssbbbbkkkkk",
    10: "sbbbbbbbbssssbkkkk",
    11: "bbbbbbsbbbbbbbsbbbkk",
    12: "bbbsbbboejsbbbbbbsbbbkk",
    13: "abbsbboojjsoaaaaabbbsssk",
    14: "aaambbooossoaaaaaaaaabbsk",
    15: "aaamabaaaoaaaaaaaaffaasbk",
    16: "aaaabaaaaaaaffffffffakksk",
    17: "faabaaaaaaaaaffffffkkkkk",
    18: "fmmaaaaaaffffffffffiiikk",
    19: "mmaaaffffffffiiiiiiiikk",
    20: "aaafffffiiiiiiiiiiikk",
    21: "afffffiiiiiiiiikkk",
    22: "iiiifiikkkk",
    23: "",
}
matrix=(root/"gillmates-pixel-study.txt").read_text().split("[salmon]",1)[1].strip("\n").splitlines()
for y, suffix in head.items():
    matrix[y]=matrix[y][:59]+suffix
revised=Image.new("RGBA",(max(map(len,matrix)),len(matrix)))
for y,row in enumerate(matrix):
    for x,code in enumerate(row):
        if code!=" ":
            hexcolor=study["palettes"]["salmon"][code]
            revised.putpixel((x,y),tuple(bytes.fromhex(hexcolor[1:]))+(255,))
assert revised.crop((0,0,59,29)).tobytes()==original.crop((0,0,59,29)).tobytes()

def comparison():
    sheet=Image.new("RGBA",(664,226),"#253944")
    label(sheet,(15,13),"Whitescale Salmon | Revised head",24,True)
    for x,title,fish in [(174,"Previous",original),(501,"Revised",revised)]:
        label(sheet,(x-42,48),title,16)
        centered(sheet,scaled(fish,3),(x,110))
        centered(sheet,fish,(x,189))
    return sheet.convert("RGB")
comparison().save(out/"laks-foer-efter.png")
revised.save(out/"whitescale-salmon.png")

