extends SceneTree
## Run headless to check the rig. To regenerate the portrait atlas and
## contact sheets, set PORCELAIN to an existing directory on a display.
## Copy portraits.png into assets after inspecting it (5 looks + 4 guests).
const Atelier=preload("res://src/atelier.gd")
const Cast=preload("res://src/neighbors_cast.gd")
const Portrait=preload("res://src/social_portrait.gd")
const Valley=preload("res://src/valley.gd")
const Kitchen=preload("res://src/kitchen.gd")
var studio={"home":Node3D.new(),"palette":preload("res://src/pigments.gd").new()}
var craft=Atelier.new()
var cast=Cast.new()
var output=OS.get_environment("PORCELAIN")
var camera=Camera3D.new()
var ground=MeshInstance3D.new()
var light=DirectionalLight3D.new()
var largest=0
var checks=0
var failures=0

func _initialize():run.call_deferred()

func expect(ok,reason):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAILED ",reason)

func run():
 root.add_child(studio.home)
 root.add_child(camera)
 root.add_child(ground)
 root.add_child(light)
 if output:
  root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
  root.size=Vector2i(1750,536)
  root.msaa_3d=Viewport.MSAA_4X
  RenderingServer.set_default_clear_color(Color("c4d9cd"))
  camera.projection=Camera3D.PROJECTION_ORTHOGONAL
  camera.current=true
  light.rotation_degrees=Vector3(-45,-30,12)
  light.light_energy=.38
  light.light_color=Color("ffe6be")
  light.shadow_enabled=true
  light.directional_shadow_max_distance=15
  ground.mesh=PlaneMesh.new()
  ground.mesh.size=Vector2(200,200)
  var tint=StandardMaterial3D.new()
  tint.albedo_color=Color("e3d7c2")
  tint.emission_enabled=true
  tint.emission=Color("909580")
  ground.material_override=tint
  ground.position.y=-.01
 for i in Valley.STYLES.size():
  var body=craft.assemble(studio.home,i,Valley.STYLES[i],studio.palette.figure)
  check(body,i,5)
  var peer=craft.assemble(studio.home,i,Valley.STYLES[i],studio.palette.figure)
  expect(peer.torso.mesh==body.torso.mesh,"peer allocated a second outfit")
  expect(peer.neck!=body.neck,"peer sharing a pose")
  var tool=Node3D.new()
  body.get_child(2).add_child(tool)
  tool.position=Vector3(-.02,-.36,.1)
  var pos=tool.global_position
  body.pose(0.,0.,1.,false)
  expect(tool.global_position.distance_to(pos)>.3,"tool did not swing")
  body.pose(0.,0.,0.,true)
  peer.free()
 await photo("farmers",2.16)
 for body in studio.home.get_children():body.rotate_y(-.63)
 await photo("farmside",2.16,.51)
 clean()
 for i in 4:
  var body=cast.dress(studio,Valley.NPC[i])
  check(body,i,4)
  expect(Valley.NPC[i]==Kitchen.GUESTS[i],"guest index")
 await photo("district",2.33,.104,1.01)
 clean()
 for i in Cast.LOC.size():check(cast.dress(studio,Cast.LOC.keys()[i]),i,Cast.LOC.size())
 await photo("neighbors",2.37)
 for i in Cast.LOC.size():
  var body=studio.home.get_child(i)
  body.phase=.72+i
  body.pose(0.,0.,1.27,false)
 await photo("wave",2.45,.37)
 for body in studio.home.get_children():
  body.pose(0.,0.,0.,true)
  body.rotate_y(.63)
 await photo("neighborside",2.37,.64)
 for body in studio.home.get_children():body.rotate_y(2.56)
 await photo("back",2.37,.3)
 clean()
 for i in Portrait.STYLE.size():
  var look=Portrait.STYLE[i]
  var args=[studio,Portrait.CUT[look[0]],Portrait.dyes(i),Portrait.CUT[look[1]],"fair_"+str(i),look[7]]
  var body=cast.dress.callv(args)
  check(body,i%8,8)
  args[2]=Portrait.dyes(i)
  var repeat=cast.dress.callv(args)
  expect(repeat.eyes.mesh==body.eyes.mesh,"day change rebuilt actor")
  repeat.free()
  if i%8==7:
   await photo("lanterns"+str(i/8),3.14,.26)
   clean()
 expect(cast.wardrobe.size()==42,"lost resident wardrobe")
 expect(craft.wardrobe.size()==5,"lost farmer wardrobe")
 expect(largest<=14000,"geometry budget")
 if output:await atlas()
 print("Porcelain: ",checks," checks, ",failures," failures. Largest rig = ",largest," triangles")
 quit(1 if failures else 0)

func check(body,index,count):
 body.position.x=(index-(count-1)*.5)*1.28
 expect(body.get_child_count()==5,"changed root sockets")
 expect(body.get_child(2)==body.arm_l,"wrong tool socket")
 expect(body.eyes.mesh==body.open_eyes,"eyes closed at rest")
 largest=maxi(largest,cost(body))
 body.pose(8.,0.,0.,true)
 var rest=body.neck.transform
 body.pose(18.,0.,0.,true)
 expect(body.neck.transform==rest and body.eyes.mesh==body.open_eyes,"quiet mode")
 body.pose((8.58-body.phase)/body.cadence,.46,0.,false)
 expect(body.eyes.mesh==body.lids,"did not blink")
 expect(body.neck.transform!=rest,"no movement")
 expect(is_equal_approx(body.foot_r.rotation.x,-.46),"stride")
 if body.visitor:
  body.pose(1.,0.,1.24,false)
  expect(body.arm_l.rotation.z<-1.,"missed greeting")
 body.pose(0.,0.,0.,true)

func cost(node):
 var triangles=0
 if node is MeshInstance3D:
  expect(node.mesh.get_surface_count()==1,"split draw")
  expect(node.mesh.surface_get_material(0)==studio.palette.figure,"private material")
  expect(node.get_aabb().is_finite(),"invalid coordinates")
  triangles=node.mesh.surface_get_array_index_len(0)/3
 for child in node.get_children():triangles+=cost(child)
 return triangles

func clean():
 for body in studio.home.get_children():body.free()

func photo(label,height,angle=.104,y=.935):
 if not output:return
 camera.size=height
 var target=Vector3(0,y,0)
 camera.position=target+Vector3(0,sin(angle),cos(angle))*9.
 camera.look_at(target)
 await process_frame
 await RenderingServer.frame_post_draw
 var error=root.get_texture().get_image().save_png(output.path_join(label+".png"))
 expect(error==OK,"could not save "+label)

func atlas():
 ground.hide()
 light.light_energy=.236
 light.shadow_enabled=false
 root.transparent_bg=true
 root.size=Vector2i(512,512)
 var sheet=Image.create(9*256,256,false,Image.FORMAT_RGBA8)
 for i in 9:
  var body
  if i<5:body=craft.assemble(studio.home,i,Valley.STYLES[i],studio.palette.figure)
  else:body=cast.dress(studio,Kitchen.GUESTS[i-5])
  var target=Vector3(0,1.286*body.scale.y,0)
  camera.size=1.472*body.scale.y
  camera.position=target+Vector3(0,.99,9.)
  camera.look_at(target)
  body.rotation.y=-.105 if i%2 else .105
  await process_frame
  await RenderingServer.frame_post_draw
  var thumb=root.get_texture().get_image()
  expect(thumb.get_pixel(0,0).a==0.,"missing transparency")
  thumb.resize(256,256,Image.INTERPOLATE_LANCZOS)
  thumb.fix_alpha_edges()
  sheet.blit_rect(thumb,Rect2i(0,0,256,256),Vector2i(256*i,0))
  body.free()
 expect(sheet.save_png(output.path_join("portraits.png"))==OK,"atlas save")
