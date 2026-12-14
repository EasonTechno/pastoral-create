import * as T from '../vendor/three.module.min.js'

// Three endlessly repeating cloud layers. Each channel holds one panorama
// with its own shapes, highlights, shadows and drift speed.
function cloudAtlas() {
  const width = 2048, height = 256
  const pixels = new Uint8Array(width * height * 4)
  let seed = 140162
  function random() {
    seed = (Math.imul(seed,1664525) + 1013904223) >>> 0
    return seed / 4294967296
  }
  function cloud(layer,x,y,scale) {
    const rect = (left, bottom, w, h, value) => {
      const x0 = Math.round(x+left*scale), x1 = Math.round(x+(left+w)*scale)
      const y0 = Math.max(0, Math.round(y+bottom*scale))
      const y1 = Math.min(height, Math.round(y+(bottom+h)*scale))
      for(let v=y0;v<y1;v++) for(let u=x0;u<x1;u++)
        pixels[(v*width+(u & (width-1)))*4+layer] = value
    }
    const n=3+Math.floor(random()*4), w=8+Math.floor(random()*10)
    const a=-n*w/2
    rect(a-9,0,n*w+18,5,112)
    rect(a-5,-2,n*w,3,85)
    for(let i=0;i<n;i++) {
      const x0=a+i*w
      const h=Math.round(5+(6+random()*18)*Math.sin((i+.5)*Math.PI/n))
      rect(x0,2,w+2,h,213)
      rect(x0,2+h-3,w+2,3,255)
      rect(x0+w-3,2,5,h-3,177)
      if(h>19) {
        rect(x0+2,h,w-1,5,231)
        rect(x0+2,h+3,w-1,2,255)
      }
      if(random()>.42) rect(x0-1,-2,w-4,8,159)
    }
    rect(a-11,2,14,4,249)
    rect(a+n*w-3,2,16,3,199)
    rect(a-18,-1,9,3,158)
    if (random()>.36) rect(a+n*w+16,5,9,3,233)
  }
  for (let x=0;x<width;x+=49+random()*76)
    cloud(0,x,6+random()*26,.36+random()*.43)
  for (let x=0;x<width;x+=111+random()*94)
    cloud(1,x,34+random()*59,.75+random()*.74)
  for (let x=0;x<width;x+=105+random()*181)
    cloud(1,x,105+random()*73,.76+random()*1.23)
  for (let x=0;x<width;x+=67+random()*74)
    cloud(2,x,31+random()*132,1.26+random()*1.5)

  const map=new T.DataTexture(pixels,width,height)
  map.wrapS=T.RepeatWrapping
  // Avoid mip discontinuities where atan wraps around the back of the sky.
  map.minFilter=T.LinearFilter
  map.magFilter=T.LinearFilter
  map.needsUpdate=true
  return map
}

const vertexShader = `
varying vec3 ray;
void main() {
  ray = position;
  vec4 pos = projectionMatrix * modelViewMatrix * vec4(position,1.);
  gl_Position = pos.xyww;
}`

// All palette constants are authored directly in display RGB.
const fragmentShader = `
varying vec3 ray;
uniform float seconds, daylight, dusk, overcast;
uniform vec3 sunDir, planetDir, planetRight, planetUp;
uniform sampler2D clouds;

float hash21(vec2 p) {
  vec3 q = fract(vec3(p.xyx)*.1031);
  q += dot(q,q.yzx+33.33);
  return fract((q.x+q.y)*q.z);
}

float stars(vec2 uv) {
  vec2 cell=floor(uv), p=fract(uv)-.5;
  float seed=hash21(cell);
  if(seed<.956) return 0.;
  p+=.4*(vec2(fract(seed*1121.32),fract(seed*51.89))-.5);
  float pulse=.74+.26*sin(seconds*(1.7+fract(seed*79.)*1.9)+seed*454.);
  float r=length(p);
  float light=.78*exp(-125.*r*r);
  if (seed>.992) {
    vec2 a=abs(p);
    light+=.65*exp(-18.*(min(a.x,a.y)*5.+max(a.x,a.y)*.41));
  }
  return light*pulse;
}

vec3 ringedPlanet(vec3 sky,vec2 p,float aa) {
  vec2 q = mat2(.957,-.290,.290,.957)*p;
  float radius=length(q);
  vec3 peach=vec3(1.,.787,.596), pearl=vec3(1.,.925,.792);
  vec3 lavender=vec3(.693,.536,.827);
  float lit=daylight*.49+.51;
  float halo=exp(-1.75*max(0.,radius-1.));
  sky=mix(sky,mix(lavender,pearl,daylight),.25*halo);

  // The rings pass in front of the lower hemisphere and behind the upper.
  float r=length(q*vec2(1.,3.58));
  float halfEdge=aa*1.77;
  float ring=smoothstep(1.29-halfEdge,1.29+halfEdge,r)
            *(1.-smoothstep(2.02-halfEdge,2.02+halfEdge,r));
  ring *= 1.-.94*smoothstep(1.63-halfEdge,1.63+halfEdge,r)
             *(1.-smoothstep(1.72-halfEdge,1.72+halfEdge,r));
  vec3 ribbon=mix(peach,pearl,smoothstep(1.32,1.55,r));
  ribbon=mix(ribbon,lavender,smoothstep(1.64,1.86,r)*.62);
  ribbon=mix(ribbon,pearl,smoothstep(1.9,1.97,r));
  ribbon*=lit;
  if(q.y>0.) sky=mix(sky,ribbon,ring*.91);

  vec3 n=vec3(q,sqrt(max(0.,1.-radius*radius)));
  float lat=n.y*.957+n.z*.29;
  float band=.5+.5*sin(15.*lat+1.78);
  vec3 surface=mix(lavender,peach,smoothstep(-.95,.55,lat));
  surface=mix(surface,vec3(1.,.636,.569),smoothstep(.39,.46,band)*.53);
  surface=mix(surface,pearl,.79*(1.-smoothstep(.043,.066,abs(lat-.24))));
  surface=mix(surface,pearl,.45*(1.-smoothstep(.012,.035,abs(lat-.6))));
  surface=mix(surface,lavender,.44*(1.-smoothstep(.03,.064,abs(lat+.32))));
  float light=dot(n,normalize(vec3(-.51,.53,.60)));
  surface=mix(vec3(.39,.293,.612),surface,smoothstep(-.73,.71,light)*.61+.39);
  surface=mix(surface,pearl,pow(max(0.,1.-n.z),2.3)*.84);
  surface*=.91+.09*daylight;
  sky=mix(sky,surface,1.-smoothstep(1.-aa,1.+aa,radius));
  if(q.y<=0.) sky=mix(sky,ribbon,ring*.97);
  return sky;
}

void main() {
  vec3 d=normalize(ray);
  float y=max(0.,d.y);
  float night=1.-daylight;
  float clear=1.-overcast;
  vec3 horizon=mix(vec3(.187,.246,.454),vec3(.737,.918,.949),daylight);
  vec3 upper=mix(vec3(.036,.055,.167),vec3(.154,.587,.902),daylight);
  float towardsSun=max(0.,dot(d,sunDir));
  float gold=dusk*(.59+.41*towardsSun);
  horizon=mix(horizon,vec3(1.,.674,.393),gold);
  upper=mix(upper,vec3(.434,.33,.651),dusk*.76);
  horizon=mix(horizon,mix(vec3(.134,.163,.272),vec3(.681,.776,.807),daylight),overcast);
  upper=mix(upper,mix(vec3(.059,.077,.129),vec3(.281,.439,.572),daylight),overcast);
  vec3 sky=mix(horizon,upper,1.-exp(-y*3.17));
  if(night>.02 && d.y>0.) {
    vec2 coord=d.xz/(1.+y)*118.;
    sky+=stars(coord)*vec3(.842,.929,1.)*night*clear*smoothstep(.008,.24,y);
  }
  // Radiant square sun and a cool crescent at the opposite hour.
  if(towardsSun>.65) {
    vec3 s=d-sunDir;
    float r=length(s);
    vec3 tangent=normalize(vec3(-sunDir.z,0.,sunDir.x));
    float square=max(abs(dot(s,cross(tangent,sunDir))),abs(dot(s,tangent)));
    float shine=.58*exp(-r*6.3)+.59*exp(-r*17.);
    sky=mix(sky,vec3(1.,.811,.436),min(1.,shine)*daylight*clear);
    sky=mix(sky,vec3(1.,.999,.865),(1.-smoothstep(.044,.048,square))*clear);
  }
  vec3 moonDir=normalize(vec3(.465,.354,-.814));
  if(night>.01 && dot(d,moonDir)>.91) {
    float m=length(d-moonDir);
    float cut=length(d-normalize(moonDir+vec3(.034,.022,.02)));
    sky+=vec3(.34,.516,.975)*exp(-m*13.)*night*clear*.6;
    sky=mix(sky,vec3(.949,.987,1.),night*clear*(1.-smoothstep(.059,.062,m))*smoothstep(.05,.053,cut));
  }

  vec2 planet=vec2(dot(d,planetRight),dot(d,planetUp))/.065;
  float aa=max(.002,fwidth(planet.x)*.65);
  if(dot(d,planetDir)>.937) {
    sky=mix(sky,ringedPlanet(sky,planet,aa),1.-overcast*.62);
  }

  // Billows on the horizon are softer than the higher, nearer layer.
  if(d.y>0. && d.y<.82) {
    vec2 uv=vec2(atan(d.x,-d.z)*.159154943+.5,y*1.25);
    float farPuffs=texture2D(clouds,uv+vec2(seconds*.00042,0.)).r;
    float nearPuffs=texture2D(clouds,uv+vec2(seconds*.00094,0.)).g;
    float extra=texture2D(clouds,uv+vec2(seconds*.00151,0.)).b;
    vec3 shadow=mix(vec3(.13,.168,.319),vec3(.706,.855,.918),daylight);
    vec3 edge=mix(vec3(.334,.357,.567),vec3(1.,.995,.963),daylight);
    shadow=mix(shadow,vec3(.711,.452,.581),dusk*.75);
    edge=mix(edge,vec3(1.,.842,.608),dusk);
    shadow=mix(shadow,upper,overcast*.66);
    edge=mix(edge,horizon,overcast*.54);
    float haze=smoothstep(.0,.028,y)*(1.-smoothstep(.61,.8,y));
    float gap=smoothstep(.104,.176,length(d-planetDir));
    float opacity=haze*mix(gap,1.,overcast*.77);
    sky=mix(sky,mix(shadow,edge,farPuffs),smoothstep(0.,.33,farPuffs)*.72*opacity);
    sky=mix(sky,mix(shadow,edge,extra),smoothstep(0.,.33,extra)*overcast*opacity);
    sky=mix(sky,mix(shadow,edge,smoothstep(.25,.95,nearPuffs)),smoothstep(.0,.32,nearPuffs)*opacity);
  }
  gl_FragColor=vec4(sky,1.);
}`

/**
 * One draw call for the sky. Change planetY to move the planet up/down.
 * The returned updater runs before rendering and follows the active camera.
 */
export function createSky(scene, planetY=.16) {
  const center = new T.Vector3(-.413,planetY,-.917).normalize()
  const right = new T.Vector3(-center.z,0,center.x).normalize()
  const uniforms = {
    seconds:{value:0}, daylight:{value:1}, dusk:{value:0}, overcast:{value:0},
    sunDir:{value:new T.Vector3(-.49,.85,.56).normalize()},
    planetDir:{value:center}, planetRight:{value:right},
    planetUp:{value:right.clone().cross(center)}, clouds:{value:cloudAtlas()}
  }
  const material = new T.ShaderMaterial({
    uniforms, vertexShader, fragmentShader, side:T.BackSide,
    depthTest:false, depthWrite:false, fog:false, toneMapped:false
  })
  const sky = new T.Mesh(new T.BoxGeometry(2,2,2),material)
  sky.name='Sky'
  sky.frustumCulled=false
  sky.renderOrder=-10000
  sky.raycast=()=>{}
  scene.add(sky)
  return (camera,elapsedSeconds,hour=11,weather='sun') => {
    camera.getWorldPosition(sky.position)
    const angle=(hour-6)*Math.PI/12
    const elevation=Math.sin(angle), drift=Math.cos(angle)
    uniforms.seconds.value=elapsedSeconds
    uniforms.sunDir.value.set(-.49+.75*drift,.85*elevation,.56+.66*drift).normalize()
    uniforms.daylight.value=T.MathUtils.smoothstep(elevation,-.27,.15)
    uniforms.dusk.value=1-T.MathUtils.smoothstep(Math.abs(elevation),.012,.411)
    uniforms.overcast.value=weather==='rain' ? .92 : weather==='cloud' ? .38 : 0
  }
}
