shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D scene: hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D stock: filter_linear, repeat_enable;
uniform float scale_of_mark=1.;
uniform float sunlight=1.;
float value_of(vec3 c){return dot(c,vec3(.24,.64,.12));}
void fragment(){
 vec2 px=SCREEN_PIXEL_SIZE;
 float size=clamp(.00139/px.y,.81,2.4)*scale_of_mark;
 vec2 p=SCREEN_UV/(px*size);
 vec4 grain=texture(stock,p/768.)-.5;
 vec4 bloom=texture(stock,p/250.+.173)-.5;
 vec2 shift=grain.gb*1.72+bloom.rb*.83;
 vec2 uv=SCREEN_UV+shift*px*size;
 vec2 k=px*size*1.34;
 vec3 col=texture(scene,uv).rgb;
 vec3 a=texture(scene,uv+vec2(k.x,0)).rgb;
 vec3 b=texture(scene,uv-vec2(k.x,0)).rgb;
 vec3 c=texture(scene,uv+vec2(0,k.y)).rgb;
 vec3 d=texture(scene,uv-vec2(0,k.y)).rgb;
 vec3 wet=(a+b+c+d)*.25;
 float l=value_of(col);
 float ridge=value_of(wet)-l;
 float jump=length(vec2(value_of(a-b),value_of(c-d)));
 vec3 dilute=texture(scene,uv+k*(grain.rb*8.4+vec2(-.91,1.26))).rgb;
 vec3 wash=mix(col,wet,.31+.19*grain.r);
 wash=mix(wash,dilute,(.098+grain.a*.087)*(1.-.58*smoothstep(.15,.4,jump)));
 float v=value_of(wash);
 // A violet underdrawing and capillary deposition inside the wash.
 vec3 sheet=mix(vec3(.725,.812,.941),vec3(1.,.983,.914),sunlight);
 float pool=smoothstep(.011,.181,ridge)*.77+.23*smoothstep(.13,.47,jump);
 float edge=1.-smoothstep(.018,.087,abs(grain.r+.38*bloom.b-.06));
 float stain=grain.r*.084+bloom.r*.069+grain.g*.117+grain.a*.026;
 vec3 cold=mix(vec3(.118,.12,.239),vec3(.235,.252,.399),sunlight);
 vec3 dye=mix(wash,vec3(v),-.21);
 dye=mix(dye,cold,(1.-smoothstep(.063,.49,v))*.54);
 dye+=vec3(.035,.012,.029)*smoothstep(.41,.87,v);
 float water=(.065+.096*sunlight+.103*smoothstep(.34,.89,v))+.045*grain.r;
 dye=mix(dye,sheet,water);
 dye=mix(dye,dye*vec3(.71,.67,.74)+vec3(.01,.026,.047),pool);
 float skip=smoothstep(.752,.965,v+stain*1.43+grain.b*.137);
 dye=mix(dye,sheet,.79*skip);
 dye+=(stain-edge*.034)*(1.-.72*skip)*(.67+.33*sunlight);
 vec2 q=abs(SCREEN_UV-.5)*2.;
 float margin=smoothstep(.905,1.052,max(q.x,q.y)+grain.r*.082+bloom.g*.03);
 dye=mix(dye,sheet,.24*margin);
 COLOR=vec4(dye+grain.g*.031,1.);
}
