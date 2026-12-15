shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
global uniform int valley_medium;
uniform vec3 weather;
uniform float travel;
varying vec3 layer;
void vertex(){
 layer=COLOR.rgb;
 float phase=travel*(1.+round(layer.y*2.)*2.);
 VERTEX.xz=mat2(vec2(cos(phase),sin(phase)),vec2(-sin(phase),cos(phase)))*VERTEX.xz;
}
void fragment(){
 float near_bank=layer.y;
 float snow=step(.89,layer.x);
 vec3 ice=vec3(.78,.864,.94);
 vec3 pine=vec3(.32,.555,.58);
 if(valley_medium==1){ice=vec3(.815,.878,.934);pine=vec3(.498,.678,.702);}
 if(valley_medium==2){ice=vec3(.918,.719,.473);pine=vec3(.115,.295,.336);}
 if(valley_medium==3){ice=vec3(.68,.698,.93);pine=vec3(.274,.361,.531);}
 if(valley_medium==4){ice=vec3(.53,.782,.886);pine=vec3(.118,.423,.483);}
 vec3 tint=mix(ice,pine,near_bank);
 tint=mix(tint,vec3(.958,.792,.641),weather.y*.61);
 tint=mix(tint,vec3(.731,.746,.823),weather.z*.51);
 tint=mix(tint,vec3(1.,.973,.844),snow*.89);
 tint=mix(vec3(.183,.219,.402)*(1.-near_bank*.56),tint,weather.x);
 tint+=vec3(.89,.759,.734)*(min(.61,layer.x)-.4)*(.25+.44*weather.x);
 ALBEDO=tint;
}
