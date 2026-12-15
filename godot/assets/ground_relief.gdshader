shader_type spatial;
#include "res://assets/paper.gdshaderinc"
render_mode ambient_light_disabled, specular_disabled;

#define TACTILE_GROUND
#include "res://assets/ground_layout.gdshaderinc"

// Fibre and stroke data are stock maps shared by the whole village. In
// contrast to a screen-space paper grain these passes stay anchored in the
// earth. Coordinates are folded per 1024 world units by the layout pass.
uniform sampler2D fibre:filter_linear,repeat_enable;
uniform sampler2D oil:filter_linear,repeat_enable;
const vec3 BLACK=vec3(.046,.147,.219);
const vec3 PARCHMENT=vec3(.997,.919,.696);
const vec3 TISSUE=vec3(.986,.979,.894);
const vec3 PALE=vec3(.672,.896,.887);
const vec3 CYAN=vec3(.144,.727,.759);

float vein(vec2 p){
 return sin(dot(p,vec2(.687,1.33)))+.68*sin(dot(p,vec2(1.71,-.51)));
}

// Granulation at the edge of an uneven pool of wet colour. The irregular
// edge repeats at different scales in a meadow and on a clay walkway.
vec3 bloom(vec3 paint,vec3 tint,vec2 q,float intensity,float strength){
 vec4 granule=texture(fibre,q*.0625)-.5;
 vec4 pool=texture(fibre,q*.015625+vec2(.31,.47))-.5;
 float tide=.67*pool.r+.43*granule.r+.17*pool.b+.34*intensity;
 float lip=1.-smoothstep(.013,.069,abs(tide+.074));
 float spread=smoothstep(-.146,.173,tide);
 vec3 pigment=mix(paint,tint,spread);
 pigment-=lip*strength*vec3(.112,.088,.036);
 float dry=smoothstep(.223,.392,granule.r+pool.a*.68);
 pigment=mix(pigment,TISSUE,dry*.44*strength);
 return pigment+strength*(pool.g*.043+granule.r*.091+granule.g*.038);
}

// A compound chisel cut. The spine remains broad, but the blade tapers
// off at both ends. Width is bounded to suppress crawling when zoomed out.
float gouge(vec2 q,float aa){
 vec2 cell=floor(q);
 vec2 d=fract(q)-.5;
 float t=fract(dot(cell,vec2(.3297,.7281)));
 float notch=abs(d.x+.123*t+.277*d.y)-.123+.678*d.y*d.y;
 return ink(notch,aa)*smoothstep(.18,.753,t);
}

// The bristle direction follows the grain of the land. Streaks are narrow
// in the troughs of a furrow but swept out wide across open grass.
vec3 bristle(vec3 hue,vec2 q,vec3 warm,vec3 cool,float scale){
 vec4 dab=texture(oil,q*vec2(.026,.048)*scale)-.5;
 vec4 fleck=texture(oil,q.yx*.086*scale+vec2(.33,.26))-.5;
 float v=.64*dab.w+.29*fleck.w+.42*dab.z+.21*fleck.z;
 vec3 pigment=mix(hue,cool,.624*(1.-smoothstep(-.46,-.05,v)));
 pigment=mix(pigment,warm,.73*smoothstep(.064,.446,v));
 return pigment+vec3(.12,.10,.09)*(dab.z+.46*fleck.z);
}

vec3 pasture(vec3 hue,vec2 p,float r,float d,float aa){
 vec2 q=plane;
 float slope=vein(q*.72);
 float drift=sin(q.y*2.16-q.x*.72+.63*slope+clock*.15);
 float wind=.58*slope+.26*drift;
 if(snowpack>.5){
  hue=vec3(.866,.924,.942);
 }
 if(valley_medium==1){
  // Painted wet into wet. Yellow light falls across a cooler underwash.
  vec3 grass=mix(vec3(.634,.793,.453),hue,.58);
  vec3 spruce=mix(vec3(.241,.572,.513),grass,.28);
  vec3 lime=mix(vec3(.974,.912,.543),grass,.306);
  if(snowpack>.5){
   spruce=vec3(.647,.791,.92);
   lime=TISSUE;
  }
  hue=mix(bloom(spruce,lime,q,wind,1.),hue,.217);
  float nick=gouge(q*vec2(3.,2.)+vec2(drift*.237,.173*slope),aa*3.);
  hue=mix(hue,TISSUE,.61*nick*smoothstep(-.21,.42,slope));
  hue=mix(hue,vec3(.206,.446,.477),ink(d-.049+.036*drift,aa*2.)*.57);
 }else if(valley_medium==2){
  // Dry cut marks gather at the foot of the slope. Dark and light
  // silhouettes alternate; only a handful of values are printed.
  vec3 meadow=mix(vec3(.193,.509,.411),hue,.214);
  vec3 field=mix(vec3(.658,.737,.298),hue,.117);
  vec3 navy=vec3(.049,.308,.321);
  if(snowpack>.5){
   meadow=vec3(.521,.761,.796);
   field=PARCHMENT;
   navy=vec3(.297,.526,.682);
  }
  float cut=wind+.073*sin(dot(q,vec2(4.26,3.9)));
  float spot=smoothstep(-.53,-.5,cut);
  hue=mix(navy,meadow,spot);
  hue=mix(hue,field,.9*smoothstep(.269,.313,cut));
  float fleck=gouge(vec2(3.5*q.x+.42*q.y,2.6*q.y)+vec2(.39*drift,.59*slope),aa*3.);
  hue=mix(hue,mix(PARCHMENT,BLACK,step(.32,cut)),.73*fleck*(1.-smoothstep(.048,.085,aa)));
  float hatch=abs(fract(5.42*q.x+3.74*q.y+.67*drift)-.5);
  hue=mix(hue,BLACK,.64*ink(hatch-.094,aa*6.)*(1.-smoothstep(-.6,-.29,cut)));
  hue=mix(hue,PARCHMENT,ink(abs(d-.102)-.029,aa));
  hue=mix(hue,BLACK,ink(d-.047,aa));
 }else if(valley_medium==3){
  vec3 shadow=vec3(.12,.293,.492);
  vec3 light=vec3(.983,.825,.146);
  if(snowpack>.5){shadow=vec3(.348,.471,.82);light=TISSUE;}
  hue=mix(mix(shadow,hue,.36),mix(hue,light,.397),smoothstep(-.72,.636,wind));
  vec2 stroke=vec2(q.y+.17*q.x+.153*drift,q.x+.37*slope);
  hue=bristle(hue,stroke,light,shadow,1.);
  hue=mix(hue,shadow,.68*ink(d-.068+.028*drift,aa));
 }else{
  // Matt paper fields. Wide die-cut undulations and cast strips retain
  // the colour of a large sheet between the clusters of folded blades.
  vec3 green=mix(vec3(.613,.775,.405),hue,.54);
  if(snowpack>.5){green=hue;}
  float t=wind+.117*sin(q.x*3.11)*sin(q.y*2.97);
  hue=green*mix(vec3(.723,.863,.985),vec3(1.),smoothstep(-.21,-.19,t));
  hue*=1.-.087*ink(abs(t+.27)-.06,.065);
  hue=mix(hue,hue*vec3(1.177,1.093,.925),smoothstep(.638,.66,t));
  hue=mix(hue,mix(hue,PARCHMENT,.51),ink(d-.066,aa));
  hue=mix(hue,vec3(.194,.398,.311),ink(d-.028,aa));
 }
 return hue;
}

vec3 path(vec3 hue,vec2 p,float r,float d,float aa){
 vec2 q=plane;
 float slope=vein(q*1.06);
 float ridge=.019*sin(dot(q,vec2(4.3,7.2)))+.009*sin(q.x*23.);
 float edge=d+ridge;
 float across=step(min(border.z,border.w),min(border.x,border.y));
 vec2 grain=mix(q.yx,q,across);
 float position=grain.x;
 if(valley_medium==1){
  hue=bloom(vec3(.821,.574,.387),vec3(1.,.944,.786),q,slope*.59+.26,.82);
  hue=mix(hue,vec3(.546,.442,.411),.47*ink(edge-.16+.036*slope,aa*1.8));
  hue=mix(hue,vec3(.731,.813,.469),.67*ink(edge-.062,aa));
  vec2 pebble=p-vec2(.42*r-.21,.3*fract(r*9.)-.15);
  hue=mix(hue,TISSUE,.68*ink(box(pebble,vec2(.184,.09)*r,.046),aa));
 }else if(valley_medium==2){
  vec2 pt=vec2(q.x*1.304,q.y*2.23);
  pt.x+=.5*floor(pt.y);
  float grain_id=fract(dot(floor(pt),vec2(.31787,.6543)));
  float gap=box(fract(pt)-.5,vec2(.477,.447),.08);
  hue=mix(vec3(.792,.604,.192),PARCHMENT,.558+.076*slope);
  hue=mix(hue,vec3(.794,.425,.199),.68*ink(-gap,aa*2.)*step(.6,grain_id));
  float x=abs(fract(position*2.+.17)-.5);
  hue=mix(hue,BLACK,ink(edge-.218,aa));
  hue=mix(hue,vec3(.817,.264,.172),ink(edge-.159,aa)*ink(x-.435,aa*2.));
  hue=mix(hue,PARCHMENT,ink(abs(edge-.108)-.021,aa)*ink(x-.394,aa*2.));
  hue=mix(hue,BLACK,ink(edge-.048,aa));
 }else if(valley_medium==3){
  vec3 amber=vec3(.946,.557,.114);
  hue=mix(amber,vec3(1.,.822,.361),smoothstep(-.97,.72,slope));
  hue=bristle(hue,vec2(.33*q.x+.94*q.y,.94*q.x-.33*q.y)+vec2(.19*slope,.084*slope),vec3(1.,.972,.619),vec3(.564,.228,.321),.94);
  hue=mix(hue,vec3(.542,.234,.246),ink(edge-.135,aa)*.62);
  hue=mix(hue,vec3(.976,.811,.304),ink(edge-.042,aa));
 }else{
  hue=vec3(.976,.776,.487)*(.991+.038*slope);
  float l=d+.047*cos(TAU*position*2.);
  hue=mix(hue,vec3(.654,.373,.264),.55*ink(l-.264,.114));
  hue=mix(hue,vec3(.542,.266,.213),ink(l-.199,aa));
  hue=mix(hue,vec3(1.,.866,.624),ink(l-.151,aa));
  hue=mix(hue,vec3(.825,.451,.237),ink(l-.093,aa));
  float notch=max(abs(l-.341)-.011,abs(fract(position*4.)-.5)-.297);
  hue=mix(hue,vec3(.641,.313,.19),.63*ink(notch,aa));
 }
 return hue;
}

vec3 dune(vec3 hue,vec2 p,float r,float d,float aa){
 vec2 q=plane;
 float layers=vein(q*.68);
 float ridge=sin(1.37*q.x-1.513*q.y+.62*layers);
 vec3 light=vec3(1.,.824,.557);
 vec3 clay=vec3(.846,.413,.244);
 if(valley_medium==1){
  hue=bloom(clay,TISSUE,q,layers,.82);
 }else if(valley_medium==2){
  hue=mix(clay,light,step(-.32,ridge));
  float crest=fract(layers*1.849);
  hue=mix(hue,BLACK,.83*ink(abs(crest-.33)-.089,aa*4.)*step(.67,ridge));
 }else if(valley_medium==3){
  hue=bristle(mix(clay,light,.54+.34*ridge),q+vec2(.19*layers,.037*ridge),light,vec3(.573,.254,.373),.92);
 }else{
  hue=mix(clay,light,.19*step(-.47,ridge)+.56*step(.26,ridge));
  hue*=1.-.13*ink(abs(ridge-.232)-.047,aa);
 }
 hue=mix(hue,clay*.68,ink(d-.038,aa));
 return hue;
}

vec3 field(vec3 hue,vec2 p,float r,float wet,float aa){
 vec3 dry=vec3(.747,.374,.167);
 vec3 rain=vec3(.411,.23,.192);
 if(valley_medium==1){dry=vec3(.815,.534,.337); rain=vec3(.496,.381,.373);}
 if(valley_medium==2){dry=vec3(.584,.426,.29); rain=vec3(.259,.187,.224);}
 if(valley_medium==3){dry=vec3(.885,.469,.109); rain=vec3(.48,.274,.38);}
 if(valley_medium==4){dry=vec3(.821,.472,.275); rain=vec3(.529,.262,.209);}
 float tile_edge=box(p,vec2(.476),.079);
 hue=mix(dry,rain,wet);
 hue*=.58+.42*ink(tile_edge,aa);
 float line=abs(fract((p.x+.152)*3.29)-.5);
 hue*=.82+.18*ink(line-.423,aa);
 if(valley_medium==1){hue=bloom(hue*.68,hue*1.28,plane,0.,.64);}
 if(valley_medium==3){hue=bristle(hue,plane.yx,vec3(.893,.563,.294),vec3(.443,.189,.194),1.1);}
 float leaf=smoothstep(.014,.71,info.z);
 hue*=mix(vec3(1.),vec3(.685,.76,.843),leaf);
 if(valley_medium==2){hue=mix(hue,BLACK,.46*leaf);}
 hue=mix(hue,vec3(.951,.739,.442),ink(abs(tile_edge+.031)-.009,aa)*(.47-.26*leaf));
 return hue;
}

// Two courses of overlapping scales. The second row is cut away beneath
// the first, rather than crossing it. The trough slides with the current.
float scales(vec2 q){
 vec2 pt=fract(q)-.5;
 vec2 below=fract(q+.5)-.5;
 float a=length(vec2(pt.x,pt.y-.5));
 float b=length(vec2(below.x,below.y-.5));
 return min(a,b);
}

vec3 pond(vec3 hue,vec2 p,float r,float d,float aa){
 vec2 q=plane;
 float tide=vein(q+vec2(.11,-.19)*clock);
 float drift=sin(q.x*2.293+q.y*4.839+clock*.94+.74*tide);
 float current=sin(q.y*1.94-q.x*.31+clock*.61+.46*tide);
 float wet=d+.043*drift+.021*tide;
 if(valley_medium==1){
  vec3 deep=mix(vec3(.153,.548,.652),hue,.16);
  hue=bloom(deep,vec3(.746,.951,.889),q,min(1.,tide+.634*current),.97);
  float gleam=gouge(vec2(q.y*4.24+.43*drift-clock*.65,q.x*1.1),aa*3.);
  hue=mix(hue,TISSUE,gleam*.89*smoothstep(-.23,.35,current));
  hue=mix(hue,TISSUE,ink(wet-.162,aa*2.)*.63);
  hue=mix(hue,deep,ink(d-.05,aa));
 }else if(valley_medium==2){
  vec2 wave=q*vec2(.86,1.38)+vec2(tide*.065,.096*drift-clock*.135);
  float arc=scales(wave);
  float groove=abs(fract(arc*7.2)-.5);
  vec3 lake=mix(BLACK,vec3(.132,.422,.547),.45+.4*current);
  hue=mix(lake,vec3(.103,.573,.602),step(.236,tide));
  float flicker=ink(groove-.112,aa*5.6);
  hue=mix(hue,PALE,flicker*(.47+.24*drift));
  hue=mix(hue,BLACK,ink(abs(arc-.473)-.032,aa*1.44));
  hue=mix(hue,PARCHMENT,ink(abs(arc-.418)-.014,aa*1.44));
  hue=mix(hue,BLACK,ink(wet-.224,aa));
  hue=mix(hue,PARCHMENT,ink(abs(wet-.139)-.029,aa));
 }else if(valley_medium==3){
  vec3 ultramarine=vec3(.073,.164,.421);
  vec2 flow=q.yx+vec2(.248*drift,.354*current)+vec2(.15,.038)*clock;
  hue=mix(ultramarine,CYAN,smoothstep(-1.03,1.13,tide+.79*current));
  hue=bristle(hue,flow,vec3(.581,.949,.851),vec3(.082,.126,.472),.903);
  hue=mix(hue,vec3(.146,.556,.814),.78*ink(wet-.322,aa));
  hue=mix(hue,vec3(.742,.918,.654),.82*ink(abs(wet-.158)-.04,aa));
 }else{
  float cut=fract(q.y*.882+sin(q.x*5.1+drift*.33)*.113-.108*clock);
  hue=mix(vec3(.084,.493,.646),vec3(.115,.731,.75),.48+.38*tide);
  hue=mix(hue,vec3(.096,.766,.773),ink(cut-.428,aa)*.18);
  hue=mix(hue,vec3(.193,.833,.808),ink(wet-.346,aa));
  hue=mix(hue,vec3(.052,.367,.48),ink(wet-.241,aa));
  hue=mix(hue,PALE,ink(wet-.163,aa));
 }
 if(region>.5){hue=mix(hue,region>1.5?vec3(.159,.517,.957):vec3(.578,.655,.89),.22);}
 vec2 shine=abs(p-vec2((r-.47)*.54,.53*fract(67.*r)-.24+.032*tide));
 float star=min(max(shine.x*.7+.169*shine.y-.019,shine.y-.169),max(shine.y+.24*shine.x-.029,shine.x-.109));
 hue=mix(hue,TISSUE,ink(star,aa)*smoothstep(.23,.869,sin(clock*2.13+r*138.)));
 if(houses>.5){
  float radius=length((q-vec2(7.15,-10.69))*vec2(.84,1.12));
  float crest=abs(fract(-paddle/TAU-radius)-.5+.135*drift)-.042;
  hue=mix(hue,TISSUE,.72*ink(crest,aa)*(1.-smoothstep(.21,1.17,radius)));
 }
 return hue;
}

#include "res://assets/ground_finish.gdshaderinc"
