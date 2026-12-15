shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D scene: hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D stock: filter_linear, repeat_enable;
uniform sampler2D strokes: filter_nearest, repeat_enable;
uniform float scale_of_mark=1.;
uniform float sunlight=1.;
float tone(vec3 c){return dot(c,vec3(.28,.58,.14));}
void fragment(){
 vec2 unit=SCREEN_PIXEL_SIZE*clamp(.00139/SCREEN_PIXEL_SIZE.y,.92,2.4)*scale_of_mark;
 vec2 p=SCREEN_UV/unit;
 vec4 tooth=texture(stock,p/768.)-.5;
 // Bristle tips pick up paint at a common point. Smaller dabs follow
 // the tangent of image contours and keep eyes and tool teeth legible.
 vec4 dab=texture(strokes,p/768.)-.5;
 vec4 tip=texture(strokes,p/323.+vec2(.125,.64))-.5;
 vec2 uv=SCREEN_UV+unit*tip.xy*2.82;
 vec3 o=texture(scene,uv).rgb;
 vec2 h=unit*1.57;
 vec3 a=texture(scene,uv+vec2(h.x,0)).rgb;
 vec3 b=texture(scene,uv-vec2(h.x,0)).rgb;
 vec3 e=texture(scene,uv+vec2(0,h.y)).rgb;
 vec3 f=texture(scene,uv-vec2(0,h.y)).rgb;
 vec2 slope=vec2(tone(a-b),tone(e-f));
 float ridge=length(slope);
 vec2 dir=vec2(slope.y,-slope.x)/max(.065,ridge);
 vec3 long_dab=texture(scene,uv+unit*dab.xy*27.).rgb;
 vec3 fleck=texture(scene,uv+unit*tip.xy*12.).rgb;
 vec3 tangent=texture(scene,uv+unit*dir*(2.4+tip.w*3.)).rgb;
 vec3 paint=mix(o,tangent,.30*smoothstep(.045,.214,ridge));
 float cutoff=1.-smoothstep(.14,.56,length(o-long_dab));
 float weight=.55*cutoff*(1.-smoothstep(.047,.34,ridge));
 paint=mix(paint,long_dab,weight);
 paint=mix(paint,fleck,.39*(1.-smoothstep(.22,.73,length(paint-fleck))));
 float v=tone(paint);
 vec3 shadow=mix(vec3(.091,.051,.211),vec3(.123,.105,.279),sunlight);
 vec3 glaze=mix(vec3(.033,.104,.27),vec3(.982,.445,.083),smoothstep(.24,.91,v));
 vec3 paint_light=mix(paint,vec3(v),-.15);
 paint_light=mix(paint_light,shadow,.51*(1.-smoothstep(.097,.41,v)));
 paint_light=mix(paint_light,glaze,.134);
 float ridge_h=dab.z*.61+tip.z*.54;
 float height=dab.w*.116+tip.w*.074+tooth.g*.032;
 paint_light+=height*vec3(1.,.905,.81)+ridge_h*vec3(.26,.22,.187);
 float knife=smoothstep(.124,.367,ridge_h)*smoothstep(.34,.71,v);
 paint_light+=knife*vec3(.214,.18,.116);
 paint_light+=vec3(.048,.008,-.06)*dab.w+vec3(.061,.032,-.014)*smoothstep(.61,.9,v);
 COLOR=vec4(paint_light,1.);
}
