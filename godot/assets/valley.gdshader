shader_type sky;

uniform bool postcard=false;
uniform float daylight = 1.0;
uniform float twilight = 0.0;
uniform float cloudy = 0.0;
uniform float phase = 0.0;
uniform float region = 0.0; // Valley, Cherry, Red Sand

// Longitude is measured in whole turns. Every bank has an integer number
// of groups, so the painted seams meet even behind the camera.
float hash21(vec2 p) {
 vec3 q = fract(p.xyx * vec3(.1031, .1030, .0973));
 q += dot(q, q.yzx + 33.33);
 return fract((q.x + q.y) * q.z);
}
float oval(vec2 p, vec2 center, vec2 stretch) {
 vec2 d = (p - center) * stretch;
 return dot(d, d);
}
float wash(float field) {
 return 1.0 - smoothstep(.965, 1.035, field);
}

// Build a single silhouette from nested ovals. Interior arcs of the
// smaller billows form hard cel accents above a cool reflected base.
vec3 cloud_bank(vec3 under, vec2 pos, float count, float far_layer) {
 if (pos.y < -.11 || pos.y > .43) { return under; }
 float cell = mod(floor(pos.x), count);
 float seed = hash21(vec2(cell, count));
 float flip = hash21(vec2(count, cell));
 vec2 p = vec2((fract(pos.x)-.5) * (flip < .5 ? -1.0 : 1.0),
               pos.y / (.59 + .65 * seed));
 float tilt = seed*flip;
 p.x *= 1.02 + tilt*.48;
 p.y += .18*p.x*(.5-flip);
 if (p.y < -.046 || p.y > .313 || abs(p.x) > .46) { return under; }

 float billow = oval(p, vec2(-.024, .119+.052*flip), vec2(8.9, 7.48));
 float foot = oval(p,vec2(-.018,.033),vec2(2.63,23.0));
 float ridge = oval(p,vec2(-.029,.048),vec2(10.9,11.6));
 ridge = min(ridge, oval(p,vec2(.144,.058),vec2(12.2,15.5)));
 ridge = min(ridge, oval(p,vec2(-.134,.079),vec2(12.4,16.5)));
 billow = min(billow, oval(p,vec2(-.134,.107+.052*seed),vec2(11.3,10.7)));
 ridge = min(ridge, oval(p,vec2(.055,.061+.047*flip),vec2(14.1,13.1)));
 if (far_layer < .5) {
  billow = min(billow,oval(p,vec2(.05,.155+.06*tilt),vec2(12.6,11.5)));
  billow = min(billow, oval(p,vec2(.135, .105),vec2(13.2,11.4)));
  billow = min(billow, oval(p,vec2(.123,.143+.051*flip),vec2(18.5,16.8)));
  billow = min(billow, oval(p,vec2(-.20,.095),vec2(15.0,15.3)));
  ridge = min(ridge, oval(p,vec2(-.255,.049),vec2(15.3,20.7)));
  ridge = min(ridge, oval(p,vec2(.226,.046),vec2(18.1,24.3)));
  ridge = min(ridge, oval(p,vec2(.281,.043),vec2(27.1,31.5)));
  foot = min(foot, oval(p,vec2(-.31,.026),vec2(7.1,63.)));
  foot = min(foot, oval(p,vec2(.244,.008),vec2(6.27,78.)));
 }
 float shape = min(min(billow,ridge),foot);
 if(shape>1.035){ return under; }
 float light = smoothstep(.025,.23,p.y+.18*p.x);
 float cut = smoothstep(.008,.078,p.y);
 float rim = smoothstep(.65,.95,shape) * cut;
 float scallop = smoothstep(.72,.98,ridge) * wash(ridge) * cut;
 float shade = smoothstep(.19,.70,billow) * (1.0-wash(ridge));
 float sunlit = clamp(.142 + light + rim*.74 + scallop*.59 - shade*.234, 0.0, 1.0);
 float area = wash(shape);
 vec3 reflected = vec3(.663,.829,.995);
 if (region>.5) { reflected = region<1.5 ? vec3(.835,.773,.985) : vec3(.894,.618,.582); }
 vec3 color = mix(reflected,vec3(1.0,.998,.945),sunlit);
 color = mix(color,vec3(1.0,.99,.932),.52*smoothstep(.54,.58,sunlit));
 vec3 dusk = mix(vec3(.663,.42,.69),vec3(1.0,.851,.584),sunlit);
 vec3 night = mix(vec3(.106,.133,.332),vec3(.345,.359,.624),sunlit);
 color = mix(mix(night,color,daylight),dusk,twilight);
 color += rim * vec3(.12,.09,.073);
 float opacity = mix(.97,.67,far_layer);
 return mix(under,color,area*opacity);
}

// The feathered high clouds move at a third speed, on a more distant plane.
float wisps(vec2 pos){
 float x = pos.x*7.-phase*.0021;
 float seed = hash21(vec2(4.,mod(floor(x),7.)));
 vec2 p = vec2(fract(x)-.5,pos.y-.22-seed*.29);
 p.y -= p.x*(.122*seed-.061);
 float scale = .28+.66*seed;
 p.x /= scale;
 float plume = oval(p,vec2(.009,.0),vec2(2.81,119.));
 plume = min(plume,oval(p,vec2(-.069,.006),vec2(4.81,85.)));
 plume = min(plume,oval(p,vec2(.18,-.014),vec2(4.16,225.)));
 return (1.-smoothstep(.55,1.12,plume))*smoothstep(-.32,.14,p.x);
}

vec3 halo_world(vec3 sky_color, vec3 d) {
 vec3 axis = normalize(postcard ? vec3(-.245,.334,-.937) : vec3(-.363,.121,-.931));
 if (dot(axis,d)<.952) { return sky_color; }
 vec3 right = normalize(cross(axis,vec3(0.,1.,0.)));
 vec2 p = vec2(dot(d,right),dot(d,cross(right,axis))) / .083;
 vec2 q = mat2(vec2(.937,-.349),vec2(.349,.937))*p;
 float a = length(p);
 // Tangerine bands, mulberry terminator and an ivory crescent.
 float z = sqrt(max(0.,1.-a*a));
 float lat = q.y + .216*z;
 float band = sin(18.*lat+1.7*sin(lat*7.)) + .35*sin(lat*59.);
 float lit = dot(vec3(p,z),vec3(-.51,.72,.47));
 vec3 melon = mix(vec3(.887,.361,.458),vec3(1.,.856,.522),.38+.45*lat);
 melon += vec3(.08,.09,.064) * smoothstep(-.42,-.29,band);
 vec3 shade = mix(vec3(.378,.302,.674),vec3(.702,.42,.688),.52+.44*lat);
 if(region>.5){
  vec3 glow = (region<1.5) ? vec3(.601,1.,.798) : vec3(.648,.879,1.);
  shade = (region<1.5) ? vec3(.169,.462,.632) : vec3(.315,.319,.684);
  melon = mix(glow*vec3(.43,.75,.96),glow,.5+.46*lat);
  melon += .13*smoothstep(-.42,-.29,band);
 }
 shade += vec3(.036,.025,.052) * band;
 vec3 sphere = mix(shade, melon, smoothstep(-.045,.014,lit));
 sphere = mix(sphere,vec3(1.,.973,.74),.8*smoothstep(.86,.98,lit));
 sphere = mix(sphere,vec3(1.,.933,.74),smoothstep(.89,1.,a)*.68);
 sphere = mix(sphere,sky_color,.058+daylight*(.028+.128*(1.-z)));
 // Two fine clearings in the rings. Use the sign of the height in
 // the tilted frame to pass each ring behind, then across, the limb.
 float r = length(q*vec2(1.,3.87));
 float aa = clamp(fwidth(r),.012,.094);
 float ring = smoothstep(1.18-aa,1.18+aa,r)*(1.-smoothstep(1.93-aa,1.93+aa,r));
 ring *= 1.-smoothstep(1.45-aa,1.45+aa,r)*(1.-smoothstep(1.59-aa,1.59+aa,r));
 ring += .54*(1.-smoothstep(.014,.048+aa,abs(r-2.034)));
 vec3 gold = mix(vec3(.996,.724,.485),vec3(1.,.997,.856),smoothstep(1.27,1.87,r));
 // A revolving astrolabe inside the outer ring. Tick spacing is
 // angular, so the brass teeth follow the tilt and occlude the planet.
 if(r>1.47 && r<2.31){
  float bearing=atan(3.87*q.y,q.x)/TAU+phase*.003;
  float tooth=abs(fract(bearing*36.+.5)-.5);
  float tick=1.-smoothstep(.076,.167+aa,tooth);
  float edge=1.-smoothstep(.128,.206+aa,abs(r-1.855));
  gold=mix(gold,vec3(.734,.318,.247),.68*edge*tick);
  ring=max(ring,edge*tick);
  float key=abs(fract(bearing*6.+.5)-.5);
  float jewel=abs(r-1.824)+12.*key;
  gold=mix(gold,vec3(.268,.166,.363),1.-smoothstep(.18,.227+aa,jewel));
  gold=mix(gold,vec3(.199,.852,.84),1.-smoothstep(.091,.113+aa,jewel));
  ring=max(ring,1.-smoothstep(.22,.259+aa,jewel));
 }
 vec3 base = sky_color + vec3(.176,.144,.121) * exp(-max(a-1.,0.)*2.55);
 // Two ivory orbital marks and the small travelling moon above the
 // planet echo the little moving jewel on the village plate.
 vec2 v=vec2(.955*p.x-.296*p.y,.296*p.x+.955*p.y);
 float orbit=length(v*vec2(1.,1.26));
 float filament=1.-smoothstep(.004,.016+aa*.17,abs(orbit-1.458));
 base=mix(base,vec3(1.,.988,.786),filament*.76);
 float t=phase*.062+.911;
 vec2 bead=v-vec2(1.458*cos(t),1.157*sin(t));
 float rad=length(bead);
 base=mix(base,vec3(.485,.31,.542),1.-smoothstep(.078,.101,rad));
 base=mix(base,vec3(1.,.791,.381),1.-smoothstep(.061,.084,rad));
 base=mix(base,vec3(1.,1.,.868),1.-smoothstep(.036,.054,length(bead+vec2(.017,-.021))));
 if(q.y>0.){ base = mix(base,gold,ring*.9); }
 base = mix(base,sphere,1.-smoothstep(.985,1.008,a));
 if(q.y<=0.){ base = mix(base,gold,ring); }
 return base;
}

vec3 stars(vec2 pos) {
 vec2 tile = vec2(pos.x*352.,pos.y*56.);
 float s = hash21(floor(tile));
 vec2 delta = abs(fract(tile)-.5 + (fract(s*vec2(131.,379.))-.5)*.18);
 float radius = .117+.14*step(.994,s);
 float star = 1.-smoothstep(.0,radius,length(delta));
 float sparkle = 1.-smoothstep(0.,.4,max(delta.x,delta.y)+5.*min(delta.x,delta.y));
 float flash = .77 + .23*sin(phase*2. + s*3072.);
 return mix(vec3(.649,.789,1.),vec3(1.,.955,.757),clamp(s*28.-27.,0.,1.))*
    step(.962,s)*(star + sparkle*step(.994,s))*flash;
}

// A brief, infrequent meteor always passes behind the clouds and planet.
vec3 meteor(vec2 pos) {
 float t = mod(phase + 11.,23.);
 if (t>=1.35) { return vec3(0.); }
 float origin = fract(floor((phase-12.)/23.)*.382 + .034);
 vec2 p = vec2((fract(pos.x-origin+t*.068+.5)-.5)*TAU,pos.y-.28+t*.137);
 float along = dot(p, vec2(.952,.305));
 float across = abs(dot(p,vec2(-.305,.952)));
 float tip = 1.-smoothstep(.0,.009,length(p));
 float tail = (1.-smoothstep(0.,.0035,across)) * step(0.,along) * (1.-smoothstep(0.,.25,along));
 float age = smoothstep(0.,.23,t) * (1.-smoothstep(.73,1.35,t));
 return age*(tip*vec3(1.,.964,.824)+tail*vec3(.508,.678,1.));
}

void sky() {
 vec3 d = EYEDIR;
 float h = max(d.y,0.);
 vec3 noon = mix(vec3(.83,.953,1.),vec3(.236,.724,.978),smoothstep(-.07,.24,h));
 noon = mix(noon,vec3(.094,.419,.823),smoothstep(.135,.86,h));
 if(region>.5 && region<1.5){
  noon = mix(vec3(1.,.855,.906),vec3(.644,.698,1.),smoothstep(-.012,.244,h));
  noon = mix(noon,vec3(.356,.455,.94),smoothstep(.093,.862,h));
 } else if(region>1.5) {
  noon = mix(vec3(1.,.833,.64),vec3(1.,.544,.421),smoothstep(.012,.368,h));
  noon = mix(noon,vec3(.425,.303,.634),smoothstep(.181,.83,h));
 }
 vec3 night = mix(vec3(.184,.249,.474),vec3(.062,.104,.283),smoothstep(-.055,.245,h));
 night = mix(night,vec3(.026,.041,.156),smoothstep(.19,.89,h));
 vec3 dusk = mix(vec3(1.,.808,.52),vec3(.997,.551,.508),smoothstep(.0,.173,h));
 dusk = mix(dusk,vec3(.393,.315,.62),smoothstep(.091,.443,h));
 dusk = mix(dusk,vec3(.114,.139,.39),smoothstep(.38,.92,h));
 vec3 base = mix(mix(night,noon,daylight),dusk,twilight);
 // The valley uses a flat ambient colour. There is no need to draw
 // all the moving cloud layers again into the six radiance faces.
 if(!AT_CUBEMAP_PASS && d.y>-.08 && h<.999){
  vec2 pos = vec2(atan(d.x,-d.z)/TAU,d.y);
  if(daylight<1. && h>.02){
   base += stars(pos) * (1.-daylight) * smoothstep(.02,.155,h)*(1.-smoothstep(.83,.995,h));
   base += meteor(pos) * (1.-smoothstep(.0,.42,daylight));
  }
  base = halo_world(base,d);
  if(d.y<.56){
   // A coherent opening in the drifting cumulus belt lets us see
   // the planet all through the day, with occasional partial crossings.
   float lee = 1.-smoothstep(.004,.067,abs(pos.x+.059));
   float y = d.y*(1.+.93*lee)+.013*lee;
   base = cloud_bank(base,vec2(pos.x*14.+.72-phase*.0028,(y-.031)*2.95),14.,1.);
   base = cloud_bank(base,vec2(pos.x*8.+.4-phase*.0039,(y-.063)*1.53),8.,0.);
   if(h>.16){ base += (.039 + .10*daylight)*wisps(pos); }
  }
 }
 vec3 veil = mix(vec3(.52,.655,.818),vec3(.293,.394,.594),smoothstep(.03,.46,h));
 veil *= .4+.6*daylight;
 COLOR = mix(base,veil,cloudy*.74);
}
