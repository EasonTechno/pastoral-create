shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D scene: hint_screen_texture, filter_nearest, repeat_disable;
uniform float nib=1.0;
uniform float power=1.0;

float tone(vec3 p){return dot(p,vec3(.285,.545,.17));}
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
 float peaks=max(max(tone(a),tone(b)),max(tone(c),tone(d)))-lum;
 float stroke=smoothstep(.095,.325,slope)*smoothstep(.025,.245,peaks);
 float wash=smoothstep(.032,.17,slope);
 vec3 pigment=mix(col,(a+b+c+d)*.25,.29*(1.-wash));
 float v=tone(pigment);
 // Leave the steps visible in midtones. Retain brush texture instead
 // of quantising the smooth falloff around lamps and distant trees.
 float lightstep=floor(v*9.+.5)/9.;
 vec3 src=pigment+(lightstep-v)*(.269+.147*wash);
 float highlight=smoothstep(.4,.96,v);
 src=mix(vec3(v),src,1.118);
 src+=highlight*vec3(.038,.036,.017);
 vec3 dark=vec3(.098,.135,.201);
 src=mix(dark,src,smoothstep(-.12,.31,v)*.62+.38);
 src=src*vec3(1.004,.986,.929)+vec3(.036,.027,.047);
 vec3 ink=mix(vec3(.136,.112,.19),pigment*.45,.36);
 src=mix(src,ink,.812*stroke);
 vec2 edge=(q-.5)*vec2(1.,.85);
 float mask=smoothstep(.14,.50,dot(edge,edge));
 src=mix(src,src*vec3(.75,.827,.869)+vec3(.007,.024,.052),mask*.81);
 vec2 paper=floor(FRAGCOORD.xy);
 float grain=fract(52.982*fract(dot(paper,vec2(.06711056,.00583715))))-.5;
 vec2 tooth=floor(paper*vec2(.69,.49));
 float fleck=fract(18.23*fract(dot(tooth,vec2(.0636,.0179))))-.5;
 COLOR=vec4(mix(col,src+grain*.025+fleck*.014,power),1.);
}
