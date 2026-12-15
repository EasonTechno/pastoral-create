shader_type spatial;
#include "res://assets/paper.gdshaderinc"
render_mode unshaded, cull_disabled;

uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float sunlight=1.;
uniform float rain=0.;
uniform float clock=0.;
varying float kind;
varying vec2 phase;

varying float air;
void vertex() {
 air=paper_sky(MODEL_MATRIX[3].xz,clock);
 kind=floor(INSTANCE_CUSTOM.x*8.);
 float f=INSTANCE_CUSTOM.y;
 float t=clock*(1.08+.52*f)+f*36.;
 vec3 p=MODELVIEW_MATRIX[3].xyz;
 float scale=length(MODEL_MATRIX[0].xyz);
 vec2 pt=VERTEX.xy;
 phase=vec2(0.);
 if(kind>6.5){
  // The fish school is tied to one patch of deep water. Its heading is
  // tangent to the track. The tail beats in the local frame of the fish.
  float heading=.64*t+.223*sin(t*2.16);
  vec2 radial=vec2(cos(heading),sin(heading));
  vec2 tangent=vec2(-radial.y,radial.x);
  mat2 axis=mat2(tangent,radial);
  vec2 wake=radial*.37+axis*pt*scale;
  p+=(VIEW_MATRIX*vec4(wake.x,.022,wake.y,0.)).xyz;
  phase=vec2(t*5.36,1.);
 }else if(kind>5.5){
  vec2 radius=vec2(cos(f*6.283),sin(f*6.283));
  vec2 bluff=mat2(radius,vec2(-radius.y,radius.x))*pt*scale;
  p+=(VIEW_MATRIX*vec4(bluff.x,.016,bluff.y,0.)).xyz;
 }else{
  float u=pt.y+.5;
  float soft=kind<2.5?1.:.42;
  pt.x+=u*soft*(.051*sin(t*1.37)+.012*sin(t*3.4));
  pt.y+=.362-.118*smoothstep(.68,.992,INV_VIEW_MATRIX[2].y);
  p+=scale*vec3(pt,.086+u*.34);
  if(f>.51){UV.x=1.-UV.x;}
 }
 POSITION=PROJECTION_MATRIX*vec4(p,1.);
}

void fragment(){
 vec2 uv=UV;
 if(phase.y>.5){
  uv.y+=sin(phase.x+uv.x*5.2)*.085*smoothstep(.46,.92,1.-uv.x);
 }
 if(uv.y<0. || uv.y>1.){discard;}
 uv+=vec2(mod(kind,4.),floor(kind*.25));
 vec4 ink=texture(sheet,uv*vec2(.25,.5));
 if(ink.a<.42){discard;}
 vec3 wash=mix(vec3(.383,.48,.728),vec3(1.043,1.047,.981),sunlight);
 vec3 pigment=paper_dye(ink.rgb,sunlight)*paper_light(air,.56*sunlight*(1.-rain));
 if(phase.y>.5){
  float flicker=sin(phase.x*.57+uv.x*11.+uv.y*3.);
  pigment=mix(pigment,vec3(.216,.78,.801),.17);
  pigment+=vec3(.31,.29,.186)*smoothstep(.842,.962,flicker)*pigment.r;
 }
 pigment=print_stock(pigment,sunlight,UV.y);
 ALBEDO=pigment*wash*mix(vec3(1.),vec3(.81,.866,.963),rain)+vec3(.023,.039,.066)*(1.-pigment);
}
