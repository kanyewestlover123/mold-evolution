// Orthographic geometry QA, not a Studio screenshot. Outputs PNG with a depth buffer.
const fs=require('fs'), zlib=require('zlib');
const plants=JSON.parse(fs.readFileSync('build/plant-gallery.json','utf8'));
const W=1680,H=1750, pixels=Buffer.alloc(W*H*4), depth=new Float64Array(W*H).fill(Infinity);
for(let i=0;i<W*H;i++){pixels[i*4]=241;pixels[i*4+1]=248;pixels[i*4+2]=232;pixels[i*4+3]=255;}
const faces=[[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]], shades=[.83,.9,.7,1,.92,.8];
const st=Math.sin(.25),ct=Math.cos(.25),sp=Math.sin(.18),cp=Math.cos(.18);
for(let i=0;i<plants.length;i++){
 const cx=i%7*240+120,cy=Math.floor(i/7)*250+210;
 const height=Math.max(...plants[i].parts.flatMap(p=>p.vertices.map(v=>v[1])));
 const scale=Math.min(27,195/height);
 for(const part of plants[i].parts){
  const v=part.vertices.map(([x,y,z])=>[cx+(x*ct+z*st)*scale,cy+(-y*cp+z*sp*ct-x*sp*st)*scale,z*cp*ct-x*cp*st-y*sp]);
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
fs.writeFileSync('build/plant-geometry.png',Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk('IHDR',ih),chunk('IDAT',zlib.deflateSync(raw)),chunk('IEND',Buffer.alloc(0))]));
