# The marks a pen makes round a note: loops, lines, a word struck out, a blot and a bracket. White, coloured in the game.
import sys,numpy as np
from PIL import Image,ImageDraw
O=sys.argv[1]; r=np.random.default_rng(1838); K=4
def smooth(n,a): 
    k=np.cumsum(r.normal(0,1,n)); k-=np.linspace(k[0],k[-1],n); w=np.hanning(max(5,n//12)); k=np.convolve(k,w/w.sum(),'same'); return k/(abs(k).max()+1e-9)*a
def pen(d,X,Y,w):
    W=w*(1+.35*np.sin(np.linspace(0,9,len(X))+r.uniform(0,6)))
    for a,b,x,y,q in zip(X,Y,X[1:],Y[1:],W): d.line((a*K,b*K,x*K,y*K),fill=255,width=max(1,int(q*K)))
    for x,y,q in zip(X,Y,W): d.ellipse((x*K-q*K/2,y*K-q*K/2,x*K+q*K/2,y*K+q*K/2),fill=255)
def save(n,w,h,f):
    m=Image.new('L',(w*K,h*K)); f(ImageDraw.Draw(m),w,h); a=np.asarray(m.resize((w,h),1)); Image.fromarray(np.dstack([np.full((h,w,3),255,np.uint8),a])).save(f'{O}/{n}.tga')
def ring(seed):
    def f(d,w,h):
        t=np.linspace(-2.2+seed,-2.2+seed+6.75,2600); q=3.2; g=np.linspace(1.0,.93,2600)
        c,s=np.cos(t),np.sin(t); X=w/2+(w/2-7)*g*np.sign(c)*abs(c)**(2/q)+smooth(2600,3); Y=h/2+(h/2-7)*g*np.sign(s)*abs(s)**(2/q)+smooth(2600,3); pen(d,X,Y,2.1)
    return f
save('Haand_ring1',256,128,ring(0)); save('Haand_ring2',256,128,ring(2.6))
def line(rows):
    def f(d,w,h):
        for y in rows:
            x=np.linspace(4+r.uniform(0,8),w-4-r.uniform(0,10),1200); pen(d,x,y+smooth(1200,1.6)-np.linspace(0,1.5,1200),2.2)
    return f
save('Haand_streg',128,16,line([8])); save('Haand_dobbelt',128,16,line([4,11]))
def strike(d,w,h):
    t=np.linspace(0,1,3000); pen(d,5+t*(w-10)+7*np.cos(t*50),h/2+(h/2-7)*np.sin(t*44)*(.55+.45*np.sin(t*7+1)),1.9); pen(d,np.linspace(2,w-3,900),h/2+smooth(900,2),2.4)
save('Haand_streget',128,32,strike)
def blot(d,w,h):
    a=np.linspace(0,2*np.pi,200); R=17+smooth(200,3)+2*np.sin(3*a); d.polygon([((w*.45+c*q)*K,(h*.5+s*q)*K) for c,s,q in zip(np.cos(a),np.sin(a),R)],fill=255)
    for _ in range(9):
        b=r.uniform(0,6.28); q=r.uniform(21,29); z=r.uniform(.8,2.6); x,y=w*.45+q*np.cos(b),h*.5+q*np.sin(b); d.ellipse(((x-z)*K,(y-z)*K,(x+z)*K,(y+z)*K),fill=255)
save('Haand_klat',64,64,blot)
def brace(d,w,h):
    t=np.linspace(0,1,1500); u=abs(t-.5)*2; X=w*.66-np.where(u<.18,(1-u/.18)**2*w*.38,0)+np.where(u>.86,((u-.86)/.14)**2*w*.22,0); pen(d,X+smooth(1500,.8),5+t*(h-10),2.1)
save('Haand_klamme',32,128,brace)
