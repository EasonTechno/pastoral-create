extends Node3D
const W=preload("res://src/world.gd")
const MODELS=preload("res://assets/models.tres")
const C=8
const NPC=["qiao","su","lu","yu","he","mo","ting","cen","ma","xia"]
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
var palette=preload("res://src/pigments.gd").new()
var shapes={}
var shared={}
var home=Node3D.new()
var wildlife=preload("res://src/fauna_trail.gd").new()
var spire=preload("res://src/lantern_spire.gd").new()
var people={}
var animals={}
var peers={}
var hero
var mechanics=preload("res://src/valley_motion.gd").new()
var rotor
var bridge
var style=0
var canopy=preload("res://src/canopy.gd").new()
var poppets=preload("res://src/poppets.gd").new()
var vantage=preload("res://src/vantage.gd").new()
var ranges=preload("res://src/backcloth.gd").new()
var blockwork=preload("res://src/folded_tools.gd").new()
var toyhouses=preload("res://src/toyhouses.gd").new()
var houses={}
var gate
var lights=[]
var cursor
var water_mesh=BoxMesh.new()
var old_season=-1
var chunks={}
var changed={}
var fields=preload("res://src/ground_art.gd").new()
var fair=preload("res://src/fair.gd").new()
const Guild=preload("res://src/guild.gd")
var survey=false
var survey_center=Vector2(0,-2)
var survey_size=16.
var survey_pitch=.78
var survey_yaw=-.52
var survey_planet=-1
var center=Vector2i(10000000,10000000)
var build_queue=[]
var yaw=.215
var pitch=.166
var view_fov=72.
var bird_pitch=1.04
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
var lamps=preload("res://src/art_lamps.gd").new()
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
 box.material=palette.plain
 for id in MODELS.get_meta("shapes"):
  var arr=[]
  for v in MODELS.get_meta("shapes")[id]:
   var basis=Basis.from_euler(Vector3(v[7],v[8],v[9]))*Basis.from_scale(Vector3(v[3],v[4],v[5]))
   arr.append([Transform3D(basis,Vector3(v[0],v[1],v[2])),Color(v[6])])
  shapes[id]=arr
 fair._astrarium.finish_tools(shapes)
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
 bridge=model(home,"bridge",Vector3(9.5,0,-4))
 toyhouses.mount(self)
 for k in W.SPECIAL:
  if W.SPECIAL[k]=="post":
   var a=k.split(",")
   var post=model(home,"lamp",Vector3(int(a[0]),0,int(a[1])))
   blockwork.posts.append(post)
   if k=="-2,5":gate=post
   lantern(Vector3(int(a[0]),2.,int(a[1])),true)
 for point in [Vector3(-7.9,1.82,-3.55),Vector3(-2.5,1.88,-8.84),Vector3(.53,1.88,-8.84),Vector3(4,3.9,-10.3),Vector3(-3,4.9,-17.44)]:lantern(point,true)
 lamps.prepare(home,lights)
 for id in ANIMALS:animals[id]=model(home,"chick" if id=="chick2" else id,ANIMALS[id])
 for i in 4:
  var id=NPC[i]
  var person=mechanics.cast.dress(self,id)
  person.position=LOC[id]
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
 rays.extra_cull_margin=9000000
 spire.install(self)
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

const PLANTS=["wheat3","pumpkin3","carrot3"]
const STOCK=["cat","chick","cow","sheep"]
const Ripe=preload("res://src/harvest_art.gd")
const Pets=preload("res://src/pets.gd")
var curved_models={}
func model(parent,id,p=Vector3.ZERO):
 if id in PLANTS or id in STOCK:
  if not curved_models.has(id):
   curved_models[id]=Ripe.new().build(id,palette.cereal) if id in PLANTS else Pets.new().build(id,palette.figure)
  var item=MeshInstance3D.new()
  item.mesh=curved_models[id]
  item.position=p
  parent.add_child(item)
  return item
 var m
 if style and shapes.has(id) and blockwork.applies(id):
  m=MultiMeshInstance3D.new()
  m.multimesh=blockwork.press(self,id)
  parent.add_child(m)
 elif shared.has(id):
  m=MultiMeshInstance3D.new()
  m.multimesh=shared[id]
  parent.add_child(m)
 else:
  m=batch(parent,shapes.get(id,shapes.grass if shapes.has("grass") else shapes.sign))
  shared[id]=m.multimesh
 m.position=p
 m.material_override=palette.paint(id)
 return m

var atelier=preload("res://src/atelier.gd").new()
func avatar(parent,costume):
 var outfit=clampi(costume,0,4)
 return atelier.assemble(parent,outfit,STYLES[outfit],palette.figure)

func lantern(p,lit):
 var l=OmniLight3D.new()
 l.position=p
 l.omni_range=5.4
 l.light_color=Color("ffd276")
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

func choose_art(which:int):
 which=clampi(which,0,4)
 if style==which:return
 style=which
 canopy._setup(self)
 if s.is_empty():return
 # Rebuild only the scenery that depends on the cut. Do not call reset(),
 # which would also reset a moving character and the machine animations.
 if is_instance_valid(hero):
  for k in chunks.keys():_retire_chunk(k)
  changed.clear()
  center=Vector2i(9000000,9000000)
  stream(true)
  camera_move()
  held=""
  blockwork.select(self)
  toyhouses.select(self,style)
  poppets.select(self,style)
  vantage.prepare(self)
  toyhouses.tick(self,0.)
  environment(0.)

func reset():
 s=game.farm.s
 if survey and survey_planet!=int(s.planet):
  survey_planet=int(s.planet)
  survey_center=Vector2(0,-2) if s.planet==0 else Vector2.ZERO
 for node in chunks.values():node.queue_free()
 for node in peers.values():node.queue_free()
 peers.clear()
 chunks.clear()
 changed.clear()
 center=Vector2i(9000000,9000000)
 home.visible=s.planet==0
 mechanics.reset(self)
 sky.set_shader_parameter("region",float(s.planet))
 sky.set_shader_parameter("postcard",title)
 buffer=0.
 coyote=0.
 old_season=game.farm.season()
 var colors=game.packs.colors if game.packs else {}
 grass=Color(colors.get("grass",["9abb72","78a670","d8ac69","cddee0"][old_season]))
 pond=Color(colors.get("water","47b3b3"))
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
 blockwork.select(self)
 toyhouses.select(self,style)
 poppets.select(self,style)

func apply_detail():
 sun.shadow_enabled=detail>0
 env.fog_enabled=not survey
 env.fog_density=1.0
 env.fog_depth_end=[46.,52.,57.][detail]
 get_viewport().msaa_3d=Viewport.MSAA_2X if detail>=1 else Viewport.MSAA_DISABLED
 get_viewport().scaling_3d_scale=[.87,1.,1.][detail]
 palette.quality(detail)
 vantage.prepare(self)

# Only detailed chunks retain their per-tile parts. Updating one bed can then
# keep every other crop/tree node and still use one terrain draw per chunk.
class TileBatch:
 var parts=[]
 var instances={}
 var edited_heights={}
 var terrain
 func _init():
  parts.resize(C*C)

var _tile_batches={}
var _trees={}
var _camera_heights={}
var _relief={}
var _lens_center=Vector2.ZERO
var _lens_angle=0.
var _lens_pitch=0.
var _lens_extent=Vector2.ZERO
var _lens_dirty=true

func _mark_cell(x:int,z:int)->Vector2i:
 var k=Vector2i(floori(float(x)/C),floori(float(z)/C))
 if not changed.has(k):changed[k]={}
 changed[k][(x-k.x*C)*C+z-k.y*C]=true
 return k

func dirty(k):
 if k=="*":
  reset()
  return
 var a=k.split(",")
 var x=int(a[0])
 var z=int(a[1])
 var key=_mark_cell(x,z)
 if _relief.erase(key):_lens_dirty=true
 var cache=_tile_batches.get(key)
 if not cache or cache.edited_heights.get(k)!=s.edits.get(k,{}).get("h"):
  if survey:_lens_dirty=true
  # Adjacent tile sidewalls depend on this elevation, even across a seam.
  for move in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
   _mark_cell(x+move.x,z+move.y)
  _camera_heights.erase(Vector2i(x,z))

func _retire_chunk(k):
 var old=chunks[k]
 for obj in old.get_children():_trees.erase(obj)
 old.hide()
 old.queue_free()
 chunks.erase(k)
 _tile_batches.erase(k)

func _stream_axis(position_:float,previous:int)->int:
 # Two tiles of hysteresis prevent a single step back across a chunk
 # boundary from restarting the queue, especially at the (0, 1) spawn.
 var offset=position_+.5-previous*C
 if offset>=-2. and offset<C+2.:return previous
 return floori((position_+.5)/C)

# Every entry point uses the same world-space width budget, including a
# desktop save opened on a wider phone and the drifting title camera.
func survey_zoom(value:float)->float:
 var viewport=get_viewport().get_visible_rect().size
 var aspect=maxf(1.,viewport.x/maxf(1.,viewport.y))
 return clampf(value,5.5,maxf(5.5,minf(23.,49./aspect)))

func fit_survey():
 if not survey or s.is_empty():return
 stream(false,true)
 survey_lens()

func _survey_origin()->Vector2:
 return survey_center+Vector2(.48*sin(time*.21),0.) if title else survey_center

func _drafting():
 return "page" in game and game.page in ["works","decor"]

func view_yaw()->float:
 if _drafting():return survey_yaw
 if vantage.locked:return vantage.angle.x
 return wrapf(survey_yaw+vantage.AZIMUTH[style],-PI,PI) if style else survey_yaw

func view_pitch()->float:
 if _drafting():return survey_pitch
 if vantage.locked:return vantage.angle.y
 if not style:return survey_pitch
 # Top-down mode is the same precise drawing surface in every medium.
 var slope=1.-smoothstep(.83,1.24,survey_pitch)
 return clampf(survey_pitch+vantage.ELEVATION[style]*slope,.55,1.5)

func align_view(angle,elevation):
 vantage.set_angle(angle,elevation)
 if survey:fit_survey()

func release_view():
 if not vantage.locked:return
 vantage.locked=false
 if survey:fit_survey()

func _survey_angle()->float:
 return view_yaw()+sin(time*.11)*.041 if title else view_yaw()

# Only fringe chunks can enter the frame solely because of their elevation.
# Cache their actual range, invalidated by dirty(), instead of keeping a
# wide ring of empty terrain just in case a player has built a high tower.
func _survey_relief(k:Vector2i)->Vector2:
 if _relief.has(k):return _relief[k]
 var lo=0
 var hi=0
 for x in range(k.x*C,k.x*C+C):
  for z in range(k.y*C,k.y*C+C):
   var h=fields.elevation(s,x,z)
   lo=mini(lo,h)
   hi=maxi(hi,h)
 var heights=Vector2(lo,hi)
 _relief[k]=heights
 return heights

# The projected chunk box deliberately overestimates its two outer corners.
# At the fringe, test the actual columns before paying for a whole chunk.
# Only trees need the wider allowance for overhanging crowns and shadows.
func _survey_edge(k:Vector2i,offset:Vector2,extent:Vector2,sine:float,cosine:float,angle:float)->bool:
 var step_x=Vector2.from_angle(angle)
 var step_z=Vector2(-step_x.y,step_x.x)
 var corner=offset-(step_x+step_z)*((C-1)*.5)
 var base=k*C
 var depth=extent.y/sine
 for i in C:
  var column=corner+step_x*i
  for j in C:
   var p=column+step_z*j
   var side=absf(p.x)-extent.x
   if side>4.3:continue
   var h=fields.elevation(s,base.x+i,base.y+j)
   var top=p.y-h*cosine/sine
   var back=-maxf(top,p.y)-depth
   var front=minf(top,p.y)-depth
   if back>4.3 or front>.82+4.8/sine:continue
   if side<1.64 and back<1.64 and front<1.64+2.5/sine:return true
   if W.feature(s,base.x+i,base.y+j) in W.TREES:return true
 return false

func _survey_queue(c:Vector2i,force:bool)->int:
 survey_size=survey_zoom(survey_size)
 var vp=get_viewport().get_visible_rect().size
 var extent=Vector2(vp.x/maxf(1.,vp.y),1.)*(survey_size*.5)
 var origin=_survey_origin()
 var angle=_survey_angle()
 var tilt=view_pitch()
 # The idle path contains no terrain scans or sorting. Sub-tile motion and
 # title sway spend a small part of the overlap already loaded at the edges.
 var motion=origin.distance_to(_lens_center)+absf(angle-_lens_angle)*64.+extent.distance_to(_lens_extent)*1.7
 if not force and not _lens_dirty and c==center and tilt==_lens_pitch and motion<.8:return 0
 _lens_center=origin
 _lens_angle=angle
 _lens_pitch=tilt
 _lens_extent=extent
 _lens_dirty=false
 center=c
 if _relief.size()>256:_relief.clear()
 build_queue.clear()

 # Project each 8x8 square onto both camera axes. A level at height h
 # shifts up by h*cos(pitch). Beyond the floor include crowns up to 4.8
 # screen units above their roots and 3.4 world units of dappled shade.
 var sine=sin(tilt)
 var cosine=cos(tilt)
 var half=C*.5*(absf(cos(angle))+absf(sin(angle)))
 var halo=3.4
 var spare=4. if detail==0 else 8.
 var width=extent.x+halo+spare
 var depth=(extent.y+4.8+17.*cosine)/sine+spare
 var radius=ceili((Vector2(width,depth).length()+half+9.)/C)
 var candidates=[]
 var ranks={}
 var required=0
 for dx in range(-radius,radius+1):
  for dz in range(-radius,radius+1):
   var key=c+Vector2i(dx,dz)
   var offset=(Vector2(key*C)+Vector2.ONE*((C-1)*.5)-origin).rotated(angle)
   var lateral=absf(offset.x)-half-extent.x-halo
   if lateral>spare:continue
   var back=-offset.y-half-extent.y/sine-halo
   var front=offset.y-half-(extent.y+4.8)/sine
   if back>spare+3.*cosine/sine or front>spare+17.*cosine/sine:continue
   if back>.8 or front>.8:
    var heights=_survey_relief(key)
    back+=heights.x*cosine/sine
    front-=heights.y*cosine/sine
   var gap=maxf(lateral,maxf(front,back))
   if gap>spare:continue
   if gap<=.8 and gap> -5. and not _survey_edge(key,offset,extent,sine,cosine,angle):
    gap=.81+clampf(gap+5.,0.,5.)*.4
   ranks[key]=gap
   candidates.append(key)
   if gap<=.8:required+=1
 candidates.sort_custom(func(a,b):return ranks[a]<ranks[b])

 # Fill actual gaps before rendering. Draw existing tiles at their old
 # detail until the normal per-frame budget can refine them. Spare chunks
 # reuse the previous mobile/desktop allocation (61/97), not another ring.
 var wanted={}
 var missing=0
 var refine=[]
 var keep=maxi(required,61 if detail==0 else 97)
 for i in mini(keep,candidates.size()):
  var key=candidates[i]
  wanted[key]=true
  if not chunks.has(key):
   build_queue.append(key)
   if i<required:missing+=1
  elif chunks[key].get_meta("near")!=((key-c).length_squared()<=8):
   refine.append(key)
 build_queue.append_array(refine)
 for k in chunks.keys():
  if not wanted.has(k):_retire_chunk(k)
 return missing

func stream(initial=false,arrival=false):
 if initial:
  _trees.clear()
  _tile_batches.clear()
  _relief.clear()
  _lens_dirty=true
 var origin=survey_center if survey else Vector2(s.player.x,s.player.z)
 var c=Vector2i(_stream_axis(origin.x,center.x),_stream_axis(origin.y,center.y))
 var amount=1 if detail==0 else 2
 if survey:
  amount=maxi(amount,_survey_queue(c,initial or arrival))
 elif c!=center:
  center=c
  _camera_heights.clear()
  build_queue.clear()
  var r=3+detail
  var radius_sq=(r+.45)*(r+.45)
  for k in chunks.keys():
   if (k-c).length_squared()>radius_sq:_retire_chunk(k)
  var priority={}
  var forward=Vector2(-sin(yaw),-cos(yaw))
  for a in range(-r,r+1):
   for b in range(-r,r+1):
    var delta=Vector2i(a,b)
    var k=c+delta
    var d=delta.length_squared()
    if d>radius_sq:continue
    var near=d<=5
    if chunks.has(k) and chunks[k].get_meta("near")==near:continue
    priority[k]=d-.4*Vector2(delta).dot(forward)+(50 if chunks.has(k) and not near else 0)
    build_queue.append(k)
  build_queue.sort_custom(func(a,b):return priority[a]<priority[b])
  if initial:amount=21 if detail==0 else build_queue.size()
 for i in mini(amount,build_queue.size()):
  var k=build_queue.pop_front()
  chunk(k)
  changed.erase(k)
 for k in changed:
  if _tile_batches.has(k):_patch_tiles(k,changed[k])
  elif chunks.has(k) and k not in build_queue:chunk(k)
 changed.clear()

func _patch_tiles(k,indices):
 var g=chunks[k]
 var cache=_tile_batches[k]
 for index in indices:
  if cache.instances.has(index):
   for obj in cache.instances[index]:
    _trees.erase(obj)
    obj.hide()
    obj.queue_free()
   cache.instances.erase(index)
  var data=[]
  var first=g.get_child_count()
  var x=k.x*C+floori(float(index)/C)
  var z=k.y*C+index%C
  if not s.edits.is_empty() or not cache.edited_heights.is_empty():
   var key=W.key(x,z)
   if s.edits.has(key):cache.edited_heights[key]=s.edits[key].h
   else:cache.edited_heights.erase(key)
  tile(data,g,x,z,true)
  cache.parts[index]=data
  for n in range(first,g.get_child_count()):
   var obj=g.get_child(n)
   if obj.has_meta("tree"):_trees[obj]=true
   if not cache.instances.has(index):cache.instances[index]=[]
   cache.instances[index].append(obj)
 if cache.terrain:
  cache.terrain.hide()
  cache.terrain.queue_free()
 var arr=[]
 for part in cache.parts:arr.append_array(part)
 cache.terrain=batch(g,arr)

const Sprouts=preload("res://src/art_sprouts.gd")
var sheaves=preload("res://src/sheaves.gd").new()
var minerals=preload("res://src/minerals.gd").new()
var woodcut=preload("res://src/woodcut.gd").new()
var grove=preload("res://src/grove.gd").new()

func chunk(k):
 if chunks.has(k):_retire_chunk(k)
 var g=Node3D.new()
 add_child(g)
 chunks[k]=g
 var near=(k-center).length_squared()<=(8 if survey else 5)
 g.set_meta("near",near)
 fields.prepare(g,C,near)
 if near:
  _tile_batches[k]=TileBatch.new()
  _patch_tiles(k,range(C*C))
 else:
  var arr=[]
  for i in C:
   for j in C:tile(arr,g,k.x*C+i,k.y*C+j,false)
  var result=batch(g,arr)
  if result:result.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func tile(a,g,x,z,near):
 var k=W.key(x,z)
 var h=fields.elevation(s,x,z)
 var type=W.terrain(s,x,z,h)
 var r=W.rand_at(x,z,18)
 var t=W.rand_at(x,z,38)
 var n=W.rand_at(x,z,58)
 var water=h<0 and not s.edits.has(k)
 var col=grass
 if type=="grass":
  if s.planet==1:col=Color("8ec5a7")
  col=col.lerp(Color("448770"),(W.noise(x,z,6,32)*.64+.055*r) if old_season!=3 else r*.065)
  col=col.lightened(t*.026)
 else:col=Color({"path":"d7af73","sand":"edc783","glass":"72d4de","stone":"8a8592","brick":"b7573a","plank":"ae693d"}.get(type,"ad7547")).darkened(.12*r)
 if s.plots.has(k):col=Color("75432d" if s.plots[k].wet>0 else "a97247")
 var f=W.feature(s,x,z)
 if type=="grass" and not s.plots.has(k):col=W.Islands.pigment(s,x,z,col)
 fields.paint(self,g,x,z,h,type,col,water,near or (survey and s.edits.has(k)),f)
 if water or W.building(s,x,z)!="" or W.bridge(s,x,z):return
 if f in W.TREES:
  # Keep the same illustrated orchard in low angles and on the map.
  # Distant perspective trees remain baked into their terrain batch.
  if style and canopy.tree(self,g,f,x,h,z,t):return
  if survey or near:woodcut.plant(self,g,f,x,h,z,t)
  else:grove.plant(self,g,a,f,x,h,z,t,near)
  return
 if not near and (not survey or (not f and not s.plots.has(k) and not s.machines.has(k) and not s.props.has(k))):return
 var p=Vector3(x,h,z)
 if s.plots.has(k):
  var bed=s.plots[k]
  if not bed.get("id","").is_empty():
   if style and canopy.plant(self,g,bed,p,t):return
   if sheaves.extra(self,g,bed,p,t):return
   if bed.growth>=1. and sheaves.plant(self,g,bed.id,p,t):return
   if bed.growth<1. and bed.id in sheaves.PLANTS:
    if Sprouts.plant(sheaves.sheets,g,bed.id,clampi(floori(bed.growth*3.),0,2),p,t):return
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
  minerals.plant(self,g,f,x,h,z,t)
 elif near and not s.edits.has(k) and W.Islands.site(s,x,z)>=0 and _regional_detail(g,x,h,z,k,r,t):return
 elif type=="grass" and old_season!=3 and (s.planet!=1 or x*x+z*z>7):
  grove.meadow(a,x,h,z,r,t,n,old_season==2,detail==0)

func screen_delta(delta:Vector2)->Vector2:
 var scale=survey_size/maxf(1.,get_viewport().get_visible_rect().size.y)
 return (Vector2(delta.x,delta.y/sin(view_pitch()))*scale).rotated(-view_yaw())

func pan_to(destination:Vector2):
 survey_center=destination.clamp(Vector2.ONE*-999940.,Vector2.ONE*999940.)
 focus={}
 camera_move()

func survey_lens():
 var tilt=view_pitch()
 var origin=_survey_origin()
 var target=Vector3(origin.x,0,origin.y)
 # Keep even a 17-high column at the lower screen edge in front of the
 # near plane. Orthographic scale is independent of camera distance.
 var depth=maxf(34.,(18.5+survey_size*.5*cos(tilt))/sin(tilt))
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=survey_size
 camera.rotation=Vector3(-tilt,_survey_angle(),0.)
 camera.position=target+camera.basis.z*depth
 if sun.shadow_enabled:
  sun.directional_shadow_max_distance=maxf(46.,depth+(survey_size*.5*cos(tilt)+4.)/sin(tilt))
 gate.visible=true
 hero.visible=false
 for house in houses.values():house.visible=true
 rotor.visible=true

func camera_move():
 if survey:
  survey_lens()
  return
 if camera.projection!=Camera3D.PROJECTION_PERSPECTIVE:sun.directional_shadow_max_distance=46.
 camera.projection=Camera3D.PROJECTION_PERSPECTIVE
 var p=s.player
 var angle=pitch if mode!=2 else bird_pitch
 var heading=yaw
 var distance=zoom
 var origin=Vector3(p.x,ground+1.82,p.z)
 if title:
  origin=Vector3(-1.36,1.43,1.28)
  heading=.158+sin(time*.114)*.053
  angle=-.051
  distance=5.84+sin(time*.18)*.25
 if style and not title and mode!=1:
  # Dolly back while narrowing the lens to hold the foreground figure
  # at the same apparent scale and compress the depth of the scenery.
  var dolly=tan(deg_to_rad(22.))/tan(deg_to_rad(vantage.FIELD[style]*.5))
  distance=minf(distance*dolly,24.)
  angle=clampf(angle+vantage.WALK_RISE[style],.035,1.42)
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
   var key=Vector2i(roundi(pt.x),roundi(pt.z))
   if not _camera_heights.has(key):_camera_heights[key]=W.elev(s,key.x,key.y)
   var floor_y=_camera_heights[key]
   high=maxf(high,(floor_y+.45-origin.y)*span/(i*.5))
 camera.position=origin+forward*span+Vector3.UP*high
 camera.rotation=Vector3(-atan2(high,span) if distance>0 else -angle,heading,0)
 camera.fov=view_fov if distance==0 else vantage.FIELD[style]
 gate.visible=not title
 hero.visible=distance>0
 var slope=tan(angle)
 for obj in _trees:
  var delta=obj.position-origin
  var l=delta.dot(forward)
  obj.visible=l<0 or l>span+2.2 or abs(delta.dot(right))>2.38 or l*slope>delta.y+5.9
 for id in houses:
  var delta=houses[id].position-origin
  var l=delta.dot(forward)
  houses[id].visible=distance==0 or l<0 or l>span+2. or abs(delta.dot(right))>W.HOUSES[id][2]+.43 or l*slope>delta.y+W.HOUSES[id][4]
 rotor.visible=houses.mill.visible

func pick(point:Vector2)->Dictionary:
 # Walk cell boundaries, not fixed ray increments. Test crops against
 # the middle of the leaves, so a foreground row cannot steal the tap
 # at the projected centre of the row behind it.
 var origin=camera.project_ray_origin(point)
 var ray=camera.project_ray_normal(point)
 var x=roundi(origin.x)
 var z=roundi(origin.z)
 var dx=int(signf(ray.x))
 var dz=int(signf(ray.z))
 var sx=1./absf(ray.x) if dx else INF
 var sz=1./absf(ray.z) if dz else INF
 var tx=(.5+(x-origin.x)*dx)*sx
 var tz=(.5+(z-origin.z)*dz)*sz
 var travel=.0
 var near_edge={}
 if survey:
  # Start just above the local roofline instead of scanning empty sky.
  var start=maxf(0.,(origin.y-19.)/maxf(.01,-ray.y))
  origin+=ray*start
  x=roundi(origin.x)
  z=roundi(origin.z)
  tx=(.5+(x-origin.x)*dx)*sx
  tz=(.5+(z-origin.z)*dz)*sz
 var precise=style>0 and home.visible and not _drafting()
 var decor_hit=toyhouses.pick_surface(self,origin,ray) if precise else {}
 while travel<65.:
  var end=minf(tx,tz)
  if decor_hit and decor_hit.depth<=end:
   var addr=W.HOUSES[decor_hit.id]
   return {"x":addr[0],"z":addr[1],"k":W.key(addr[0],addr[1]),"y":0.,"who":"","building":decor_hit.id}
  var k=W.key(x,z)
  var y=W.height(s,x,z)
  var height=y
  var building=W.building(s,x,z)
  var who=""
  var crop=s.plots.get(k,{})
  if building and not houses[building].visible:building=""
  if building:height+=0. if precise else W.HOUSES[building][4]
  elif crop:height+=.09+crop.growth*.425
  elif s.machines.has(k):height+=.28 if s.machines[k].id in ["belt","fastBelt","cable"] else .93
  else:
   var feature=W.feature(s,x,z)
   if feature in W.TREES:height+=2.7
   elif feature!="" or s.props.has(k):height+=.63
   elif W.water(s,x,z):height=-.295
   if home.visible:
    for id in people:
     if x==roundi(people[id].position.x) and z==roundi(people[id].position.z):
      height=1.74
      who=id
    for id in animals:
     var pet=animals[id].position
     if x==roundi(pet.x) and z==roundi(pet.z):
      height=.88 if id in ["cow","sheep"] else .58
      who=id
  var bottom=origin.y+minf(ray.y*travel,ray.y*end)
  if bottom<=height+.32:
   if not survey and Vector2(s.player.x-x,s.player.z-z).length()>16.:
    if bottom<=height:return near_edge
   else:
    var target={"x":x,"z":z,"k":k,"y":y,"who":who,"building":building}
    if bottom<=height:return near_edge if near_edge and not crop and not who and not building else target
    if crop and crop.growth>.3 and not near_edge:near_edge=target
  travel=end
  if tx<=end:
   x+=dx
   tx+=sx
  if tz<=end:
   z+=dz
   tz+=sz
 return near_edge

func verb(t,tool):
 if not t:return ""
 if t.who:return "交谈" if t.who in NPC or str(t.who).begins_with("fair_") else "喂食"
 var site_mark=W.Islands.cell(s,t.x,t.z)
 if site_mark=="X":return "航图"
 if site_mark in ["a","b","c"]:return "航标"
 if t.building:return {"market":"集市","tower":"手记","mill":"机械","cottage":"农舍"}[t.building]
 var k=t.k
 if s.machines.has(k):return "回收" if tool=="pick" else "管理"
 if s.props.has(k):return "回收" if tool=="pick" else ""
 var plot=s.plots.get(k,{})
 if plot:
  if plot.growth>=1.:return "收获"
  if tool=="pick":return "回收"
  if plot.id=="" and tool!="can":return "播种"
  return "浇水" if game.farm._needs_water(plot) else "查看"
 var feature=W.feature(s,t.x,t.z)
 if feature in W.TREES:return "砍伐"
 if feature in game.farm.DEPOSITS:return "采矿"
 if feature=="sign":return "指南"
 if feature or W.protected_tile(s,t.x,t.z):return ""
 if W.water(s,t.x,t.z) and tool not in game.farm.BLOCKS:return "钓鱼"
 if tool=="pick":return "挖掘"
 if tool in game.farm.BLOCKS or tool in game.farm.factory.machines or tool=="fence":return "放置"
 if tool in ["hoe","seed"] and W.terrain(s,t.x,t.z) in ["grass","sand","path"]:return "开垦"
 return ""

func nearest(tool,job="",seen={}):
 var p=s.player
 var origin=Vector2(p.x,p.z)
 var heading=Vector2(sin(p.face),cos(p.face))
 if mode==1:
  # First person uses the same picking ray and reach as a direct touch.
  # Never start an action on something behind the player.
  var aim=pick(get_viewport().get_visible_rect().get_center())
  if aim and not seen.has(aim.k):
   var intended=verb(aim,tool)
   if intended and (not job or job==intended):return aim
  if not job:return {}
  heading=Vector2(-sin(yaw),-cos(yaw))
 var best=-100.
 var result={}
 var people_at={}
 if s.planet==0:
  for n in people:people_at[W.key(roundi(people[n].position.x),roundi(people[n].position.z))]=n
  for n in animals:
   var a=animals[n].position
   people_at[W.key(roundi(a.x),roundi(a.z))]=n
 for i in range(-3,4):
  for j in range(-3,4):
   var x=roundi(p.x)+i
   var z=roundi(p.z)+j
   var delta=Vector2(x,z)-origin
   var dist=delta.length()
   if dist<.48 or dist>3.45:continue
   if mode==1 and (delta.dot(heading)<dist*.6 or not camera.is_position_in_frustum(Vector3(x,W.height(s,x,z)+.32,z))):continue
   var k=W.key(x,z)
   if seen.has(k):continue
   var target={"x":x,"z":z,"k":k,"who":people_at.get(k,"") if not s.plots.has(k) and not s.machines.has(k) else "","building":W.building(s,x,z)}
   var action=verb(target,tool)
   if not action or (job and job!=action):continue
   var weight=0.
   match action:
    "收获":weight=10. if tool=="hoe" else 5.
    "浇水":weight=12. if tool=="can" else 4.
    "播种":weight=12. if tool=="seed" else 7.
    "开垦":weight=2.
    "采矿":weight=12. if tool=="pick" else 3.
    "砍伐":weight=12. if tool=="axe" else 3.
    "放置":weight=12.
    "挖掘":weight=6.
    "回收":weight=8. if s.machines.has(k) or s.props.has(k) else 2.
    "查看":weight=1.
    "指南":weight=2.
    _:weight=6.
   var score=weight-dist+delta.normalized().dot(heading)*1.48
   if score>best:
    best=score
    result=target
 if result:result.y=W.height(s,result.x,result.z)
 return result

var buffer=0.
var coyote=0.
func move_player(axis:Vector2,jump:bool,fast:bool,dt:float,multiplier=1.,analog=false):
 var p=s.player
 axis=axis.limit_length(1.).rotated(-yaw)
 var drive=axis.length()
 var sprint=1. if fast else (smoothstep(.61,.96,drive) if analog else 0.)
 var speed=lerpf(4.05,6.25,sprint)*multiplier
 moving=drive>.025
 if moving:
  var delta=axis*(speed*dt)
  var steps=maxi(1,ceili(delta.length()/.36))
  delta/=steps
  for n in steps:
   for i in 2:
    var x=clampf(p.x+(delta.x if i==0 else 0.),-1000000.,1000000.)
    var z=clampf(p.z+(delta.y if i==1 else 0.),-1000000.,1000000.)
    if W.height(s,roundi(x),roundi(z))<=ground+1.04 and not W.solid(s,roundi(x),roundi(z)):
     p.x=x
     p.z=z
  p.face=atan2(axis.x,axis.y)
  step+=dt*lerpf(4.,14.,drive)*(.78+.22*sprint)
 var h=W.height(s,roundi(p.x),roundi(p.z))
 buffer=.13 if jump else buffer-dt
 coyote=.105 if ground<=h+.035 and speed_y<=0 else coyote-dt
 if buffer>0. and coyote>0.:
  speed_y=6.6
  buffer=0.
  coyote=0.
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
 actor.pose(time,stride,action,"settings" in game and game.settings.get("reduced",false))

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
  actor.visible=not survey and int(p.get("planet",0))==s.planet
  if not actor.visible:continue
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
 var still="settings" in game and game.settings.get("reduced",false)
 var brush_time=0. if still else time
 palette.light(light,clouds,brush_time)
 fields.light(light,clouds,brush_time,s)
 minerals.light(self,light,clouds,brush_time)
 woodcut.light(self,light,clouds,brush_time)
 sheaves.light(self,light,clouds,brush_time)
 var p=Vector3(survey_center.x,0,survey_center.y) if survey else hero.position
 # With real shadows the directional pass is stronger than the battery
 # preset. Retain the engraved highlights on brass and pale pavers.
 sun.light_energy=(.088+light*(.292 if sun.shadow_enabled else .434))*(1.-clouds*.59)
 var amber=smoothstep(14.3,17.5,s.hour)*(1.-smoothstep(18.,19.4,s.hour))
 sun.light_color=Color("ffae62").lerp(Color("fff2d6"),light*(1.-amber*.66))
 env.ambient_light_color=Color("869ff7").lerp(Color("fff4ed"),light)
 env.ambient_light_energy=.24+light*.28
 var haze=[Color("ccf1ff"),Color("ffe6f4"),Color("ffd7a7")][s.planet]
 env.fog_light_color=Color("2f4079").lerp(haze,light).lerp(Color("ffd597"),3.26*night*light).lerp(Color("97accc"),clouds*(.24+.48*light))
 vantage.light(self,light,amber,clouds,night)
 ranges.draw(self,light,amber,clouds)
 if style:canopy.light(self,light,clouds,brush_time)
 sky.set_shader_parameter("daylight",light)
 sky.set_shader_parameter("twilight",4.*light*night)
 sky.set_shader_parameter("phase",brush_time)
 sky.set_shader_parameter("cloudy",clouds)
 for l in lights:
  l.visible=night>.045 and l.position.distance_squared_to(p)<410.
  if l.visible:l.light_energy=2.25*night
 lamps.light(night,brush_time,gate.visible,p)
 flash.position=p+Vector3(0,2.48,1.1)
 flash.light_energy=0. if survey else night*2.5
 var snow=weather=="snow"
 bit_count=0
 if title and home.visible and not survey:
  for j in 24:
   var u=fposmod(time*.16+W.rand_at(j,17),1.)
   var x=-5.+W.rand_at(j,4)*10.+sin(time*.87+j)*.72
   var z=-4.8+W.rand_at(j,6)*8.
   var y=4.8-u*4.67
   var size=.052+.031*cos(time*1.1+j)
   bit(Vector3(x,y,z),Vector3(size,.029,size*.77),Color("fff6dc" if j%3==0 else "ff9baf"))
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
 if not survey:pose(hero,p,ground,p.face,sin(step)*.57 if moving else 0.,sin(swing*8.49)*1.2)
 if title and not survey and not ("settings" in game and game.settings.get("reduced",false)):
  hero.rotation.y=.09+sin(time*.73)*.12
  hero.get_child(0).rotation.z=.035*sin(time*1.73)
  hero.get_child(1).rotation.z=.15+.07*sin(time*2.1)
 swing=maxf(0.,swing-dt)
 mechanics.update(self,dt)
 for id in people:people[id].visible=not title or survey
 for id in animals:
  var a=animals[id]
  var f=time*.54+ANIMALS[id].x
  a.position=ANIMALS[id]+Vector3(sin(f)*.38,.034+abs(sin(f*4))*.041,cos(f)*.31)
  a.rotation.y=1.18+cos(f)*2.
  if title and not survey and id in ["chick","cat"]:
   a.position=Vector3(.96,.02,1.43) if id=="chick" else Vector3(-1.21,.02,1.54)
   a.rotation.y=-.3 if id=="chick" else .63
   a.position.y+=maxf(0.,sin(time*3.8+f))*.09
   a.rotation.z=sin(time*3.)*.05
  elif not title:a.rotation.z=0.
 cursor.visible=not focus.is_empty() and not title
 if cursor.visible:
  var plane=focus.y+(.063 if s.plots.has(focus.k) else .01)
  if focus.y<0 and W.water(s,focus.x,focus.z):plane=-.136 if style else -.264
  cursor.position=Vector3(focus.x,plane,focus.z)
 players(dt)
 details()
 if home.visible:toyhouses.decorate(self,[Guild.rank(s,"cottage"),Guild.rank(s,"market"),Guild.rank(s,"mill"),Guild.rank(s,"tower")],dt)
 toyhouses.tick(self,dt)
 spire.update(self,dt)
 wildlife.update(self,dt)
 poppets.tick(self,dt)
 environment(dt)

func ground_shadows():
 add_child(shadows)
 var plane=PlaneMesh.new()
 plane.size=Vector2(1.28,.836)
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 var tex=GradientTexture2D.new()
 tex.gradient=Gradient.new()
 tex.gradient.offsets=PackedFloat32Array([0.,.44,.53,.76,.89,1.])
 tex.gradient.colors=PackedColorArray([Color("2b1426ab"),Color("27172b88"),Color("2818335d"),Color("222b4547"),Color("222b4516"),Color("24203f00")])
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
 var pennants=["ed5c4c","ffc857","45c3b1","ffdb96","f292aa"]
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
    put(fest,x,y-.13,iz,.315,.26,.038,pennants[int(j/2)%5])
    put(fest,x,y-.304,iz,.16,.102,.038,pennants[int(j/2)%5])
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
 palm.visible=mode==1 and not title and not survey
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
   var allowed=not W.protected_tile(s,focus.x,focus.z) and not W.water(s,focus.x,focus.z) and not W.feature(s,focus.x,focus.z) and not s.props.has(focus.k) and s.inv.get(held,0)>0 and (survey or roundi(s.player.x)!=focus.x or roundi(s.player.z)!=focus.z)
   forecast.albedo_color=Color("5ceeca79" if allowed else "fa584784")
   projection.position=cursor.position+Vector3.UP*(.053+.036*sin(time*4.6))
   projection.rotation.y=int(s.dir)*PI*.5
   arrow.visible=allowed and held!="fence"
   arrow.rotation.y=projection.rotation.y
   arrow.position=projection.position+Vector3.UP*.2

# Local flora and sleepers are illustrations, not harvestable player plots.
func _regional_detail(g,x,h,z,k,r,t):
 if s.get("decor",{}).get("maps",{}).get(str(int(s.planet)),{}).has(k):return false
 var i=W.Islands.site(s,x,z)
 var place=W.Islands.PLACES[i]
 var u=x-place[2]
 var w=z-place[3]
 var tile_id=W.Islands.cell(s,x,z)
 if tile_id in ["X","a","b","c"]:return false
 if tile_id=="=":
  if i==9 and abs(w)==5:
   var parts=[]
   for side in [-1,1]:put(parts,x,h+.067,z+.236*side,1.01,.065,.067,"e2a351")
   for side in [-.3,0.,.3]:put(parts,x+side,h+.034,z,.131,.06,.775,"743821")
   batch(g,parts)
   return true
  return false
 var p=Vector3(x,h,z)
 if i==0 and tile_id=="." and ((u<=-4 and u>=-9 and w>=-3 and w<=0) or (u>=1 and u<=4 and w<=-3 and w>=-6)):
  return Sprouts.plant(sheaves.sheets,g,"wheat",2,p,t)
 if tile_id=="v":return Sprouts.plant(sheaves.sheets,g,"berry",2,p,t)
 if i==4 and r>.83:return Sprouts.plant(sheaves.sheets,g,"pumpkin",1,p,t)
 if i==5 and r>.85:
  return sheaves.extra(self,g,{"id":"mushroom","growth":1.0},p,t)
 if i==6 and r>.91:return Sprouts.plant(sheaves.sheets,g,"corn",2,p,t)
 return false
