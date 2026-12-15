shader_type spatial;
#include "res://assets/paper.gdshaderinc"
render_mode cull_disabled, specular_disabled, ambient_light_disabled;

uniform sampler2D drawings: source_color,filter_linear_mipmap,repeat_disable;
uniform bool bough;
uniform float daylight=1.;
uniform float cloud=0.;
uniform float clock=0.;
uniform vec2 key=vec2(-.78,.45);
uniform int season=0;
uniform int plate=1;
varying float lamina;
varying float grade;
varying float tilt;
varying float grain;
varying float exposure;
varying float species;
varying float air;

void vertex(){
 // Camera-relative joint at the foot of each set. Local mesh Z contains
 // actual sloping creases and bent plates with gaps between them. The
 // camera sees a new gap and a different occluding edge on each turn.
 vec3 anchor=MODEL_MATRIX[3].xyz;
 float size=length(MODEL_MATRIX[0].xyz);
 vec2 facing=INV_VIEW_MATRIX[0].xz;
 float altitude=clamp(INV_VIEW_MATRIX[2].y,0.,1.);
 float seed=dot(anchor.xz,vec2(1.61,.943));
 float phase=seed+clock*1.68;
 float layer=UV2.x;
 float flex=bough?smoothstep(.26,3.4,VERTEX.y):smoothstep(.03,.94,VERTEX.y);
 float fold_direction=sin(seed*1.87)<0.?-1.:1.;
 float tilt_factor=plate==2?.91:(plate==4?.75:(plate==3?.86:.79));
 float turn=dot(facing,vec2(cos(seed),sin(seed)));
 float shadow=dot(facing,key);
 vec3 p=VERTEX;
 float lift=sqrt(max(.102,1.-altitude*altitude*tilt_factor*tilt_factor));
 float flutter=.76*sin(phase+.18*layer)+.24*cos(clock*3.76+seed);
 float breeze=(plate==4?.014:(plate==2?.022:(plate==3?.066:.049)));
 float span=bough?1.:.59;
 // Hinged planes always expose their painted sides, but far leaves
 // slide behind the crown when an azimuth is reversed.
 p.x*=fold_direction;
 p.x+=flex*breeze*flutter*span;
 p.x+=turn*p.z*(bough?.49:.62);
 p.x+=flex*(plate==3?.129:.056)*span*fold_direction;
 if(UV2.y< -1.){
  // A small pendulum under each branch, almost still at its hook.
  p.x+=.074*sin(phase*1.71+p.x*4.)*(1.-smoothstep(.19,1.67,p.y));
 }
 float depth=p.z;
 float ground=p.y;
 p.z=ground*altitude*tilt_factor+depth*lift+.042;
 p.y=ground*lift-depth*altitude*tilt_factor+.027;
 if(bough){
  float over=smoothstep(.71,1.,altitude);
  p.xy*=1.-.27*over;
  p.z*=1.-.15*over;
 } else {
  // Keep the paper rose over its own square when seen from overhead.
  p.y+=.046;
  p.z+=.104;
 }
 vec3 eye=MODELVIEW_MATRIX[3].xyz+p*size;
 POSITION=PROJECTION_MATRIX*vec4(eye,1.);
 NORMAL=vec3(0.,1.,0.);
 lamina=layer;
 grade=flex;
 species=UV2.y;
 grain=sin(seed*11.382);
 exposure=shadow;
 tilt=clamp(NORMAL.x+COLOR.r*2.-1.,-1.,1.)*fold_direction;
 air=paper_sky(anchor.xz,clock);
}
void fragment(){
 vec4 cut=texture(drawings,UV);
 bool charm=species< -1.;
 if(!charm && cut.a<.431){discard;}
 vec3 ink=charm?COLOR.rgb:cut.rgb;
 float y=dot(ink,vec3(.28,.58,.14));
 if(bough && !charm){
  if(season==1){ink=mix(ink,ink*vec3(.74,.96,.89),.79);}
  if(season==2 && species<.87){
   float warmth=.54+.34*species+.10*grain;
   vec3 maple=mix(vec3(.133,.109,.173),vec3(1.,.347,.059),smoothstep(.09,.54,y));
   maple=mix(maple,vec3(1.,.859,.51),smoothstep(.52,.81,y));
   ink=mix(ink,maple,warmth*smoothstep(.13,.41,grade));
  }
  if(season==3){
   vec3 frost=mix(vec3(.125,.234,.341),vec3(.875,.975,.987),smoothstep(.049,.566,y));
   frost=mix(frost,vec3(.985,.987,.979),smoothstep(.52,.75,y));
   ink=mix(ink,frost,.953*smoothstep(.13,.41,grade));
  }
 }
 float light=daylight*(1.-.56*cloud);
 float rise=clamp(.5+exposure*tilt,.08,.97);
 vec3 dark=mix(vec3(.14,.225,.451),vec3(.23,.197,.335),daylight);
 float notch=(1.-lamina)*(plate==2?.17:(plate==4?.22:.084));
 ink=mix(ink,dark*ink,notch*grade);
 if(plate==4){
  // Key light separates the folded halves. Leave a warm lit edge
  // and use the cut geometry's own facet slopes to shape the bounce.
  ink*=mix(vec3(.762,.804,.902),vec3(1.174,1.108,.99),rise);
  ink+=vec3(.036,.025,.012)*grade*max(0.,rise-.42);
 }else if(plate==1){
  ink=mix(ink,vec3(1.,.923,.816),.046*light*(1.+grain));
 }else if(plate==3){
  ink+=vec3(.035,.017,-.029)*grain*grade;
  ink*=vec3(1.+.084*rise,.934+.16*rise,1.081-.114*rise);
 }
 ink*=paper_light(air,.72*light);
 ink*=1.+grain*.061;
 ALBEDO=ink;
 vec3 bounce=mix(vec3(.298,.365,.63),vec3(.789,.819,.853),daylight);
 bounce=mix(bounce,vec3(.664,.747,.84),daylight*.39*cloud);
 bounce+=vec3(.138,.015,-.053)*(4.*daylight*(1.-daylight));
 EMISSION=ink*bounce+vec3(.027,.035,.068)*(1.-daylight);
 if(charm){
  float glow=.89+.11*sin(clock*2.83+grain*5.);
  EMISSION+=ink*glow*(1.17-daylight);
 }
 EMISSION+=vec3(.031,.035,.029)*paper_tooth(FRAGCOORD.xy);
}
void light(){
 if(LIGHT_IS_DIRECTIONAL){
  DIFFUSE_LIGHT+=ALBEDO*vec3(.221,.19,.151)*(.52+.48*ATTENUATION)*LIGHT_COLOR;
 }else{
  DIFFUSE_LIGHT+=(ALBEDO*vec3(.318,.29,.191)+.011)*LIGHT_COLOR*ATTENUATION;
 }
}
