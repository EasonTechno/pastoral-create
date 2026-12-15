shader_type canvas_item;
render_mode unshaded,blend_disabled;
uniform sampler2D scene:hint_screen_texture,filter_nearest,repeat_disable;
void fragment(){
 vec3 rgb=texture(scene,SCREEN_UV).rgb;
 float value=dot(rgb,vec3(.2126,.7152,.0722));
 COLOR=vec4(vec3(value),1.);
}
