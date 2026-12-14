shader_type spatial;
#include "res://assets/paper.gdshaderinc"
render_mode ambient_light_disabled, specular_disabled;

// All pigment is authored in sRGB, for the Compatibility renderer.
// Alpha is a surface tag on opaque tiles. Water needs neither a second
// camera nor an expensive screen copy.
uniform bool porcelain=false;
uniform float daylight = 1.0;
uniform float dusk = 0.;
uniform float overcast = 0.;
uniform float breeze = 0.;
uniform float clock = 0.;
varying vec3 loc;
varying float up;
varying float paint;
void vertex() {
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 if(COLOR.a>.86 && COLOR.a<.924) {
  p.x+=clamp(p.y-floor(p.y+.025),0.,.42)*.126*sin(p.x*1.63+p.z*2.27+clock*2.38);
  POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
 } else if(UV.y>1.5) {
  p.x+=UV.x*(.051*sin(p.x*1.03+p.z*.51+clock*1.86)+.022*sin(p.z*2.4+clock*3.71));
  POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
 } else if(breeze>0.) {
  float lift=clamp(UV.y>1.1 ? VERTEX.y : p.y-floor(p.y+.04),0.,.9);
  p.x+=lift*breeze*(.068*sin(p.x*1.42+p.z*.81+clock*2.28)+.03*sin(p.z*1.43+clock*3.16));
  POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
 } else {
  POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
 }
 loc=p;
 up=(MODEL_NORMAL_MATRIX*NORMAL).y;
 paint=COLOR.a;
}
void fragment() {
 vec3 ink=COLOR.rgb;
 float day=daylight;
 float sky=max(up,0.);
 float rim=1.-abs(dot(VIEW,NORMAL));
 vec3 hue=ink;
 if(porcelain){hue=mix(hue,vec3(.99,.89,.70),.075*smoothstep(.7,.92,rim));}
 float pearl=0.;
 hue=mix(hue,hue*vec3(.921,.976,1.028),overcast);
 if(paint<.60 && up>.91) {
  // Broken horizontal bands on the river, with crossing capillary waves.
  vec2 q=loc.xz;
  float long_wave=sin(dot(q,vec2(2.7,4.25))+clock*1.42);
  float ripple=sin(19.*q.y+1.75*sin(3.75*q.x+clock)+3.*long_wave+clock*2.3);
  float foam=sin(q.x*6.7-clock+q.y*2.)*.46+.54*ripple;
  float glint=smoothstep(.86,.895,foam)+.24*smoothstep(.63,.68,foam);
  float band=smoothstep(-.15,-.065,long_wave+.25*ripple);
  hue=mix(hue*vec3(.58,.86,1.05),hue*vec3(1.19,1.,.95),band);
  hue=mix(hue,vec3(.71,.91,.99),.56*rim*rim);
  pearl=glint*.56;
 } else if(paint<.84 && up>.9) {
  // Groups of warm light across the pasture; no world texture repetition.
  float patch=sin(loc.x*.84+loc.z*.6+clock*.24)+.64*sin(loc.z*1.49-.31*loc.x+clock*.27);
  hue=mix(hue*vec3(.79,.91,1.012),hue*vec3(1.065,1.015,.972),smoothstep(-.68,-.45,patch));
 }
 float paper=smoothstep(.61,.98,rim);
 float spec=paper*(.18+.82*sky);
 vec3 fill=mix(vec3(.342,.435,.671),vec3(.668,.712,.782),day);
 fill+=vec3(.057,.042,.063)*sky;
 fill+=vec3(.062,-.021,.016)*dusk;
 if (porcelain) { fill+=vec3(.078,.055,.036); }
 vec3 cool=vec3(.041,.061,.098)*(1.-hue)*(.46+.54*day);
 ALBEDO=hue;
 EMISSION=hue*fill+cool+vec3(.989,.91,.67)*spec*(.056+.065*day)
  +vec3(.96,1.,1.)*pearl*(.37+.63*day);
 if(paint>.978 && paint<.998){EMISSION+=vec3(.684,.412,.031)*(1.-day);}
 EMISSION+=vec3(.045,.044,.042)*paper_tooth(FRAGCOORD.xy);
}
void light() {
 float nl=dot(NORMAL,LIGHT);
 float cut=step(.21,nl);
 if(LIGHT_IS_DIRECTIONAL) {
  float lit=.02+.75*cut+.23*step(.67,nl);
  float mask=smoothstep(.24,.58,ATTENUATION);
  if(porcelain) { mask=mix(.74,1.,mask); lit=.55*smoothstep(-.26,-.18,nl)+.22*smoothstep(.66,.72,nl); }
  vec3 warm=vec3(.325,.248,.181)+dusk*vec3(.19,.032,-.087);
  DIFFUSE_LIGHT+=((ALBEDO*warm+.017)*lit*mask*LIGHT_COLOR)
       *(.68+.32*daylight);
 } else {
  DIFFUSE_LIGHT+=(ALBEDO*vec3(.49,.38,.25)+.024)*LIGHT_COLOR
       *(.26+.74*cut)*min(ATTENUATION,.9);
 }
}
