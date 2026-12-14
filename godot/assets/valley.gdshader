shader_type sky;
uniform float daylight=1.;
uniform float twilight=0.;
uniform float cloudy=0.;
uniform float phase=0.;
float hash(vec2 p){
 vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float cloud(vec2 p){
 vec2 base=floor(p),f=fract(p);
 float seed=hash(base);
 float y=f.y-.24-seed*.46;
 float w=.34-abs(f.x-.5);
 float h=.11+floor(hash(base+floor(f.x*8.)*.1)*4.)*.046;
 return step(.12,seed)*step(0.,w)*step(0.,y)*step(y,min(h,w))*mix(.55,1.,smoothstep(0.,.14,y));
}
void sky(){
 vec3 d=EYEDIR;
 float v=clamp(d.y*1.8,0.,1.);
 vec3 horizon=mix(vec3(.17,.22,.39),vec3(.72,.91,.99),daylight);
 vec3 zenith=mix(vec3(.04,.065,.205),vec3(.16,.57,.91),daylight);
 vec3 base=mix(horizon,zenith,pow(v,.7));
 base=mix(base,vec3(.99,.55,.29),twilight*(1.-smoothstep(.0,.49,d.y))*.6);
 vec2 uv=vec2(atan(d.x,-d.z),asin(clamp(d.y,-1.,1.)));
 vec2 st=uv*78.;
 float s=hash(floor(st));
 base+=step(.977,s)*(1.-daylight)*(1.-smoothstep(.0,.12,length(fract(st)-.5)))*(.74+.22*sin(phase*2.+s*2000.));
 vec3 normal=normalize(vec3(-.42,.135,-.914));
 vec3 right=normalize(cross(normal,vec3(0.,1.,0.)));
 vec3 up=cross(right,normal);
 vec2 p=vec2(dot(d,right),dot(d,up))/.066;
 if(dot(normal,d)>0.){
  float a=length(p);
  vec2 q=mat2(vec2(.953,-.303),vec2(.303,.953))*p;
  float r=length(q*vec2(1.,3.35));
  float ring=smoothstep(1.23,1.26,r)*(1.-smoothstep(1.96,1.99,r))*(1.-.9*smoothstep(1.62,1.65,r)*(1.-smoothstep(1.72,1.75,r)));
  vec3 gold=mix(vec3(1.,.78,.5),vec3(1.,.94,.79),smoothstep(1.24,1.64,r));
  base+=vec3(.24,.15,.095)*exp(-max(a-1.,0.)*2.5);
  if(q.y>0.)base=mix(base,gold,ring);
  float z=sqrt(max(0.,1.-a*a));
  vec3 peach=mix(vec3(.67,.42,.71),vec3(1.,.73,.52),smoothstep(-.76,.69,.5*q.y-.33*q.x+.3*z));
  peach+=.092*sin(floor((q.y+.18*z)*10.)*1.24)+.14*(1.-z);
  base=mix(base,peach,1.-smoothstep(.984,1.003,a));
  if(q.y<0.)base=mix(base,gold,ring);
 }
 vec2 cell=floor(uv*270.)/270.;
 float c=max(cloud(cell*vec2(1.9,3.8)+vec2(phase*.003,-.05)),cloud(cell*vec2(3.1,5.5)+vec2(-phase*.004,.21)));
 base=mix(base,mix(vec3(.23,.28,.44),vec3(1.,.996,.93),daylight),c*.84);
 base=mix(base,vec3(.6,.7,.78)*(.4+.6*daylight),cloudy*.69);
 COLOR=base;
}
