import {feature,trees,key,terrain,random,noise,elev,base,path,bridge,inPlace} from './world.js';
import {crop,machine} from './life.js';
import {fence,lamp,sign} from './homestead.js';
import {stage} from './farm.js';

let custom={};
export function setColors(colors){custom=colors}
const leaves={
 oak:['#488537','#659e33','#81b936','#a2ca3f','#c1d748'],
 pine:['#215e50','#287352','#388759','#65a753','#8db953'],
 gold:['#c0662d','#e28d2c','#f4af31','#ffca3e','#ffe076'],
 pink:['#ba5474','#e36c86','#fb889e','#ffa5ae','#ffcac1']
};
function tree(b,id,r,near){
 const colors=custom.foliage&&id==="oak"?leaves[id].map((v,i)=>i===2||i===3?custom.foliage:v):leaves[id],height=(id==='pine'?4.9:3.65)+r*1.3;
 b(0,height*.39,0,.48,height*.78,.48,custom.wood||'#744332');
 if(near){
  b(.09,.64,.23,.19,1.26,.068,'#965a35');
  b(-.15,.28,.1,.53,.55,.55,'#603f32');
  b(.15,.18,-.17,.55,.36,.51,'#73452b');
  b(.39,1.78,0,.24,1.34,.27,'#70422a',-.65);
  b(-.41,2.13,0,.29,1.2,.27,'#80432c',.7);
 }
 if(id==='pine'){
  for(let i=0;i<4;i++){
   const w=2.45-i*.51;
   b(0,height-3.08+i*.96,0,w,1.15,w,colors[i]);
   if(near)b(.12,height-2.72+i*.96,.07,w*.75,.86,w*1.07,colors[i+1]);
  }
  b(.02,height+.54,0,.51,.66,.51,colors[4]);return
 }
 const y=height-1.1;
 b(0,y-.5,0,2.44,1.04,2.15,colors[0]);
 b(0,y+.18,0,2.8,1.14,2.51,colors[2]);
 b(-.18,y+1,.07,1.77,1,1.89,colors[3]);
 if(!near)return;
 for(let i=0;i<13;i++){
  const a=(i+r)*2.4,t=i/13,d=1.05+.46*Math.sin(a*33)-Math.max(t-.5,0)*1.66;
  const x=Math.sin(a)*d,z=Math.cos(a)*d,h=y-.62+t*2;
  b(x,h,z,1.05,.94,1.05,colors[Math.floor(t*3.6)+1]);
  b(x-.15,h+.42,z-.09,.79,.4,.79,colors[Math.min(4,Math.floor(t*3)+2)]);
  if(i<7)b(x+.28,h-.48,z+.36,.22,.26,.24,colors[i%3]);
 }
}
const grass=['#81b948','#8cbf49','#94c447','#99c74d','#a2c951','#a7cd52'];
const soil=['#a5704a','#b0794a','#9f663c','#9d653f'];
const paths=['#d3a566','#dfb46e','#e0b974','#e4ba79'];
export const palette={grass:'#85be46',sand:'#edcc8e',stone:'#959496',glass:'#6ececf',plank:'#be7d46',brick:'#b96146',path:'#d7b171'};
const rock={ore:'#db9767',coal:'#444355',copper:'#e88446',stone:'#c5c3b7',crystal:'#73ede4'};
function flowers(b,r,i,x,z){
 const color=['#fff2c4','#fffbf8','#ffb016','#fff7db','#fe7665','#eb5671','#a5a4ff'][i];
 const h=.2+r*.21;
 b(x,h/2,z,.045,h,.05,'#548337');
 b(x+.058,.098,z,.13,.068,.071,'#639a2f',.4);
 b(x,h,z,.19,.095,.115,color);
 b(x,h,z,.105,.09,.18,color);
 b(x,h+.039,z,.077,.076,.077,'#ffb11d');
}
export function column(batch,s,x,z,near){
 const k=key(x,z),h=elev(s,x,z),type=terrain(s,x,z,h),f=feature(s,x,z,h),p=s.plots[k],m=s.machines[k];
 const r=random(x,z,18),t=random(x,z,38),n=random(x,z,58),isWater=h<0&&base(s,x,z)<0&&!s.edits[k];
 let color=palette[type]||'#987458';
 if(type==='grass'){
   const v=noise(x,z,5,42)*.65+r*.35;
   color=(s.planet===1?['#648a8b','#6fada3','#76b19b','#90b890','#94c491','#9ad497']:grass)[Math.floor(v*6)];
 }
 if(type==='path')color=paths[Math.floor(r*4)];
 if(p)color=p.wet?'#79432f':soil[Math.floor(r*4)];
 if(p&&custom.soil&&!p.wet)color=custom.soil;else if(!p&&custom[type])color=custom[type];
 if(isWater)color='#478e94';
 const ground=batch.ground,decor=batch.decor;
 const b=(a,b,c,...rest)=>decor(x+a,h+b,z+c,...rest);
 if(near){
  let bottom=Math.min(h-.4,elev(s,x-1,z),elev(s,x+1,z),elev(s,x,z-1),elev(s,x,z+1));
  if(bottom<h-.42){
   ground(x,(bottom+h-.32)/2,z,1,h-bottom-.32,1,type==='grass'?'#9c6744':type==='sand'?'#c89969':color);
   if(type==='grass')b(.1,-.37,.496,.41,.21,.016,color);
  }
  ground(x,h-.18,z,1,.36,1,color);
 }else ground(x,h-1.5,z,1,3,1,color);
 if(isWater){
   batch.water(x,-.315,z,1,.08,1,custom.water||['#42bcba','#50c7c0','#44bfbd','#45b9bd'][Math.floor(r*4)]);
   if(near&&r<.21&&!bridge(s,x,z)){
    batch.water(x+t*.58-.29,-.264,z,.28+t*.44,.014,.049,'#bdf8e4');
    if(n<.45)batch.water(x-.3,-.265,z+.13,.24,.013,.05,'#81e7d7')
   }
   if(near&&t<.09&&!bridge(s,x,z)){
    decor(x,-.231,z,.61,.061,.5,'#56985a');
    decor(x-.13,-.23,z+.2,.35,.06,.32,'#70ac55');
    if(n>.32){decor(x,-.15,z,.21,.15,.25,'#ff9cb4');decor(x,-.06,z,.12,.11,.12,'#ffdb5a')}
   }
   return
 }
 if(inPlace(s,x,z)||bridge(s,x,z))return;
 if(f&&trees.includes(f)){
   if(near)batch.tree(b=>tree(b,f,r,true),x,h,z);else tree(b,f,r,false);return
 }
 if(!near)return;
 if(p){
  for(let i=-1;i<=1;i++)b(i*.3,.033,0,.244,.072,.91,p.wet?'#64382a':'#895030');
  if(p.id)crop(b,p.id,stage(p),r);
 }else if(m){
   const bb=(a,y,c,w,hh,d,col,rz=0,ry=0,rx=0)=>batch.orient(x,h,z,m.dir,a,y,c,w,hh,d,col,rz,ry,rx);
   machine(bb,m.id)
 }else if(f==='rail'||s.props[k]==='fence')fence(b);
 else if(f==='post')lamp(b);
 else if(f==='sign')sign(b);
 else if(rock[f]){
   b(.08,.28,0,.78,.57,.64,'#686878');b(-.16,.47,.04,.41,.58,.53,'#858391');
   b(-.31,.2,.23,.45,.42,.43,'#a29c98');b(.29,.51,.24,.2,.27,.23,rock[f]);
   b(-.17,.72,.05,.32,.25+(f==='crystal'?.46:0),.28,rock[f]);b(-.05,.31,.31,.17,.2,.14,rock[f]);
   b(.31,.21,-.26,.42,.41,.4,'#9f9ba0')
 }else if(type==='grass'){
   if(n<.37){
    const i=Math.floor(t*7);
    flowers(b,r,i,.14-r*.4,t*.54-.23);
    if(n<.12)flowers(b,t,i,.29,-.24)
   }
   if(r<.55){
    const a=.7*(n-.5),c=t*.8-.4;
    b(a,.105,c,.07,.2,.069,'#80ac36',.17);
    b(a+.095,.076,c,.066,.155,.078,'#689a38',-.29);
    b(a-.079,.066,c-.03,.073,.14,.068,'#a6cd3b',.46);
   }
   if(t<.72)b(t*.88-.24,.008,.34-r*.76,.26,.016,.14,t<.28?'#b2d455':'#79b045')
 }else if(type==='path'){
   b(t*.68-.34,.012,.25-r*.5,.16+n*.16,.024,.12,t<.53?'#c18f55':'#f3d08a');
   if(r<.39)b(.15,.019,.32,.107,.042,.1,'#b0895d');
   if(Math.abs(x)===1&&z>-2&&z<5&&n<.62)b(Math.sign(x)*.29,.019,.23-t*.46,.38,.038,.38,'#a4c24e')
 }
}
