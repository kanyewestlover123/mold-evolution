// Orthographic geometry QA, not a Studio screenshot. Outputs PNG with a depth buffer.
const fs=require('fs'), zlib=require('zlib');
const plants=JSON.parse(fs.readFileSync('build/s6-trainers.json','utf8'));
const W=1400,H=500, pixels=Buffer.alloc(W*H*4), depth=new Float64Array(W*H).fill(Infinity);
for(let i=0;i<W*H;i++){pixels[i*4]=241;pixels[i*4+1]=248;pixels[i*4+2]=232;pixels[i*4+3]=255;}
const faces=[[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]], shades=[.83,.9,.7,1,.92,.8];
const st=Math.sin(.65),ct=Math.cos(.65),sp=Math.sin(.35),cp=Math.cos(.35);
for(let i=0;i<plants.length;i++){
 const cx=i*280+140;
 const project=([x,y,z])=>[x*ct+z*st,-y*cp+z*sp*ct-x*sp*st,z*cp*ct-x*cp*st-y*sp];
 const all=plants[i].parts.flatMap(p=>p.vertices.map(project));
 const minX=Math.min(...all.map(v=>v[0])),maxX=Math.max(...all.map(v=>v[0]));
 const minY=Math.min(...all.map(v=>v[1])),maxY=Math.max(...all.map(v=>v[1]));
 const scale=Math.min(250/(maxX-minX),430/(maxY-minY));
 const midX=(minX+maxX)/2,midY=(minY+maxY)/2;
 for(const part of plants[i].parts){
  const v=part.vertices.map(([x,y,z])=>[cx+(x*ct+z*st-midX)*scale,250+(-y*cp+z*sp*ct-x*sp*st-midY)*scale,z*cp*ct-x*cp*st-y*sp]);
  for(let f=0;f<6;f++) for(const tri of [[0,1,2],[0,2,3]]){
   const [a,b,c]=tri.map(t=>v[faces[f][t]]);
   const den=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1]); if(Math.abs(den)<1e-8)continue;
   const loX=Math.max(0,Math.floor(Math.min(a[0],b[0],c[0]))),hiX=Math.min(W-1,Math.ceil(Math.max(a[0],b[0],c[0])));
   const loY=Math.max(0,Math.floor(Math.min(a[1],b[1],c[1]))),hiY=Math.min(H-1,Math.ceil(Math.max(a[1],b[1],c[1])));
   for(let y=loY;y<=hiY;y++) for(let x=loX;x<=hiX;x++){
    const u=((b[1]-c[1])*(x+.5-c[0])+(c[0]-b[0])*(y+.5-c[1]))/den;
    const t=((c[1]-a[1])*(x+.5-c[0])+(a[0]-c[0])*(y+.5-c[1]))/den,w=1-u-t;
    if(u<0||t<0||w<0)continue; const d=u*a[2]+t*b[2]+w*c[2],idx=y*W+x;
    if(d>=depth[idx])continue;depth[idx]=d;
    for(let k=0;k<3;k++)pixels[idx*4+k]=Math.round(part.color[k]*255*shades[f]);
   }
  }
 }
}
const crc=b=>{let c=0xffffffff;for(const x of b){c^=x;for(let i=0;i<8;i++)c=(c>>>1)^((c&1)?0xedb88320:0);}return(c^0xffffffff)>>>0;};
const chunk=(s,b)=>{let t=Buffer.from(s),n=Buffer.alloc(4),c=Buffer.alloc(4);n.writeUInt32BE(b.length);c.writeUInt32BE(crc(Buffer.concat([t,b])));return Buffer.concat([n,t,b,c]);};
const ih=Buffer.alloc(13);ih.writeUInt32BE(W);ih.writeUInt32BE(H,4);ih[8]=8;ih[9]=6;
const raw=Buffer.alloc((W*4+1)*H);for(let y=0;y<H;y++)pixels.copy(raw,y*(W*4+1)+1,y*W*4,(y+1)*W*4);
fs.writeFileSync('build/s6-trainer-geometry.png',Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk('IHDR',ih),chunk('IDAT',zlib.deflateSync(raw)),chunk('IEND',Buffer.alloc(0))]));
