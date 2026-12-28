# Builds GillMates/Sprog.lua. Line n of every list in languages belongs to line n of keys.txt. Run: python Source/text/build.py
import re,sys,glob,os
os.chdir(os.path.dirname(os.path.abspath(__file__)))
K=open('keys.txt',encoding='utf-8').read().split('\n')[:-1]
spec=lambda s:re.findall(r'%[\d.]*[a-zA-Z%]',s)
bad=0;out=['-- Made by Source/text/build.py from the lists in Source/text/languages. Do not edit by hand. The key is the English text.','local _, ns = ...','local T = ns.T']
q=lambda s:'"'+s.replace('"','\\"')+'"'
for f in sorted(glob.glob('languages/*.txt')):
    l=os.path.basename(f)[:-4];V=[]
    for i,x in enumerate(open(f,encoding='utf-8').read().split('\n')[:-1]):
        if re.fullmatch(r'#\d+',x):
            if int(x[1:])!=len(V)+1: print(l,'forskudt ved',x,'er',len(V)+1);bad+=1
        else: V.append(x)
    if len(V)!=len(K): print(l,'antal',len(V),len(K));bad+=1
    out.append('T.'+l+' = {')
    for k,v in zip(K,V):
        if k=='english': continue
        if spec(k)!=spec(v): print(l,'format',k,'=>',v);bad+=1
        if k[:1]==' ' and v[:1]!=' ' or k[-1:]==' ' and v[-1:]!=' ' or k.count('\\n')!=v.count('\\n'): print(l,'mellemrum',k,'=>',v);bad+=1
        for w in ('/gillmates','GillMates','Screenshots'):
            if (w in k)!=(w in v): print(l,'ord',w,k);bad+=1
        out.append('    ['+q(k)+'] = '+q(v)+',')
    out.append('}')
out.append('T.mx = T.es')
open('../../GillMates/Sprog.lua','w',encoding='utf-8',newline='\n').write('\n'.join(out)+'\n');print('errors',bad);sys.exit(bad>0)
