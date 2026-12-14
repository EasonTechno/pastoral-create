extends Node3D
const W=preload("res://src/world.gd")
const MODELS=preload("res://assets/models.tres")
const C=8
const NPC=["qiao","su","lu","yu"]
const STYLES=[["#b84630","#385797","#ffcc52"],["#238073","#663c58","#ef8c50"],["#dd5255","#306759","#fff1c2"],["#75467c","#314169","#66c9c5"],["#4b8875","#854929","#e9ad74"]]
const LOC={"qiao":Vector3(3,0,-8),"su":Vector3(-4,0,-3),"lu":Vector3(-2,0,-8),"yu":Vector3(6,0,-4)}
const ANIMALS={"cow":Vector3(-5,0,8),"sheep":Vector3(-3,0,7),"chick":Vector3(1.34,0,2.1),"cat":Vector3(-1.37,0,-.6),"chick2":Vector3(1.25,0,2.85)}
var game
var s:Dictionary
var camera=Camera3D.new()
var sky=ShaderMaterial.new()
var sun=DirectionalLight3D.new()
var env=Environment.new()
var box=BoxMesh.new()
var shapes={}
var shared={}
var home=Node3D.new()
var people={}
var animals={}
var peers={}
var hero
var rotor
var houses={}
var lights=[]
var cursor
var water_mesh=BoxMesh.new()
var old_season=-1
var chunks={}
var changed={}
var center=Vector2i(10000000,10000000)
var build_queue=[]
var yaw=.215
var pitch=.166
var zoom=12.15
var mode=0
var title=true
var time=0.
var ground=0.
var speed_y=0.
var step=0.
var swing=0.
var moving=false
var focus={}
var hand
var held=""
var trail=[]
var detail=1
var current_look=-1
var grass=Color("92c84e")
var pond=Color("41c4c8")
var timber=Color("80472b")
var flash
var rays
var shadows=Node3D.new()
var shadow_nodes={}
var clock_hands=[]
var garlands
var last_bell=-1
var palm
var carried
var projection
var arrow
var forecast

func setup(app):
 game=app
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.roughness=1
 mat.diffuse_mode=BaseMaterial3D.DIFFUSE_LAMBERT
 mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
 box.material=mat
 for id in MODELS.get_meta("shapes"):
  var arr=[]
  for v in MODELS.get_meta("shapes")[id]:
   var basis=Basis.from_euler(Vector3(v[7],v[8],v[9]))*Basis.from_scale(Vector3(v[3],v[4],v[5]))
   arr.append([Transform3D(basis,Vector3(v[0],v[1],v[2])),Color(v[6])])
  shapes[id]=arr
 sky.shader=preload("res://assets/valley.gdshader")
 var world=WorldEnvironment.new()
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 env.sky.sky_material=sky
 env.sky.process_mode=Sky.PROCESS_MODE_REALTIME
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 env.fog_enabled=true
 env.fog_mode=Environment.FOG_MODE_DEPTH
 env.fog_depth_begin=12.0
 env.fog_depth_end=49.0
 env.fog_depth_curve=1.55
 env.fog_sky_affect=0
 env.fog_density=.017
 env.fog_light_color=Color("c8edff")
 world.environment=env
 add_child(world)
 sun.position=Vector3(-17,25,12)
 add_child(sun)
 sun.look_at(Vector3.ZERO)
 sun.shadow_enabled=true
 sun.shadow_bias=.32
 sun.shadow_normal_bias=1.12
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 sun.directional_shadow_max_distance=46
 sun.directional_shadow_blend_splits=true
 add_child(camera)
 camera.current=true
 camera.near=.075
 camera.far=105
 add_child(home)
 for id in W.HOUSES:
  var p=W.HOUSES[id]
  houses[id]=model(home,id,Vector3(p[0],0,p[1]))
 build_details()
 rotor=model(home,"blades",Vector3(4,5.1,-9.6))
 model(home,"bridge",Vector3(9.5,0,-4))
 for k in W.SPECIAL:
  if W.SPECIAL[k]=="post":
   var a=k.split(",")
   model(home,"lamp",Vector3(int(a[0]),0,int(a[1])))
   lantern(Vector3(int(a[0]),2.,int(a[1])),true)
 for point in [Vector3(-7.9,1.82,-3.55),Vector3(-2.5,1.88,-8.84),Vector3(.53,1.88,-8.84),Vector3(4,3.9,-10.3),Vector3(-3,4.9,-17.44)]:lantern(point,true)
 for id in ANIMALS:animals[id]=model(home,"chick" if id=="chick2" else id,ANIMALS[id])
 for i in 4:
  var id=NPC[i]
  var person=avatar(home,(i+1)%5)
  person.position=LOC[id]
  person.scale=Vector3.ONE*.95
  people[id]=person
 var line=[]
 for j in 4:
  var a=1 if j%2==0 else -1
  var d=1 if j<2 else -1
  put(line,a*.34,.04,d*.48,.32,.045,.048,"fff49c")
  put(line,a*.48,.04,d*.34,.048,.045,.32,"fff49c")
 cursor=batch(self,line)
 cursor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 cursor.visible=false
 flash=OmniLight3D.new()
 flash.omni_range=7.5
 flash.light_color=Color("ffb866")
 add_child(flash)
 rays=batch(self,[[Transform3D.IDENTITY,Color.WHITE]])
 rays.multimesh.instance_count=360
 rays.multimesh.visible_instance_count=0
 rays.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 rays.extra_cull_margin=90
 reset()

func put(arr,x,y,z,w,h,d,col):
 arr.append([Transform3D(Basis.from_scale(Vector3(w,h,d)),Vector3(x,y,z)),Color(col)])

func batch(parent,arr):
 if arr.is_empty():return
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_colors=true
 mm.mesh=box
 mm.instance_count=arr.size()
 for i in arr.size():
  mm.set_instance_transform(i,arr[i][0])
  mm.set_instance_color(i,arr[i][1])
 var node=MultiMeshInstance3D.new()
 node.multimesh=mm
 parent.add_child(node)
 return node

func model(parent,id,p=Vector3.ZERO):
 var m
 if shared.has(id):
  m=MultiMeshInstance3D.new()
  m.multimesh=shared[id]
  parent.add_child(m)
 else:
  m=batch(parent,shapes.get(id,shapes.grass if shapes.has("grass") else shapes.sign))
  shared[id]=m.multimesh
 m.position=p
 return m

func avatar(parent,style):
 var person=Node3D.new()
 parent.add_child(person)
 for i in 5:
  var id=["body","leftArm","rightArm","leftLeg","rightLeg"][i]
  var pivot=Node3D.new()
  person.add_child(pivot)
  if i>0:pivot.position=Vector3((.329 if i<3 else .129)*(1 if i%2 else -1),.735 if i<3 else .352,0)
  var name_id=id+str(style)
  if not shapes.has(name_id):
   var clone=shapes[id].duplicate(true)
   for item in clone:
    var color=item[1]
    var tone=STYLES[clampi(style,0,4)]
    if color.r>color.g*1.55 and color.g<.43 and color.r>.59:item[1]=Color(tone[0])
    elif color.b>color.r*1.53:item[1]=Color(tone[1])
    elif color.r>.83 and color.g>.49 and color.b<.55 and item[0].origin.y>1.3:item[1]=Color(tone[2]).darkened((1.-color.g)*.29)
   shapes[name_id]=clone
  model(pivot,name_id,-pivot.position)
 return person

func lantern(p,lit):
 var l=OmniLight3D.new()
 l.position=p
 l.omni_range=5.4
 l.light_color=Color("ffae55")
 l.light_energy=0
 home.add_child(l)
 lights.append(l)
 if p.y!=2.:return
 var b=MeshInstance3D.new()
 var cube=BoxMesh.new()
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_color=Color("ffec8c")
 cube.material=mat
 cube.size=Vector3(.411,.29,.411)
 b.position.y=-.784
 b.mesh=cube
 b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 l.add_child(b)

func reset():
 s=game.farm.s
 for node in chunks.values():node.queue_free()
 for node in peers.values():node.queue_free()
 peers.clear()
 chunks.clear()
 changed.clear()
 center=Vector2i(9000000,9000000)
 home.visible=s.planet==0
 old_season=game.farm.season()
 var colors=game.packs.colors if game.packs else {}
 grass=Color(colors.get("grass",["91c84c","78bd49","c8b652","d8e7ed"][old_season]))
 pond=Color(colors.get("water","48c8c6"))
 timber=Color(colors.get("wood","83472d"))
 last_bell=-1
 trail.clear()
 focus={}
 if hero:hero.queue_free()
 current_look=game.look
 hero=avatar(self,current_look)
 hand=null
 held=""
 ground=W.height(s,roundi(s.player.x),roundi(s.player.z))
 speed_y=0
 stream(true)
 apply_detail()
 camera_move()

func apply_detail():
 sun.shadow_enabled=detail>0
 env.fog_density=1.0
 env.fog_depth_end=[40.,45.,52.][detail]
 get_viewport().msaa_3d=Viewport.MSAA_2X if detail>=1 else Viewport.MSAA_DISABLED
 get_viewport().scaling_3d_scale=[.82,1.,1.][detail]

func dirty(k):
 if k=="*":
  reset()
  return
 var a=k.split(",")
 changed[Vector2i(floori(float(a[0])/C),floori(float(a[1])/C))]=true

func stream(initial=false):
 var c=Vector2i(floori(s.player.x/C),floori(s.player.z/C))
 if c!=center:
  center=c
  build_queue.clear()
  var r=3+detail
  for k in chunks.keys():
   if (k-c).length()>r+.45 or chunks[k].get_meta("near")!=((k-c).length()<=2.4):
    chunks[k].queue_free()
    chunks.erase(k)
  for a in range(-r,r+1):
   for b in range(-r,r+1):
    var k=c+Vector2i(a,b)
    if not chunks.has(k) and (k-c).length()<=r+.45:build_queue.append(k)
  build_queue.sort_custom(func(a,b):return (a-c).length_squared()<(b-c).length_squared())
 # Generate the village first. Fill distant scenery gradually on small devices.
 var amount=(21 if detail==0 else build_queue.size()) if initial else (1 if detail==0 else 2)
 for i in mini(amount,build_queue.size()):chunk(build_queue.pop_front())
 for k in changed:
  if chunks.has(k):chunk(k)
 changed.clear()

func tree(arr,id,x,h,z,rv,close):
 var colors={"pine":["195b4a","2d7752","469951","68b355"],"oak":["428134","629e32","89bc39","abd548"],"pink":["be5174","e96989","fa91a3","ffc3be"],"gold":["ae5a2a","e98227","f7ac32","ffd85c"]}[id]
 if old_season==2 and id=="oak":colors=["b5402a","da6332","f6902a","ffc547"]
 if old_season==3:colors=["37656c","588b89","bfdae5","eef7ff"]
 var sz=rv*.83+3.95
 put(arr,x,h+1.6,z,.5,3.2,.5,timber)
 if id=="pine":
  for i in 4:
   var t=2.5-i*.53
   put(arr,x,h+sz-2.36+i*.86,z,t,1.32,t,colors[i])
  return
 put(arr,x,h+sz-1.65,z,2.4,1.14,2.27,colors[0])
 put(arr,x,h+sz-.97,z,2.94,1.4,2.63,colors[1])
 put(arr,x-.07,h+sz-.14,z,1.97,1.08,2.1,colors[3])
 if not close:return
 for i in 12:
  var a=(i+rv)*2.4
  var d=(1.23+sin(a*33)*.31)-maxf(i-6,0)*.086
  var y=h+sz-1.75+i*.16
  put(arr,x+sin(a)*d,y,z+cos(a)*d,1.13,.945,1.07,colors[mini(3,i/4+1)])
  put(arr,x+sin(a)*d-.1,y+.49,z+cos(a)*d,.81,.29,.83,colors[mini(3,i/4+2)])

func chunk(k):
 if chunks.has(k):chunks[k].queue_free()
 var g=Node3D.new()
 add_child(g)
 chunks[k]=g
 var near=(k-center).length()<=2.4
 g.set_meta("near",near)
 var arr=[]
 for i in C:
  for j in C:tile(arr,g,k.x*C+i,k.y*C+j,near)
 var result=batch(g,arr)
 if result and not near:result.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func tile(a,g,x,z,near):
 var k=W.key(x,z)
 var h=W.elev(s,x,z)
 var type=W.terrain(s,x,z)
 var r=W.rand_at(x,z,18)
 var t=W.rand_at(x,z,38)
 var n=W.rand_at(x,z,58)
 var water=h<0 and not s.edits.has(k)
 var col=grass
 if type=="grass":
  if s.planet==1:col=Color("8ec5a7")
  col=col.lerp(Color("5f9e35"),(W.noise(x,z,4,32)*.35+.14*r) if old_season!=3 else r*.065)
  col=col.lightened(t*.055)
 else:col=Color({"path":"e3b971","sand":"edc783","glass":"72d4de","stone":"8a8592","brick":"b7573a","plank":"ae693d"}.get(type,"ad7547")).darkened(.12*r)
 if s.plots.has(k):col=Color("75432d" if s.plots[k].wet>0 else "a97247")
 if water:
  put(a,x,-.72,z,1.002,.85,1.002,pond.lerp(Color("188fa9"),r*.26))
  if near and n<.25:put(a,x,-.28,z,.39+r*.4,.02,.047,"bbf9d9")
  if near and t<.098 and not W.bridge(s,x,z):
   put(a,x,-.258,z,.59,.075,.44,"579359")
   if n>.3:put(a,x,-.16,z,.19,.16,.19,"ff879c")
  return
 var side=3.1
 if near:
  side=maxf(.5,h-mini(mini(W.elev(s,x-1,z),W.elev(s,x+1,z)),mini(W.elev(s,x,z-1),W.elev(s,x,z+1))))
 if type=="grass" and side>.5:
  put(a,x,h-side*.5-.18,z,1,side-.36,1,"a57045")
  side=.36
 put(a,x,h-side*.5,z,1,side,1,col)
 if W.building(s,x,z)!="" or W.bridge(s,x,z):return
 var f=W.feature(s,x,z)
 if f in W.TREES:
  if near:
   var data=[]
   tree(data,f,0,0,0,t,true)
   var m=batch(g,data)
   m.position=Vector3(x,h,z)
   m.set_meta("tree",true)
  else:tree(a,f,x,h,z,t,false)
  return
 if not near:return
 var p=Vector3(x,h,z)
 if s.plots.has(k):
  var bed=s.plots[k]
  for j in [-1,0,1]:put(a,x+j*.3,h+.033,z,.25,.07,.925,"653722" if bed.wet>0 else "8f5236")
  if not bed.get("id","").is_empty():
   var obj=model(g,bed.id+str(clampi(floori(bed.growth*3.),0,3)),p)
   obj.rotation.y=round(t*4.)*PI*.5
   obj.scale=Vector3.ONE*(.91+n*.155)
 elif s.machines.has(k):
  var m=s.machines[k]
  model(g,m.id,p).rotation.y=m.dir*PI*.5
 elif f=="rail" or s.props.has(k):model(g,"fence",p)
 elif f=="sign":model(g,"sign",p)
 elif f=="post":return
 elif f!="":
  var mineral={"ore":"d78755","copper":"f9813a","coal":"34304a","crystal":"64fff3"}.get(f,"b0b7b1")
  put(a,x,h+.27,z,.86,.56,.71,"706f7c")
  put(a,x-.11,h+.49,z,.5,.41,.6,"8e909a")
  put(a,x+.24,h+.53,z+.2,.23,.29,.25,mineral)
  put(a,x-.17,h+.67,z+.07,.34,.27,.24,mineral)
  put(a,x-.05,h+.28,z+.35,.18,.19,.15,mineral)
 elif type=="path":put(a,x+.4-t*.65,h+.01,z+r*.6-.32,.18+r*.13,.025,.11,"f7d485" if t<.5 else "cc984e")
 elif type=="grass" and old_season!=3:
  if n<.36:
   var co=["ffcd22","ffedef","fff9d1","ff6849","cdb0ff"][int(t*5)]
   put(a,x,h+.14,z,.046,.31,.054,"578b32")
   put(a,x,h+.31,z,.204,.133,.16,co)
   put(a,x,h+.38,z,.086,.063,.084,"ffb220")
  if r<.56:
   put(a,x+t*.64-.32,h+.1,z-.19,.076,.205,.069,"71a629")
   put(a,x+t*.64-.23,h+.063,z-.19,.075,.13,.072,"a5cb3e")

func camera_move():
 var p=s.player
 var angle=pitch if mode!=2 else 1.04
 var heading=yaw
 var distance=zoom
 var origin=Vector3(p.x,ground+1.82,p.z)
 if title:
  origin=Vector3(-2.6,2.02,1)
  heading=.17+sin(time*.09)*.046
  angle=.15
  distance=12.7+sin(time*.13)*.34
 if mode==1 and not title:
  origin.y=ground+1.41
  distance=0
 var forward=Vector3(sin(heading),0,cos(heading))
 var right=Vector3(cos(heading),0,-sin(heading))
 var span=distance*cos(angle)
 var high=distance*sin(angle)
 if span>1.:
  for i in range(1,int(span*2)+1):
   var pt=origin+forward*i*.5
   var floor_y=W.elev(s,roundi(pt.x),roundi(pt.z))
   high=maxf(high,(floor_y+.45-origin.y)*span/(i*.5))
 camera.position=origin+forward*span+Vector3.UP*high
 camera.rotation=Vector3(-atan2(high,span) if distance>0 else -angle,heading,0)
 camera.fov=72 if distance==0 else 44
 hero.visible=distance>0
 for k in chunks:
  if not chunks[k].get_meta("near"):continue
  for obj in chunks[k].get_children():
   if not obj.has_meta("tree"):continue
   var delta=obj.position-origin
   var l=delta.dot(forward)
   obj.visible=l<0 or l>span+2.2 or abs(delta.dot(right))>2.38 or l*tan(angle)>delta.y+5.9
 for id in houses:
  var delta=houses[id].position-origin
  var l=delta.dot(forward)
  houses[id].visible=distance==0 or l<0 or l>span+2. or abs(delta.dot(right))>W.HOUSES[id][2]+.43 or l*tan(angle)>delta.y+W.HOUSES[id][4]
 rotor.visible=houses.mill.visible

func pick(point:Vector2)->Dictionary:
 var origin=camera.project_ray_origin(point)
 var direction=camera.project_ray_normal(point)
 var last=""
 var top=0.
 var hit=0.
 var building=""
 var f=""
 var mark=""
 for j in range(1,540):
  var pt=origin+direction*j*.083
  var x=roundi(pt.x)
  var z=roundi(pt.z)
  var k=W.key(x,z)
  if last!=k:
   last=k
   top=W.height(s,x,z)
   hit=top
   f=W.feature(s,x,z)
   building=W.building(s,x,z)
   mark=""
   if building!="" and houses[building].visible:hit=top+W.HOUSES[building][4]
   elif s.plots.has(k):hit+=.11+s.plots[k].growth*.63
   elif s.machines.has(k):hit+=.28 if s.machines[k].id in ["belt","fastBelt","cable"] else .93
   elif f in W.TREES:hit+=2.7
   elif f!="":hit+=.63
   if home.visible:
    for id in LOC:
     if x==LOC[id].x and z==LOC[id].z:
      hit=1.7
      mark=id
    for id in animals:
     var pet=animals[id].position
     if x==roundi(pet.x) and z==roundi(pet.z) and not s.plots.has(k) and not s.machines.has(k):
      hit=.64
      mark=id
  if pt.y<=hit:
   if Vector2(s.player.x-x,s.player.z-z).length()>16.:return {}
   return {"x":x,"z":z,"k":k,"y":top,"who":mark,"building":building}
 return {}

func nearest(tool):
 var p=s.player
 var best=-100.
 var result={}
 for i in range(-3,4):
  for j in range(-3,4):
   var x=roundi(p.x)+i
   var z=roundi(p.z)+j
   var dist=Vector2(x-p.x,z-p.z).length()
   if dist<.55 or dist>3.4:continue
   var k=W.key(x,z)
   var f=W.feature(s,x,z)
   var bed=s.plots.get(k,{})
   var value=0.
   var who=""
   if s.planet==0:
    for n in LOC:
     if LOC[n].x==x and LOC[n].z==z:who=n
   if tool=="hoe":
    value=10 if bed.get("growth",0)>=1 else 7 if bed and not bed.id else 6 if s.machines.has(k) or who else 4 if bed and not bed.wet else 0
   elif tool=="can" and bed and not bed.wet and bed.growth<1:value=10
   elif tool=="seed" and bed and not bed.id:value=10
   elif tool=="axe" and f in W.TREES:value=10
   elif tool=="pick" and f!="":value=8
   elif tool not in ["pick","axe","can","seed"] and not f and not bed and not W.protected_tile(s,x,z) and not s.machines.has(k):value=6
   var score=value-dist+Vector2(x-p.x,z-p.z).normalized().dot(Vector2(sin(p.face),cos(p.face)))
   if score>best:
    best=score
    result={"x":x,"z":z,"k":k,"y":W.height(s,x,z),"who":who,"building":W.building(s,x,z)}
 return result

func move_player(axis:Vector2,jump:bool,fast:bool,dt:float,multiplier=1.):
 var p=s.player
 axis=axis.limit_length(1.).rotated(-yaw)
 var delta=axis*minf(.39,(6.25 if fast else 4.05)*dt*multiplier)
 moving=axis.length()>.08
 if moving:
  for i in 2:
   var x=clampf(p.x+(delta.x if i==0 else 0.),-1000000.,1000000.)
   var z=clampf(p.z+(delta.y if i==1 else 0.),-1000000.,1000000.)
   if W.height(s,roundi(x),roundi(z))<=ground+1.04 and not W.solid(s,roundi(x),roundi(z)):
    p.x=x
    p.z=z
  p.face=atan2(axis.x,axis.y)
  step+=dt*(14 if fast else 10)
 var h=W.height(s,roundi(p.x),roundi(p.z))
 if jump and ground<=h+.04:
  speed_y=6.6
  game.audio.sound("jump")
 speed_y-=18.*dt
 ground+=speed_y*dt
 if ground<=h:
  ground=h
  speed_y=0

func dress():
 var tool=game.tool
 if held==tool:return
 held=tool
 if is_instance_valid(hand):hand.queue_free()
 if is_instance_valid(carried):carried.queue_free()
 if is_instance_valid(projection):projection.queue_free()
 projection=null
 var id="hand_"+tool
 if not shapes.has(id):id="hand_grass"
 var small=shapes.has(tool) and not shapes.has("hand_"+tool)
 if small:id=tool
 carried=model(palm,id)
 carried.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if small:carried.scale=Vector3.ONE*.32
 if tool in game.farm.factory.machines or tool=="fence":
  projection=model(self,id)
  projection.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  projection.material_override=forecast
 hand=model(hero.get_child(2),id,Vector3(-.02,-.36,.1))
 if small:hand.scale=Vector3.ONE*.31
 hand.rotation=Vector3(.08 if tool=="can" else .94,0,.71)

func pose(actor,p,y,ang,stride,action=0.):
 actor.position=Vector3(p.x,y+absf(stride)*.14,p.z)
 actor.rotation.y=ang
 actor.get_child(0).position.y=sin(time*2.6)*.016
 actor.get_child(1).rotation.x=stride
 actor.get_child(2).rotation.x=-.33-stride*.4-action
 actor.get_child(3).rotation.x=-stride
 actor.get_child(4).rotation.x=stride

func players(dt):
 for id in peers.keys():
  if not game.net.peers.has(id):
   peers[id].queue_free()
   peers.erase(id)
 for id in game.net.peers:
  var p=game.net.peers[id]
  if peers.has(id) and peers[id].get_meta("look")!=int(p.look):
   peers[id].queue_free()
   peers.erase(id)
  if not peers.has(id):
   var node=avatar(self,int(p.look))
   peers[id]=node
   node.set_meta("look",int(p.look))
   node.position=Vector3(p.x,0,p.z)
   var tag=Label3D.new()
   tag.font=preload("res://assets/Valley.otf")
   tag.font_size=32
   tag.pixel_size=.008
   tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
   tag.position.y=2.18
   tag.text=id
   node.add_child(tag)
  var actor=peers[id]
  actor.visible=int(p.get("planet",0))==s.planet
  var dest=Vector3(p.x,W.height(s,roundi(p.x),roundi(p.z)),p.z)
  var walk=actor.position.distance_to(dest)>.058
  var now=actor.position.lerp(dest,1.-exp(-dt*14.))
  pose(actor,now,now.y,p.yaw,sin(time*10)*.62 if walk else 0.)

func burst(x,z):
 swing=.37
 var y=W.height(s,x,z)
 for i in 12:
  var a=randf()*TAU
  trail.append([Vector3(x,y+.2,z),Vector3(sin(a)*1.6,randf_range(1.4,4.),cos(a)*1.6),.68])

var bit_count=0
func bit(pos,scale_vec,color):
 if bit_count>=360:return
 rays.multimesh.set_instance_transform(bit_count,Transform3D(Basis.from_scale(scale_vec),pos))
 rays.multimesh.set_instance_color(bit_count,color)
 bit_count+=1

func environment(dt):
 var light=game.farm.daylight()
 var weather=game.farm.weather()
 var clouds={"rain":1.,"snow":.75,"cloud":.4}.get(weather,0.)
 var night=1.-light
 var p=hero.position
 sun.light_energy=(.088+light*.434)*(1.-clouds*.59)
 sun.light_color=Color("ffae62").lerp(Color("fff2d6"),light)
 env.ambient_light_color=Color("869ff7").lerp(Color("fff4ed"),light)
 env.ambient_light_energy=.24+light*.28
 env.fog_light_color=Color("253868").lerp(Color("c0ebff").lerp(Color("a5becb"),clouds),light)
 sky.set_shader_parameter("daylight",light)
 sky.set_shader_parameter("twilight",4.*light*night)
 sky.set_shader_parameter("phase",time)
 sky.set_shader_parameter("cloudy",clouds)
 for l in lights:
  l.visible=night>.045 and l.position.distance_squared_to(p)<410.
  if l.visible:l.light_energy=2.8*night
 flash.position=p+Vector3(0,2.48,1.1)
 flash.light_energy=night*2.5
 var snow=weather=="snow"
 bit_count=0
 if home.visible:
  for j in 6:
   var f=fposmod(time*.21+j/6.,1.)
   bit(Vector3(-8.86+f*1.2,5.24+f*2.1,-6.7),Vector3.ONE*(.42-f*.31),Color("fff9e6"))
 for j in (202 if clouds>=.7 else 53):
  var x=roundi(p.x)+W.rand_at(j,2)*23-11
  var z=roundi(p.z)+W.rand_at(j,4)*21-10
  var y=W.rand_at(j,9)
  if clouds>.69:
   bit(Vector3(x+sin(time+j)*.12,8.-fposmod(time*(2. if snow else 9.)+y*8.,8.)+p.y,z),Vector3.ONE*.062 if snow else Vector3(.017,.34,.018),Color("efffff"))
  else:
   bit(Vector3(x+sin(time*.45+j),p.y+1.87+1.65*sin(y*23.+time*.66),z),Vector3.ONE*(.022+.017*cos(time*2.+j)),Color("ffef76"))
 for j in range(trail.size()-1,-1,-1):
  var mote=trail[j]
  mote[2]-=dt
  if mote[2]<0:trail.remove_at(j)
  else:
   mote[0]+=mote[1]*dt
   mote[1].y-=10.*dt
   bit(mote[0],Vector3.ONE*mote[2]*.16,Color("fff1a5"))
 for m in s.machines.values():
  if abs(m.x-p.x)>20 or abs(m.z-p.z)>20:continue
  if m.id in ["belt","fastBelt"] and not m.output.is_empty():
   var pos=Vector3(m.x,W.elev(s,int(m.x),int(m.z))+.364,m.z)
   bit(pos+Vector3.BACK.rotated(Vector3.UP,m.dir*PI/2)*(m.progress-.5),Vector3(.244,.22,.244),Color("ddecee" if m.output.has("iron") else "b56b4a"))
  if m.id=="lamp" and m.powered:bit(Vector3(m.x,W.elev(s,int(m.x),int(m.z))+1.21,m.z),Vector3(.418,.31,.418),Color("ffe170"))
 rays.multimesh.visible_instance_count=bit_count

func advance(dt):
 time+=dt
 if game.farm.season()!=old_season:reset()
 stream()
 dress()
 camera_move()
 var p=s.player
 pose(hero,p,ground,p.face,sin(step)*.57 if moving else 0.,sin(swing*8.49)*1.2)
 swing=maxf(0.,swing-dt)
 rotor.rotation.z=-time*.265-.55
 for id in people:
  people[id].rotation.y=sin(time*.44+LOC[id].x)*.49
  people[id].position.y=sin(time*1.9+LOC[id].z)*.025
 for id in animals:
  var a=animals[id]
  var f=time*.54+ANIMALS[id].x
  a.position=ANIMALS[id]+Vector3(sin(f)*.38,.034+abs(sin(f*4))*.041,cos(f)*.31)
  a.rotation.y=1.18+cos(f)*2.
 cursor.visible=not focus.is_empty() and not title
 if cursor.visible:
  cursor.position=Vector3(focus.x,focus.y+(.063 if s.plots.has(focus.k) else .01),focus.z)
 players(dt)
 details()
 environment(dt)

func ground_shadows():
 add_child(shadows)
 var plane=PlaneMesh.new()
 plane.size=Vector2(1.18,.74)
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 var tex=GradientTexture2D.new()
 tex.gradient=Gradient.new()
 tex.gradient.offsets=PackedFloat32Array([0.,.54,1.])
 tex.gradient.colors=PackedColorArray([Color("28201f9b"),Color("25141b54"),Color("29202000")])
 tex.fill=GradientTexture2D.FILL_RADIAL
 tex.fill_from=Vector2(.5,.5)
 tex.fill_to=Vector2(.5,0)
 tex.width=48
 tex.height=32
 mat.albedo_texture=tex
 plane.material=mat
 for id in ["hero"]+NPC+ANIMALS.keys():
  var shadow=MeshInstance3D.new()
  shadows.add_child(shadow)
  shadow.mesh=plane
  shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  shadow_nodes[id]=shadow
  if id in ["chick","chick2","cat"]:shadow.scale=Vector3(.62,1.,.62)

func build_details():
 ground_shadows()
 for side in 4:
  var pivot=Node3D.new()
  houses.tower.add_child(pivot)
  pivot.rotation.y=side*PI*.5
  for i in 2:
   var arr=[]
   var span=.394 if i==0 else .523
   put(arr,0,span*.5,0,.089 if i==0 else .061,span,.065,"522e25")
   var needle=batch(pivot,arr)
   needle.position=Vector3(0,4.98,1.48+.033*i)
   clock_hands.append(needle)
 var fest=[]
 var palette=["ed5c4c","ffc857","45c3b1","ffdb96","f292aa"]
 for iz in [-7,-2]:
  for x in [-6,6]:
   put(fest,x,1.65,iz,.113,3.3,.113,"7b4930")
   put(fest,x,3.34,iz,.222,.25,.222,"ffc34f")
  for j in 41:
   var ratio=j/40.
   var y=3.18-.66*sin(ratio*PI)
   var x=ratio*12.-6.
   put(fest,x,y,iz,.317,.042,.041,"684939")
   if j%2:
    put(fest,x,y-.13,iz,.315,.26,.038,palette[int(j/2)%5])
    put(fest,x,y-.304,iz,.16,.102,.038,palette[int(j/2)%5])
 garlands=batch(home,fest)
 palm=Node3D.new()
 camera.add_child(palm)
 var grip=[]
 put(grip,0,-.02,0,.159,.154,.153,"f6a45f")
 put(grip,.028,-.146,.028,.181,.117,.17,"f5d399")
 put(grip,.055,-.256,.065,.192,.163,.18,"b43c2b")
 var sleeve=batch(palm,grip)
 sleeve.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 forecast=StandardMaterial3D.new()
 forecast.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 forecast.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 forecast.albedo_color=Color("5ceeca80")
 var chevron=[]
 for i in 3:
  put(chevron,0,0,.54+i*.12,.48-i*.176,.053,.13,"fff4b2")
 arrow=batch(self,chevron)
 arrow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var glow=StandardMaterial3D.new()
 glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 glow.albedo_color=Color("fff599")
 arrow.material_override=glow


func details():
 for id in shadow_nodes:
  var shadow=shadow_nodes[id]
  var actor=hero if id=="hero" else people.get(id,animals.get(id))
  shadow.visible=hero.visible if id=="hero" else home.visible
  if not shadow.visible:continue
  var pos=actor.position
  var x=roundi(pos.x)
  var z=roundi(pos.z)
  var h=W.height(s,x,z)
  if W.water(s,x,z):
   shadow.visible=false
   continue
  shadow.position=Vector3(pos.x,h+(.081 if s.plots.has(W.key(x,z)) else .018),pos.z)

 var fixed=s.get("story",{}).get("chapter",0)>=8
 garlands.visible=int(s.day-1)%7>=4
 for i in clock_hands.size():
  var hour=i%2==0
  clock_hands[i].rotation.z=-TAU*(s.hour/(12. if hour else 1.) if fixed else (.25 if hour else 0.))
 if fixed and home.visible and last_bell!=int(s.hour):
  if last_bell!=-1:game.audio.sound("day")
  last_bell=int(s.hour)
 palm.visible=mode==1 and not title
 if palm.visible:
  var impact=sin(swing*8.49)
  var walk=sin(step) if moving else 0.
  var y=-.32 if held=="can" else -.46
  palm.position=Vector3(.59+walk*.035-impact*.19,y+abs(walk)*.028+.008*sin(time*2.4)+impact*.073,-.79-impact*.16)
  palm.rotation=Vector3(-.21-impact*1.18,.43,.28+walk*.09)
 arrow.visible=false
 if projection:
  projection.visible=cursor.visible and not focus.who and not focus.building and not s.plots.has(focus.k) and not s.machines.has(focus.k)
  if projection.visible:
   var allowed=not W.protected_tile(s,focus.x,focus.z) and not W.water(s,focus.x,focus.z) and not W.feature(s,focus.x,focus.z) and not s.props.has(focus.k) and s.inv.get(held,0)>0 and (roundi(s.player.x)!=focus.x or roundi(s.player.z)!=focus.z)
   forecast.albedo_color=Color("5ceeca79" if allowed else "fa584784")
   projection.position=cursor.position+Vector3.UP*(.053+.036*sin(time*4.6))
   projection.rotation.y=int(s.dir)*PI*.5
   arrow.visible=allowed and held!="fence"
   arrow.rotation.y=projection.rotation.y
   arrow.position=projection.position+Vector3.UP*.2
