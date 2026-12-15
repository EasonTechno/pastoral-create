extends SceneTree
## No display or user save required. Follow the real advance and terrain
## edit paths, including travel, returning to a save and reduced motion.
var farm=preload("res://src/farm.gd").new()
var world=preload("res://src/valley.gd").new()
var look=0
var tool="hoe"
var packs=null
var settings={"reduced":false}
var net={"peers":{}}
var checks=0
var failures=0

func _initialize():run.call_deferred()

func expect(ok,note):
 checks+=1
 if not ok:
  print("FAILED: ",note)
  failures+=1

# The headless rendering server drops MultiMesh custom data on write.
# Record the actual commands for this chunk without replacing the tile code.
class Record:
 var source
 var sent={}
 func _init(mesh):source=mesh
 func set_instance_transform(slot,value):source.set_instance_transform(slot,value)
 func set_instance_color(slot,value):source.set_instance_color(slot,value)
 func set_instance_custom_data(slot,value):
  source.set_instance_custom_data(slot,value)
  sent[slot]=value
 func get_instance_custom_data(slot):
  if DisplayServer.get_name()=="headless":return sent[slot]
  return source.get_instance_custom_data(slot)

func mode(x,z):
 var group=world.chunks[Vector2i(floori(x/8.),floori(z/8.))]
 var tags=group.get_meta("ground").get_instance_custom_data(posmod(x,8)*8+posmod(z,8))
 return roundi(tags.r*255.)

func check_dial(x,z):
 var key="%d,%d"%[x,z]
 var group=world.chunks[Vector2i(floori(x/8.),floori(z/8.))]
 var original=group.get_meta("ground")
 group.set_meta("ground",Record.new(original))
 farm.dirty.emit(key)
 world.stream()
 var kind=mode(x,z)
 expect(kind>=10,"missing landing inlay")
 farm.s.edits[key]={"h":0,"type":"plank"}
 farm.dirty.emit(key)
 world.stream()
 expect(mode(x,z)==5,"engraving overwrites new construction")
 farm.s.edits.erase(key)
 farm.dirty.emit(key)
 world.stream()
 expect(mode(x,z)==kind,"inlay failed to reappear")
 group.set_meta("ground",original)

func check_shore():
 var refreshed=false
 for key in world._tile_batches:
  var g=world.chunks[key]
  if not g.has_meta("fringe"):continue
  var page=g.get_meta("fringe")
  for id in page.order.duplicate():
   var x=key.x*8+id/8
   var z=key.y*8+id%8
   if not world.W.water(farm.s,x,z):continue
   var k="%d,%d"%[x,z]
   farm.s.edits[k]={"h":0,"type":"stone"}
   farm.dirty.emit(k)
   world.stream()
   expect(not page.slots.has(id),"fish or reeds stranded on a filled river tile")
   farm.s.edits.erase(k)
   farm.dirty.emit(k)
   world.stream()
   expect(page.slots.has(id),"failed to recover the shifted card")
   expect(page.mm.visible_instance_count==page.slots.size(),"fringe batch has stale slots")
   refreshed=true
   break
  if refreshed:break
 expect(refreshed,"no decorations found")

func run():
 farm.start()
 farm.dirty.connect(world.dirty)
 root.add_child(world)
 world.detail=0
 world.title=false
 world.survey=true
 world.survey_planet=0
 world.survey_yaw=.64
 world.survey_center=Vector2.ZERO
 world.setup(self)
 world.advance(.1)
 check_dial(0,-1)
 check_shore()
 var spire=world.spire
 world.survey_center=Vector2(-6.6,-23.9)
 world.fit_survey()
 world.advance(.1)
 expect(not is_instance_valid(spire.bracket),"empty tower should not allocate an orrery")
 var saved=null
 for n in [1,4,9,2]:
  farm.s.chronicle={"done":range(n)}
  world.advance(.05)
  if not is_instance_valid(spire.bracket):
   expect(false,"could not see orrery")
   quit(failures)
   return
  expect(spire.stars.multimesh.visible_instance_count==n,"wrong number of lamps")
  if not saved:saved=spire.stars.multimesh
  expect(spire.stars.multimesh==saved,"rebuilt stars during a progress change")
 var frame=spire.orbit.basis
 settings.reduced=true
 world.advance(.1)
 expect(frame.is_equal_approx(spire.orbit.basis),"reduced motion still rotates")
 settings.reduced=false
 world.advance(.1)
 expect(not frame.is_equal_approx(spire.orbit.basis),"motion did not resume")
 farm.s.inv.rocket=1
 for planet in [1,2]:
  farm.travel(planet)
  world.advance(.1)
  expect(not spire.bracket.visible,"spire followed the player off-world")
  expect(world.fields.region==planet,"wrong surface palette")
  check_dial(0,0)
 farm.travel(0)
 world.survey_center=Vector2(-6.6,-23.9)
 world.fit_survey()
 world.advance(.1)
 expect(spire.bracket.visible and spire.stars.multimesh==saved,"lost the spire on return")
 farm.s.erase("chronicle")
 world.advance(.1)
 expect(not spire.bracket.visible,"loaded save retained another town's lamps")
 print("Landing and lantern checks: ",checks," failures: ",failures)
 quit(failures)
