// Original Vanta crests. Run from repository root with Node 24+.
// Each die is cut in a 96-unit square and lit from the upper left.
import { readFileSync, writeFileSync } from "node:fs";
import { zstdCompressSync, zstdDecompressSync } from "node:zlib";
const S = 3, N = 96*S, raw = Buffer.alloc(288*192*4);
const metals = [[25,32,40],[78,94,107],[220,229,226],[242,169,63],[8,13,21]];
for (let id=0; id<6; id++) {
  const panel = new Float32Array(N*N*4);
  function cut(m, dist, bevel=1.6) {
    for(let y=0;y<N;y++) for(let x=0;x<N;x++){
      const u=(x+.5)/S, v=(y+.5)/S, d=dist(u,v);
      if(d<0) continue;
      const edge = Math.max(0,1-d/bevel);
      const light = edge ? (dist(u+.1,v+.14)-d)*770*edge : 0;
      const i=(y*N+x)*4, spec=Math.max(0,1-Math.abs(u+v*.43-60)/11);
      for(let c=0;c<3;c++) panel[i+c] = Math.min(255,Math.max(0,
        metals[m][c]*(1.12-.004*v+.19*spec)+light));
      panel[i+3]=255;
    }
  }
  function poly(m,...p) {
    const edges=[];
    for(let i=0;i<p.length;i+=2){
      const x=p[i], y=p[i+1], a=p[(i+2)%p.length]-x, b=p[(i+3)%p.length]-y;
      edges.push([x,y,a,b,1/Math.hypot(a,b)]);
    }
    cut(m,(x,y)=>{
      let d=1e3, inside=false;
      for(const [u,v,a,b,r] of edges){
        const dx=x-u,dy=y-v,t=Math.min(1,Math.max(0,(dx*a+dy*b)*r*r));
        d=Math.min(d,(dx-t*a)**2+(dy-t*b)**2);
        if((dy>0)!=(dy>b) && dx<a*dy/b) inside=!inside;
      }
      return inside?Math.sqrt(d):-1;
    });
  }
  function disc(m,u,v,r){cut(m,(x,y)=>r-Math.hypot(x-u,y-v))}
  function strip(m,x,y,w,h,angle=0,r=0){
    const a=Math.cos(angle), b=Math.sin(angle);
    cut(m,(u,v)=>{
      const dx=Math.abs((u-x)*a+(v-y)*b)-w/2+r, dy=Math.abs((v-y)*a-(u-x)*b)-h/2+r;
      return r-Math.hypot(Math.max(dx,0),Math.max(dy,0))-Math.min(Math.max(dx,dy),0);
    });
  }
  // Stamped V, folded side plates and bright edge inlays.
  poly(4,48,2,86,16,83,58,71,76,48,94,25,76,13,58,10,16);
  poly(1,48,4,84,17,81,58,69,75,48,91,27,75,15,58,12,17);
  poly(0,48,8,80,20,77,56,66,72,48,86,30,72,19,56,16,20);
  for(const side of [-1,1]){
    const wing=(m,...p)=>poly(m,...p.map((v,i)=>i%2?v:48+side*v));
    wing(2,0,4,36,17,34,21,0,8);
    wing(3,0,85,24,67,20,77,0,92);
    for(let i=0;i<3;i++){
      const u=47-i*3,v=28+i*10;
      wing(i===0?3:1,u,v,30,v+6,30,v+12,u-3,v+7);
    }
    disc(2,48+side*28,20,1.7);
  }
  function helm(x,y,k,m){
    const part=(t,...p)=>poly(t,...p.map((v,i)=>v*k+(i%2?y:x)));
    part(4,-23,-3,-19,-17,-9,-24,9,-24,19,-17,23,-3,19,10,8,24,-8,24,-19,10);
    part(m,-21,-4,-17,-16,-8,-22,8,-22,17,-16,21,-4,16,0,0,-4,-16,0);
    part(1,-7,-22,7,-22,4,-7,0,-3,-4,-7);
    for(const s of [-1,1]){
      part(m,20*s,-2,18*s,10,7*s,21,9*s,9,14*s,6);
      part(3,3*s,3,15*s,0,12*s,4,4*s,7);
    }
    part(m,0,2,7,10,5,21,0,23,-5,21,-7,10);
    part(4,-2,10,2,10,0,20);
  }
  if(id===0){
    helm(32,40,.81,2); helm(64,40,.81,3);
    poly(2,35,74,40,76,62,14,56,17);
  }else if(id===1){
    for(const s of [-1,1]) for(const t of [-1,1]){
      strip(2,48+s*19,43+t*15,5,18); strip(2,48+s*14,43+t*22,14,5);
    }
    poly(3,48,24,64,43,48,62,32,43); disc(4,48,43,9); disc(2,48,43,6);
    poly(3,34,62,48,69,62,62,48,77);
  }else if(id===2){
    for(const s of [-1,1,0]){
      const x=41+16*s,y=s?30:16;
      strip(4,x+6,y+16,19,33);strip(2,x,y+21,3.5,42);disc(3,x,y,3);
      poly(s?2:3,x+2,y+1,x+16,y+4,x+11,y+11,x+16,y+18,x+2,y+15);
    }
    poly(3,29,56,48,65,67,56,62,66,48,75,34,66);
  }else if(id===3){
    for(let i=0;i<2;i++){
      const x=i?56:39,y=i?49:40,a=i?.37:-.36;
      strip(4,x,y,30,47,a,8);strip(i?2:3,x,y,26,43,a,6);
      const at=(u,v)=>[x+u*Math.cos(a)-v*Math.sin(a),y+u*Math.sin(a)+v*Math.cos(a)];
      disc(4,...at(0,-14),3.4);
      for(let t=-6;t<=12;t+=5) strip(0,...at(-1,t),t===9?9:15,2.6,a);
    }
  }else if(id===4){
    strip(2,48,21,12,9);strip(3,48,16,17,5);strip(3,66,26,11,6,.7);
    disc(2,48,46,24);disc(4,48,46,20);
    for(let t=0;t<12;t++) strip(3,48+16*Math.sin(t*.524),46+16*Math.cos(t*.524),3,6,-t*.524);
    strip(2,48,39,4,16);strip(2,54,51,15,4,.68);disc(3,48,46,4);
  }else{
    helm(48,42,1,2);
    for(const side of [-1,1])for(let i=0;i<4;i++)
      strip(3,48+side*(23-i*4),54+i*5,4,10,-side*.65,2);
  }
  for(let y=0;y<96;y++)for(let x=0;x<96;x++){
    const o=((y+Math.floor(id/3)*96)*288+x+id%3*96)*4;
    const sums=[0,0,0,0];
    for(let j=0;j<S;j++)for(let i=0;i<S;i++)for(let c=0;c<4;c++)
      sums[c]+=panel[((y*S+j)*N+x*S+i)*4+c];
    if(!sums[3])continue;
    for(let c=0;c<3;c++)raw[o+c]=Math.round(sums[c]*255/sums[3]);
    raw[o+3]=Math.round(sums[3]/S/S);
  }
}
// Encode horizontal color ramps. No upload or EditableImage permission required.
// Choose knots by largest interpolation error (Roblox supports 20 per ramp).
const ramps=[];
// Existing 3DWorkbench CC BY render, cropped to the same 330:120 frame.
// Sample in two halves so the detail survives at the HUD's small size.
const pixels = zstdDecompressSync(Buffer.from(readFileSync("src/client/AssaultPixels.luau","utf8").split('"')[1],"base64"));
function encode(row) {
  const knots=[0,95];
  while(knots.length<20){
    let err=-1,index=0;
    for(let j=1;j<knots.length;j++){
      const a=knots[j-1], b=knots[j];
      for(let x=a+1;x<b;x++){
        const t=(x-a)/(b-a);
        const score=row[x].reduce((e,v,k)=>e+(v-(row[a][k]*(1-t)+row[b][k]*t))**2,0);
        if(score>err){err=score;index=x;}
      }
    }
    knots.push(index);knots.sort((a,b)=>a-b);
  }
  for(const x of knots)ramps.push(x,...row[x]);
}
for (let id=0;id<6;id++) for(let y=1;y<96;y+=2) {
  const offset=((y+Math.floor(id/3)*96)*288+id%3*96)*4;
  const row=Array.from({length:96},(_,i)=>Array.from(raw.subarray(offset+i*4,offset+i*4+4)));
  encode(row);
}
for(let y=2;y<120;y+=4)for(let side=0;side<2;side++){
  const row=Array.from({length:96},(_,i)=>{
    const p=4*(330*y+165*side+Math.round(i*164/95));
    return Array.from(pixels.subarray(p,p+4));
  });
  encode(row);
}
const data=zstdCompressSync(Buffer.from(ramps)).toString("base64");
writeFileSync("src/client/ModePixels.luau",'-- Generated by scripts/art/mode_crests.mjs. Includes 3DWorkbench CC BY 4.0, see AssaultArt.\nreturn "'+data+'"\n');
if(process.argv[2])writeFileSync(process.argv[2],raw);
