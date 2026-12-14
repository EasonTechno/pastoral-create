// Faint wood-pulp tooth shared by all opaque pigments. Kept in paper
// coordinates like an illustration overlay, independent of the world origin.
float paper_tooth(vec2 xy) {
 vec3 s=fract(vec3(floor(xy).xyx)*vec3(.1031,.11369,.13787));
 s+=dot(s,s.yzx+19.19);
 return fract((s.x+s.y)*s.z)-.5;
}
