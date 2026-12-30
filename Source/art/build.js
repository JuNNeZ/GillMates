// Run Source/miljoe/build.py afterwards: it puts the hand-placed backgrounds and decorations on top.
// Builds every picture and Billeder.lua for the addon from the prototype. Run: node Source/art/build.js
const fs=require('fs'),path=require('path'),src=fs.readFileSync(path.join(__dirname,'index.html'),'utf8').split('\n');
const OUT=path.join(__dirname,'../../GillMates/'),M=OUT+'Media/';
/* ---- a very small canvas: enough for the prototype's own drawing code ---- */
const col=s=>{if(Array.isArray(s))return s;if(s[0]==='#'){if(s.length===4)s='#'+[...s.slice(1)].map(c=>c+c).join('');return[1,3,5].map(i=>parseInt(s.slice(i,i+2),16)).concat(1)}const a=s.match(/[\d.]+/g).map(Number);return[a[0],a[1],a[2],a[3]??1]};
class Ctx{constructor(c){this.c=c;this.fillStyle='#000';this.globalCompositeOperation='source-over'}
 createImageData(w,h){return{width:w,height:h,data:new Uint8ClampedArray(w*h*4)}}
 getImageData(x,y,w,h){const o=this.createImageData(w,h);for(let j=0;j<h;j++)for(let i=0;i<w;i++)for(let k=0;k<4;k++)o.data[(j*w+i)*4+k]=this.c.d[((y+j)*this.c.width+x+i)*4+k];return o}
 putImageData(im){this.c.d.set(im.data)}
 createLinearGradient(x0,y0,x1,y1){const st=[];return{st,at(x,y){const t=Math.max(0,Math.min(1,((x-x0)*(x1-x0)+(y-y0)*(y1-y0))/((x1-x0)**2+(y1-y0)**2)));for(let i=1;i<st.length;i++)if(t<=st[i][0]){const[a,A]=st[i-1],[b,B]=st[i],u=(t-a)/(b-a);return A.map((v,k)=>v+(B[k]-v)*u)}return st[st.length-1][1]},addColorStop(t,c){st.push([t,col(c)])}}}
 fillRect(x,y,w,h){const x0=Math.round(x),y0=Math.round(y),x1=Math.round(x+w),y1=Math.round(y+h),g=this.fillStyle.st?this.fillStyle:null,C=g?0:col(this.fillStyle),atop=this.globalCompositeOperation==='source-atop';
  for(let Y=Math.max(0,y0);Y<Math.min(this.c.height,y1);Y++)for(let X=Math.max(0,x0);X<Math.min(this.c.width,x1);X++){const i=(Y*this.c.width+X)*4,c=g?g.at(X,Y):C,D=this.c.d,b=D[i+3]/255;let a=c[3];if(atop&&!b)continue;const n=atop?b:a+b*(1-a);if(!n)continue;for(let k=0;k<3;k++)D[i+k]=atop?c[k]*a+D[i+k]*(1-a):(c[k]*a+D[i+k]*b*(1-a))/n;D[i+3]=n*255}}}
const document={createElement:()=>{const c={_w:0,_h:0,d:null,get width(){return this._w},set width(v){this._w=v;this.d=new Uint8ClampedArray(this._w*this._h*4)},get height(){return this._h},set height(v){this._h=v;this.d=new Uint8ClampedArray(this._w*this._h*4)}};const x=new Ctx(c);c.getContext=()=>x;return c}};
/* ---- take the drawing code out of the prototype ---- */
const at=p=>{const i=src.findIndex(l=>l.startsWith(p));if(i<0)throw Error('missing '+p);return i},cut=(a,b)=>src.slice(at(a),at(b)).join('\n');
let code=cut('const RN=','/* ---------- tilstand').replace("return c}\n\n/* Dekorationer","return Object.assign(c,{g,V,U,M,DT,pat,pa,pad,len,cy,hh,w,h,fine})}\n\n/* Dekorationer");
if(!code.includes('Object.assign(c,{g,V'))throw Error('sprite not patched');
/* ---- faces: mouth, gills, eyes and side fins are drawn in several poses. GX tells the prototype's drawing code which one ---- */
{const R=(a,b)=>{if(code.split(a).length!==2)throw Error('face patch: '+a);code=code.replace(a,()=>b)};
R('H=fh*len;for','H=fh*len*(GX.fold&&sg<0?.22:1);for');
R('key=[id,sk,st,','key=[GX.k,id,sk,st,');R('DT.push([X,y,q,a,tag])','DT.push([X,y,q,a,tag,GX.p])');
R("if(Math.abs(d)<=.5)dt(X,y,dark,.42);","if(Math.abs(d)<=.5){GX.p='m';dt(X,y,dark,GX.gi?.78:.42);GX.p=''}else if(GX.gi&&d>.5&&d<=Math.max(1.5,len*.035)&&Math.abs(v)<.6){GX.p='m';dt(X,y,mix([94,49,63],[150,53,64],S.g[1]?.6:0),len<29?.28:.48);GX.p=''}");
R('const fineMouth=1;','const fineMouth=GX.mo||1;');
R(' // mund\n'," GX.p='m';\n");R('if(pz<4||Math.hypot(x-(pz-1)/2,y-(pz-1)/2)<=pz/2)','if((pz<4||Math.hypot(x-(pz-1)/2,y-(pz-1)/2)<=pz/2)&&(Z<4||Math.hypot(px+x-q,py+y-q)<=Z/2+.1))');
R(' // brystfinne\n'," GX.p='';\n");
R("for(let i=0;i<n;i++){dm(pad+i,my,i%2?W1:dark,1);if(i%2&&i>1)dm(pad+i,my-1,W1,.75)}}","for(let i=0;i<n;i++){dm(pad+i,my,i%2?W1:dark,1);if(i%2&&i>1)dm(pad+i,my-1,W1,.75)}if(GX.mo===2&&ty!=='gab'&&ty!=='muraene'){const J=hh>9?2:1,k=J*2;for(let j=1;j<=J;j++)for(let i=0;i<k-j+1;i++)dm(pad+i,my+j,hul,.85);dm(pad,my+J+1,dark,.5)}}");
R("  if(ty==='lille')for",`  const big=ty==='gab'||ty==='muraene',teeth=big||ty==='underbid'||ty==='froe'||ty==='gedde';
  if(big&&GX.mo){const z=ty==='muraene'?[0,.3,.62,.3,1][GX.mo]:[0,.42,.52,.42,1][GX.mo];for(let i=0;i<n;i++){const u=i/len,G=Math.min(top(u),bot(u))*(ty==='gab'?.78:.8)*z,o=Math.round(G*(1-i/n)**.65);for(let y=-o;y<=o;y++)dm(pad+i,my+y,hul,1);if(i%2===0){dm(pad+i,my-o,W1,1);if(o)dm(pad+i,my+o,W1,1);if(o>3&&i<3){dm(pad+i,my-o+1,W1,1);dm(pad+i,my+o-1,W1,1)}}}}
  else if(GX.mo===4){const wide=true,Q=wide?Math.max(2,Math.min(7,Math.round(hh*(teeth?.5:.36)))):Math.max(1,Math.min(3,Math.round(hh*.17))),n2=wide?Math.max(2,Math.min(Math.round(n*1.15),Math.round(Q*1.7))):Math.max(2,Math.min(n,Q*3));
   for(let i=0;i<n2;i++){const e=(1-i/n2)**.6,a=Math.round(Q*.42*e),b=Math.round(Q*.8*e);for(let y=-a;y<=b;y++)dt(pad+i,my+y,hul,1);const lip=teeth?dark:mix(C[1],dark,.35);dt(pad+i,my-a-1,lip,.8);dt(pad+i,my+b+1,lip,1);if(wide&&teeth&&i%2===0&&a+b>1){dt(pad+i,my-a,W1,1);if(b>1)dt(pad+i,my+b,W1,1)}}
   if(!wide)for(let i=n2;i<n;i++)dm(pad+i,my+i*.2,dark,.6)}
  else if(ty==='lille')for`);
R(' // oeje\n'," GX.p='e';\n");
R('P0=Z<4?(Z===3?1:0):Math.floor((Z-pz)/2);','P0=Z<4?(Z===3?1:0):Math.floor((Z-pz)/2),lx=GX.lk?[0,-1,1,0][GX.lk]:0,ly=GX.lk?[0,0,-1,1][GX.lk]:0,E=Math.max(1,Math.round(Z*.14)),small=GX.lk||0,px=Z===2?(small>=2?1:0):Math.max(0,Math.min(Z-pz,P0+lx*E)),py=Z===2?(small%2?1:0):Math.max(0,Math.min(Z-pz,P0+ly*E));GX.eye={ex,ey,Z,q};');
R('dt(ex+P0+x,ey+P0+y,[14,16,28],1);','{if(!fine||S.lo||S.sq||inB(ex+px+x,ey+py+y))dt(ex+px+x,ey+py+y,[14,16,28],1)}');
R('const X=ex+P0,y=ey+Math.max(0,P0-1);','const X=ex+px,y=ey+Math.max(0,py-1);');
R('else if(Z>3)dt(ex+P0,ey+P0,W0,1)','else if(Z>3)dt(ex+px,ey+py,W0,1)');
R("sf>1?.22:.45","GX.pf??(sf>1?.22:.45)")}
const up=cut('const UD=','const pen='),pen=src[at('const pen=')],sn=cut('const snc=','function drawMag'),bh=src[at('const bh=')],bt=src[at('const BT=')];
const P=new Function('document',`const GX={},cl=(v,a,b)=>Math.max(a,Math.min(b,v)),S={hq:true},R=Math.random,LKN=[],look=()=>0;\n${code}\n${up}\n${pen}\n${sn}\n${bh}\n${bt}\nreturn{GX,FISH,SP,SK,TH,TM,DEC,SV,UD,ZN,BT,pen,snail,bh,sprite,decSprite,bg,hx,mix,W0,B0,cv,ss,KR,plantPixels,fishVolume,FISH_SHADOW,FISH_LIGHT,FISH_BOUNCE}`)(document);
const{FISH,SP,SK,TH,TM,DEC,UD,sprite,decSprite,bg,hx,mix,W0,B0,cv,ss,fishVolume,FISH_SHADOW,FISH_LIGHT,FISH_BOUNCE}=P;
const tga=(c,f,bpp=4)=>{const w=c.width,h=c.height;for(const v of[w,h])if(v&(v-1))throw Error(f+' is not a power of two');const b=Buffer.alloc(18+w*h*bpp);b[2]=2;b.writeUInt16LE(w,12);b.writeUInt16LE(h,14);b[16]=bpp*8;b[17]=bpp===4?8:0;let o=18;for(let y=h-1;y>=0;y--)for(let x=0;x<w;x++){const i=(y*w+x)*4;b[o++]=c.d[i+2];b[o++]=c.d[i+1];b[o++]=c.d[i];if(bpp===4)b[o++]=c.d[i+3]}fs.writeFileSync(M+f,b);return b.length};
let bytes=0;
/* ---- packing ---- */
class Pack{constructor(w,h,name){Object.assign(this,{w,h,name,n:0});this.next()}
 next(){if(this.c)bytes+=tga(this.c,this.name+this.n+'.tga');this.n++;this.c=cv(this.w,this.h);this.x=this.y=this.rh=0}
 // reserve room for all cells of one thing so they share a sheet
 all(cells){const sorted=cells.filter(c=>c.w).sort((a,b)=>b.h-a.h);const tryIt=()=>{let{x,y,rh}=this;const pos=[];for(const c of sorted){if(x+c.w>this.w){x=0;y+=rh+1;rh=0}if(y+c.h>this.h)return null;pos.push([c,x,y]);x+=c.w+1;rh=Math.max(rh,c.h)}return{pos,x,y,rh}};let r=tryIt();if(!r){this.next();r=tryIt();if(!r)throw Error('too big')}Object.assign(this,{x:r.x,y:r.y,rh:r.rh});for(const[c,x,y]of r.pos){c.x=x;c.y=y;for(let j=0;j<c.h;j++)for(let i=0;i<c.w;i++){const s=((j+c.oy)*c.W+i+c.ox)*4,d=((y+j)*this.w+x+i)*4;for(let k=0;k<4;k++)this.c.d[d+k]=c.D[s+k]}}return this.n}
 end(f){bytes+=tga(this.c,f||this.name+this.n+'.tga')}}
const crop=(D,W,H)=>{let a=W,b=-1,t=H,u=-1;for(let y=0;y<H;y++)for(let x=0;x<W;x++)if(D[(y*W+x)*4+3]){a=Math.min(a,x);b=Math.max(b,x);t=Math.min(t,y);u=Math.max(u,y)}return b<0?{D,W,w:0,h:0,ox:0,oy:0,x:0,y:0}:{D,W,ox:a,oy:t,w:b-a+1,h:u-t+1}};
/* ---- fish ---- */
const PT=['koi','bars','spots','vein','scale','star','clown'];for(const p of PT)SK['_'+p]={r:0,c:['#808080','#ffffff','#808080','#ffffff'],p};
const looks={},fishLua=[],jobs=[];
// belly fins, which nearly every bony fish has: under the throat on cod, below the side fin on perch-like fish, halfway back on salmon, trout and catfish
{const none=['13422','13757','13755','13888','6362'],back={8365:.52,13760:.52,13889:.52,6308:.5,4603:.44},seen=new Set();for(const[k,K]of Object.entries(P.KR)){if(none.includes(k)||seen.has(K))continue;seen.add(K);const u=back[k]||(K.p?K.p[0]+.03:.36);K.a=[...(K.a||[]),k==='19805'?[u,u+.05,.3,'trekant']:[u,u+.09,.11,'trekant']]}}
const GX=P.GX,face=(o,fn)=>{Object.assign(GX,o);GX.k=JSON.stringify(o);const r=fn();for(const k of['k',...Object.keys(o)])delete GX[k];return r};
// one drawing per shape and size: bloated ones are rounder, and the trophies ("32 Pound Salmon") are far heavier than the fish they share a shape with
const groups=new Map();for(const s of Object.values(SP)){const k=s.lk+(s.fat?'b':s.tr?'t':'');groups.has(k)?groups.get(k).push(s):groups.set(k,[s])}
const base=[...groups].map(([key,l])=>{const s=l[l.length-1];return Object.assign(s,{key,own:[s.min,s.max],kg:l.reduce((a,q)=>a+(q.min+q.max)/2,0)/l.length})});
for(const s of base)s.min=s.max=s.kg;
for(const s of base){const id=s.id,K=P.KR[s.lk],anim=!!(K.wv||K.lo),stages=[],cells=[];
 for(let st=0;st<4;st++){const F=[0,1,2,3].map(f=>sprite(id,'nat',st,f)),z=F[1],W=z.w,H=z.h,tx=X=>W-1-X,buf=()=>new Uint8ClampedArray(W*H*4),L=[];
  const put=(D,x,y,c,a)=>{const i=(y*W+x)*4;D[i]=c[0];D[i+1]=c[1];D[i+2]=c[2];D[i+3]=Math.round(a)},over=(D,x,y,c,a)=>{if(a<=0||x<0||y<0||x>=W||y>=H)return;const i=(y*W+x)*4,b=D[i+3]/255,r=a+b*(1-a);put(D,x,y,[0,1,2].map(j=>Math.round((c[j]*a+D[i+j]*b*(1-a))/r)),r*255)};
  const body=(o,all)=>{const B={fin:buf(),line:buf(),back:buf(),belly:buf(),nat:buf(),det:buf(),pec:buf()};
   for(let y=0;y<H;y++)for(let X=0;X<W;X++){const i=y*W+X,q=o.g[i],x=tx(X);if(!all&&X>=o.pad+o.len)continue;
    if(!q){if((X&&o.g[i-1])||(X<W-1&&o.g[i+1])||(y&&o.g[i-W])||(y<H-1&&o.g[i+W]))put(B.line,x,y,W0,215);continue}
    const v=o.V[i],u=o.U[i];if(q===2){const m=Math.min(255,Math.round(255*o.M[i]));put(B.fin,x,y,[m,m,m],235);continue}
    put(B.back,x,y,W0,255);
    if(o.fine){
     const [belly,shadow,light,bounce]=fishVolume(u,v);
     if(belly)put(B.belly,x,y,W0,255*belly);
     over(B.det,x,y,FISH_SHADOW,shadow);
     over(B.det,x,y,FISH_LIGHT,light);
     over(B.det,x,y,FISH_BOUNCE,bounce);
     continue;
    }
    const w=255*ss(-.05,.6,v)*(1-.48*ss(.62,1,v));if(w>=1)put(B.belly,x,y,W0,w);
    over(B.det,x,y,B0,.3*(1-ss(-1,-.55,v)));over(B.det,x,y,W0,.42*Math.exp(-(((v+.5)/.17)**2))*Math.sin(Math.min(1,u*1.15)*3.1)**.8);over(B.det,x,y,B0,.2*ss(.7,1,u)+.1*ss(.12,0,u));over(B.det,x,y,[120,210,230],.22*ss(.7,1,v))}
   const fc=hx(s.c[2]),top=fc.indexOf(Math.max(...fc));for(const[X,y,q,a,t,g]of o.DT){const x=tx(X);if(g)continue;if(t==='f'){const m=Math.min(255,Math.round(255*q[top]/fc[top]*.98));over(B.pec,x,y,[m,m,m],a)}else over(t==='n'?B.nat:B.det,x,y,q,a)}return B};
  const tail=[],tline=[];F.forEach(o=>{const a=buf(),b=buf();if(!anim)for(let y=0;y<H;y++)for(let X=o.pad+o.len;X<W;X++){const i=y*W+X,q=o.g[i],x=tx(X);if(q===2){const m=Math.min(255,Math.round(255*o.M[i]));put(a,x,y,[m,m,m],235)}else if(!q&&((o.g[i-1])||(X<W-1&&o.g[i+1])||(y&&o.g[i-W])||(y<H-1&&o.g[i+W])))put(b,x,y,W0,215)}tail.push(a);tline.push(b)});
  const fr=anim?F:[F[1]],bodies=fr.map(o=>body(o,anim));L.push(...tail,...tline);for(const k of['fin','line','back','belly','nat','det'])for(const b of bodies)L.push(b[k]);
  if(anim)for(const b of bodies)L.push(b.pec);else for(const pf of[.1,.28,.46,.62])L.push(body(face({pf},()=>sprite(id,'nat',st,1)),false).pec);
  for(const p of['nat',...PT.map(q=>'_'+q)])for(let f=0;f<fr.length;f++){const D=buf(),o=fr[f],q=sprite(id,p,st,anim?f:1);for(let y=0;y<H;y++)for(let X=0;X<W;X++){const i=y*W+X;if(o.g[i]===1&&q.pat(X,y,o.V[i],o.U[i]))put(D,tx(X),y,W0,255*q.pa)}L.push(D)}
  // four mouths: at rest, breathing in, breathing out with open gills, wide open. Four eyes: straight, ahead, back and up, down. Two lids, coloured like the back
  const pick=(o,want)=>{const D=buf();for(const[X,y,q,a,t,g]of o.DT)if(g===want)over(D,tx(X),y,q,a);return D};
  for(const mo of[1,2,3,4])L.push(pick(face({mo,gi:mo===3?1:0},()=>sprite(id,'nat',st,1)),'m'));
  let e0;for(const lk of[0,1,2,3])L.push(pick(face({lk},()=>{const o=sprite(id,'nat',st,1);if(GX.eye)e0=GX.eye;return o}),'e'));
  for(const part of[.5,1]){const D=buf();if(e0){const{ex,ey,Z,q}=e0,last=part===1?Z-1:Math.max(0,Math.ceil(Z*part)-1);for(let y=0;y<=last;y++)for(let x=0;x<Z;x++){if(Z>3&&Math.hypot(x-q,y-q)>Z/2+.1)continue;const m=y===last&&Z>2?95:part===1&&Z>4&&y===last-1?150:y===0?225:200;put(D,tx(ex+x),ey+y,[m,m,m],255)}}L.push(D)}
  // the sailfish folds its sail away when it only cruises
  if(s.lk==='16969'||s.lk===16969){const b=body(face({fold:1},()=>sprite(id,'nat',st,1)),false);L.push(b.fin,b.line)}
  const C=L.map(D=>crop(D,W,H));cells.push(...C);
  // Preserve the established swimming, collision and portrait dimensions when only the art changes.
  const measure=z.fine?sprite(id,'nat',st,1,true):z;
  const cx=W>>1,cy=H>>1;let a=W,b=0,t=H,u=0;for(let y=0;y<H;y++)for(let x=0;x<W;x++)if(measure.g[y*W+W-1-x]){a=Math.min(a,x);b=Math.max(b,x);t=Math.min(t,y);u=Math.max(u,y)}
  stages.push({W,H,C,half:Math.max(cx-a,b-cx+1),up:cy-t,down:u-cy+1,mouth:(W-1-z.pad)-cx,len:z.len})}
 const key=s.key;looks[key]=1;
 jobs.push([cells,sheet=>`  ["${key}"] = { sheet = ${sheet}, anim = ${anim}, weight = ${+s.kg.toFixed(2)},\n${stages.map(q=>`    "${[q.W,q.H,q.half,q.up,q.down,q.mouth,q.len].join(' ')} ${q.C.map(c=>c.w?[c.x,c.y,c.w,c.h,c.ox,c.oy].join(' '):'0 0 0 0 0 0').join(' ')}",`).join('\n')}\n  },`])}
for(const s of base)[s.min,s.max]=s.own;
/* ---- the JuNNeZ fish: drawn by hand in full colour, with thick glasses and a fancy moustache ---- */
{const stages=[],cells=[],P2=Math.PI*2,hy=Math.hypot,lerp=(a,b,t)=>a.map((v,k)=>v+(b[k]-v)*t);
 const BACK=[24,66,124],SIDE=[46,128,190],BELL=[255,236,204],GOLD=[250,184,52],GOLDD=[196,112,26],INKC=[14,20,44],FRAME=[22,20,30],LENS=[214,240,250],HAIR=[74,40,22],HAIRL=[150,92,50];
 // moustache: thick in the middle, waxed ends that curl up
 const MU=[];for(const e of[-1,1])for(let i=0;i<=60;i++){const t=i/60,q=e<0?[[16.5,4.6],[11,4.4],[7,12],[-3,9.5],[0.6,1.8]]:[[16.5,4.6],[20,4.4],[22,11],[31,9.4],[27.4,1.8]];
  let r=q.map(v=>[...v]);for(let n=4;n>0;n--)for(let k=0;k<n;k++)r[k]=[r[k][0]+(r[k+1][0]-r[k][0])*t,r[k][1]+(r[k+1][1]-r[k][1])*t];
  MU.push([r[0][0],r[0][1],e<0?.5+2.5*Math.sin(Math.PI*Math.min(1,t*.72+.22))**1.2:.5+2*Math.sin(Math.PI*Math.min(1,t*.72+.22))**1.2,t])}
 for(const z of[.56,.78,1,1.16]){const W=Math.ceil(68*z)|1,H=Math.ceil(50*z)|1,cx=W>>1,cy=H>>1,fr=[];
  for(let f=0;f<4;f++){const D=new Uint8ClampedArray(W*H*4),B=new Uint8ClampedArray(W*H*4),w=Math.sin(f/4*P2),w2=Math.cos(f/4*P2),px=1/z;
   const part=(x,y)=>{ // colour of one point, or nothing
    const box=(X,Y,a,b,c)=>{const p=Math.abs(X)-a+c,q=Math.abs(Y)-b+c;return hy(Math.max(p,0),Math.max(q,0))+Math.min(Math.max(p,q),0)-c},near=box(x-9.6,y+4.4,7.4,5.9,1.3),far=box(x-21.4,y+4.7,4.5,5.1,1.2),T=Math.max(1.75,px*1.05);
    for(const m of MU){const d=hy(x-m[0],y-m[1]);if(d<=Math.max(m[2],px*.62))return y<m[1]-m[2]*.25&&m[2]>1.2?HAIRL:HAIR}
    if(near<=0){if(near>-T)return FRAME;const e=hy(x-11.1,y+3.8);if(hy(x-12.4,y+5.6)<=Math.max(.85,px*.55))return W0;if(e<=2.5)return INKC;if(e<=4.5)return W0;if((x-10)-(y+4.2)<-4.2&&(x-10)-(y+4.2)>-6.2)return W0;return LENS}
    if(Math.abs(y+5.4)<=Math.max(.8,px*.5)&&x>16&&x<18)return FRAME;
    if(far<=0){if(far>-T)return FRAME;const e=hy((x-21.2)/.8,y+4.2);if(e<=1.8)return INKC;if(e<=3.4)return W0;return LENS}
    if(x<4&&x>-4.5&&Math.abs(y+5.4+(x-4)*.06)<=Math.max(.95,px*.55))return FRAME;
    // the flapping side fin
    {const a=.5+w*.28,X=(x+3)*Math.cos(a)+(y-4.5)*Math.sin(a),Y=-(x+3)*Math.sin(a)+(y-4.5)*Math.cos(a);const e=((X+4.6)/5.4)**2+(Y/2.9)**2;if(e<=1)return e>.72?GOLDD:Math.floor((X+20)/1.7)%2?GOLD:lerp(GOLD,W0,.25)}
    // body: an egg, blunt in front
    const u=(x-2)/(x>2?19.5:19),ry=13.6*(1-.1*Math.max(0,-u)),v=(y-.6)/ry,e=Math.abs(u)**2.25+Math.abs(v)**2;
    if(e<=1){
     if(x>12&&x<21&&Math.abs(y-10.2-((x-16.5)/5)**2*-1.1)<Math.max(.55,px*.5))return[150,60,70];
     let c=v>.28?lerp(SIDE,BELL,Math.min(1,(v-.28)*3.2)):lerp(BACK,SIDE,Math.min(1,(v+1)/1.15));
     const sc=(Math.floor((y+40)/3.4)%2*1.9+x+60)%3.8;if(x<4&&v>-.8&&v<.4&&sc<1)c=lerp(c,BACK,.32);
     if(v<-.5&&v>-.74&&x>-9&&x<10)c=lerp(c,W0,.4);if(hy(x-8.4,y-6.2)<1.9)c=lerp(c,[255,130,120],.55);return c}
    // back fin like combed hair, small belly fin
    if(x>-11&&x<11){const t=(x+11)/22,h=12.2+8.6*Math.sin(Math.PI*t**.75)*(.86+.14*Math.sin(x*1.55+w*.5));if(y<-7&&y>-h)return Math.floor((x+y*.35+60)/2.3)%2?GOLD:GOLDD}
    if(x>-9&&x<0&&y>9&&y<17.4-Math.abs(x+4+w*.6)*.95)return Math.floor((x+30)/1.8)%2?GOLD:GOLDD;
    // tail
    {const d=-15.2-x;if(d>0&&d<13.5){const Y=y-.6-w*d*.24,s=1-.1*w2,o=(3+d*.98)*s,n=Math.max(0,d-7.2)*1.35;if(Math.abs(Y)<=o&&Math.abs(Y)>=n*.62)return Math.abs(Y)>o-1.3?GOLDD:Math.floor((Math.abs(Y)*9/(d+5)))%2?GOLD:lerp(GOLD,GOLDD,.45)}}
    return null};
   const G=[];for(let y=0;y<H;y++)for(let x=0;x<W;x++)G.push(part((x-cx)/z,(y-cy)/z));
   for(let y=0;y<H;y++)for(let x=0;x<W;x++){const i=y*W+x,c=G[i]||((x&&G[i-1])||(x<W-1&&G[i+1])||(y&&G[i-W])||(y<H-1&&G[i+W])?INKC:null);if(c){D.set([...c.map(Math.round),255],i*4);B.set([255,255,255,255],i*4)}}
   fr.push([B,D])}
  const none=()=>new Uint8ClampedArray(W*H*4),L=[];for(let i=0;i<8;i++)L.push(none());
  for(const k of['fin','line','back','belly','nat','det','pec'])for(let f=0;f<4;f++)L.push(k==='back'?fr[f][0]:k==='det'?fr[f][1]:none());for(let i=0;i<32;i++)L.push(none());
  // its eyes move and blink behind the glasses, and the mouth opens under the moustache
  const JF=fn=>{const D=none();for(let y=0;y<H;y++)for(let x=0;x<W;x++){const c=fn((x-cx)/z,(y-cy)/z);if(c)D.set([...c.map(Math.round),255],(y*W+x)*4)}return D},pq=1/z;
  const bare=(x,y)=>MU.every(m=>hy(x-m[0],y-m[1])>Math.max(m[2],pq*.62));
  for(const r of[0,[1.5,1.2],0,[3,2.6]])L.push(r?JF((x,y)=>{const e=((x-16.5)/r[0])**2+((y-10.4)/r[1])**2;return e<=1&&bare(x,y)?e>.55?[120,44,56]:[92,20,44]:null}):none());
  const EY=[[11.1,-3.8,4.5,2.5,1],[21.2,-4.2,3.4,1.8,.8]];
  for(const[dx,dy]of[[0,0],[1.7,0],[-1.6,-1.2],[.3,1.7]])L.push(JF((x,y)=>{for(const[X,Y,R,r,s]of EY)if(hy((x-X)/s,y-Y)<=R&&bare(x,y)){if(hy(x-X-dx-1.3*s,y-Y-dy+1.8)<=Math.max(.85*s,pq*.55))return W0;return hy((x-X-dx)/s,y-Y-dy)<=r?INKC:W0}return null}));
  for(const h of[0,1])L.push(JF((x,y)=>{for(const[X,Y,R,,s]of EY)if(hy((x-X)/s,y-Y)<=R&&bare(x,y)&&(h||y<Y)){const l=h?y-Y>R*.3&&y-Y<R*.3+pq*1.2:y>Y-pq*1.2;return l?[90,90,90]:[225,225,225]}return null}));
  const C=L.map(q=>crop(q,W,H));cells.push(...C);let a=W,b=0,t=H,u=0;for(const[q]of fr){const c=crop(q,W,H);a=Math.min(a,c.ox);b=Math.max(b,c.ox+c.w-1);t=Math.min(t,c.oy);u=Math.max(u,c.oy+c.h-1)}
  stages.push({W,H,C,half:Math.max(cx-a,b-cx+1),up:cy-t,down:u-cy+1,mouth:Math.round(21*z),len:Math.round(38*z)})}
 jobs.push([cells,sheet=>`  junnez = { sheet = ${sheet}, anim = true,\n${stages.map(q=>`    "${[q.W,q.H,q.half,q.up,q.down,q.mouth,q.len].join(' ')} ${q.C.map(c=>c.w?[c.x,c.y,c.w,c.h,c.ox,c.oy].join(' '):'0 0 0 0 0 0').join(' ')}",`).join('\n')}\n  },`])}
/* The fish share as few sheets as possible: equal cells are stored once, and each cell goes where it lies lowest (a skyline).
   One fish never spans two sheets, and the last sheet is only as high as it needs to be. */
const HIGH=[];{const S=1024,hash=c=>{let k=c.w+'x'+c.h+':',h1=5381,h2=52711;for(let j=0;j<c.h;j++)for(let i=0;i<c.w;i++){const p=((j+c.oy)*c.W+i+c.ox)*4;for(let q=0;q<4;q++){const v=c.D[p+q];h1=(h1*33^v)>>>0;h2=(h2*37+v)>>>0}}return k+h1+'.'+h2};
 for(const j of jobs){j.u=new Map();for(const c of j[0])if(c.w){c.key=hash(c);j.u.set(c.key,c)}}
 const fit=list=>{const m=new Map();for(const j of list)for(const[k,c]of j.u)m.set(k,c);const cs=[...m.values()].sort((a,b)=>b.h-a.h||b.w-a.w),sky=new Uint16Array(S),pos=new Map();let top=0;
  for(const c of cs){const w=c.w+1,h=c.h+1;let bx=-1,by=1e9;for(let x=0;x+c.w<=S;){let y=0,nx=x+1;for(let i=x;i<Math.min(S,x+w);i++)if(sky[i]>y)y=sky[i];if(y<by){by=y;bx=x}while(nx<S&&sky[nx]===sky[nx-1])nx++;x=nx}
   if(bx<0||by+c.h>S)return null;pos.set(c.key,[bx,by]);sky.fill(by+h,bx,Math.min(S,bx+w));top=Math.max(top,by+c.h)}return{pos,m,top}};
 let left=jobs.slice(),n=0;const size=j=>[...j.u.values()].reduce((a,c)=>a+(c.w+1)*(c.h+1),0);left.sort((a,b)=>size(b)-size(a));
 while(left.length){let list=[],area=0,best=null;const rest=[];for(const j of left){const a=size(j);if(area+a>S*S*1.02){rest.push(j);continue}const f=fit([...list,j]);if(f){list.push(j);area+=a;best=f}else rest.push(j)}
  n++;let H=S;while(H/2>=best.top)H/=2;const c=cv(S,H);HIGH.push(H);for(const[k,[x,y]]of best.pos){const q=best.m.get(k);for(let j=0;j<q.h;j++)for(let i=0;i<q.w;i++){const a=((j+q.oy)*q.W+i+q.ox)*4,d=((y+j)*S+x+i)*4;for(let v=0;v<4;v++)c.d[d+v]=q.D[a+v]}}
  bytes+=tga(c,'Fisk'+n+'.tga');for(const j of list){j.n=n;for(const q of j[0])if(q.w)[q.x,q.y]=best.pos.get(q.key)}left=rest}
 for(const j of jobs)fishLua.push(j[1](j.n));
 for(let i=n+1;i<20;i++)if(fs.existsSync(M+'Fisk'+i+'.tga'))fs.unlinkSync(M+'Fisk'+i+'.tga')}
/* ---- small pictures ---- */
const ART={},ak=new Pack(512,512,'Ting'),things=[],thing=(n,c)=>{const q=crop(c.d,c.width,c.height);q.n=n;q.full=[c.width,c.height];things.push(q)};
for(const k in DEC)if(!DEC[k].live)thing('d_'+k,decSprite(k));
const draw=(w,h,fn)=>{const c=cv(w,h);fn(P.pen(c.getContext('2d')));return c};
for(let l=1;l<6;l++){thing('u_fod'+l,draw(22,13,q=>UD.fod(q,l)));thing('u_filter'+l,draw(12,34,q=>UD.filter(q,l)));thing('u_magnet'+l,draw(20,12,q=>UD.magnet(q,l)))}
for(const f of[0,1])thing('u_krebs'+(f+1),draw(20,13,q=>UD.krebs(q,0,f)));thing('u_snegl',draw(20,13,q=>UD.snegl(q)));thing('u_ur',draw(16,14,q=>UD.ur(q)));
for(const k in TM)for(const f of[0,1])thing(`s_${k}${f+1}`,P.snail(k,f,0));
// plants: five blades, light from above, cut in slices by the game
for(const [name,base,height,seed] of [
 ['tang','#3fae5a',36,0],['tangLav','#3fae5a',24,5],['rod','#d0486a',36,3],['rodLav','#d0486a',24,8]
])thing('p_'+name,draw(26,height,q=>P.plantPixels(q,hx(base),height,seed)));
for(const[n,d]of[['b1',2],['b2',4],['b3',6]])thing(n,(()=>{const c=cv(d,d);for(let j=0;j<d;j++)for(let i=0;i<d;i++){const r=Math.hypot(i-(d-1)/2,j-(d-1)/2),R=d/2;if(r<=R)c.d.set([255,255,255,d<3?170:r>R-1.05?190:45],(j*d+i)*4)}if(d>3)c.d.set([255,255,255,255],(d+1)*4);return c})());
thing('foder',draw(3,2,q=>{q(0,0,3,2,'#7a3a1a');q(0,0,2,1,'#e09a4a')}));
thing('perle',draw(5,5,q=>{q(0,1,5,3,'#5a4a70');q(1,0,3,5,'#5a4a70');q(1,1,3,3,'#fff0f6');q(2,3,2,1,'#e8b8d8')}));
thing('perleStor',draw(12,12,q=>{for(let y=0;y<12;y++)for(let x=0;x<12;x++){const r=Math.hypot(x-5.5,y-5.5);if(r<6)q(x,y,1,1,r>4.9?'#5a4a70':`rgb(${mix([255,244,250],[214,160,204],Math.min(1,Math.max(0,(x+y-6)/12)))})`)}q(3,3,2,2,'#ffffff')}));
thing('foderStor',draw(12,12,q=>{q(2,0,8,3,'#8a4f2d');q(1,3,10,9,'#5a3018');q(2,3,8,8,'#d8873a');q(2,3,3,8,'#f2b25a');q(4,5,4,4,'#fff0c8');q(5,6,2,2,'#7ab0c8')}));
thing('blink',draw(5,5,q=>{q(2,0,1,5,'#ffffff');q(0,2,5,1,'#ffffff')}));thing('prik',draw(1,1,q=>{q(0,0,1,1,'#ffffff')}));
thing('vejr_regn',draw(2,5,q=>{q(0,0,1,4,'#81adbd');q(1,1,1,4,'#d2e8ec')}));
thing('vejr_ring',draw(7,3,q=>{q(1,0,5,1,'#7eaeba');q(0,1,1,1,'#b7d2d7');q(6,1,1,1,'#b7d2d7');q(1,2,5,1,'#d6e8ea')}));
thing('vejr_sne',draw(3,3,q=>{q(1,0,1,3,'#add0dd');q(0,1,3,1,'#dfedf1');q(1,1,1,1,'#ffffff')}));
thing('vejr_sand',draw(2,2,q=>{q(0,0,1,1,'#ffe9b0');q(1,1,1,1,'#cf9e5e')}));
const spark=(key,w,h,rows)=>thing('fx_'+key,draw(w,h,q=>rows.forEach((row,y)=>[...row].forEach((c,x)=>{
 if(c!=='.')q(x,y,1,1,c==='#'?'#ffffff':c==='+'?'#b8c2c8':'#657884');
}))));
spark('fel',4,4,['..+.','..##','.##.','+...']);
spark('frost',5,5,['..+..','.+#+.','+###+','.+#+.','..+.']);
spark('arcane',5,5,['..+..','.+#+.','+#.#+','.+#+.','..+..']);
spark('ember',3,4,['..+','..#','.+#','+..']);
spark('azerite',4,4,['.++.','+###','+#+.','.+..']);
spark('mist',6,3,['..+++.', '.+###.', '++..+.']);
spark('gold',5,3,['..#..','+###+','..#..']);
spark('star',5,7,['..+..','..#..','..#..','+###+','..#..','..#..','..+..']);
spark('jewel',4,4,['.+..','+##.','+##+','..+.']);
thing('udraab',draw(7,9,q=>{q(0,0,7,8,'#ffffff');q(3,8,2,1,'#ffffff');q(3,1,1,4,'#e03a2a');q(3,6,1,1,'#e03a2a')}));
thing('hjerte',draw(7,6,q=>{q(1,0,2,1,'#ff6a8a');q(4,0,2,1,'#ff6a8a');q(0,1,7,2,'#ff6a8a');q(1,3,5,1,'#ff6a8a');q(2,4,3,1,'#ff6a8a');q(3,5,1,1,'#ff6a8a');q(1,1,1,1,'#ffd0dc')}));
thing('pil',draw(5,3,q=>{q(0,0,5,1,'#ffffff');q(1,1,3,1,'#ffffff');q(2,2,1,1,'#ffffff')}));
thing('svamp',draw(18,13,q=>{q(1,0,16,12,'#8a6a1a');q(2,1,14,10,'#f2c84a');q(2,1,14,2,'#ffe48a');for(const[a,b]of[[4,4],[8,6],[12,3],[6,9],[13,8]])q(a,b,2,2,'#c8962a');q(1,11,16,1,'#5a4410')}));
[[44,7,'skygge'],[24,4,'skyggeLille']].forEach(([w,h,n])=>thing(n,(()=>{const c=cv(w,h);for(let j=0;j<h;j++)for(let i=0;i<w;i++){const r=Math.hypot((i-(w-1)/2)/(w/2),(j-(h-1)/2)/(h/2));if(r<=1)c.d.set([14,24,30,r<.62?105:60],(j*w+i)*4)}return c})()));
// secrets: drawn as letters, one letter is one pixel
const pic=(n,rows,pal)=>thing(n,draw(Math.max(...rows.map(r=>r.length)),rows.length,q=>rows.forEach((r,y)=>[...r].forEach((c,x)=>pal[c]&&q(x,y,1,1,pal[c])))));
{ // the murloc: hunched back, long spikes, long arms and a mouth full of teeth. 1 stands, 2 walks, 3 shouts
const SK1=[58,168,206],SK0=[22,92,148],SKH=[150,226,240],PUR=[142,60,170],GRN=[78,196,92],GRD=[36,124,72],YEL=[250,214,70],YED=[206,146,34],CRM=[226,240,214],INK=[14,26,44];
const mur=(n,walk,open)=>{const W=38,H=45,c=cv(W,H),G=new Array(W*H).fill(null),m2=(a,b,t)=>a.map((v,k)=>v+(b[k]-v)*Math.max(0,Math.min(1,t)));
 const put=(f)=>{for(let y=0;y<H;y++)for(let x=0;x<W;x++){const r=f(x-2,y-2);if(r)G[y*W+x]=r}};
 const seg=(x0,y0,r0,x1,y1,r1,col)=>put((x,y)=>{const dx=x1-x0,dy=y1-y0,t=Math.max(0,Math.min(1,((x-x0)*dx+(y-y0)*dy)/(dx*dx+dy*dy))),r=r0+(r1-r0)*t,X=x-x0-dx*t,Y=y-y0-dy*t;return Math.hypot(X,Y)<=r?col(t,X/r,Y/r):null});
 const edge=()=>{const Q=G.slice();for(let y=0;y<H;y++)for(let x=0;x<W;x++){const k=y*W+x;if(!Q[k]&&((x&&Q[k-1]&&Q[k-1]!==INK)||(x<W-1&&Q[k+1]&&Q[k+1]!==INK)||(y&&Q[k-W]&&Q[k-W]!==INK)||(y<H-1&&Q[k+W]&&Q[k+W]!==INK)))G[k]=INK}};
 const limb=(d)=>(t,X,Y)=>m2(m2(m2(d?SK0:SK1,GRN,(t-.55)*2.2),d?[14,50,80]:SK0,X*.35+.1),SKH,d?0:-X*.3);
 const leg=(s,d)=>{seg(13,24,3.4,17+s*.4,30.5,2.2,(t,X)=>m2(d?SK0:SK1,SK0,X*.5+.2));seg(17+s*.4,30.5,2.2,11.5+s,38.6,1.5,limb(d));seg(10+s,40.2,1.1,18+s,40.4,1,(t,X,Y)=>Y<0&&!d?GRN:GRD)};
 const arm=(s,d)=>{seg(20,19.5,2.8,20.8+s*.4,29,1.7,(t,X)=>m2(m2(d?SK0:SK1,SKH,d?0:-X*.45),SK0,X*.6));seg(20.8+s*.4,29,1.7,22+s,36,1.6,limb(d));for(const f of[-1.7,.3,2.3])seg(22+s,36.4,.8,22+s+f,40.2,.55,()=>d?GRD:GRN)};
 leg(-walk*2.6,1);arm(walk*2.8+4.5,1);edge();
 for(const[a,b,x,y]of[[9.6,18.4,.4,19.2],[12,15,1.6,10.6],[14,13,2,5.6],[17,11.6,8.4,.6],[20,10.6,16,.2],[23,11,21,0],[26.2,12.8,25.8,4.2],[28,14,29.6,6.6]])seg(a,b,1.15,x,y+(open?.6:0),.5,(t)=>t>.2?YEL:YED);edge();
 leg(walk*2.6,0);
 const skin=(x,y)=>{let q=m2(SK1,PUR,(15.5-x)/6+(y-18)/12);q=m2(q,SKH,(13.4-y)/3.2);if(x>15&&x<26&&y>12.6&&y<14.4&&Math.floor(x/2.4)%2)return[26,62,150];if((x*2+y*3|0)%7===0&&x<18)q=m2(q,INK,.25);return m2(q,CRM,(y-22.4+(x-10)*.09)/2.4)};
 put((x,y)=>{const e=(a,b,r,R)=>((x-a)/r)**2+((y-b)/R)**2<=1;return e(11.6,20,5.2,5.8)||e(17.5,17.4,7.4,6.9)||e(25,17,6.6,5.4)?skin(x,y):null});
 const dr=open?3.4:0;
 // lower jaw, mouth and teeth
 put((x,y)=>((x-26)/5.4)**2+((y-22-dr)/(2.9))**2<=1&&y>20.4+dr*.9?m2(CRM,SK1,(y-23.4-dr)/3):null);
 if(open)put((x,y)=>x>21.6&&x<31&&y>=20&&y<=23.4?[122,24,44]:null);
 put((x,y)=>{if(x<22||x>31.4)return null;const z=(x|0)%2;if(y===20)return z?[255,255,255]:[122,24,44];if(open&&y===21)return z?[255,255,255]:null;if(y===(open?23:21))return z?[122,24,44]:[255,250,235];return null});
 put((x,y)=>{const r=Math.hypot(x-26,y-15.8);if(r>3.3)return null;if(r>2.5)return[70,44,20];if(Math.abs(x-26.6)<.7&&Math.abs(y-15.8)<2)return[60,16,20];if(x===25&&y===14)return W0;return[255,214,66]});
 put((x,y)=>x===30&&y===17?INK:null);
 edge();arm(-walk*2.8,0);
 {const Q=G.slice();for(let y=0;y<H;y++)for(let x=0;x<W;x++){const k=y*W+x;if(x>21&&x<30&&y>24&&!Q[k]){if([k-1,k+1,k-W,k+W].some(z=>Q[z]&&Q[z]!==INK))G[k]=INK}}}
 // the near arm gets its own shaded edge, so it stands out from the body
 edge();for(let k=0;k<W*H;k++)if(G[k])c.d.set([...G[k].map(v=>Math.round(v)),255],k*4);thing(n,c)};
mur('murloc1',0,false);mur('murloc2',1,false);mur('murloc3',0,true)}
{pic('gumand',['.........ooooo...','........oyyyyyo..','........oywkyyoaa','........oyykyyaaA','.o......oyyyyyoAA','oyo....ooyyyyo...','oyyoooooyyyyyyo..','oyhhyyyyyyyyyyyo.','oyyyyddddyyyyyyo.','.oyyyyyyyyyyyyo..','..oddyyyyyyddo...','...ooooooooo.....'],{o:'#8a5a10',y:'#ffd83a',h:'#fff2a0',d:'#dca21e',w:'#ffffff',k:'#1a1a24',a:'#ff8a2a',A:'#d8601a'});
pic('z',['zzzz','..z.','.z..','zzzz'],{z:'#e8f6ff'});
pic('flaske',['..oooooooo........','.ohhhccccco.......','ohcppppppccoooo...','occpttpppcccccbbb.','occpptttpcccccbBB.','occppppppccoooo...','.occccccddo.......','..oooooooo........'],{o:'#17443c',c:'#6fc4a0',h:'#d8fff0',d:'#3f8a72',p:'#fff0c4',t:'#a07040',b:'#c89058',B:'#8a5a30'});
pic('fredag',['.o..o...o..o..','rrrrrrrrrrrrrr','rrrrrrrrrrrrrr','wwwwwwwwwwwwww','wwwkwwwkkkwwww','wwkkwwwwwwkwww','wwwkwwwwkkwwww','wwwkwwwwwwkwww','wwkkkwwkkkwwww','wwwwwwwwwwwwww','ssssssssssssss'],{o:'#5a5a6a',r:'#d83a3a',w:'#fffaf0',k:'#2a2430',s:'#b8b0a8'});
thing('kugle',draw(17,17,q=>{for(let y=0;y<17;y++)for(let x=0;x<17;x++){const r=Math.hypot(x-8,y-8);if(r>8.3)continue;const v=(Math.floor(x/2)*7+Math.floor(y/2)*5)%6,l=Math.max(0,1-Math.hypot(x-5,y-5)/11);q(x,y,1,1,r>7.4?'#3a3a5a':x%2===0&&y%2===0?'#50506e':`rgb(${mix([120,124,170],[255,255,255],Math.min(1,l*.7+v*.09))})`)}}));
TM.guld={sh:'#ffc21a'};for(const f of[0,1])thing('s_guld'+(f+1),P.snail('guld',f,0));delete TM.guld}
ak.all(things);ak.end('Ting.tga');for(const q of things)ART[q.n]=[q.x,q.y,q.w,q.h];
/* ---- algae: soft edged patches, four shapes in three strengths ---- */
{const c=cv(128,128),h=(a,b)=>{const q=Math.sin(a*12.9+b*78.2)*43758;return q-Math.floor(q)};for(let v=0;v<4;v++)for(let l=0;l<3;l++)for(let y=0;y<32;y++)for(let x=0;x<32;x++){const r=Math.hypot(x-15.5,y-15.5)/16,e=Math.max(0,1-r),n=.5+.5*Math.sin((x+v*37)*.45+Math.sin((y+v*11)*.6)*1.8)*Math.sin(y*.42+x*.17+v*2),d=e*(1.15+l*.35)*(.45+.75*n),g=h(x+v*40,y+l*50);if(d<.16+g*.22)continue;const q=Math.min(1,g*.45+n*.45);c.d.set([...mix([34,84,38],[166,198,82],q),Math.min(215,(60+l*45)*(.6+d))],((l*32+y)*128+v*32+x)*4)}bytes+=tga(c,'Alger.tga')}
/* ---- snails in parts, seen from below: 8 crawling feet + 2 pulled in, 4 pairs of feelers, one shell per kind, slime.
   Each part in four angles (0, 22.5, 45, 67.5 degrees); the game turns the cell in quarters, so there are 16 ways. ---- */
const SNAILS=[...Object.keys(TM),'guld'];
{const c=cv(512,256),F=[240,216,170],rim=mix(F,[120,70,50],.5),eye=[28,28,40];let n=0;
 const cell=(ang,fn)=>{const X0=n%16*32,Y0=(n>>4)*32,s=Math.sin(ang),k=Math.cos(ang);n++;for(let y=0;y<32;y++)for(let x=0;x<32;x++){const a=x-15.5,b=15.5-y,v=fn(a*k-b*s,a*s+b*k,x,y);if(v)c.d.set([...v.slice(0,3).map(Math.round),v[3]??255],((Y0+y)*512+X0+x)*4)}};
 const four=fn=>{for(let a=0;a<4;a++)cell(a*Math.PI/8,fn)};
 for(let f=0;f<10;f++){const q=f/8*Math.PI*2,small=f===8?.62:f===9?.36:1,front=(9.6+1.2*Math.sin(q))*small,back=(-11.4+1.2*Math.sin(q-1.3))*small;
  four((u,v)=>{const m=(front+back)/2+2.6*small,half=v>m?front-m:m-back,t=(v-m)/half;if(Math.abs(t)>=1)return;
   const w=5.4*small**.6*(v>m?Math.sqrt(1-t*t):Math.pow(1-t*t,.8))+(f<8?.35*Math.sin(v*.9-q):0),d=Math.abs(u)/w;if(w<=0||d>1)return;
   const edge=w-Math.abs(u)<1.05||half*(1-Math.abs(t))<.9;if(edge)return rim;
   if(f<8&&v>front-5&&v<front-2.6&&Math.abs(u)<(f>1&&f<5?1.7:1.2))return f>1&&f<5&&v<front-3.4?[120,44,50]:[186,98,88];
   const band=(((v+u*u*.07-f*5/8)%5)+5)%5;return f<8&&v<front-6&&d<.72?mix(F,band<1.8?[255,241,207]:rim,band<1.8?.44:.12):mix(F,[194,153,132],d>.62?.26:.07)})}
 for(const[bend,len]of[[0,5],[-1,5],[1,5],[0,2]])four((u,v)=>{const b=7.4;if(v<b||v>b+len+1.2)return;const t=(v-b)/5;for(const e of[-1,1]){const mid=e*(2.4+t*2.2)+bend*t*t*2.2;if(v>b+len-.7?Math.hypot(u-mid,v-b-len+.1)<1.45:Math.abs(u-mid)<1.35)return v>b+len-.7?eye:e*(u-mid)>.35?rim:F}});
 for(const k of SNAILS){const a=hx(k==='guld'?'#ffc21a':TM[k].sh),o=mix(a,B0,.7);four((u,v)=>{const x=u-4.4,y=v+3.6,d=Math.hypot(x,y),R=8.2+.5*Math.cos(Math.atan2(y,x)+.6);if(d>R)return;if(d>R-1.05)return o;
  const t=Math.sin(Math.atan2(y,x)-d*1.34),top=y>1.5&&x<3.2;return t>.64?mix(a,[28,39,62],.46):t>.22?mix(a,[36,53,64],.18):t<-.63&&top?mix(a,[255,237,204],.44):top?mix(a,[225,238,225],.19):d>R-2.3?mix(a,[31,44,65],.22):a})}
 for(let q=0;q<4;q++)cell(0,(u,v,x,y)=>{const h=Math.sin(x*12.9+y*78.2+q*31)*43758,g=h-Math.floor(h),d=Math.hypot(u,v),e=3.5+.5*Math.sin(Math.atan2(v,u)*3+q*1.7);if(d>e)return;return d>e-1?(g<.45?null:[235,250,250,44]):[215,240,240,g<.1?90:24]});
 bytes+=tga(c,'Snegl.tga')}
/* ---- light ---- */
{const c=cv(32,64);for(let y=0;y<64;y++)for(let x=0;x<32;x++){const a=Math.max(0,1-Math.abs(x-15.5)/15.5),v=y/63,light=a*a*(3-2*a)*(1-v)**1.3;c.d.set([255,255,255,Math.floor(light*12)*20],(y*32+x)*4)}bytes+=tga(c,'Straale.tga');
const g=cv(64,64);for(let y=0;y<64;y++)for(let x=0;x<64;x++){const r=Math.hypot(x-31.5,y-31.5)/32;g.d.set([255,255,255,r<1?Math.round((1-r)**2*255):0],(y*64+x)*4)}bytes+=tga(g,'Gloed.tga');
// net of light on the sand and the surface: both repeat sideways
const k=cv(128,32),T=Math.PI*2/128;for(let y=0;y<32;y++)for(let x=0;x<128;x++){const v=Math.sin(x*T*3+y*.55)+Math.sin(x*T*5-y*.38+1.3)+Math.sin(x*T*2+y*.9+4);k.d.set([255,250,214,Math.abs(v)<.34?Math.round((1-Math.abs(v)/.34)*190*Math.min(1,y/9)):0],(y*128+x)*4)}bytes+=tga(k,'Lysnet.tga');
const o=cv(64,8);for(let x=0;x<64;x++){const t=Math.round(3+Math.sin(x*Math.PI/32)*1.5+Math.sin(x*Math.PI/16+1)*.6);for(let y=0;y<8;y++)if(y<t)o.d.set([255,255,255,48],(y*64+x)*4);else if(y===t)o.d.set([255,255,255,170],(y*64+x)*4)}bytes+=tga(o,'Overflade.tga')}
/* ---- backgrounds ---- */
const ren=k=>k==='sø'?'soe':k,themes=[];for(const k in TH){const c=bg(k,30),b=cv(512,256);for(let y=0;y<180;y++)b.d.set(c.d.subarray(y*320*4,(y+1)*320*4),y*512*4);bytes+=tga(b,`Bag_${ren(k)}.tga`,3);themes.push(k)}
/* ---- tables ---- */
const f3=v=>+(v/255).toFixed(3),lc=c=>`{ ${c.map(f3).join(', ')} }`,q=JSON.stringify;
const WTF=[6291,6289,6317,1467,6308,21071,21153,8365,6522,13758,13759,19975,251524],WTB=[13760,13889,13422,13757,6299,6360,6458];
const wt=s=>/Pound Yellowtail/.test(s.n)?'S':/Pound Salmon/.test(s.n)||WTB.includes(s.lk)?'B':WTF.includes(s.lk)?'F':'S';
// the prototype drew these trophies after other fish. Colours, habits and family come from the right one; the simple drawing stays
const KIN={Yellowtail:4603,Salmon:13889},real=s=>s.tr&&SP[KIN[s.n.replace(/^\d+ Pound /,'')]]||s;
const sp=Object.values(SP).map(t=>[t,real(t)]).map(([s,b])=>`  [${s.id}] = { name = ${q(s.n)}, look = "${s.lk}${s.fat?'b':s.tr?'t':''}", min = ${s.min}, max = ${s.max}, spec = ${+(b.s0||0).toFixed(2)}, water = "${wt(s)}", way = "${P.bh(b.id)}"${b.dn?`, time = "${b.dn}"`:''}${b.pt==='plain'?', plain = true':''}${b.pt?`, own = "${b.pt}"`:''}${s.tr?', trophy = true':''}${s.fat?', bloated = true':''}, kin = ${b.lk}, colors = { ${b.c.map(c=>lc(hx(c))).join(', ')} } },`);
const sk=Object.entries(SK).filter(([k])=>k[0]!=='_').map(([k,s],i)=>`  { key = "${k}", rank = ${s.r+1}, da = ${q(s.n)}${s.c?`, colors = { ${s.c.map(c=>lc(hx(c))).join(', ')} }`:''}${s.p?`, pattern = "${s.p}"`:''}${s.g?`, glow = ${lc(hx(s.g))}`:''}${s.a?`, fx = "${s.a}"`:''}${s.c2?`, colors2 = { ${s.c2.map(c=>lc(hx(c))).join(', ')} }`:''} },`);
const dec=Object.entries(DEC).map(([k,d])=>`  { key = "${k}", da = ${q(d.n)}, price = ${d.p||0}, level = ${d.l||1}, w = ${d.live?26:ART['d_'+k][2]}, h = ${d.live?36:ART['d_'+k][3]}${d.live?', plant = true':''}${d.glow?', glow = true':''}${d.bub?', bubbles = true':''}${d.twk?', twinkle = true':''}${d.sv?`, souvenir = ${q(P.ZN[d.sv])}`:''} },`);
const th=themes.map(k=>{const t=TH[k];return`  { key = "${ren(k)}", da = ${q(t.n)}, price = ${t.p}, level = ${t.l}${t.tm?`, zone = ${q(TM[t.tm].z)}, id = "${t.tm}", decor = { ${TM[t.tm].dec.map(d=>`"${d}"`).join(', ')} }, shell = ${lc(hx(TM[t.tm].sh))}`:''} },`});
fs.writeFileSync(OUT+'Billeder.lua',`-- Made by Source/art/build.js from the prototype. Do not edit by hand.\nlocal _, ns = ...\nns.PATTERNS = { own = 0, ${PT.map((p,i)=>`${p} = ${i+1}`).join(', ')} }\nns.sheetHigh = { ${HIGH.join(', ')} }\nns.looks = {\n${fishLua.join('\n')}\n}\nns.species = {\n${sp.join('\n')}\n}\nns.skins = {\n${sk.join('\n')}\n}\nns.decor = {\n${dec.join('\n')}\n}\nns.themes = {\n${th.join('\n')}\n}\nns.snailKinds = { ${SNAILS.map((k,i)=>`${k} = ${i}`).join(', ')} }\nns.art = {\n${Object.entries(ART).map(([k,v])=>`  ${/^[a-z]\w*$/i.test(k)?k:`["${k}"]`} = { ${v.join(', ')} },`).join('\n')}\n}\n`);
console.log('sheets',HIGH.join('/'),'species',Object.keys(SP).length,'looks',base.length,'MB',(bytes/1e6).toFixed(1),'lua KB',(fs.statSync(OUT+'Billeder.lua').size/1024).toFixed(0));
