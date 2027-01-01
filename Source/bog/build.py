# Turns the finished engravings into the pictures of the nature book. Run: python Source/bog/build.py <folder with one folder per item id, each holding out.png>
# Also makes the parchment (c/out.png) and the round stamp. Prints the true size of every engraving, which goes into art = { w, h } in GillMates/Arter.lua.
import sys,os,re
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
SRC=sys.argv[1]; ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','GillMates'); OUT=os.path.join(ROOT,'Media')
OTHER={'6358':'a','8365':'b'} # the first two were drawn under other names
def tga(name,im):
    w,h=im.size; a=np.asarray(im); n=a.shape[2]
    b=a[::-1][:,:,[2,1,0,3][:n]].tobytes()
    open(os.path.join(OUT,name),'wb').write(bytes([0,0,2,0,0,0,0,0,0,0,0,0,w&255,w>>8,h&255,h>>8,n*8,8 if n==4 else 0])+b)
def shrink(im,size): # with weighted colours, so no dark rim appears around the fish
    a=np.asarray(im).astype(np.float32)/255; al=a[...,3:]; p=np.concatenate([a[...,:3]*al,al],2)
    ch=[np.asarray(Image.fromarray(p[...,i],'F').resize(size,Image.LANCZOS)) for i in range(4)]
    al=np.clip(ch[3],0,1); rgb=np.stack([np.clip(c/np.maximum(al,1e-3),0,1) for c in ch[:3]],2)
    rgb[al<.02]=(.45,.36,.26)
    return Image.fromarray((np.concatenate([rgb,al[...,None]],2)*255+.5).astype(np.uint8),'RGBA')
lore=open(os.path.join(ROOT,'Arter.lua'),encoding='utf-8').read()
only=set(sys.argv[2:])
for i in re.findall(r'^    \[(\d+)\] = \{ latin',lore,re.M):
    f=os.path.join(SRC,OTHER.get(i,i),'out.png')
    if only and i not in only or not os.path.exists(f): continue
    im=Image.open(f).convert('RGBA'); im.putalpha(im.getchannel('A').point(lambda v:0 if v<24 else v)); im=im.crop(im.getchannel('A').getbbox())
    w,h=im.size; tga(f'Bog_{i}.tga',shrink(im,(512,128 if w/h>=3 else 256 if w/h>=1.45 else 512))); print(f'[{i}] art = {{ {w}, {h} }}')
LAG=next((a[4:] for a in sys.argv if a.startswith('lag=')),None) # lag=<folder> also makes the organs and the bones. They get the size of the fish, so the three lie on top of each other
if LAG:
    for i,w,h in re.findall(r'^    \[(\d+)\] = \{ latin = "[^"]*", art = \{ (\d+), (\d+)',lore,re.M):
        r=int(w)/int(h); size=(512,128 if r>=3 else 256 if r>=1.45 else 512)
        for kind,end in (('organer','o'),('skeletter','b')):
            f=os.path.join(LAG,f'{kind}-{i}.png')
            if not os.path.exists(f): continue
            im=Image.open(f).convert('RGBA'); im.putalpha(im.getchannel('A').point(lambda v:0 if v<24 else v))
            tga(f'Bog_{i}_{end}.tga',shrink(im.crop(im.getchannel('A').getbbox()),size))
    for f in os.listdir(LAG): # what is taped in, one for each species, and the pencil sketches
        m=re.fullmatch(r'(fund|skitse)-(\w+)\.png',f)
        if m and m[1]=='skitse': # some were drawn with a light hand; all get the same strength
            im=Image.open(os.path.join(LAG,f)).convert('RGBA'); a=np.asarray(im.getchannel('A')).astype(float); k=min(2.6,235/max(1,np.percentile(a[a>40],97)))
            v=np.asarray(im.convert('L')).astype(float); im=np.dstack([np.clip(v*q*(.82 if k>1.25 else 1),0,255) for q in (1,.95,.9)]+[np.clip(a*k,0,255)]).astype(np.uint8)
            tga(f'Skitse_{m[2]}.tga',shrink(Image.fromarray(im,'RGBA'),(256,256))); continue
        if m: tga(f'Bog_{m[2]}_t.tga' if m[1]=='fund' else f'Skitse_{m[2]}.tga',shrink(Image.open(os.path.join(LAG,f)).convert('RGBA'),(128,128) if m[1]=='fund' else (256,256)))
if not only or 'c' in only:
    tga('Bog_side.tga',Image.open(os.path.join(SRC,'c','out.png')).convert('RGB').resize((1024,1024),Image.LANCZOS))
    s=512; m=Image.new('L',(s,s)); d=ImageDraw.Draw(m)
    d.ellipse((14,14,s-14,s-14),outline=255,width=16); d.ellipse((44,44,s-44,s-44),outline=255,width=7)
    noise=np.asarray(Image.fromarray(np.random.default_rng(7).integers(0,256,(64,64),np.uint8)).resize((s,s),Image.BICUBIC).filter(ImageFilter.GaussianBlur(3))).astype(float)/255
    a=np.asarray(m)*np.clip(.55+noise*.75,0,1); im=np.full((s,s,4),255,np.uint8); im[...,3]=a.astype(np.uint8)
    tga('Bog_segl.tga',Image.fromarray(im,'RGBA').resize((128,128),Image.LANCZOS))
