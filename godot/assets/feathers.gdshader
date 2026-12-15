shader_type spatial;
#include "res://assets/paper.gdshaderinc"
render_mode cull_disabled, unshaded;

uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
uniform float daylight = 1.;
uniform float evening = 0.;
uniform float rank = 0.;

void fragment(){
 vec4 sample_color=texture(paint,UV);
 if (sample_color.a<.43){discard;}
 vec3 pigment=paper_dye(sample_color.rgb,daylight);
 float lacquer=step(.35,pigment.r - pigment.g)*step(pigment.g,.43);
 pigment=mix(pigment,vec3(.91,.55,.17),lacquer*step(2.5,rank));
 vec3 ambience=mix(vec3(.47,.56,.79),vec3(1.,1.,.997),daylight);
 float hem=smoothstep(.43,.83,sample_color.a);
 pigment=mix(vec3(.187,.127,.263),pigment,.44+.56*hem);
 pigment=print_stock(pigment,daylight,UV.y);
 ALBEDO=pigment*(ambience+evening*vec3(.101,-.034,-.12));
 ALBEDO+=.027*paper_tooth(FRAGCOORD.xy);
}
