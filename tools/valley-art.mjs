// Offline voxel shapes and sprite atlas. Run from repository root with Node and sharp.
import fs from 'node:fs'
import {createRequire} from 'node:module'
import * as house from '../src/homestead.js'
import {farmer,pet,crop,machine} from '../src/life.js'
import {machines} from '../src/industry.js'
import {gear} from '../src/gear.js'
import {icon} from '../src/icons.js'
import {items} from '../src/farm.js'
const sharp=createRequire(import.meta.url)('sharp')
const art='godot/assets/'
const parts={}
function build(id,fn){
 const a=[]
 fn((x,y,z,w,h,d,c,rz=0,ry=0,rx=0)=>a.push([x,y,z,w,h,d,c,rx,ry,rz].map(v=>typeof v==='number'?Number(v.toFixed(5)):v)))
 parts[id]=a
}
for(const [id,fn] of Object.entries(house))build(id,fn)
for(const id of ['chick','sheep','cow','cat'])build(id,b=>pet(b,id))
for(const id of ['body','rightArm','leftArm','rightLeg','leftLeg'])build(id,b=>farmer(b,id))
for(const id of Object.keys(machines))build(id,b=>machine(b,id))
for(const id of ['axe','hoe','pick','can','seed','grass'])build('hand_'+id,b=>gear(b,id))
for(const id of ['wheat','potato','carrot','beet','pumpkin','berry','corn','tomato','melon','cotton','grape','rice']){
 for(let s=0;s<4;s++)build(id+s,b=>{
  const orig={melon:'pumpkin',tomato:'berry',cotton:'potato',grape:'berry',rice:'wheat'}[id]
  if(id==='corn'){
   for(let j=-1;j<=1;j++){
    let x=j*.26,z=j===0?.2:-.22,h=.16+s*.39
    b(x,h/2,z,.07,h,.07,'#89ac26')
    for(let k=0;k<=s;k++){
     const sign=k%2?-1:1
     b(x+sign*.092,.12+k*.228,z,.28,.08,.097,k%2?'#548e34':'#87b82c',sign*.49)
     if(k>=2){b(x-sign*.058,.12+k*.228,z+.03,.15,.31,.14,'#f8b526',sign*.28);b(x-sign*.088,.24+k*.228,z+.03,.12,.14,.11,'#ffdd52')}
    }
    if(s>1)b(x,h,z,.042,.19,.055,'#fcc052')
   }
   return
  }
  crop((x,y,z,w,h,d,c,...r)=>{
   const [red,g,blue]=c.slice(1).match(/../g).map(v=>parseInt(v,16))
   if(orig&&s>=2){
    if(id==='melon'&&red>g*1.18)c=red>202?(g>110?'#97c440':'#60a64a'):'#33794c'
    if(id==='rice'){c=red>g?'#f6ecb4':'#93be55';y*=.82;h*=.82}
    if(['tomato','grape'].includes(id)&&blue>g)c=id==='tomato'?(blue>163?'#ff7340':'#e13c29'):'#854fa9'
    if(id==='cotton'&&red>=g&&y>.21)c='#fff7da'
   }
   b(x,y,z,w,h,d,c,...r)
  },orig||id,s,.41)
 })
}
build('tower',b=>{
 const frame='#603530',wood='#975139',wall='#efc598',tile='#26828b'
 for(let j=0;j<5;j++){const u=3.4-j*.22;b(0,j*.17+.08,0,u,.18,u,j%2?'#947367':'#b29783')}
 b(0,3.24,0,2.3,5.1,2.3,wall)
 for(const a of [-1,1])for(const z of [-1,1])b(a*1.15,3.34,z*1.15,.19,5.36,.19,wood)
 for(const y of [1,1.45,3.7,4.09,5.84,6.12])b(0,y,0,2.65,.14,2.65,frame)
 for(let j=0;j<10;j++){let w=3.45-j*.325;b(0,6.22+j*.18,0,w,.2,w,j%2?tile:'#266171')}
 b(0,8.18,0,.1,.72,.1,frame);b(.35,8.34,0,.67,.37,.073,'#e05a38')
 for(let j=0;j<4;j++){
  const t=Math.PI/2*j
  const face=(x,y,z,w,h,d,c)=>b(x*Math.cos(t)+z*Math.sin(t),y,z*Math.cos(t)-x*Math.sin(t),w,h,d,c,0,t)
  face(0,4.98,1.24,1.63,1.65,.18,frame);face(0,4.98,1.36,1.38,1.4,.09,'#ffdc82')
  for(let i=0;i<12;i++)face(.58*Math.cos(i*Math.PI/6),4.98+.58*Math.sin(i*Math.PI/6),1.423,.087,.088,.07,wood)
  face(0,5.15,1.48,.085,.43,.08,frame);face(.17,4.98,1.48,.45,.088,.09,frame)
  for(const x of [-.57,0,.57]){face(x,2.5,1.19,.41,1.33,.14,frame);face(x,2.5,1.28,.29,1.17,.05,'#f4a548')}
 }
})
let text='[gd_resource type="Resource" format=3]\n\n[resource]\nmetadata/shapes = {\n'
text+=Object.entries(parts).map(([id,a])=>JSON.stringify(id)+':'+JSON.stringify(a)).join(',\n')+'\n}\n'
fs.writeFileSync(art+'models.tres',text)
const extra={
 tomato:['leaf','e03329'],melon:['pumpkin','93c84b'],grape:['berry','8f51d6'],corn:['wheat','ffc529'],rice:['wheat','fff5bb'],cotton:['cloud','fff3de'],fish:['water','5bb6bf'],koi:['water','ef703f'],trout:['water','757bcd'],egg:['glass','ffe7b1'],milk:['can','f4f7ff'],wool:['cloud','fffce5'],juice:['flask','e95454'],stew:['bread','ed8854']
}
const ids=[...new Set([...Object.keys(items),...Object.keys(extra),'bag','book','star','heart','check','map','cart','hammer','sun','moon','cloud','rain','coin','seed','leaf','energy','hand','clock','trophy','factory','flask','home','water'])]
const layers=await Promise.all(ids.map(async (id,i)=>{
 let str=icon(extra[id]?.[0]||id,48)
 if(extra[id]){
  const rgb=extra[id][1].match(/../g).map(c=>parseInt(c,16))
  str=str.replace(/#[0-9a-f]{6}/ig,hex=>{
   const max=Math.max(...hex.slice(1).match(/../g).map(c=>parseInt(c,16)))
   return max<105?hex:'#'+rgb.map(c=>Math.round(c*max/255).toString(16).padStart(2,'0')).join('')
  })
 }
 return {input:await sharp(Buffer.from(str)).png().toBuffer(),left:i%12*48,top:Math.floor(i/12)*48}
}))
await sharp({create:{width:576,height:Math.ceil(ids.length/12)*48,channels:4,background:'#00000000'}}).composite(layers).png().toFile(art+'icons.png')
fs.writeFileSync('godot/src/atlas.gd','extends RefCounted\nconst IDS='+JSON.stringify(ids)+'\n')
