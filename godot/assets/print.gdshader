shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D scene: hint_screen_texture, filter_nearest, repeat_disable;
uniform float nib=1.0;
uniform float power=1.0;

float tone(vec3 p){return dot(p,vec3(.269,.578,.153));}
void fragment(){
 vec2 q=SCREEN_UV;
 vec2 r=SCREEN_PIXEL_SIZE*nib;
 vec3 col=texture(scene,q).rgb;
 vec3 a=texture(scene,q+vec2(r.x,.0)).rgb;
 vec3 b=texture(scene,q-vec2(r.x,.0)).rgb;
 vec3 c=texture(scene,q+vec2(0.,r.y)).rgb;
 vec3 d=texture(scene,q-vec2(0.,r.y)).rgb;
 vec3 horizontal=abs(a-b);
 vec3 vertical=abs(c-d);
 float lum=tone(col);
 float slope=max(tone(horizontal),tone(vertical));
 vec4 border=vec4(tone(a),tone(b),tone(c),tone(d));
 float peaks=max(max(border.x,border.y),max(border.z,border.w))-lum;
 float stroke=smoothstep(.083,.312,slope)*smoothstep(.022,.226,peaks);
 float wash=smoothstep(.032,.17,slope);
 vec3 pigment=mix(col,(a+b+c+d)*.25,.28*(1.-wash));
 float v=tone(pigment);
 // Two plates. An indigo hairline sits inside dark shapes. A narrow
 // split-nib highlight only catches edges facing the upper left.
 float glint=smoothstep(.104,.31,lum-min(border.y,border.w));
 glint*=smoothstep(.06,.23,dot(border.xz-border.yw,vec2(.42,.66)));
 glint*=smoothstep(.42,.73,lum)*(1.-stroke);
 float lightstep=floor(v*9.+.5)/9.;
 vec3 src=pigment+(lightstep-v)*(.28+.136*wash);
 src=mix(vec3(v),src,1.119);
 src+=smoothstep(.4,.96,v)*vec3(.047,.042,.008);
 vec3 dark=vec3(.107,.122,.211);
 src=mix(dark,src,smoothstep(-.12,.301,v)*.59+.41);
 src=src*vec3(1.022,.994,.94)+vec3(.024,.016,.047);
 src=mix(src,vec3(1.,.929,.681),.33*glint);
 vec3 ink=mix(vec3(.105,.078,.164),pigment*.489,.43);
 src=mix(src,ink,.834*stroke);
 // Taper engraver's hatching out of highlights, fine details and black
 // ink. One fixed paper pitch, no sub-pixel interference as the map moves.
 vec2 paper=floor(FRAGCOORD.xy);
 float grain=fract(52.982*fract(dot(paper,vec2(.06711056,.00583715))))-.5;
 vec2 tooth=floor(paper*vec2(.69,.49));
 float fleck=fract(18.23*fract(dot(tooth,vec2(.0636,.0179))))-.5;
 float dry=smoothstep(.12,.253,v)*(1.-smoothstep(.33,.54,v))*(1.-wash);
 float scratch=abs(fract(dot(paper,vec2(.165,-.118))+.08*fleck)-.5);
 src-=vec3(.059,.062,.044)*dry*(.76+.49*grain)*(1.-smoothstep(.05,.18,scratch));
 vec2 edge=(q-.5)*vec2(1.,.85);
 float mask=smoothstep(.14,.50,dot(edge,edge));
 src=mix(src,src*vec3(.73,.81,.885)+vec3(.014,.023,.051),mask*.83);
 COLOR=vec4(mix(col,src+grain*.024+fleck*.019,power),1.);
}
