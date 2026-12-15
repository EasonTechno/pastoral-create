shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D scene:hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D stock:filter_linear,repeat_enable;
uniform float scale_of_mark=1.;
uniform float sunlight=1.;
float luma(vec3 c){return dot(c,vec3(.254,.642,.104));}
void fragment(){
 // Raking light catches only one lip of each cut. Align the fibres of
 // neighbouring pieces differently to separate similar colours.
 vec2 px=SCREEN_PIXEL_SIZE;
 vec2 mm=px*clamp(.00139/px.y,.8,2.7);
 vec2 uv=SCREEN_UV;
 vec3 col=texture(scene,uv).rgb;
 vec3 a=texture(scene,uv-mm*vec2(.79,1.)).rgb;
 vec3 b=texture(scene,uv+mm*vec2(.79,1.)).rgb;
 float v=luma(col);
 vec2 paper=uv/mm/scale_of_mark;
 vec4 rag=texture(stock,paper/584.)-.5;
 vec3 tooth=texture(stock,paper/207.+floor(col.rg*3.)*.19).rgb-.5;
 float body=smoothstep(.05,.55,v);
 float lip=smoothstep(.105,.37,v-luma(a));
 float bevel=smoothstep(.098,.43,luma(b)-v);
 col=mix(col,col*vec3(.82,.90,.99),bevel*.79);
 col=mix(col,vec3(1.,.95,.795),lip*body*(.084+sunlight*.105));
 col+=vec3(1.,.96,.94)*(rag.r*.032+rag.g*.047+tooth.g*.04)*(.5+.5*body);
 col+=vec3(.8,.71,.57)*smoothstep(.29,.50,tooth.b)*.034;
 COLOR=vec4(col,1.);
}
