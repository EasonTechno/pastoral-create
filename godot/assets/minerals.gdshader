shader_type spatial;
#include "res://assets/paper.gdshaderinc"
render_mode ambient_light_disabled, specular_disabled, cull_disabled;

uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float daylight=1.;
uniform float overcast=0.;
uniform float clock=0.;
uniform float ore=0.;
uniform float crystal=0.;
varying float phase;

varying float air;
void vertex() {
 air=paper_sky(MODEL_MATRIX[3].xz,clock);
 float overhead=smoothstep(.69,.988,INV_VIEW_MATRIX[2].y);
 float size=length(MODEL_MATRIX[0].xyz);
 float u=VERTEX.y+.5;
 vec3 anchor=MODELVIEW_MATRIX[3].xyz;
 vec3 offset=vec3(VERTEX.x*1.42,(u-.304-.205*overhead)*1.415,.396+u*.32);
 if(PROJECTION_MATRIX[3][3]<.5){
  offset.y=(u-.18)*1.29;
  offset.z=.069+VIEW_MATRIX[1].z*offset.y;
 }
 if(MODEL_MATRIX[0].z<-.1){UV.x=1.-UV.x;}
 phase=MODEL_MATRIX[0].x*5.+MODEL_MATRIX[0].z*3.;
 POSITION=PROJECTION_MATRIX*vec4(anchor+offset*size,1.);
 NORMAL=vec3(0.,1.,0.);
}

void fragment(){
 vec4 pigment=texture(sheet,UV);
 if(pigment.a<.45){discard;}
 float dusk=4.*daylight*(1.-daylight)*(1.-overcast);
 vec3 tone=paper_dye(pigment.rgb,daylight)*paper_light(air,.66*daylight*(1.-overcast))*mix(vec3(1.),vec3(.91,.952,1.055),overcast);
 vec3 fill=mix(vec3(.36,.412,.675),vec3(.811,.838,.866),daylight);
 // Run a narrow glint over the exposed facets, never over the matrix.
 float spot=fract(clock*.214+phase);
 float flash=1.-smoothstep(.018,.049,abs(spot*3.-.8-UV.x-.54*UV.y));
 float facet=smoothstep(.66,.88,max(pigment.r,pigment.g));
 vec3 gleam=vec3(.99,.998,.88)*flash*facet*.58*ore;
 float trail=1.-smoothstep(.006,.028,abs(spot*3.-.692-UV.x-.54*UV.y));
 gleam+=vec3(.242,.621,.886)*trail*facet*.38*ore;
 float energy=crystal*smoothstep(.44,.89,pigment.b)*(.58-.41*daylight+.106*sin(phase+clock*2.7));
 tone=print_stock(tone,daylight,abs(NORMAL.y));
 ALBEDO=tone;
 EMISSION=tone*(fill+vec3(.104,.008,-.051)*dusk)+vec3(.032,.047,.081)*(1.-tone)+gleam+energy*tone;
 EMISSION+=vec3(.045,.044,.042)*paper_tooth(FRAGCOORD.xy);
}
void light(){
 if(LIGHT_IS_DIRECTIONAL){
  DIFFUSE_LIGHT+=ALBEDO*vec3(.223,.207,.154)*(.76+.24*ATTENUATION)*LIGHT_COLOR;
 }else{
  DIFFUSE_LIGHT+=(ALBEDO*vec3(.362,.308,.184)+.018)*LIGHT_COLOR*ATTENUATION;
 }
}
