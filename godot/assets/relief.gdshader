shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D scene: hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D stock: filter_linear, repeat_enable;
uniform float scale_of_mark=1.;
uniform float sunlight=1.;
float tone(vec3 c){return dot(c,vec3(.27,.61,.12));}
void fragment(){
 vec2 unit=SCREEN_PIXEL_SIZE*clamp(.00139/SCREEN_PIXEL_SIZE.y,.93,2.35)*scale_of_mark;
 vec2 p=SCREEN_UV/unit;
 vec4 wood=texture(stock,p/768.)-.5;
 vec2 uv=SCREEN_UV+unit*vec2(wood.a*.73,wood.b*.63);
 vec2 r=unit*1.23;
 vec3 c=texture(scene,uv).rgb;
 vec3 a=texture(scene,uv+vec2(r.x,0)).rgb;
 vec3 b=texture(scene,uv-vec2(r.x,0)).rgb;
 vec3 e=texture(scene,uv+vec2(0,r.y)).rgb;
 vec3 f=texture(scene,uv-vec2(0,r.y)).rgb;
 vec3 avg=(a+b+e+f)*.25;
 vec3 reg=texture(scene,uv+unit*vec2(1.53,-.72)).rgb;
 float shade=tone(c);
 vec2 grad=vec2(tone(a-b),tone(e-f));
 float val=mix(shade,tone(avg),.27)+wood.g*.056+wood.r*.042;
 vec3 ink=vec3(.046,.111,.165);
 vec3 bone=mix(vec3(.858,.817,.692),vec3(1.,.932,.724),sunlight);
 vec3 mid=mix(c,reg,.39);
 float green=mid.g-mid.r;
 float red=mid.r-mid.g;
 float blue=mid.b-mid.r;
 float gold=mid.g-mid.b;
 vec3 plate=vec3(.393,.545,.542);
 if(blue>.087){plate=vec3(.156,.386,.504);}
 if(green>.047){plate=gold>.16?vec3(.383,.558,.322):vec3(.106,.496,.477);}
 if(red>.077 || (red>-.066 && gold>.105)){plate=red>.217?vec3(.878,.241,.145):vec3(.938,.613,.197);}
 if(mid.b>mid.g+.07 && red>.04){plate=vec3(.769,.295,.272);}
 vec3 dark=mix(ink,plate,.46);
 vec3 bright=mix(plate,bone,.432);
 float notch=sin(p.x*.026+p.y*.018)*.52+.93*wood.r+wood.a*.46;
 float u=(p.x*.084+p.y*.169)+notch;
 float v=p.y*.194-p.x*.163+notch*.61;
 float h=abs(fract(mix(u,v,step(0.,grad.x*grad.y)*step(.128,length(grad))))-.5);
 float lines=1.-smoothstep(.043,.18,h);
 float shadow=smoothstep(.17,.31,val)*(1.-smoothstep(.53,.63,val));
 vec3 pigment=mix(ink,dark,smoothstep(.18,.215,val));
 pigment=mix(pigment,plate,smoothstep(.365,.397,val));
 pigment=mix(pigment,bright,smoothstep(.586,.609,val));
 pigment=mix(pigment,bone,smoothstep(.792,.817,val));
 float key=smoothstep(.046,.127,tone(avg)-shade)+smoothstep(.245,.45,length(grad))*.28;
 pigment=mix(pigment,ink,clamp(key+lines*shadow*.53,0.,1.));
 float nick=smoothstep(.27,.46,shade-tone(avg));
 pigment=mix(pigment,bone,.68*nick);
 pigment+=wood.g*.082+wood.a*.029+wood.r*.021;
 COLOR=vec4(pigment,1.);
}
