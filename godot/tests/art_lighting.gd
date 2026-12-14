extends SceneTree
## Deterministic smoke test for both camera paths, cached watercolours and
## reduced motion. Does not load a save or contact a cloud service.
var farm=preload("res://src/farm.gd").new()
var world=preload("res://src/valley.gd").new()
var look=0
var tool="hoe"
var packs=null
var net={"peers":{}}
var playing=true
var settings={"reduced":false}
var failures=0
var checks=0

func _initialize():go.call_deferred()

func check(condition,note):
 checks+=1
 if condition:return
 failures+=1
 printerr("FAILED: ",note)

func go():
 farm.start()
 farm.dirty.connect(world.dirty)
 world.detail=0
 world.survey=true
 world.title=false
 world.survey_planet=0
 root.add_child(world)
 world.setup(self)
 var batch=world.lamps.plate
 var cache=world.sheaves.sheets
 check(batch.multimesh.instance_count==world.lights.size(),"all lanterns must share the one glass batch")
 var test_plot=Node3D.new()
 test_plot.visible=false
 root.add_child(test_plot)
 for crop in world.sheaves.PLANTS:
  for stage in 3:
   var ok=world.Sprouts.plant(cache,test_plot,crop,stage,Vector3.ZERO,.3)
   check(ok,"cannot draw %s stage %d"%[crop,stage])
   if not ok:continue
   var mesh=test_plot.get_child(-1).mesh
   world.Sprouts.plant(cache,test_plot,crop,stage,Vector3.ONE,.7)
   check(mesh==test_plot.get_child(-1).mesh,"seedling regenerated instead of reusing the mesh")
   check(mesh.material.get_shader_parameter("sheet")!=null,"seedling sheet missing")
 farm.s.hour=12.
 world.advance(.05)
 check(not batch.visible,"lamps still drawing at noon")
 var orchard=world.woodcut.cache.values().duplicate()
 check(not orchard.is_empty(),"missing orchard")
 check(not world.minerals.cache.is_empty(),"missing minerals")
 farm.s.hour=21.
 world.advance(.05)
 check(batch.visible,"lamps missing in village")
 check(world.lamps.paint.get_shader_parameter("night")>.96,"dusk transition did not finish")
 check(cache["sprout/wheat/0"].material.get_shader_parameter("daylight")<.01,"seedlings did not follow daylight")
 check(world.lamps.paint.get_shader_parameter("clock")>0.,"lamp glass stopped")
 settings.reduced=true
 world.advance(.05)
 check(world.lamps.paint.get_shader_parameter("clock")==0.,"lamp glow still moving in reduced motion")
 check(world.fields.material.get_shader_parameter("clock")==0.,"water and grass moving in reduced motion")
 check(world.sky.get_shader_parameter("phase")==0.,"orbit still moving in reduced motion")
 check(cache["sprout/wheat/0"].material.get_shader_parameter("clock")==0.,"seedling moving in reduced motion")
 farm.s.day=3
 world.environment(.05)
 check(world.fields.material.get_shader_parameter("overcast")==1.,"rain did not reach the terrain")
 world.survey_center=Vector2(90.,-8.)
 world.environment(.05)
 check(not batch.visible,"distant village light batch still active")
 world.survey=false
 world.title=true
 world.reset()
 world.advance(.05)
 check(world.lamps.plate==batch,"duplicated lamp batch on camera change")
 check(not world.lamps.paint.get_shader_parameter("gate"),"glow visible on a hidden lamp")
 check(not world._trees.is_empty(),"missing perspective trees")
 for tree in world._trees:
  check(tree.mesh in world.woodcut.cache.values(),"unpainted near tree")
 print("Illustration checks ",checks," failures ",failures)
 quit(failures)
