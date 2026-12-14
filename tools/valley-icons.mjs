// Tiny original 16-pixel inventory tiles with a common outline and rim light.
export function tile(id){
 const ink='#392432', pix=new Map()
 function rect(x,y,w,h,c){for(let i=x;i<x+w;i++)for(let j=y;j<y+h;j++)pix.set(j*16+i,'#'+c)}
 function oval(x,y,w,h,c){for(let j=0;j<h;j++){
   const trim=Math.round(w*.5*(1-Math.sqrt(1-((2*j+1-h)/h)**2)))
   rect(x+trim,y+j,w-2*trim,1,c)
 }}
 const white='fff9de', dark='412835'
 if(['koi','trout','fish'].includes(id)){
   const [lo,hi,fin]=({koi:['e76438','fff6ce','ed7035'],fish:['326c9a','64cbd6','367490'],trout:['584575','a09be3','f18f76']})[id]
   for(let i=0;i<3;i++)rect(12+i,6-i,1,4+i*2,fin)
   rect(6,3,3,2,fin);rect(7,2,3,2,fin);rect(7,11,2,2,fin)
   oval(1,4,11,8,lo);oval(1,5,11,6,hi);rect(3,10,6,1,white)
   rect(2,7,1,2,white);rect(3,6,2,3,dark);rect(3,6,1,1,white)
   rect(7,5,2,3,lo);rect(9,8,2,1,lo);rect(6,9,2,1,fin);rect(5,5,2,1,white)
 }else if(id=='tomato'||id=='melon'){
   oval(1,4,14,10,id=='melon'?'438345':'bc3230')
   oval(2,4,12,8,id=='melon'?'a1d349':'fc5d35')
   if(id=='melon')for(let i=0;i<3;i++)rect(4+i*3,5,1,7,'639b34')
   rect(3,6,3,2,white);rect(7,1,2,4,'5e902e');rect(4,3,8,2,'39612d');rect(6,3,3,1,'95cf43')
 }else if(id=='milk'||id=='juice'){
   const c=id=='milk'?'fff2ce':'e24536'
   rect(5,3,6,3,'bbd5d5');rect(3,6,10,8,'72a4be');rect(4,5,8,9,'bde8e5')
   rect(4,7,8,6,c);rect(5,3,1,9,'ffffff');rect(4,1,8,2,'883627');rect(4,1,7,1,'e16f3a')
   rect(7,9,3,2,id=='milk'?'4d96c8':'ffab50')
 }else if(id=='stew'){
   oval(1,6,14,8,'9c4a34');oval(1,5,14,6,'ffdc88');oval(2,6,12,4,'d56d28')
   rect(5,4,2,2,'99b636');rect(8,6,2,2,white);rect(4,7,2,1,'ffd668');rect(10,4,2,2,'dd4737')
   rect(3,2,2,1,white);rect(9,1,2,1,white);rect(12,11,1,1,'e8ad6c')
 }else if(id=='egg'){
   oval(3,2,10,12,'efa75b');oval(4,1,8,11,'ffe5a0');oval(5,3,3,5,white)
 }else if(['grape','cotton','wool'].includes(id)){
   if(id!='wool'){rect(6,1,3,5,'763d2a');rect(9,2,4,3,'75b231')}
   for(const [x,y] of [[6,10],[4,7],[8,7],[2,4],[6,4],[10,4]]){
    oval(x,y,4,4,id=='grape'?'612770':'a69489');oval(x,y,3,3,id=='grape'?'b057ce':'f7eacf');rect(x+1,y,1,1,white)
   }
 }else if(id=='corn'||id=='rice'){
   for(let j=0;j<5;j++)for(let i=0;i<3;i++){
    const x=7-j+i*2,y=1+j*2+i
    rect(x,y,2,2,id=='corn'?'f6ae18':'e2c680');rect(x,y,1,1,id=='corn'?'fff068':white)
   }
   for(let i=0;i<6;i++){rect(2+i,7+i,2,2,'6d982e');rect(3+i,12-i,3,2,'a0c438')}
 }else return null
 const cells=new Map()
 for(const k of pix.keys())for(const d of [-1,1,16,-16])cells.set(k+d,ink)
 for(const [k,c] of pix)cells.set(k,c)
 return '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 16 16">'+Array.from(cells,([k,c])=>'<rect width="1" height="1" x="'+k%16+'" y="'+Math.floor(k/16)+'" fill="'+c+'"/>').join('')+'</svg>'
}
