shader_type spatial;
#include "res://assets/paper.gdshaderinc"
render_mode ambient_light_disabled, specular_disabled, cull_disabled;
uniform float daylight=1.;
uniform float overcast=0.;
uniform float clock=0.;
uniform sampler2D fibre:filter_linear,repeat_enable;
uniform sampler2D oil:filter_linear,repeat_enable;
varying vec2 paper;
varying float air;
varying float fleck;
varying vec3 material_id;
void vertex(){
 vec2 center=mod(MODEL_MATRIX[3].xz+256.,1024.)-256.;
 air=paper_sky(center,clock);
 float mark=round(INSTANCE_CUSTOM.z*10.);
 float phase=INSTANCE_CUSTOM.x;
 material_id=vec3(mark,INSTANCE_CUSTOM.y,INSTANCE_CUSTOM.w);
 fleck=phase;
 paper=VERTEX.xz;
 if(mark==1. || mark==3.){
  // Mitre the ends of convex corners. Internal joins remain flush.
  float ends=round(INSTANCE_CUSTOM.w*3.);
  float x=VERTEX.x+.5;
  float trim=mix(mod(ends,2.),-floor(ends*.5),x);
  float bevel=.5-VERTEX.z;
  VERTEX.x+=bevel*trim;
  float brush=sin(TAU*x)*sin(phase*79.+11.*x);
  VERTEX.y*=1.+.31*brush;
  if(valley_medium==1 || valley_medium==3){
   VERTEX.z+=.29*bevel*brush;
  }
 }
 if(mark==2.){
  float roll=sin(VERTEX.x*24.+phase*35.+VERTEX.z*5.);
  if(valley_medium==1 || valley_medium==3){VERTEX.x+=roll*.015;}
  VERTEX.y*=.97+.146*roll;
  paper+=center;
 }
 if(mark==4.){
  if(valley_medium==4 && UV.x<.5){
   float ends=round(INSTANCE_CUSTOM.y*3.);
   float inset=mix(mod(ends,2.),-floor(ends*.5),VERTEX.x+.5);
   VERTEX.x+=inset*.166;
   vec2 ground=(center+vec2(VERTEX.x,0.))*(TAU/1024.);
   float surge=sin(dot(ground,vec2(827.,138.))-clock*.524);
   float lift=sin(dot(ground,vec2(-316.,427.))+clock*.996);
   VERTEX.z+=.102*surge+.023*lift;
   VERTEX.y*=.865+.31*lift;
   fleck=.5+.41*lift;
  }else{
   float rip=clock*1.68+phase*29.8;
   VERTEX.y*=.91+.227*sin(rip+VERTEX.x*3.86);
   VERTEX.z+=.075*sin(rip*.82);
   if(valley_medium==4 && phase<.64){VERTEX.y-=.28;}
  }
 }else if(mark==5.){
  VERTEX.x+=VERTEX.y*.173*sin(phase*38.+clock*.874);
 }else if(mark==2. && UV.x>.5 && INSTANCE_CUSTOM.y<.5){
  VERTEX.y-=.18;
 }
}
void fragment(){
 vec3 pigment=COLOR.rgb;
 float light=daylight*(1.-.71*overcast);
 float dusk=4.*daylight*(1.-daylight)*(1.-overcast);
 if(material_id.x==2. && UV.x<.5){
  if(valley_medium==1){
   vec4 slurry=texture(fibre,paper*.073)-.5;
   pigment=mix(pigment,vec3(.973,.788,.471),smoothstep(.13,.48,slurry.x)*.77);
   pigment+=slurry.x*vec3(.17,.094,.079)+vec3(.078,.068,.044)*slurry.y;
  }else if(valley_medium==2){
   vec2 notch=fract(vec2(4.63*paper.x+paper.y,6.54*paper.y-1.84*paper.x))-.5;
   float scrape=max(abs(notch.y)-.101,abs(notch.x)-.29);
   pigment=mix(pigment,vec3(.23,.114,.156),.62*(1.-smoothstep(-.056,.113,scrape)));
  }else if(valley_medium==3){
   vec4 bristles=texture(oil,paper.yx*vec2(.095,.131))-.5;
   float groove=.7*bristles.z+.51*bristles.w;
   pigment=mix(pigment,vec3(.949,.812,.259),smoothstep(.01,.48,groove));
   pigment=mix(pigment,vec3(.549,.154,.092),1.-smoothstep(-.51,-.037,groove));
  }else{
   vec2 stamp=fract(paper*vec2(3.31,2.)+vec2(.51,.137))-.5;
   stamp.x+=.031*sin(fleck*62.);
   float cut=abs(stamp.x-.43*stamp.y)+.377*abs(stamp.y);
   pigment=mix(pigment,vec3(1.,.785,.435),.59*(1.-smoothstep(.069,.099,cut)));
  }
  // The canopy cools the soil beneath a growing crop. Pull the
  // woodblock back to its charcoal key so red fruit stays legible.
  float leaf=smoothstep(.014,.71,material_id.z);
  if(valley_medium==2){
   float grey=dot(pigment,vec3(.23,.56,.21));
   pigment=mix(pigment,vec3(.682,.776,.756)*grey,min(1.,leaf+.23));
  }else{
   pigment*=mix(vec3(1.),vec3(.664,.741,.824),leaf);
  }
  pigment*=.89+.18*fleck;
  pigment=mix(pigment,pigment*vec3(.489,.562,.716)+vec3(.03,.018,.07),material_id.y);
 }
 pigment*=paper_light(air,light)*(.965+.063*fleck);
 if(valley_medium==1){pigment=mix(pigment,vec3(1.,.978,.864),.074*light);}
 ALBEDO=pigment;
 vec3 fill=mix(vec3(.207,.341,.645),vec3(.655,.71,.704),daylight);
 EMISSION=pigment*(fill+vec3(.151,-.016,-.038)*dusk)+vec3(.038,.061,.094)*(1.-pigment)+vec3(.018,.026,.076)*(1.-daylight);
 EMISSION+=paper_tooth(FRAGCOORD.xy)*vec3(.033,.037,.028);
}
void light(){
 if(LIGHT_IS_DIRECTIONAL){
  float key=smoothstep(.04,.63,dot(NORMAL,LIGHT));
  DIFFUSE_LIGHT+=ALBEDO*vec3(.431,.373,.328)*(.294+.706*key)*LIGHT_COLOR*smoothstep(.23,.54,ATTENUATION);
 }else{
  DIFFUSE_LIGHT+=ALBEDO*vec3(.417,.394,.263)*LIGHT_COLOR*ATTENUATION;
 }
}
