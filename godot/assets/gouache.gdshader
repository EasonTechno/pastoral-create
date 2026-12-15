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
varying vec2 board;
varying float air;
varying float polished;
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
 loc=porcelain?VERTEX:p;
 // Preserve the direction of sawn timber even on moving mechanisms.
 vec3 dims=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 vec3 local=VERTEX*dims;
 vec3 n=abs(NORMAL);
 bool roof=n.y>=max(n.x,n.z);
 vec2 span=roof?dims.xz:(n.x>n.z?dims.zy:dims.xy);
 vec2 face=roof?local.xz:(n.x>n.z?local.zy:local.xy);
 board=(span.y>span.x?face.yx:face)+fract(dot(COLOR.rgb,vec3(8.41,3.46,1.26)));
 air=paper_sky(p.xz,clock);
 up=(MODEL_NORMAL_MATRIX*NORMAL).y;
 paint=COLOR.a;
}
void fragment() {
 vec3 ink=COLOR.rgb;
 float day=daylight;
 float sky=max(up,0.);
 float rim=1.-abs(dot(VIEW,NORMAL));
 float sun=day*(1.-.71*overcast);
 vec3 hue=paper_dye(ink,day);
 float grain_px=max(fwidth(board.x),fwidth(board.y));
 float broad=1.-smoothstep(.026,.061,grain_px);
 float enamel=smoothstep(.061,.26,ink.g-ink.r)*smoothstep(.14,.36,ink.b);
 float brass=smoothstep(.63,.89,ink.r)*smoothstep(.32,.52,ink.g-ink.b);
 float timber=smoothstep(.098,.217,ink.r-ink.g)*(1.-smoothstep(.71,.917,ink.r));
 polished=max(brass,.79*enamel);
 if(porcelain){
  // Powder glaze on the cheekbones and hat brims, with a thin bounce
  // below the jaw. No timber texture across skin or eyes.
  hue=mix(hue,vec3(1.,.929,.736),.154*smoothstep(.59,.717,rim));
  hue=mix(hue,vec3(.365,.469,.639),.113*smoothstep(.1,.42,-up));
  polished*=.49;
  // The costume is authored in a common rest pose. Bind the straw
  // rings and the stitched wind rose to that pose, not to the camera.
  vec3 delta=fwidth(loc);
  float stitch=max(.003,max(delta.x,max(delta.y,delta.z)));
  if(loc.y>1.423 && loc.y<1.692){
   float radius=length(loc.xz*vec2(1.,1.066));
   float straw=abs(fract(radius*18.4)-.5);
   float braid=1.-smoothstep(.076,.157+stitch*7.,straw);
   float band=1.-smoothstep(.009,.017+stitch,abs(radius-.553));
   float rim_line=1.-smoothstep(.003,.009+stitch,abs(radius-.576));
   float facing=smoothstep(.29,.68,up);
   float detail=1.-smoothstep(.01,.025,stitch);
   hue*=1.-facing*(.092*braid*detail+.156*band);
   hue+=vec3(.136,.097,.029)*facing*rim_line;
  }
  if(loc.z>.219 && length(ink-vec3(.286,.471,.635))<.042){
   vec2 pocket=abs(loc.xy-vec2(0.,.531));
   float star=max(pocket.x,pocket.y)+2.1*min(pocket.x,pocket.y);
   float needle=1.-smoothstep(.041,.049+stitch,star);
   float hem=1.-smoothstep(.003,.007+stitch,abs(pocket.y-.042));
   float sewn=(1.-smoothstep(.013,.03,stitch))*max(needle,hem*.64);
   hue=mix(hue,vec3(1.,.857,.443),sewn);
  }
 }else if(paint>.93){
  // Two offset ribbons of growth rings and a short dry stroke. Their
  // contrast fades before the smallest strokes become subpixel.
  float swell=sin(5.1*board.x+board.y*9.);
  float fibre=board.y*47.6+swell*1.24+sin(12.*board.x-board.y*5.)*.36;
  float annulus=sin(fibre);
  float score=smoothstep(.683,.915,annulus);
  float lift=smoothstep(.64,.87,sin(fibre+1.24));
  hue+=timber*broad*(vec3(.073,.043,.014)*lift-vec3(.094,.072,.038)*score)*(.68+.32*swell);
  // Raised enamel has one ivory band and a thinner reflected sky band.
  float ribbon=abs(fract(board.y*1.24+board.x*.45)-.5);
  float stripe=1.-smoothstep(.031,.059+grain_px,ribbon);
  float line=1.-smoothstep(.0,.013+grain_px,abs(ribbon-.109));
  hue+=polished*broad*(.38+.62*sky)*(.52+.48*sun)*(vec3(.153,.142,.103)*stripe+vec3(.078,.111,.135)*line);
 }
 // The gold leaf and backlit glass hold their warmth in cloud.
 float exposed=1.-smoothstep(.34,.77,brass);
 hue*=paper_light(air,(.42+.20*exposed)*sun);
 if(paint>.978 && paint<.998){
  hue=mix(hue,ink*vec3(1.19,1.061,.903),.49);
 }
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
 vec3 fill=mix(vec3(.313,.421,.716),vec3(.556,.626,.754),day);
 fill+=vec3(.071,.063,.082)*sky;
 fill+=vec3(.062,-.021,.016)*dusk;
 if (porcelain) { fill+=vec3(.118,.089,.057); }
 vec3 cool=vec3(.041,.061,.098)*(1.-hue)*(.46+.54*day);
 hue=print_stock(hue,day,up);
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
  if(valley_medium==1){mask=mix(.21,1.,smoothstep(.11,.81,ATTENUATION));}
  if(valley_medium==2){lit=.13+.94*step(.39,nl);mask=step(.53,ATTENUATION);}
  if(valley_medium==3){lit=.16+.54*step(.12,nl)+.46*step(.71,nl);}
  if(valley_medium==4){lit=.16+.58*step(.11,nl)+.27*step(.83,nl);mask=mix(.12,1.,step(.38,ATTENUATION));}
  vec3 warm=vec3(.397,.317,.203)+dusk*vec3(.212,.052,-.106);
  // Hard-edged burnish on the curved clockwork, mixed in after the
  // light cut so it moves across the facets with the view.
  float sheen=max(0.,dot(NORMAL,normalize(LIGHT+VIEW)));
  float hot=smoothstep(.866,.88,sheen);
  float pin=smoothstep(.961,.973,sheen);
  vec3 leaf=polished*(vec3(.055,.058,.054)*hot+vec3(.203,.175,.115)*pin);
  if(valley_medium==1){warm*=vec3(1.04,1.07,1.21);leaf*=.58;}
  if(valley_medium==2){leaf=step(.12,leaf)*vec3(.154,.135,.088);}
  if(valley_medium==3){warm*=vec3(1.18,1.09,.66);leaf*=1.59;}
  if(valley_medium==4){leaf*=.13;warm*=vec3(1.,1.03,1.1);}
  DIFFUSE_LIGHT+=leaf*mask*LIGHT_COLOR*(.34+.66*daylight);
  DIFFUSE_LIGHT+=((ALBEDO*warm+.017)*lit*mask*LIGHT_COLOR)
       *(.68+.32*daylight);
 } else {
  DIFFUSE_LIGHT+=(ALBEDO*vec3(.49,.38,.25)+.024)*LIGHT_COLOR
       *(.26+.74*cut)*min(ATTENUATION,.9);
 }
}
