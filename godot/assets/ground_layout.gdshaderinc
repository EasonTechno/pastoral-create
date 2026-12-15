// Every cell shares the same opaque ink. Neither the river nor the painted
// bank needs a screen copy, depth texture or extra transparent pass.
uniform float daylight=1.;
uniform float overcast=0.;
uniform float clock=0.;
uniform float village=0.;
uniform float region=0.;
uniform float snowpack=0.;
uniform sampler2D seal : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 jewel=vec2(0.,1.);
uniform float evening=0.;
uniform float paddle=0.;
varying float houses;
varying float air;

varying vec4 border;
varying vec3 tile;
varying vec3 info;
varying vec2 plane;
varying vec2 side;

void vertex(){
 vec4 tags=INSTANCE_CUSTOM;
 houses=all(lessThan(abs(MODEL_MATRIX[3].xz),vec2(28.))) ? village : 0.;
 float edges=floor(tags.y*255.+.5);
 vec4 closed=mod(floor(edges/vec4(1.,2.,4.,8.)),2.);
 vec2 p=VERTEX.xz;
 border=vec4(p.x,-p.x,p.y,-p.y)+1.5-closed;
 tile=vec3(p,(.5-VERTEX.y)*length(MODEL_MATRIX[1].xyz));
 info=vec3(floor(tags.x*255.+.5),tags.zw);
 // Preserve sub-tile detail far from the village on mobile GPUs.
 plane=mod(MODEL_MATRIX[3].xz+256.,1024.)-256.+p;
 air=paper_sky(plane,clock);
 side=vec2(NORMAL.y,NORMAL.x*.65+NORMAL.z);
}

float ink(float d,float aa){
 return 1.-smoothstep(-.55*aa,.55*aa,d);
}

float box(vec2 p,vec2 extent,float bevel){
 vec2 q=abs(p)-extent;
 return max(max(q.x,q.y),.66*(q.x+q.y+bevel));
}

float bead(vec2 p,vec2 ratio,float radius,float aa){
 vec2 q=p*ratio;
 return ink(dot(q,q)-radius*radius,aa*radius*2.);
}
