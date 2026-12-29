# Makes the sounds for a record, a new skin and a trophy: bubbles (b) and bells (k), three strengths each.
# Needs numpy and ffmpeg. Run: python Source/sound.py
import os,subprocess
import numpy as np
RATE=44100
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','GillMates','Media','Lyd')
NOTE=lambda n:440*2**((n-69)/12)
# (start in seconds, note, length)
TUNES={'rekord':[(0,72,.25),(.10,79,.25),(.20,84,.45)],
       'skin':[(0,76,.3),(.07,80,.3),(.14,83,.3),(.21,87,.3),(.28,92,.6)],
       'trofae':[(0,60,.5),(0,67,.5),(.20,72,.5),(.20,76,.5),(.42,79,.8),(.42,84,.8)]}
def tone(kind,f,d):
    t=np.arange(int(RATE*d))/RATE
    if kind=='b': # a bubble: a short sine that slides up
        phase=2*np.pi*np.cumsum(f*(.8+.45*t/d))/RATE
        return np.sin(phase)*np.exp(-t*9/d)*(1-np.exp(-t*400))
    return sum(a*np.sin(2*np.pi*f*m*t)*np.exp(-t*k/d) for m,a,k in ((1,1,5),(2.76,.35,9),(5.4,.14,14)))*(1-np.exp(-t*900))
for name,notes in TUNES.items():
    for kind in 'bk':
        x=np.zeros(int(RATE*(max(s+d for s,_,d in notes)+.05)))
        for s,n,d in notes:
            y=tone(kind,NOTE(n),d); i=int(s*RATE); x[i:i+len(y)]+=y
        x/=np.abs(x).max()
        for level,gain in ((1,.068),(2,.15),(3,.30)):
            pcm=(x*gain*32767).astype('<i2').tobytes()
            subprocess.run(['ffmpeg','-y','-v','error','-f','s16le','-ar',str(RATE),'-ac','1','-i','-','-c:a','libvorbis','-q:a','3',
                os.path.join(OUT,f'{name}_{kind}{level}.ogg')],input=pcm,check=True)
