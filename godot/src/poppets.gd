extends RefCounted
## The paper stage is attached to the original animated figure. A new set
## of cutouts replaces its visible surfaces, never its gameplay transform.
## Characters with the same outfit share the same immutable mesh set.
const Dies=preload("res://src/poppet_dies.gd")
const Stage=preload("res://src/poppet_stage.gd")
var dies
var style=0

func select(v,n:int):
 if style!=n:
  dies=Dies.new(n) if n else null
  style=n
 _dress(v)

func tick(v,_dt):
 if style:
  _dress(v)

func _dress(v):
 if style:
  var sun=v.game.farm.daylight()
  dies.material.set_shader_parameter("daylight",sun)
  dies.material.set_shader_parameter("mist",.78 if v.game.farm.weather() in ["rain","storm","snow"] else 0.)
 var cam=v.camera.basis.z
 var up=asin(clampf(cam.y,-1.,1.))
 var heading=atan2(cam.x,cam.z)
 if is_instance_valid(v.hero):_player(v.hero,heading,up,v.hand)
 for key in v.people:_player(v.people[key],heading,up)
 for key in v.peers:_player(v.peers[key],heading,up)
 for key in v.animals:
  var node=v.animals[key]
  if node is MeshInstance3D:_player(node,heading,up,null,"chick" if key=="chick2" else key)

func _player(actor,heading,up,hand=null,pet=""):
 var stage=actor.get_node_or_null("Puppet")
 if not style:
  if stage:
   stage.restore(actor,hand)
   actor.remove_child(stage)
   stage.queue_free()
  return
 if not actor.visible and not stage:return
 if not stage:
  if pet.is_empty() and not actor.has_meta("paper_pattern"):return
  stage=Stage.new()
  actor.add_child(stage)
  stage.setup(actor,pet)
 if style!=stage.style:
  stage.style=style
  stage.parts=dies.pet(pet) if pet else dies.human(actor)
 if actor.visible:stage.animate(actor,heading,up,hand)
