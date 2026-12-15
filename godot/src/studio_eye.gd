extends RefCounted
## The painter sees the game camera, not a second viewport. Only already
## streamed tiles and visible actors count. Test a point on each subject
## against prominent occluders and the terrain; no GPU depth readback.
const W=preload("res://src/world.gd")
const Waymarks=preload("res://src/waymarks.gd")
const Decor=preload("res://src/decor_core.gd")

var view
var cam
var extent
var eye
var parallel
var rays
var roofs={}
var crowns={}
var flat_home=false
var tally={}
var species={}

static func observe(a,style:int):
 return new()._sample(a,style)

func _sample(a,style):
 view=a.world
 cam=view.camera
 if not cam.is_inside_tree() or view.title or not view.is_visible_in_tree():return {}
 extent=cam.get_viewport().get_visible_rect().size
 if extent.x<1 or extent.y<1:return {}
 eye=cam.get_camera_transform().origin
 parallel=cam.projection==Camera3D.PROJECTION_ORTHOGONAL
 rays=cam.get_camera_transform().basis.z
 var s=view.s
 flat_home=s.planet==0 and s.edits.is_empty()
 tally["p%d"%style]=1
 tally[a.farm.weather()]=1
 tally["season%d"%a.farm.season()]=1
 var hr=s.hour
 tally["night" if hr<5 or hr>=19 else "morning" if hr<10 else "noon" if hr<16 else "dusk"]=1
 if hr<5 or hr>=16:tally.late=1
 for id in view.houses:
  var house=view.houses[id]
  if not _shown(house):continue
  var plan=W.HOUSES[id]
  var half=Vector3(plan[2]*.74,plan[4]*.39,plan[3]*.74)
  roofs[id]=AABB(house.global_position+Vector3.UP*half.y-half,2.*half)
 for tree in view._trees:
  if _shown(tree):
   var p=tree.global_position
   crowns[Vector2i(roundi(p.x),roundi(p.z))]=p.y+2.75*tree.scale.y
 for id in roofs:
  _subject(view.houses[id],W.HOUSES[id][4]*.56,["house",id],id)
 for id in view.people:
  _subject(view.people[id],1.22,["human","guest" if id.begins_with("fair_") else id])
 for id in view.animals:
  _subject(view.animals[id],.58 if id in ["cow","sheep"] else .34,["pet","chick" if id=="chick2" else id])
 _subject(view.hero,1.16,["hero"])
 for i in 2:
  var animal=view.wildlife._models[i]
  if _shown(animal):
   _subject(animal,animal.get_child(0).position.y+.41,["graze" if i==0 else "trail"])
 for scene in view.get_children():
  if scene is Waymarks and scene.site>=0:_subject(scene.holder,1.76,["site%d"%scene.site])
 if is_instance_valid(a.works.layer):
  for piece in a.works.layer.visible_parts.values():
   _subject(piece.node,.48,["part","rotor"] if piece.rotor else ["part"])
 if is_instance_valid(a.decor.layer):
  for piece in a.decor.layer.placed.values():
   if Decor.flower(piece.key):_subject(piece.node,.5,["bloom"])
 _tiles(s.plots,true)
 _tiles(s.machines,false)
 tally.species=species.size()
 return tally

func _shown(node):
 return is_instance_valid(node) and node.is_visible_in_tree() and not node.is_queued_for_deletion()

func _tiles(map:Dictionary,beds:bool):
 var width=view.C
 # Sparse world saves can extend across many thousands of cells.
 # On dense farms scan just the local grid around the camera.
 if map.size()>320:
  for tile in view.chunks:
   var chunk=view.chunks[tile]
   if not _shown(chunk) or (not chunk.get_meta("near") and not view.survey):continue
   for i in width:
    for j in width:
     var x=tile.x*width+i
     var z=tile.y*width+j
     var item=map.get(W.key(x,z))
     if item:_tile(item,x,z,beds)
  return
 for key in map:
  var x=int(key.get_slice(",",0))
  var z=int(key.get_slice(",",1))
  var tile=Vector2i(floori(float(x)/width),floori(float(z)/width))
  var chunk=view.chunks.get(tile)
  if _shown(chunk) and (chunk.get_meta("near") or view.survey):_tile(map[key],x,z,beds)

func _tile(item,x,z,beds):
 if not item.id:return
 var h=view.fields.elevation(view.s,x,z)
 var p=Vector3(x,h,z)
 if beds:
  p.y+=.16+item.growth*.43
  var kind="wheat" if item.id=="wheat" and item.growth>=1. else ("pumpkin" if item.id=="pumpkin" else "berry" if item.id=="berry" else "grape" if item.id=="grape" else "")
  var stage="ripe" if item.growth>=1. else "bud"
  if _frame(p,["crop",stage,kind]):species[item.id]=true
 else:
  p.y+=.27 if item.id in ["belt","fastBelt","cable"] else .59
  _frame(p,["machine",item.id])

func _subject(node,height,tags,house=""):
 if _shown(node):_frame(node.global_position+Vector3.UP*height,tags,house)

func _frame(p:Vector3,tags,house=""):
 var depth=(eye-p).dot(rays)
 if depth<cam.near or depth>cam.far or (not parallel and depth>42.):return false
 var uv=cam.unproject_position(p)/extent
 if uv.x<.04 or uv.x>.96 or uv.y<.05 or uv.y>.95:return false
 var start=p+rays*depth if parallel else eye
 for key in roofs:
  if key!=house and roofs[key].intersects_segment(p,start)!=null:return false
 var sight=(start-p).normalized()
 var span=minf(p.distance_to(start),42.)
 var d=.65
 while d<span and p.y+d*sight.y<19.:
  var at=p+sight*d
  var x=roundi(at.x)
  var z=roundi(at.z)
  # The starting pasture is level up to the river, which lies lower.
  # Skip repeated elevation lookups here until the first terrain edit.
  if not flat_home or x*x+z*z>=17*17 or at.y<0.:
   if view.fields.elevation(view.s,x,z)>at.y+.05:return false
  var tree=crowns.get(Vector2i(x,z))
  if tree!=null and at.y<tree and at.y>tree-2.1:return false
  d+=.73
 for tag in tags:
  if not tag:continue
  _count(tag)
  if uv.x<.42:_count(tag+".l")
  if uv.x>.58:_count(tag+".r")
  if uv.y<.46:_count(tag+".t")
  if uv.y>.54:_count(tag+".b")
  if absf(uv.x-.5)<.167 and absf(uv.y-.5)<.205:_count(tag+".c")
 return true

func _count(tag):
 tally[tag]=int(tally.get(tag,0))+1
