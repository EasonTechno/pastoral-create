shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
global uniform int valley_medium;
uniform float density=.43;
uniform vec4 dye:source_color;
varying vec2 surface;
void vertex(){surface=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
 vec2 p=surface;
 float ink=1.;
 if(valley_medium==2){
  float cut=dot(p,vec2(19.,36.))+.49*sin(dot(p,vec2(7.,1.)));
  ink-=.38*smoothstep(.61,.93,sin(cut));
 }
 if(valley_medium==1){
  ink=.78+.119*sin(p.y*4.+p.x*1.8)+.097*sin(p.x*6.-p.y);
 }
 if(valley_medium==3){
  ink+=.12*sin(39.*p.y+4.*sin(p.x*2.+p.y));
 }
 ALBEDO=dye.rgb;
 ALPHA=ink*density;
}
