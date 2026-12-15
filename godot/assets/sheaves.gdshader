shader_type spatial;
#include "res://assets/paper.gdshaderinc"
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

// The card is anchored at the plot centre like the pick ray. Keeping the
// folded lower leaves in front of the soil allows a nearly vertical view.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock=0.;
uniform float daylight=1.;
uniform float overcast=0.;
uniform float flutter=.04;
varying float warmth;
void vertex(){
 vec2 anchor=MODEL_MATRIX[3].xz;
 float h=dot(anchor,vec2(1.51,.85));
 float w=sin(h+clock*1.90)+.39*sin(clock*3.44-anchor.x*.64+anchor.y);
 float lift=clamp(VIEW_MATRIX[1].z,0.,1.);
 float orth=PROJECTION_MATRIX[3][3];
 float offset=mix(.405,.39*sqrt(max(.036,1.-lift*lift)),orth);
 float tip=1.-UV.y;
 vec3 p=MODELVIEW_MATRIX[3].xyz;
 vec2 bound=VERTEX.xy*length(MODEL_MATRIX[0].xyz);
 bound.y*=1.+.045*sin(h*9.21);
 bound.x+=(.037*cos(h*3.6)+flutter*w)*tip*tip;
 p.xy+=bound+vec2(0.,offset);
 if (sin(h*3.37)<0.){UV.x=1.-UV.x;}
 p.z+=.355*orth;
 POSITION=PROJECTION_MATRIX*vec4(p,1.);
 NORMAL=normalize(vec3(.06,1.,.06));
 warmth=sin(h*2.3);
}
void fragment(){
 vec4 tex=texture(sheet,UV);
 if(tex.a<.48){ discard; }
 vec3 ink=tex.rgb*vec3(1.+warmth*.018,1.+warmth*.041,1.-warmth*.057);
 float day=daylight;
 vec3 fill=mix(vec3(.38,.435,.655),vec3(.796,.839,.902),day);
 fill*=mix(vec3(1.),vec3(.90,.97,1.025),overcast);
 fill+=vec3(.125,.016,-.035)*(4.*day*(1.-day));
 ink*=1.-.095*smoothstep(.62,.94,UV.y);
 ink=print_stock(ink,daylight,1.-UV.y);
 ALBEDO=ink;
 EMISSION=fill*ink+vec3(.034,.038,.078)*(1.-day);
 EMISSION+=vec3(.045,.044,.042)*paper_tooth(FRAGCOORD.xy);
}
void light(){
 if (LIGHT_IS_DIRECTIONAL) {
  DIFFUSE_LIGHT+=ALBEDO*LIGHT_COLOR*vec3(.209,.177,.115)*smoothstep(.12,.6,ATTENUATION);
 } else {
  DIFFUSE_LIGHT+=ALBEDO*LIGHT_COLOR*vec3(.355,.314,.265)*min(.92,ATTENUATION);
 }
}
