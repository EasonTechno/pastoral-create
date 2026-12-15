extends SceneTree
## No display or user save required. Verify all four reliefs and an
## in-place replant / river fill. Keep the classic terrain unembossed.
const Ground=preload("res://src/ground_art.gd")
const Work=preload("res://src/earthworks.gd")
var fields=Ground.new()
var valley={
 "s":{"plots":{},"machines":{},"edits":{},"props":{},"planet":0,"hour":12.},
 "style":0,"survey":false,"old_season":0,"pond":Color("227789")
}
var checks=0
var failures=0

func expect(ok,message):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAILED ",message)

func _initialize():
 for medium in [0,1,2,3,4,0]:
  valley.style=medium
  var g=Node3D.new()
  fields.prepare(g,8,true)
  fields.paint(valley,g,1,2,0,"path",Color.WHITE,false,true)
  fields.light(1.,0.,0.,valley.s)
  expect(fields.material.shader==(Ground.RELIEF if medium else Ground.GROUND),"incorrect ground shader")
  if not medium:
   expect(not g.has_meta("reliefs"),"classic should not allocate terrain reliefs")
   g.free()
   continue
  var page=g.get_meta("reliefs")
  expect(page.keys.has(10),"missing raised path edge")
  valley.s.plots["2,3"]={"id":"","wet":0}
  for water in [0,1,0]:
   valley.s.plots["2,3"].wet=water
   fields.paint(valley,g,2,3,0,"grass",Color.WHITE,false,true)
   var furrows=page.sheets[Work.RIDGES]
   expect(furrows.mm.visible_instance_count==1,"double stamped furrow after watering")
   expect(furrows.ids==[19],"furrow moved to a different tile")
  valley.s.plots.clear()
  fields.paint(valley,g,2,3,0,"brick",Color.WHITE,false,true)
  expect(not page.keys.has(19),"furrows left on brick")
  # Worst case, every tile has four disconnected banks. Remove every
  # other tile to exercise swap-and-pop, including the folded waterline.
  for id in 64:
   fields.craft.impress(g,8,id,Vector3.ZERO,medium,7,15,.4,0.,true,false)
  for id in range(0,64,2):
   fields.craft.impress(g,8,id,Vector3.ZERO,medium,3,0,.4,0.,true,false)
  var coast=page.sheets[Work.FOAM]
  expect(coast.ids.size()==128,"bank did not follow infill")
  expect(coast.mm.visible_instance_count==128,"old bank still drawn")
  for i in coast.ids.size():
   var key=coast.ids[i]
   expect(key%8>=4 and coast.slots[key]==i,"invalid bank slot after infill")
  if medium==4:
   expect(page.sheets[Work.RIPPLE].ids.size()==32,"cardstock fold over filled water")
  fields.craft.impress(g,8,0,Vector3.ZERO,medium,7,0,.4,0.,true,false)
  fields.craft.impress(g,8,2,Vector3.ZERO,medium,0,0,.8,0.,true,false)
  expect(page.sheets.size()==5,"unexpected number of terrain batches")
  for sheet in page.sheets.values():
   var mesh=sheet.mm.mesh
   expect(mesh.get_surface_count()==1,"multiple submissions per relief")
   expect(mesh.get_aabb().size.y>.01,"relief is flat")
   expect(mesh.surface_get_material(0)==fields.craft.pigment,"lost shared lighting")
  g.free()
 expect(fields.craft.meshes.size()==20,"die cache should be bounded")
 print("Earthwork checks ",checks," failures ",failures)
 quit(failures)
