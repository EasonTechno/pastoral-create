shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled;
uniform float daylight = 1.;
uniform float mist = 0.;
uniform int craft=1;
varying vec3 point;
void vertex(){
 point=VERTEX;
}
void fragment(){
 vec3 tint=COLOR.rgb;
 float tone=dot(tint,vec3(.26,.61,.13));
 float day=daylight*(1.-.42*mist);
 vec3 face=tint;
 vec3 stock=vec3(.98,.91,.78);
 vec2 q=point.xy;
 // Grain stays fixed to the cutout. Fold and bevel lighting comes from
 // separately constructed faces, not a derivative of the valley image.
 float macro_detail=1.-smoothstep(.008,.025,length(fwidth(point)));
 if(craft==1){
  float pool=sin(q.x*32.+5.*q.y)*sin(q.y*38.+q.x*7.);
  face=mix(face,stock,.079+.048*pool*macro_detail);
 }else if(craft==2){
  face=mix(vec3(.055,.118,.142),tint,smoothstep(.15,.37,tone));
  float comb=sin(q.x*148.-q.y*69.+.63*sin(32.*q.y));
  face=mix(face,stock,macro_detail*.21*smoothstep(.91,.99,comb)*(1.-smoothstep(.24,.48,tone)));
 }else if(craft==3){
  float bristle=sin(q.x*61.-q.y*115.+3.*sin(q.y*19.+q.x*4.));
  face=mix(vec3(.101,.058,.233),face,smoothstep(.025,.25,tone));
  face+=vec3(.079,.065,.028)*bristle*macro_detail*smoothstep(.31,.71,tone);
 }else{
  float fibre=.5+.5*sin(q.x*348.+1.31*sin(q.y*34.))*sin(q.y*381.);
  face+=vec3(.025,.02,.011)*macro_detail*fibre;
 }
 ALBEDO=face;
 vec3 fill=mix(vec3(.32,.369,.665),vec3(.79,.743,.706),day);
 EMISSION=face*fill+vec3(.014,.011,.012)*day;
}
void light(){
 float d=dot(NORMAL,LIGHT);
 float bands=smoothstep(-.18,.64,d);
 if(craft==2)bands=step(.28,d);
 if(craft==4)bands=.28*step(-.01,d)+.72*max(d,0.);
 if(LIGHT_IS_DIRECTIONAL){
  float sun=.36+.64*daylight;
  DIFFUSE_LIGHT+=ALBEDO*LIGHT_COLOR*(.104+.192*bands)*sun*mix(.59,1.,ATTENUATION);
 }else{
  DIFFUSE_LIGHT+=ALBEDO*LIGHT_COLOR*(.12+.16*bands)*ATTENUATION;
 }
}
