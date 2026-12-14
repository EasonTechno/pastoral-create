shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled;

uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float daylight=1.;
uniform float overcast=0.;
uniform float clock=0.;
varying float tint;

void vertex(){
 // Face the camera, including when it turns a quarter turn. The crown is
 // round in plan view. The trunk foreshortens first as the camera rises.
 float overhead=smoothstep(.69,.988,INV_VIEW_MATRIX[2].y);
 float size=length(MODEL_MATRIX[0].xyz)*(1.-.31*overhead);
 float phase=MODEL_MATRIX[0].x*4.+MODEL_MATRIX[0].z*2.;
 float u=VERTEX.y;
 float live=smoothstep(.20,.99,u);
 float x=VERTEX.x*(3.91+.21*MODEL_MATRIX[0].x)+live*(.076*MODEL_MATRIX[0].z+.053*sin(clock*1.83+phase));
 // The bend must stay monotone across the roots, including at 79°.
 float y=(u-.083)*4.61-overhead*(.97+1.06*smoothstep(0.,.53,u));
 float z=.172+.43*overhead+min(1.,u*1.64)*mix(1.72,2.24,overhead);
 if(MODEL_MATRIX[0].z<-.14){UV.x=1.-UV.x;}
 vec3 view=MODELVIEW_MATRIX[3].xyz+vec3(x,y,z)*size;
 POSITION=PROJECTION_MATRIX*vec4(view,1.);
 NORMAL=vec3(0.,1.,0.);
 tint=1.+.041*MODEL_MATRIX[0].x;
}

void fragment(){
 vec4 pigment=texture(sheet,UV);
 if(pigment.a<.44){discard;}
 float dusk=4.*daylight*(1.-daylight)*(1.-overcast);
 vec3 tone=pigment.rgb*tint*mix(vec3(1.),vec3(.898,.958,1.05),overcast);
 vec3 fill=mix(vec3(.373,.413,.712),vec3(.819,.832,.85),daylight);
 ALBEDO=tone;
 EMISSION=tone*(fill+vec3(.109,.013,-.056)*dusk)+vec3(.031,.047,.082)*(1.-tone);
}

void light(){
 if(LIGHT_IS_DIRECTIONAL){
  DIFFUSE_LIGHT+=ALBEDO*vec3(.334,.319,.296)*(.74+.26*ATTENUATION)*LIGHT_COLOR;
 }else{
  DIFFUSE_LIGHT+=(ALBEDO*vec3(.342,.32,.19)+.024)*LIGHT_COLOR*ATTENUATION;
 }
}
