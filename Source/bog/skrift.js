const fs=require('fs'),z=require('zlib');
const K='cmap head hhea hmtx maxp name OS/2 post cvt  fpgm glyf loca prep CFF  VORG EBDT EBLC gasp hdmx kern LTSH PCLT VDMX vhea vmtx BASE GDEF GPOS GSUB EBSC JSTF MATH CBDT CBLC COLR CPAL SVG  sbix acnt avar bdat bloc bsln cvar fdsc feat fmtx fvar gvar hsty just lcar mort morx opbd prop trak Zapf Silf Glat Gloc Feat Sill'.match(/.{4}( |$)/g).map(s=>s.slice(0,4));
function conv(src,dst,sx=1,sh=0,nz=0){let R=7;const rnd=()=>((R=(R*48271)%2147483647)/2147483647-.5)*2*nz;const b=fs.readFileSync(src);let p=48;const n=b.readUInt16BE(12);
const b128=()=>{let v=0;for(;;){const c=b[p++];v=v*128+(c&127);if(!(c&128))return v}};
const T=[];for(let i=0;i<n;i++){const f=b[p++];let tag=(f&63)==63?(p+=4,b.toString('latin1',p-4,p)):K[f&63];const ver=f>>6,o=b128();const gl=tag=='glyf'||tag=='loca';const tr=gl?ver!=3:ver!=0;T.push({tag,o,tr,len:tr?b128():o})}
const d=z.brotliDecompressSync(b.subarray(p,p+b.readUInt32BE(20)));let q=0;const D={};for(const t of T){t.d=d.subarray(q,q+t.len);q+=t.len;D[t.tag]=t}
if(q!=d.length)throw 'len '+q+' '+d.length;
const g=D.glyf,N=g.d.readUInt16BE(4),xmin=[];
if(g.tr){const G=g.d,sz=[];for(let i=0;i<7;i++)sz.push(G.readUInt32BE(8+4*i));let o=36;const st=sz.map(s=>{const r={b:G.subarray(o,o+s),p:0};o+=s;return r});const [nc,np,fl,gs,cs,bb,ins]=st;
const bm=bb.b.subarray(0,4*((N+31)>>5));bb.p=bm.length;
const u255=s=>{const c=s.b[s.p++];if(c==253){s.p+=2;return s.b.readUInt16BE(s.p-2)}if(c==255)return s.b[s.p++]+253;if(c==254)return s.b[s.p++]+506;return c};
const out=[],loca=[0];let at=0;
for(let i=0;i<N;i++){const c=nc.b.readInt16BE(nc.p);nc.p+=2;const has=bm[i>>3]&(128>>(i&7));let box=null;if(has){box=[0,2,4,6].map(k=>bb.b.readInt16BE(bb.p+k));bb.p+=8}
xmin[i]=box?box[0]:0;if(c==0){loca.push(at);continue}let body;
if(c>0){const ends=[];let e=-1;for(let k=0;k<c;k++){e+=u255(np);ends.push(e)}const P=[];let x=0,y=0;const I=()=>gs.b[gs.p++],w=(f,v)=>f&1?v:-v;
for(let k=0;k<=e;k++){let f=fl.b[fl.p++];const on=!(f>>7);f&=127;let dx,dy;
if(f<10){dx=0;dy=w(f,((f&14)<<7)+I())}else if(f<20){dx=w(f,(((f-10)&14)<<7)+I());dy=0}
else if(f<84){const a=f-20,v=I();dx=w(f,1+(a&48)+(v>>4));dy=w(f>>1,1+((a&12)<<2)+(v&15))}
else if(f<120){const a=f-84;dx=w(f,1+((a/12|0)<<8)+I());dy=w(f>>1,1+(((a%12)>>2)<<8)+I())}
else if(f<124){const a=I(),v=I();dx=w(f,(a<<4)+(v>>4));dy=w(f>>1,((v&15)<<8)+I())}
else{dx=w(f,(I()<<8)+I());dy=w(f>>1,(I()<<8)+I())}
x+=dx;y+=dy;P.push([on,dx,dy,x,y])}
if(sx!=1||sh||nz){let lx=0,ly=0;box=null;for(const a of P){const X=Math.round(a[3]*sx+a[4]*sh+rnd()),Y=Math.round(a[4]+rnd());a[1]=X-lx;a[2]=Y-ly;a[3]=lx=X;a[4]=ly=Y}}const il=u255(gs),X=P.map(a=>a[3]),Y=P.map(a=>a[4]);box=box||[Math.min(...X),Math.min(...Y),Math.max(...X),Math.max(...Y)];xmin[i]=box[0];
body=Buffer.alloc(2*c+2+il+5*P.length);let r=0;for(const v of ends){body.writeUInt16BE(v,r);r+=2}body.writeUInt16BE(il,r);r+=2;ins.b.copy(body,r,ins.p,ins.p+il);ins.p+=il;r+=il;
for(const a of P)body[r++]=a[0]?1:0;for(const a of P){body.writeInt16BE(a[1],r);r+=2}for(const a of P){body.writeInt16BE(a[2],r);r+=2}}
else{const s=cs.p;let f,hi=false;do{f=cs.b.readUInt16BE(cs.p);cs.p+=4+(f&1?4:2)+(f&8?2:f&64?4:f&128?8:0);hi=hi||!!(f&256)}while(f&32);body=Buffer.from(cs.b.subarray(s,cs.p));if(sx!=1||sh){let q=0,ff;do{ff=body.readUInt16BE(q);if(ff&2){if(ff&1){const dx=body.readInt16BE(q+4),dy=body.readInt16BE(q+6);body.writeInt16BE(Math.round(dx*sx+dy*sh),q+4)}else{const dx=body.readInt8(q+4),dy=body.readInt8(q+5);body.writeInt8(Math.max(-128,Math.min(127,Math.round(dx*sx+dy*sh))),q+4)}}q+=4+(ff&1?4:2)+(ff&8?2:ff&64?4:ff&128?8:0)}while(ff&32)}if(hi){const il=u255(gs),h=Buffer.alloc(2);h.writeUInt16BE(il);body=Buffer.concat([body,h,ins.b.subarray(ins.p,ins.p+il)]);ins.p+=il}}
const h=Buffer.alloc(10);h.writeInt16BE(c);box.forEach((v,k)=>h.writeInt16BE(v,2+2*k));let o2=Buffer.concat([h,body]);while(o2.length&3)o2=Buffer.concat([o2,Buffer.alloc(1)]);out.push(o2);at+=o2.length;loca.push(at)}
g.d=Buffer.concat(out);const l=Buffer.alloc(4*(N+1));loca.forEach((v,i)=>l.writeUInt32BE(v,4*i));D.loca.d=l;D.head.d=Buffer.from(D.head.d);D.head.d.writeInt16BE(1,50)
for(const s of st)if(s!==nc&&s.p!=s.b.length)throw 'stream left '+st.indexOf(s)+' '+s.p+' '+s.b.length}
if(D.hmtx.tr){const m=D.hmtx.d,f=m[0],H=D.hhea.d.readUInt16BE(34),r=Buffer.alloc(4*H+2*(N-H));let o=1;for(let i=0;i<H;i++){r.writeUInt16BE(m.readUInt16BE(o),4*i);o+=2}for(let i=0;i<H;i++){let v=xmin[i];if(!(f&1)){v=m.readInt16BE(o);o+=2}r.writeInt16BE(v,4*i+2)}for(let i=H;i<N;i++){let v=xmin[i];if(!(f&2)){v=m.readInt16BE(o);o+=2}r.writeInt16BE(v,4*H+2*(i-H))}D.hmtx.d=r}
if(sx!=1){const H=D.hhea.d.readUInt16BE(34);D.hmtx.d=Buffer.from(D.hmtx.d);for(let i=0;i<H;i++)D.hmtx.d.writeUInt16BE(Math.round(D.hmtx.d.readUInt16BE(4*i)*sx),4*i)}
T.sort((a,c)=>a.tag<c.tag?-1:1);const sum=u=>{let s=0;for(let i=0;i<u.length;i+=4)s=(s+((u[i]||0)*16777216+((u[i+1]||0)<<16)+((u[i+2]||0)<<8)+(u[i+3]||0)))>>>0;return s};
D.head.d=Buffer.from(D.head.d);D.head.d.writeUInt32BE(0,8);const e=Math.floor(Math.log2(n)),h=Buffer.alloc(12+16*n);b.copy(h,0,4,8);h.writeUInt16BE(n,4);h.writeUInt16BE(16<<e,6);h.writeUInt16BE(e,8);h.writeUInt16BE(16*n-(16<<e),10);
let o=h.length;const parts=[h];let ho;T.forEach((t,i)=>{const r=12+16*i;h.write(t.tag,r,'latin1');h.writeUInt32BE(sum(t.d),r+4);h.writeUInt32BE(o,r+8);h.writeUInt32BE(t.d.length,r+12);if(t.tag=='head')ho=o;const pad=(4-t.d.length%4)%4;parts.push(t.d,Buffer.alloc(pad));o+=t.d.length+pad});
const f=Buffer.concat(parts);f.writeUInt32BE((0xB1B0AFBA-sum(f))>>>0,ho+8);fs.writeFileSync(dst,f);
const m=D.name.d,so=m.readUInt16BE(4);for(let i=0;i<m.readUInt16BE(2);i++){const r=6+12*i,id=m.readUInt16BE(r+6);if([0,1,2,5,13,14].includes(id))console.log(id,Buffer.from(m.subarray(so+m.readUInt16BE(r+10),so+m.readUInt16BE(r+10)+m.readUInt16BE(r+8))).swap16().toString('utf16le').slice(0,130))}
console.log(dst,f.length,N,T.map(t=>t.tag).join(' '))}
conv(process.argv[2],process.argv[3],...process.argv.slice(4).map(Number));
