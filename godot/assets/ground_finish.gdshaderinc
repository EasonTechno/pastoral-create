vec3 block(vec3 hue,vec2 q,float kind,float aa){
 // Cast foundation stones, bevelled brick, pegged boards and leaded
 // glass. The same local mapping wraps down the newly exposed sides.
 if(kind<3.5){
  vec2 pt=q-vec2(.32*info.y-.16,.43*fract(17.*info.y)-.23);
  vec2 size=vec2(.086,.036);
  float ore=min(box(pt,size,.036),box(pt-vec2(.188,.09),size*.65,.04));
  float face=box(q,vec2(.479),.064);
  float arris=box(q+vec2(.026,.039),vec2(.475),.074);
  float vein=sin(q.y*14.+q.x*4.+info.y*9.)+.42*sin(11.*q.x-6.*q.y);
  hue*=1.+.112*ink(vein+.79,aa*9.)+.18*ink(ore,aa)-.12*ink(ore-.014,aa);
  hue*=.68+.32*ink(face,aa);
  return hue+vec3(.163,.152,.124)*ink(face,aa)*ink(-arris,aa);
 }
 if(kind>5.5){
  vec2 edge=abs(q);
  float frame=box(q,vec2(.451),.097);
  float lip=box(q,vec2(.408),.105);
  float shine=abs(q.x-q.y-.1);
  float trim=ink(frame,aa)-ink(lip,aa);
  float pin=ink(length(edge-.36)-.038,aa);
  vec3 pane=hue*vec3(.74,1.03,1.081)*(.88+.23*ink(q.y+.17,aa));
  pane+=vec3(.271,.322,.288)*(ink(shine-.079,aa)+.58*ink(abs(shine-.156)-.026,aa));
  vec3 glass=mix(vec3(.106,.236,.311),pane,ink(lip,aa));
  glass=mix(glass,vec3(.978,.715,.358),clamp(pin+.86*trim,0.,1.));
  return glass;
 }
 bool wood=kind>4.5;
 vec2 uv=q;
 uv.y*=wood ? 3. : 2.;
 uv.x+=.5*floor(uv.y);
 vec2 local=fract(uv)-.5;
 float board=box(local,vec2(.474,.44),.06);
 float layer=ink(board,aa*1.75);
 vec3 fill=hue*(.953+.125*fract(floor(uv.y)*.624+info.y*4.));
 fill=mix(fill,fill*1.13+vec3(.046,.046,.019),ink(local.y+.317,aa*2.));
 fill*=1.-.141*ink(.316-local.y,aa*2.);
 if(wood){
  float grain=sin(local.y*15.+sin(local.x*5.+info.y*13.)*1.4);
  fill*=1.-.19*ink(grain+.64,aa*19.);
  vec2 pin=(abs(local)-vec2(.369,.01))*vec2(1.,.333);
  fill=mix(fill,vec3(.244,.182,.235),bead(pin,vec2(1.),.041,aa));
  fill+=vec3(.392,.318,.142)*bead(pin+.009,vec2(1.),.019,aa);
 }else{
  float chip=box(local+vec2(.273,-.084),vec2(.074,.042),.042);
  fill+=vec3(.114,.073,.051)*ink(chip,aa)*step(.48,info.y);
 }
 return mix(hue*vec3(.57,.525,.63)+vec3(.039,.038,.073),fill,layer);
}

// Each raindrop leaves one expanding broken ring. Only puddles and open
// water receive it, so there is no transparent overlay above the crops.
vec3 shower(vec3 hue,vec2 p,float r,float kind,float aa){
 bool river=abs(kind-7.)<.5;
 if(!river && abs(kind-1.)>.5){return hue;}
 if(!river && r>.254){return hue;}
 vec2 pool=p-vec2(fract(36.71*r)-.5,fract(r*14.23)-.5)*.236;
 float breadth=fract(r*38.43);
 float radius=length(pool*vec2(.883+.29*breadth,1.09+.47*fract(38.2*r)));
 if(!river){
  float edge=radius-.198-.106*breadth+.054*sin(12.*pool.x+r*11.)+.024*sin(23.*pool.y);
  hue=mix(hue,vec3(.42,.597,.706),ink(edge,aa)*.413);
  hue=mix(hue,vec3(.838,.937,.976),ink(abs(edge)-.011,aa)*step(.02,pool.y)*.63);
 }
 float age=fract(clock*.714+r*27.);
 float ring=abs(radius-(river?.313:.17+.089*breadth)*age);
 float ridge=ink(ring-.014,aa)*(1.-smoothstep(.61,.972,age));
 float gaps=step(-.16,pool.x+.22*pool.y+sin(17.*pool.y));
 return mix(hue,vec3(.887,.987,.986),ridge*(.29+.55*gaps));
}

// Rounded projecting eaves and a cooler narrow band of contact shadow.
// The four static footprints also work with mobile shadow maps disabled.
float eave(vec2 q,vec2 ext,float height){
 float f=clamp((q.x+q.y)*.44,0.,height);
 vec2 cast=q-vec2(.78,.55)*f;
 float edge=box(cast,ext,.52);
 float fill=ink(edge,.13);
 float penumbra=ink(edge-.13,.26);
 float wall=ink(box(q,ext*.96,.26)-.11,.28);
 return .42*wall+.38*fill+.20*penumbra;
}

void fragment(){
 vec2 p=tile.xy;
 float aa=clamp(max(fwidth(p.x),fwidth(p.y)),.008,.083);
 float d=min(min(border.x,border.y),min(border.z,border.w));
 float kind=mod(info.x,10.);
 vec3 fire=vec3(0.);
 float r=info.y;
 vec3 hue=COLOR.rgb;
 if(side.x>.5){
  if(kind<.5){hue=pasture(hue,p,r,d,aa);}
  else if(kind<1.5){hue=path(hue,p,r,d,aa);}
  else if(kind<2.5 && region>1.5){hue=dune(hue,p,r,d,aa);}
  else if(kind>7.5){hue=field(hue,p,r,step(8.5,kind),aa);}
  else if(kind>6.5){hue=pond(hue,p,r,d,aa);}
  else {hue=block(hue,p,kind,aa);}
  if(overcast>.95){hue=shower(hue,p,r,kind,aa);}
  if(info.x>9.5){
   vec2 dial=(plane+(region<.5?vec2(0.,1.47):vec2(0.)))/(region<.5?1.553:2.644);
   vec4 base=texture(seal,.5+.5*dial);
   float radius=length(dial);
   float age=sin(plane.x*8.391+plane.y*9.342);
   hue*=1.-.27*ink(radius-.953+.013*age,aa);
   hue=mix(hue,base.rgb*(.972+.035*age),base.a);
   float amber=base.r*smoothstep(.03,.42,base.r-base.b);
   // A stripe of brushed metal tracks the daylight jewel. Keep
   // the indigo dial matte while the inlaid rose catches the sun.
   float glint=abs(dot(dial,vec2(.783,-.621))+.395*jewel.x+.117*jewel.y);
   float glimmer=ink(glint-.129,aa)+.51*ink(abs(glint-.223)-.029,aa);
   hue+=vec3(.304,.271,.135)*glimmer*amber*base.a*(.46+.54*daylight);
   vec2 crown=dial-jewel*.652;
   float jewel_radius=length(crown);
   hue=mix(hue,vec3(.327,.149,.175),ink(jewel_radius-.112,aa*.51));
   hue=mix(hue,vec3(1.,.556,.057),ink(jewel_radius-.091,aa*.51));
   hue=mix(hue,vec3(1.,1.,.89),ink(jewel_radius-.063,aa*.51));
   fire=vec3(1.,.554,.046)*(.66*(1.-smoothstep(.03,.4,jewel_radius))+.47*amber*base.a)*(1.-daylight);
  }
  if(info.z>.01 && abs(kind-7.)>.5){
   vec2 shade=(p-vec2(.046,.065))*vec2(.91,1.);
   float contact=bead(shade,vec2(1.),.475*info.z,aa*2.);
   hue=mix(hue,hue*vec3(.593,.712,.763),contact*.68);
  }
 }else{
  float y=tile.z;
  float h=fract(y);
  float x=p.x+p.y;
  if(kind<2.5 || kind>7.5){
   float tuft=sin(x*12.+r*10.)*.043;
   hue=mix(vec3(.609,.376,.268),hue*.845,ink(y-.193+tuft,aa));
   hue*=1.-.24*ink(abs(y-.209+tuft)-.033,aa);
   hue*=1.-.099*ink(abs(h-.8+tuft)-.046,aa);
   if(region>1.5){
    float bed=h+tuft+.033*sin(8.*x);
    hue=mix(hue,vec3(.713,.321,.224),smoothstep(.19,.26,y));
    hue*=.86+.16*ink(bed-.55,aa)+.19*ink(abs(bed-.73)-.048,aa);
    hue=mix(hue,vec3(.38,.201,.242),.84*ink(.87-bed,aa));
   }
  }else if(kind<6.5){
   hue=block(hue,vec2(fract(x)-.5,h-.5),kind,aa);
  }
#ifdef TACTILE_GROUND
  if(valley_medium==4 && (kind<2.5 || kind>6.5)){
   // Corrugated edges read as layers on the sheer sides of a cut hill.
   float band=fract(y*8.);
   vec3 kraft=mix(vec3(.555,.317,.248),vec3(.87,.55,.289),step(.25,band));
   kraft*=.78+.22*fract(floor(y*8.)*.651);
   kraft=mix(kraft,vec3(1.,.84,.52),ink(abs(band-.93)-.092,aa*4.)*.78);
   hue=mix(kraft,hue,ink(y-.097,aa));
  }
#endif
  hue*=vec3(.803,.848,.907)+side.y*.054;
 }
 float dusk=4.*daylight*(1.-daylight)*(1.-overcast);
 float direct=daylight*(1.-.71*overcast);
 vec3 apron=vec3(0.);
 if(side.x>.5){
  // A high, slow bank of cumulus. The same coordinates cross grass, dirt,
  // the bank and the river so a shadow never stops at a cell boundary.
  hue*=paper_light(air,direct);
  if(houses>.5){
#ifdef TACTILE_GROUND
   // The stage casts its own directional relief. Do not paint the old
   // cast in the opposite direction. Only crevice darkening is baked.
   float shade=max(eave(plane+vec2(7.,6.),vec2(2.74,1.90),0.),
                   eave(plane+vec2(1.,10.),vec2(2.14,1.38),0.));
   shade=max(shade,eave(plane-vec2(4.,-12.),vec2(1.98,1.97),0.));
   shade=max(shade,eave(plane+vec2(3.,19.),vec2(1.82,1.82),0.));
   hue*=mix(vec3(1.),vec3(.59,.67,.76),shade*(.58+.29*direct));
#else
   float long_sun=1.+.65*evening;
   float shade=max(eave(plane+vec2(7.,6.),vec2(2.92,2.16),2.23*long_sun),
                   eave(plane+vec2(1.,10.),vec2(2.43,1.61),1.52*long_sun));
   shade=max(shade,eave(plane-vec2(4.,-12.),vec2(2.03,2.27),2.95*long_sun));
   shade=max(shade,eave(plane+vec2(3.,19.),vec2(1.96,1.93),3.38*long_sun));
   hue=mix(hue,hue*vec3(.434,.587,.819)+vec3(.032,.027,.052),shade*(.42+.54*direct));
#endif
   float pool=max(bead(plane+vec2(7.,3.67),vec2(.78,1.),1.14,.94),
                  bead(plane+vec2(1.,8.17),vec2(.69,1.),1.24,1.05));
   apron=vec3(.32,.15,.028)*pool*(1.-daylight);
   if(abs(kind-7.)<.5){
    float under=box(plane-vec2(10.3,-3.52),vec2(3.06,1.86),.37);
    hue*=mix(vec3(1.),vec3(.39,.52,.67),ink(under,.38));
    vec2 glass=abs(plane-vec2(9.5,-4.));
    float trail=abs(glass.y-2.354);
    float lens=abs(glass.x-.154*sin(glass.y*11.+clock*1.93));
    float shine=1.-smoothstep(.0,.66,lens+.48*trail);
    float ripple=step(.14,sin(glass.y*28.+glass.x*2.+clock*2.));
    apron+=vec3(.612,.286,.068)*shine*(.43+.57*ripple)*(1.-daylight);
   }
  }
 }
 hue*=mix(vec3(1.),vec3(1.07,.962,.861),evening);
 hue*=mix(vec3(1.),vec3(.913,.972,1.04),overcast);
 vec3 fill=mix(vec3(.209,.354,.675),vec3(.676,.741,.769),daylight);
#ifdef TACTILE_GROUND
 fill=mix(vec3(.207,.343,.658),vec3(.657,.697,.728),daylight);
 if(valley_medium==1){fill+=vec3(.081,.067,.039)*daylight;}
 if(valley_medium==2){fill+=vec3(.084,.088,.086)*daylight;}
 if(valley_medium==4){fill-=vec3(.034,.041,.054)*daylight;}
#else
 hue=print_stock(hue,daylight,1.);
#endif
 ALBEDO=hue;
 EMISSION=fire+apron+hue*(fill+vec3(.139,-.012,-.03)*dusk)+vec3(.036,.064,.093)*(1.-hue)+vec3(.017,.024,.075)*(1.-daylight);
 EMISSION+=vec3(.045,.044,.042)*paper_tooth(FRAGCOORD.xy);
}

void light(){
 if(LIGHT_IS_DIRECTIONAL){
  float mask=smoothstep(.26,.51,ATTENUATION);
  float cel=.43+.57*smoothstep(.1,.175,dot(NORMAL,LIGHT));
#ifdef TACTILE_GROUND
  float diffuse=valley_medium==4 ? .74 : valley_medium==2 ? .412 : .617;
  DIFFUSE_LIGHT+=(ALBEDO*vec3(.438,.379,.318)+.011)*mix(diffuse,1.,cel)*mask*LIGHT_COLOR;
#else
  DIFFUSE_LIGHT+=(ALBEDO*vec3(.322,.283,.207)+.011)*cel*mask*LIGHT_COLOR;
#endif
 }else{
  DIFFUSE_LIGHT+=(ALBEDO*vec3(.415,.391,.242)+.017)*LIGHT_COLOR*ATTENUATION;
 }
}
