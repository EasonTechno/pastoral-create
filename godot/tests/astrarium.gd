extends SceneTree
## Verify that the visible mechanics sample game state and keep their meshes.
var farm=preload("res://src/farm.gd").new()
var valley=preload("res://src/valley.gd").new()
var look=0
var tool="hoe"
var net={"peers":{}}
var packs=null
var failures=0

func _initialize():
 run.call_deferred()

func check(ok,msg):
 if not ok:
  failures+=1
  print("FAILED: ",msg)

func run():
 farm.start()
 root.add_child(valley)
 valley.title=false
 valley.survey=true
 valley.survey_planet=0
 valley.survey_size=16.
 valley.survey_center=Vector2(17,-8)
 valley.survey_yaw=.64
 valley.setup(self)
 var fair=valley.fair
 var art=fair._astrarium
 valley.rotor.rotation.z=PI-.015
 fair.update(valley,[0,0,0,0],.1)
 check(art.ferry==null,"airship geometry allocated before launch")
 check(art.blades.mesh.get_surface_count()==1,"four sail wings share one mesh")
 var gears=[]
 for entry in art.drives:gears.append(entry[0].basis)
 valley.rotor.rotation.z=-PI+.015
 fair.update(valley,[0,0,0,0],.1)
 for i in art.drives.size():
  var drive=art.drives[i]
  var expected=gears[i]*Basis(Vector3.BACK,.03*drive[2])
  check((expected.x-drive[0].basis.x).length()<.0002,"gear ratio discontinuity at wrap")
 var axle=art.paddle.basis
 var household=valley.home.get_child_count()
 for rank in [1,2,3,0]:
  valley.time+=.1
  fair.update(valley,[rank,rank,rank,rank],.1)
  check(art.paddle.basis.is_equal_approx(axle),"stopped axle turns on its own")
  check(valley.home.get_child_count()==household,"rank change leaked geometry")
 farm.s["airship"]={"trip":{"leg":1}}
 fair.update(valley,[0,0,0,0],.1)
 check(art.ferry.visible,"missing airborne vessel")
 var ship=art.ferry
 valley.survey_size=7.
 fair.update(valley,[0,0,0,0],.1)
 check(not ship.visible,"ship blocks precision building")
 valley.survey_size=16.
 farm.s.airship.trip={}
 fair.update(valley,[0,0,0,0],.1)
 check(not ship.visible,"returned vessel still visible")
 farm.s.airship.trip={"leg":1}
 fair.update(valley,[0,0,0,0],.1)
 check(ship==art.ferry and ship.visible,"airship mesh discarded between routes")
 print("Astrarium failures: ",failures)
 quit(failures)
