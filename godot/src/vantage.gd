extends RefCounted
## Stage directions in world space. Ground tiles remain in their simulation
## positions. The player rotates the plan relative to each composition.
const AZIMUTH=[0.,-.32,-.57,.32,-1.20]
const ELEVATION=[0.,.09,-.064,-.145,.14]
const FIELD=[44.,34.,24.,36.,27.]
const WALK_RISE=[0.,.044,.066,-.022,.094]
const KEY=[Vector3(-17,25,12),Vector3(-16,34,-9),Vector3(-23,23,7),Vector3(26,22,-8),Vector3(-21,29,19)]
const POWER=[.292,.31,.41,.44,.46]
const DYE=["fff2d6","fff1d7","ffe1a7","ffdc92","fff0ce"]
const BOUNCE=["fff4ed","d3ecff","c0dbed","b9caed","d8e1fb"]
const AIR=[.52,.61,.393,.462,.465]
const NIGHT=["869ff7","93afed","5e94c9","756adc","789add"]
const MIST=[1.,1.19,.81,1.06,.98]
const FALLOFF=[1.55,1.01,2.8,1.4,1.98]
var locked=false
var angle=Vector2.ZERO
var stage_shadow=preload("res://src/stage_shadow.gd").new()
var previous=-1

func set_angle(yaw,pitch):
 locked=true
 angle=Vector2(wrapf(yaw,-PI,PI),clampf(pitch,.55,1.5))

func prepare(v):
 var i=v.style
 var lamp=v.sun
 lamp.position=KEY[i]
 lamp.look_at(Vector3.ZERO)
 lamp.light_angular_distance=0.
 lamp.directional_shadow_blend_splits=i!=2
 lamp.shadow_bias=[.32,.31,.235,.34,.235][i]
 lamp.shadow_normal_bias=[1.12,.95,.93,1.,.77][i]
 lamp.shadow_opacity=[1.,.72,1.,.93,.96][i]
 lamp.shadow_blur=[1.,1.33,.04,.82,.63][i]
 v.env.fog_depth_curve=FALLOFF[i]
 v.env.fog_depth_begin=[12.,9.,17.,10.,12.][i]
 v.env.fog_depth_end=[46.,52.,57.][v.detail]*MIST[i]
 v.env.fog_enabled=not v.survey
 if previous!=i:
  previous=i
  stage_shadow.mount(v,i)
 for id in v.shadow_nodes:
  var node=v.shadow_nodes[id]
  var short=id in ["cat","chick","chick2"]
  var size=.62 if short else 1.
  node.rotation.y=[0.,-.3,.25,-.44,.86][i]
  node.scale=Vector3([1.,1.38,1.61,1.74,1.14][i],1.,[1.,1.01,.65,1.12,.78][i])*size

func light(v,day,amber,cloud,night):
 var i=v.style
 if not i:return
 var h=v.s.hour
 var twilight=4.*day*night
 # A print has a single, hard key. The other three have their own
 # arcs over the day. The foot of the shadows never leaves the object.
 var roll=clampf((h-12.)/7.,-1.,1.)*[0.,.54,.0,-.68,.18][i]
 var position=KEY[i].rotated(Vector3.UP,roll)
 position.y*=1.-twilight*[0.,.36,.0,.32,.13][i]
 if position.distance_squared_to(v.sun.position)>.0001:
  v.sun.position=position
  v.sun.look_at(Vector3.ZERO)
 v.sun.light_energy=(.08+day*POWER[i])*(1.-cloud*.51)
 v.sun.light_color=Color(NIGHT[i]).lerp(Color(DYE[i]),day).lerp(Color("ff9a54"),amber*.56)
 v.env.ambient_light_color=Color(NIGHT[i]).lerp(Color(BOUNCE[i]),day)
 v.env.ambient_light_energy=.224+day*(AIR[i]-.224)+(.028 if not v.sun.shadow_enabled else 0.)
 var mist=[Color("fff4ed"),Color("fef0ce"),Color("ffd697"),Color("fee7a4"),Color("ffefd0")][i]
 v.env.fog_light_color=v.env.fog_light_color.lerp(mist,day*[0.,.62,.28,.14,.31][i])
 var energy=(.9 if not v.sun.shadow_enabled else .58)*(.4+.6*day)*(1.-cloud*.53)
 stage_shadow.cast(v,position,energy)
