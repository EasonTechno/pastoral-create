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
