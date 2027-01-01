# Draws the small icons on the buttons. Run: python Source/ikoner/build.py   (cells of 32 x 32, eight in a row; the order is ns.ICONS in GillMates/Dele.lua)
import os,math
import numpy as np
from PIL import Image,ImageDraw
K=8; OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','GillMates','Media','Ikoner.tga')
W=int(2.7*K)
def pen():
    m=Image.new('L',(32*K,32*K)); return m,ImageDraw.Draw(m)
def line(d,p,close=False):
    p=[(x*K,y*K) for x,y in p]; p=p+[p[0]] if close else p
    d.line(p,fill=255,width=W,joint='curve')
    for x,y in p: d.ellipse((x-W/2,y-W/2,x+W/2,y+W/2),fill=255)
def ring(d,x,y,r,a=0,b=360): line(d,[(x+r*math.cos(math.radians(t)),y+r*math.sin(math.radians(t))) for t in range(a,b+1,6)])
def dot(d,x,y,r): d.ellipse(((x-r)*K,(y-r)*K,(x+r)*K,(y+r)*K),fill=255)
def fisk(d):
    up=[(4+17*t/20,16-7*math.sin(math.pi*t/20)) for t in range(21)]; lo=[(x,32-y) for x,y in up]
    line(d,up); line(d,lo); line(d,[(21,16),(28,10),(28,22),(21,16)]); dot(d,9,14.6,1.5)
def tema(d): line(d,[(4,6),(28,6),(28,26),(4,26)],True); line(d,[(4,12),(28,12)]); line(d,[(6,24),(13,17),(18,22),(22,18),(27,23)])
def butik(d): line(d,[(3,6),(7,6),(11,20),(25,20),(28,10),(9,10)]); dot(d,13,25.5,2.4); dot(d,23,25.5,2.4)
def samling(d): line(d,[(16,8),(11,5.5),(4,5.5),(4,24),(11,24),(16,26.5),(21,24),(28,24),(28,5.5),(21,5.5),(16,8),(16,26)])
def log(d): line(d,[(7,4),(25,4),(25,28),(7,28)],True); line(d,[(12,11),(20,11)]); line(d,[(12,16),(20,16)]); line(d,[(12,21),(17,21)])
def besoeg(d): ring(d,16,10,5.5); ring(d,16,29,11,180,360)
def valg(d):
    ring(d,16,16,6)
    for t in range(0,360,45): c,s=math.cos(math.radians(t)),math.sin(math.radians(t)); line(d,[(16+9*c,16+9*s),(16+12.2*c,16+12.2*s)])
def fodr(d): line(d,[(10,5),(22,5)]); line(d,[(11,9),(21,9),(26,27),(6,27)],True); dot(d,13,20,1.7); dot(d,19,17,1.7); dot(d,18,23,1.7)
def flyt(d):
    line(d,[(16,4),(16,28)]); line(d,[(4,16),(28,16)])
    for a,b,c in (((12,8),(16,4),(20,8)),((12,24),(16,28),(20,24)),((8,12),(4,16),(8,20)),((24,12),(28,16),(24,20))): line(d,[a,b,c])
def vis(d):
    up=[(3+26*t/24,16-9*math.sin(math.pi*t/24)) for t in range(25)]; line(d,up); line(d,[(x,32-y) for x,y in up]); ring(d,16,16,3.4)
def ned(d): d.polygon([(8*K,12*K),(24*K,12*K),(16*K,21*K)],fill=255)
def op(d): d.polygon([(8*K,21*K),(24*K,21*K),(16*K,12*K)],fill=255)
def saml(d): ring(d,16,17,9); ring(d,16,17,4.5,190,260)
ALL=[fisk,tema,butik,samling,log,besoeg,valg,fodr,flyt,vis,ned,op,saml]
a=np.zeros((64,256),np.uint8)
for i,f in enumerate(ALL):
    m,d=pen(); f(d); a[i//8*32:i//8*32+32,i%8*32:i%8*32+32]=np.asarray(m.resize((32,32),Image.BOX))
p=np.full((64,256,4),255,np.uint8); p[...,3]=a
open(OUT,'wb').write(bytes([0,0,2,0,0,0,0,0,0,0,0,0,0,1,64,0,32,8])+p[::-1].tobytes())
