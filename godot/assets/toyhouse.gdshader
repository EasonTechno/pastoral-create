shader_type spatial;
// Each sheet carries the normal of its actual fold. Keep an ambient wash
// under the key light so a turned building remains readable at dusk.
render_mode cull_disabled,unshaded;
uniform vec3 weather=vec3(1.,0.,0.);
uniform vec3 key_light=vec3(-.51,.76,.41);
uniform int plate=0;
uniform float clock=0.;
// Only the mill wall receives the projected relief of the moving vanes.
uniform bool under_sails=false;
uniform vec2 axle;
uniform vec2 rotation_angle;
uniform vec2 projection_slope;
varying float front;
varying vec3 grain;
void vertex() {
 if(UV.y>0.){
  vec3 light=key_light*mat3(MODEL_MATRIX);
  VERTEX.xy-=UV.y*vec2(light.x,max(.27,light.y))/max(.71,light.z);
 }
 vec3 dir=(MODEL_MATRIX*vec4(NORMAL,0.)).xyz;
 front=dot(dir,key_light);
 grain=VERTEX;
}
float silhouette(vec2 st){
 // Fold each point into its nearest quadrant or quintile. This is the
 // actual shaft angle, projected from its depth onto the receiving plate.
 vec2 q=vec2(dot(st,rotation_angle),dot(st,vec2(-rotation_angle.y,rotation_angle.x)));
 if(plate==3){
  float r=length(q);
  float phi=mod(atan(q.y,q.x)+.428,1.25663706)-.428;
  q=vec2(cos(phi),sin(phi))*r;
 } else {
  if(abs(q.y)>abs(q.x)) q=vec2(q.y,-q.x);
  if(q.x<0.)q=-q;
 }
 float lo=-.054;
 float hi=.286*q.x;
 float tip=2.69;
 if(plate==2){hi=.1+q.x*.213;tip=2.852;}
 if(plate==4){lo=-.168*q.x;hi=min(q.x*.523,1.22-q.x*.213);tip=2.46+.4*q.y;}
 if(plate==3){lo=.07-.106*q.x;hi=min(.767,.498*q.x-.122);}
 float d=max(max(lo-q.y,q.y-hi),q.x-tip);
 return 1.-smoothstep(-.013,.03,min(d,length(st)-.4));
}
void fragment() {
 vec3 rgb=COLOR.rgb;
 float day=weather.x;
 float dusk=weather.y;
 float light=clamp(front,-.76,1.);
 if(plate==4){
  rgb=mix(rgb*vec3(.59,.63,.78),rgb*vec3(1.,.97,.945),smoothstep(-.29,.82,light));
  rgb+=vec3(.044,.034,.021)*smoothstep(.68,.95,light);
 } else if(plate==1){
  rgb=mix(rgb*vec3(.74,.82,.97),rgb*vec3(1.04,1.017,.97),smoothstep(-.65,.81,light));
 } else if(plate==2){
  rgb*=mix(vec3(.67,.76,.90),vec3(1.04),step(-.24,light));
 } else {
  rgb=mix(rgb*vec3(.65,.72,.99),rgb*vec3(1.12,1.04,.94),smoothstep(-.48,.83,light));
 }
 if(under_sails){
  vec2 st=grain.xy-axle+projection_slope*max(.0,1.196-grain.z);
  float occlusion=silhouette(st)*day*(1.-.53*weather.z);
  rgb=mix(rgb,rgb*vec3(.42,.45,.59)+vec3(.018,.013,.024),occlusion);
 }
 float sky=clamp(.41+grain.y*.087,.18,.97);
 vec3 shadow=vec3(.25,.38,.59)*rgb+vec3(.032,.047,.121);
 rgb=mix(shadow,rgb,day);
 rgb+=dusk*rgb*vec3(.20,-.09,-.22);
 rgb*=1.-weather.z*.19;
 float lit=UV.x;
 float shine=smoothstep(.11,.75,1.-day)*lit;
 vec3 glass=mix(vec3(.99,.455,.045),vec3(1.,.95,.49),.48+.38*sin(grain.y*3.3+grain.x*2.+.47*clock));
 rgb=mix(rgb,glass,shine);
 rgb+=.14*lit*rgb*day;
 rgb+=vec3(.034,.041,.055)*sky*(1.-day);
 ALBEDO=rgb;
}
