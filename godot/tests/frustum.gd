extends SceneTree
## A real terrain streamer with no saves, audio, or network state. Inspect
## the first displayed frame, before the spare-tile queue has time to drain.
const Valley=preload("res://src/valley.gd")
const C=Valley.C
var view=Valley.new()
var farm=preload("res://src/farm.gd").new()
var look=0
var tool="hoe"
var net={"peers":{}}
var packs=null
var failures=0
var peak=0
var cases=0

func _initialize():go.call_deferred()

func check(ok,message):
 if not ok:
  failures+=1
  print("FAILED: ",message)

func cell_for(p:Vector2)->Vector2i:
 return Vector2i(floori((p.x+.5)/C),floori((p.y+.5)/C))

func world_at(pixel:Vector2,height:float)->Vector3:
 var cam=view.camera
 var p=cam.project_ray_origin(pixel)
 var ray=cam.project_ray_normal(pixel)
 return p+ray*((height-p.y)/ray.y)

func coverage(label):
 var rect=root.get_visible_rect()
 var needed={}
 var cam=view.camera
 peak=maxi(peak,view.chunks.size())
 cases+=1
 check(cam.size*rect.size.x/rect.size.y<49.001,label+" exceeds width budget")
 # Sample all four edges and the interior independently of the streamer's
 # rotated-box test. Camera rays must reach loaded tiles, even on resize.
 for i in 49:
  for j in 29:
   var pixel=Vector2.ONE+(rect.size-Vector2.ONE*2.)*Vector2(i/48.,j/28.)
   var world=world_at(pixel,0.)
   var flat=Vector2(world.x,world.z)
   needed[cell_for(flat)]=true
   if not view.title and i in [0,48] and j in [0,28]:
    var delta=view.screen_delta(pixel-rect.get_center())
    check(flat.distance_to(view.survey_center+delta)<.002,label+" touch projection")
 # A hill can project into the frame even if its footprint is outside it.
 # Check the actual generated terrain and the loaded ground draw batches.
 var origin=Vector2i(view.survey_center.round())
 for x in range(origin.x-45,origin.x+46):
  for z in range(origin.y-45,origin.y+46):
   var p=Vector2(x,z)
   var key=cell_for(p)
   if needed.has(key):continue
   var h=view.fields.elevation(farm.s,x,z)
   if h<0 and not farm.s.edits.has("%d,%d"%[x,z]):h=-.295
   if rect.has_point(cam.unproject_position(Vector3(x,h,z))):needed[key]=true
 for key in needed:
  var g=view.chunks.get(key)
  if not g or not g.visible or g.is_queued_for_deletion() or not g.has_node("Ground"):
   check(false,label+" missing ground "+str(key))
   continue
  var batch=g.get_node("Ground").multimesh
  check(batch.instance_count==C*C and batch==g.get_meta("ground"),label+" incomplete batch "+str(key))
 print(label," · ",rect.size," visible ",needed.size()," loaded ",view.chunks.size())

func go():
 root.size=Vector2i(2608,1200)
 await process_frame
 farm.start()
 farm.dirty.connect(view.dirty)
 root.add_child(view)
 view.detail=0
 view.survey=true
 view.survey_planet=0
 view.title=true
 view.survey_yaw=.59
 view.survey_pitch=.73
 view.survey_size=21.8
 view.survey_center=Vector2(-6.2,-1.7)
 view.setup(self)
 coverage("Xiaomi 17 Pro Max 2608x1200 title")
 check(view.chunks.has(Vector2i(-3,3)),"2608x1200 bottom-left title regression")
 for now in [8.,22.,41.]:
  view.time=now
  view.stream()
  view.camera_move()
  coverage("2608x1200 title drift")
 root.size=Vector2i(1600,720)
 await process_frame
 view.time=0.
 view.fit_survey()
 coverage("20:9 title")
 check(view.chunks.has(Vector2i(-3,3)),"20:9 bottom-left title regression")
 view.title=false
 view.survey_pitch=.77
 view.survey_yaw=.64
 view.survey_size=20.
 view.pan_to(Vector2(0,-1))
 view.fit_survey()
 coverage("home")
 check(view.chunks.has(Vector2i(-2,3)),"20:9 bottom-left home regression")
 for i in 100:
  if not view.build_queue:break
  view.stream()
 var initial=view.chunks.duplicate()
 view.pan_to(view.survey_center+Vector2(.02,.03))
 view.stream()
 check(view.chunks==initial,"sub-tile movement rebuilt settled chunks")
 for size in [Vector2i(1024,768),Vector2i(1680,720),Vector2i(2240,720),Vector2i(1560,720)]:
  root.size=size
  await process_frame
  view.survey_size=23.
  view.fit_survey()
  coverage("resize")
  check(view.chunks.get(Vector2i.ZERO)==initial.get(Vector2i.ZERO),"resize rebuilt central terrain")
 for i in 6:
  view.survey_pitch=[.67,.77,1.38][i%3]
  view.survey_yaw=.64+i*PI*.5
  view.survey_size=[23.,5.5,18.][i%3]
  view.pan_to(Vector2(-25.6,17.8)+Vector2(i*11.,-i*3.))
  view.stream()
  view.camera_move()
  coverage("pan and rotate")
 # A 17-high user-built column near the bottom edge is outside the flat
 # footprint. A live edit must bring it into view without a camera move.
 view.survey_yaw=.0
 view.survey_pitch=.67
 view.survey_size=23.
 view.pan_to(Vector2(-120.,80.))
 view.fit_survey()
 var point=world_at(root.get_visible_rect().size*Vector2(.9,.96),17.)
 var cell=Vector2(roundf(point.x),roundf(point.z))
 var key="%d,%d"%[int(cell.x),int(cell.y)]
 farm.s.edits[key]={"type":"stone","h":17}
 farm.dirty.emit(key)
 view.stream()
 view.camera_move()
 coverage("high relief")
 check(view.camera.is_position_in_frustum(Vector3(cell.x,17.,cell.y)),"near plane clips column")
 check(view.chunks.has(cell_for(cell)),"edited foreground not streamed")
 check(peak<=66,"unbounded mobile terrain set")
 print("Frustum cases: ",cases," peak chunks: ",peak," failures: ",failures)
 quit(failures)
