shader_type spatial;
render_mode cull_disabled, unshaded;

uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
uniform float daylight = 1.;
uniform float evening = 0.;
uniform float rank = 0.;

void fragment(){
 vec4 sample_color=texture(paint,UV);
 if (sample_color.a<.43){discard;}
 vec3 pigment=sample_color.rgb;
 float lacquer=step(.35,pigment.r - pigment.g)*step(pigment.g,.43);
 pigment=mix(pigment,vec3(.91,.55,.17),lacquer*step(2.5,rank));
 vec3 ambience=mix(vec3(.47,.56,.79),vec3(1.,1.,.997),daylight);
 ALBEDO=pigment*(ambience+evening*vec3(.101,-.034,-.12));
}
