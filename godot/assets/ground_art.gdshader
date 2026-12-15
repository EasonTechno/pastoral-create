shader_type spatial;
#include "res://assets/paper.gdshaderinc"
render_mode ambient_light_disabled, specular_disabled;

#include "res://assets/ground_layout.gdshaderinc"

vec3 pasture(vec3 hue,vec2 p,float r,float d,float aa){
 // Paint broken runs of colour across field boundaries, then scatter
 // little pairs of brush marks between the three-dimensional stems.
 vec2 q=plane;
 vec3 snow_hue=hue;
 vec2 waves=sin(vec2(q.x*.88+q.y*1.38,q.y*.65-q.x*.47)+clock*vec2(.17,-.12));
 float stroke=waves.x*.52+waves.y;
 // Moss ribbons beneath the orchard. The ink follows the map,
 // crossing tile boundaries, unlike the tufts of raised grass.
 vec2 arc=sin(q*vec2(3.73,5.71)+waves.yx*2.3);
 float tuft=stroke+.15*arc.x+.21*arc.y;
 if(region>.5){
  float veil=smoothstep(-.18,.8,tuft);
  hue=mix(hue*vec3(.81,.86,1.21),vec3(.76,.893,.733),veil*.78);
  hue=mix(hue,vec3(.969,.717,.675),.49*smoothstep(1.,1.49,tuft));
 }else{
  hue*=mix(vec3(.952,.995,1.),vec3(1.143,1.075,.916),.69*smoothstep(.57,.64,tuft));
 }
 float light=smoothstep(.36,.53,stroke);
 hue=hue*mix(vec3(.979,.99,.981),vec3(1.109,1.06,.88),light);
 hue=mix(hue,hue*vec3(.744,.916,1.042),.76*ink(stroke+.76,.10));
 if(snowpack>.5){
  hue=snow_hue*mix(vec3(.834,.907,1.034),vec3(1.038,1.021,1.019),smoothstep(-.52,.29,tuft));
  hue=mix(hue,vec3(.981,1.,1.),.56*smoothstep(.79,.91,tuft));
 }
 vec2 spot=p-vec2(.50*r-.25,.46*fract(27.*r)-.23);
 // Frost rosettes have six rays and a broken ice-blue rim.
 if(snowpack>.5 && r>.891){
  vec2 crystal=abs(spot);
  float stem=min(crystal.x,abs(dot(crystal,vec2(.5,-.866))));
  float edge=length(crystal)-.142;
  hue=mix(hue,vec3(.605,.753,.896),.74*ink(max(stem-.023,edge),aa));
  hue=mix(hue,vec3(.995,1.,1.),ink(max(stem-.012,edge+.019),aa));
 }
 float shade=bead(spot,vec2(.62,1.38),.116,aa);
 hue*=1.-shade*.036;
 if(r<.73){
  float m=box(spot+vec2(.06+.49*spot.y,.012),vec2(.032,.066),.018);
  m=min(m,box(spot-vec2(.048+.56*spot.y,.014),vec2(.029,.048),.016));
  hue*=1.-.144*ink(m,aa);
  hue=mix(hue,vec3(1.,.996,.72),.53*ink(box(spot+vec2(.17,-.07),vec2(.046,.025),.025),aa));
 }else{
  float l=bead(spot,vec2(.7,1.),.046,aa);
  l+=bead(spot-vec2(.122,.063),vec2(.9,1.),.031,aa);
  hue=mix(hue,vec3(.99,.995,.779),.77*l);
 }
 // Fine broken strokes run with the grass, gathering on the shoulders
 // of the hummocks. Fade out before the far camera can alias them.
 if(snowpack<.5){
  vec2 bundle=vec2(q.x*2.85+.37*q.y,q.y*2.09+.19*q.x);
  vec2 tuft_id=floor(bundle);
  float wind=fract(dot(tuft_id,vec2(.6821,.7831)));
  vec2 sprig=(fract(bundle)-.5)*vec2(.34,.47);
  sprig.x+=(wind-.5)*.13+sprig.y*(.394+.26*stroke);
  float nick=abs(sprig.x)+.39*abs(sprig.y)-.031;
  float tip=ink(nick,aa)*smoothstep(-.62,.42,tuft+wind*.61);
  hue=mix(hue,vec3(.988,.964,.549),tip*(.19+.284*wind)*(1.-smoothstep(.029,.052,aa)));
  hue*=mix(vec3(.852,.936,.991),vec3(1.051,1.032,.974),smoothstep(-.12,.11,tuft));
 }
 // Bright grass lip over the dark illustrated contour of a bluff.
 hue=mix(hue,hue*vec3(1.19,1.094,.92),.86*ink(d-.086,aa));
 hue=mix(hue,hue*vec3(.57,.673,.684),ink(d-.027,aa));
 return hue;
}

// Offset rows of ochre pavers, with a chipped arris and a pale bevel.
// Keep the central carriageway worn to bare clay away from the market.
vec3 paving(vec3 clay,vec2 q,float amount,float aa){
 vec2 mapped=vec2(q.x+.016*sin(q.y*7.2),q.y+.023*sin(q.x*4.1))*vec2(1.236,2.61);
 mapped.x+=.53*floor(mapped.y);
 float seed=fract(dot(floor(mapped),vec2(.3917,.8343)));
 vec2 uv=(fract(mapped)-.5)*vec2(.807,.381);
 vec2 sizes=vec2(.396,.182)-vec2(.018,.006)*seed;
 float face=box(uv,sizes,.055+.044*seed);
 float top=box(uv+vec2(.022,.031),sizes,.086);
 vec3 base=mix(clay*vec3(.864,.795,.855),vec3(1.,.895,.633),.354+.376*seed);
 vec3 brick=mix(clay*vec3(.714,.657,.67),base,ink(face,aa));
 brick=mix(brick,vec3(1.,.941,.703),.69*ink(face,aa)*ink(-top,aa));
 return mix(clay,brick,amount);
}

vec3 path(vec3 hue,vec2 p,float r,float d,float aa){
 vec2 q=plane;
 // An irregular turf line along paths. At intersections only the
 // outside sides of the crossroads have a raised rim.
 float err=.021*sin((q.x+q.y)*9.3)+.013*sin((q.x-q.y)*22.);
 d+=err;
 hue=mix(hue,vec3(.951,.774,.514),.64);
 // Spalled sandstone edging, each sett a slightly different length.
 float offset=q.x+q.y+.061*sin(5.3*(q.x-q.y));
 float brick=abs(fract(offset*1.76)-.5);
 float edge=max(abs(d-.137)-.084,.35*(brick-.426));
 hue=mix(hue,vec3(.665,.403,.259),.52*ink(edge-.033,aa));
 hue=mix(hue,vec3(.966,.764,.469),.88*ink(edge,aa));
 hue=mix(hue,vec3(1.,.938,.722),.68*ink(edge,aa)*ink(d-.098,aa));
 float rut=sin(q.x*2.52+q.y*.84)*.51+sin(q.x*.76+q.y*3.3)*.4;
 hue*=1.-.049*ink(rut+.32,.16);
 float court=houses*(1.-smoothstep(2.08,4.69,length(q+vec2(0.,1.47))));
 float lane=smoothstep(.165,.287,d)*(.14+.19*smoothstep(.04,.14,rut)+.48*court);
 hue=paving(hue,q,lane,aa);
 vec2 c=p-vec2(.37*fract(9.*r)-.185,.39*fract(17.*r)-.195);
 float seed=fract(r*27.);
 c.y+=(seed-.5)*.48*c.x;
 if(r<.39){
  vec2 size=vec2(.086+.089*seed,.073+.051*r);
  float gap=box(c,size,.067);
  c.x*=r<.2 ? -1. : 1.;
  gap=min(gap,box(c-vec2(.195,-.122),vec2(.062,.046),.043));
  gap=min(gap,box(c+vec2(.176,.119),vec2(.041,.032),.035));
  float stones=ink(gap,aa);
  hue*=1.-.13*ink(gap-.029,aa);
  hue=mix(hue,vec3(.991,.832,.553),stones*(.87-.27*seed));
  hue=mix(hue,vec3(.993,.915,.637),.8*stones*step(c.y,-size.y+.032));
 }else{
  float grain=box(c,vec2(.047+.046*seed,.026),.025);
  grain=min(grain,box(c+vec2(.116,.083),vec2(.033,.027),.025));
  hue*=1.+(.19-.34*step(.65,r))*ink(grain,aa);
 }
 hue*=1.-.093*ink(d-.136,aa);
 hue=mix(hue,vec3(.508,.374,.259),.75*ink(d-.055,aa));
 hue=mix(hue,vec3(.978,.826,.598),.72*ink(d-.019,aa));
 return hue;
}

vec3 dune(vec3 hue,vec2 p,float r,float d,float aa){
 // Red sand, layers of ochre and wind-polished mica. Ridges and their
 // shorter windward streaks share a phase all the way up to a bluff.
 vec2 q=plane;
 float drift=sin(1.347*q.y+.52*q.x)+.36*sin(q.x*2.7-q.y*.35);
 float crest=q.x*.723-q.y*1.421+drift*.952+.082*sin(q.y*6.3+q.x);
 float band=sin(crest);
 vec2 striation=sin(vec2(3.18,6.36)*crest+vec2(.87,.26)*drift);
 hue=mix(hue,vec3(.967,.668,.377),.7);
 hue*=mix(vec3(.917,.783,.859),vec3(1.054,1.12,1.034),smoothstep(-.96,.46,band+.21*drift));
 hue=mix(hue,vec3(.67,.306,.248),.267*ink(band+1.03-.2*drift,aa*2.8));
 hue=mix(hue,vec3(1.,.875,.553),.72*ink(abs(band-.76)-.065+.13*striation.x,aa*3.4));
 hue*=1.-.084*ink(striation.x+.865+.125*striation.y,aa*8.1);
 vec2 spot=p-vec2(.38*r-.19,.38*fract(9.*r)-.19);
 spot.x-=.45*spot.y;
 float nugget=min(box(spot,vec2(.081,.056),.055),box(spot+vec2(.142,.117),vec2(.046,.034),.027));
 hue=mix(hue,vec3(.658,.325,.242),.72*ink(nugget-.04,aa)*step(r,.26));
 hue=mix(hue,vec3(1.,.84,.48),ink(nugget,aa)*step(r,.26));
 hue=mix(hue,vec3(1.,.846,.536),.86*ink(d-.104+.037*drift,aa));
 hue=mix(hue,vec3(.553,.24,.217),.91*ink(d-.046,aa));
 return hue;
}

vec3 field(vec3 hue,vec2 p,float r,float wet,float aa){
 // A single tile contains three crowned furrows. The dark keyline
 // separates adjacent beds, even without a ground-selection overlay.
 float x=p.x+sin(p.y*6.+r*9.)*.011;
 vec2 q=vec2(fract(x*3.1+.5)-.5,p.y);
 float bed=box(p,vec2(.479),.062);
 float row=box(vec2(q.x*.315,q.y),vec2(.133,.41),.066);
 vec3 lo=mix(vec3(.33,.182,.15),vec3(.218,.149,.147),wet);
 vec3 hi=mix(vec3(.945,.646,.345),vec3(.662,.403,.244),wet);
 vec3 earth=mix(hue,hi,.15+r*.11);
 hue=mix(lo,mix(lo,earth,.68),ink(bed,aa));
 hue=mix(hue,mix(lo,earth,.37),ink(row-.026,aa));
 hue=mix(hue,earth,ink(row,aa));
 hue=mix(hue,hi,.62*ink(row+.015,aa)*ink(q.x+.138,.05));
 hue=mix(hue,lo,.26*ink(row,aa)*ink(.251-q.x,.04));
 vec2 fleck=q;
 fleck.x+=.184*sin(floor(3.1*x+.5)*5.+r*30.);
 fleck.y=fract(q.y*2.75+r+.18)-.5;
 float dots=bead(fleck,vec2(.39,.31),.037,aa);
 hue=mix(hue,lo,.54*dots);
 if(wet>.5){
  float puddle=ink(box(fleck-vec2(.08,.153),vec2(.111,.037),.048),aa*2.);
  hue=mix(hue,vec3(.552,.721,.785),puddle*.65);
 }
 return hue;
}

vec3 pond(vec3 hue,vec2 p,float r,float d,float aa){
 // Cel reflections travel along the channel at two speeds. Foam and
 // lily pads are evaluated in place on the top of the water column.
 vec2 q=plane;
 float tide=sin(q.x*1.81+q.y*1.09-clock*.62);
 float billow=sin(q.x*4.89-q.y*1.9+clock*1.14);
 float band=sin(q.y*8.7+tide+q.x*1.17+clock*1.32-.47*billow);
 float foam=sin((q.x+q.y)*9.2+clock*1.67);
 float shore=d+.051*tide+.018*foam;
 float bed=sin(1.873*q.x+1.48*q.y+.66*tide)+.75*sin(4.28*q.y-1.21*q.x-.62*billow);
 if(region>.5){
  hue=region>1.5 ? vec3(.164,.669,.84) : vec3(.424,.692,.87);
 }
 hue*=mix(vec3(.467,.738,.895),vec3(1.074,1.133,1.062),smoothstep(-1.12,.94,bed));
 float rill=abs(foam+band+.21*tide);
 hue=mix(hue,vec3(.578,.985,.982),.34*ink(rill-.113,aa*8.)*smoothstep(.22,.71,bed));
 hue*=mix(vec3(.564,.832,.925),vec3(.847,.998,1.023),smoothstep(-.05,.07,tide+billow+band*.45));
 // The scales of two overlapping caustic fans are immersed below
 // the surface. Use one pair of analytic arcs instead of noise taps.
 vec2 current=q*vec2(1.21,1.79)+vec2(.146*billow,.153*tide-.26*clock);
 vec2 fan=fract(current)-.5;
 vec2 next=fract(current+.5)-.5;
 float arch=fan.y-.245+1.13*fan.x*fan.x;
 float echo=next.y-.245+1.13*next.x*next.x;
 float scales=ink(min(abs(arch),abs(echo))-.029,aa*2.4);
 hue=mix(hue,vec3(.142,.299,.584),.41*(1.-smoothstep(-.95,-.34,bed)));
 hue+=vec3(.124,.182,.131)*scales*smoothstep(-.59,.43,bed+.4*tide);
 float seam=ink(abs(shore-.268+.042*billow)-.031,aa)*smoothstep(-.71,.03,foam);
 hue=mix(hue,vec3(.896,1.,.919),seam*.84);
 hue=mix(hue,vec3(.52,.919,.83),.46*ink(shore-.43,aa));
 hue=mix(hue,vec3(.672,.974,.861),.50*ink(shore-.235,aa));
 hue=mix(hue,vec3(.992,1.,.901),.91*ink(shore-.125,aa));
 hue=mix(hue,vec3(.146,.476,.526),.92*ink(d-.056,aa));
 float wave=abs(band-.24)-.109+.12*billow;
 hue=mix(hue,vec3(.883,.999,1.),.54*ink(wave,aa*8.7)*smoothstep(-.18,.28,tide));
 float flash=sin(clock*2.7+r*211.);
 vec2 gleam=p-vec2(.48*r-.24,.45*fract(r*17.)-.248+.034*tide);
 vec2 spark=abs(gleam);
 float star=min(max(spark.y+.21*spark.x-.031,spark.x-.153),
                max(spark.x+.26*spark.y-.028,spark.y-.11));
 float wink=1.-smoothstep(.032,.183,length(gleam));
 hue+=vec3(.546,.352,.083)*wink*smoothstep(.56,.94,flash);
 hue=mix(hue,vec3(1.,1.,.969),ink(star,aa)*smoothstep(.47,.95,flash));
 // White gouache splash, rippling away from the undershot waterwheel.
 if(houses>.5){
  vec2 wake=q-vec2(7.15,-10.69);
  float m=length(wake*vec2(.84,1.12));
  float foam_age=fract(-paddle/6.283185307-m*.979);
  float crest=1.-smoothstep(.02,.089,abs(foam_age-.5+.154*billow));
  float splatter=step(.22,foam+.52*band);
  float spray=(crest+splatter*.39)*(1.-smoothstep(.21,1.17,m));
  hue=mix(hue,vec3(.98,1.,.91),clamp(spray,0.,1.));
 }
 if(r>.83 && info.z<.8 && region<1.5){
  float seed=fract(r*53.);
  vec2 lily=p-vec2(.038*billow-.107,.034*tide+.096*seed);
  vec2 axis=normalize(vec2(fract(39.*r)-.5,seed-.44));
  lily=mat2(axis,vec2(-axis.y,axis.x))*lily*(.96+.41*seed);
  vec2 bud=p-vec2(.244+.024*tide,-.147+.03*billow);
  hue=mix(hue,vec3(.188,.531,.385),bead(bud,vec2(1.,1.11),.12,aa));
  hue=mix(hue,vec3(.57,.79,.33),bead(bud+vec2(.01,.021),vec2(1.,1.11),.094,aa));
  float pad=bead(lily,vec2(.91,1.),.252,aa);
  float notch=step(abs(lily.y+.14*lily.x),lily.x*.36);
  hue=mix(hue,vec3(.12,.472,.423),bead(lily-vec2(.018,.04),vec2(.91,1.),.264,aa)*.64);
  hue=mix(hue,vec3(.283,.645,.356),pad*(1.-notch));
  hue=mix(hue,vec3(.643,.841,.348),bead(lily+vec2(.034,.026),vec2(.91,1.),.20,aa)*(1.-notch));
  if(r>.89){
   lily+=vec2(.08,.065);
   vec2 diag=vec2(lily.x-lily.y,lily.y+lily.x)*.7071;
   float bloom=min(box(abs(lily),vec2(.127,.043),.036),box(abs(lily),vec2(.043,.127),.036));
   bloom=min(bloom,box(diag,vec2(.145,.051),.045));
   bloom=min(bloom,box(diag,vec2(.051,.145),.045));
   hue=mix(hue,vec3(1.,.583,.698),ink(bloom,aa));
   hue=mix(hue,vec3(1.,.933,.901),ink(bloom+.026,aa));
   hue=mix(hue,vec3(1.,.675,.163),bead(lily,vec2(1.),.046,aa));
  }
 }
 return hue;
}

#include "res://assets/ground_finish.gdshaderinc"
