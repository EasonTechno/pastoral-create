// Faint wood-pulp tooth shared by all opaque pigments. Kept in paper
// coordinates like an illustration overlay, independent of the world origin.
float paper_tooth(vec2 xy) {
 vec3 s=fract(vec3(floor(xy).xyx)*vec3(.1031,.11369,.13787));
 s+=dot(s,s.yzx+19.19);
 return fract((s.x+s.y)*s.z)-.5;
}

// One moving bank of light across painted cards, solids and the ground.
// Project in the XZ plane, never in screen space. Keep the intermediate
// field continuous so large faces interpolate before the two ink cuts.
float paper_sky(vec2 ground,float seconds){
 // Whole turns on a 1024-tile repeat. Far coordinates can be folded
 // without a seam in the light, even at the edge of the buildable map.
 vec2 sky=(mod(ground+512.,1024.)-512.)*(TAU/1024.);
 return sin(dot(sky,vec2(24.,9.))-seconds*.0442)
  +.61*sin(dot(sky,vec2(-19.,39.))+seconds*.0743)
  +.203*sin(dot(sky,vec2(24.,72.))+seconds*.011);
}

vec3 paper_light(float air,float sun){
 float shade=1.-smoothstep(-1.32,-.83,air);
 float glow=smoothstep(.64,.86,air);
 return vec3(1.)+sun*(vec3(.087,.055,-.033)*glow-vec3(.282,.145,.019)*shade);
}

// Deep phthalo in the recesses, apricot on the exposed edges. Use the
// pigment's value for this second separation, preserving dark keylines.
vec3 paper_dye(vec3 rgb,float sun){
 float value=dot(rgb,vec3(.26,.58,.16));
 float shadow=1.-smoothstep(.27,.56,value);
 float lit=smoothstep(.64,.79,value);
 return rgb+sun*(rgb*vec3(-.092,-.087,.068)*shadow+
  vec3(.037,.031,-.018)*lit);
}

// Apply inks before emission, cast shadows and direct light. The strong
// differences between the plates are preserved in e.g. mirror highlights.
global uniform int valley_medium;
vec3 print_stock(vec3 col,float sun,float facet) {
 if (valley_medium==0) { return col; }
 float y=dot(col,vec3(.27,.61,.12));
 float leaf=smoothstep(.01,.28,col.g-max(col.r,col.b*.86));
 float warm=smoothstep(.08,.38,col.r-col.b);
 float cool=smoothstep(.01,.39,col.b-col.r);
 float top=smoothstep(.43,.48,facet);
 if (valley_medium==1) {
  // Glazed viridian shadows, gamboge light; wash the exposed facets.
  vec3 pigment=mix(col,vec3(.077,.596,.526)*(.56+y),.43*leaf);
  pigment+=vec3(.036,-.015,.061)*warm;
  pigment=mix(pigment,vec3(.29,.339,.606)*(.49+y),.28*cool);
  return mix(pigment,vec3(1.,.979,.901),(.034+.11*top)*sun*smoothstep(.25,.83,y));
 }
 if (valley_medium==2) {
  float v=floor(y*5.2+.46)/5.2;
  vec3 color=mix(col,vec3(.14,.452,.413)*(.71+v),leaf*.63);
  return color+vec3(v-y)*.63+vec3(.031,.009,-.02)*(2.*top-1.);
 }
 if (valley_medium==4) {
  vec3 stock=mix(col,vec3(.093,.584,.504)*(.78+y),leaf*.55);
  return mix(stock*vec3(.834,.844,.974),stock*vec3(1.096,1.03,.907),top)+vec3(.015,.014,.017);
 }
 vec3 pigment=col*vec3(1.035,.98,1.021);
 pigment+=vec3(-.039,.005,.093)*(1.-top)+vec3(.046,.028,-.035)*top;
 pigment+=vec3(.017,-.046,.033)*warm+vec3(-.066,.008,.052)*leaf;
 return max(pigment,vec3(.012));
}
