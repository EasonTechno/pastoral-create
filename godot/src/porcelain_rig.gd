extends Node3D
## All meshes (including a pair of closed lids) are immutable and reusable.
## The valley drives every joint on its own clock. No per-actor process, timers,
## tweens, bone matrices, shader instances or geometry changes on a walk cycle.
var visitor=false
var phase=0.
var cadence=1.
var salute=0.
var torso
var neck
var eyes
var open_eyes
var lids
var arm_r
var arm_l
var foot_r
var foot_l

func _mount(parent,label,part):
 var node=MeshInstance3D.new()
 node.name=label
 parent.add_child(node)
 node.position=part[0]
 node.mesh=part[1]
 return node

func fit(parts,is_guest):
 visitor=is_guest
 phase=fposmod(float(get_instance_id()%139)*.527,TAU)
 cadence=.91+phase*.035
 # Keep the five traditional root sockets in order. The player's watering
 # can, pick and previews attach to the left hand. Peer names attach last.
 torso=_mount(self,"Coat",parts[0])
 arm_r=_mount(self,"SleeveR",parts[1])
 arm_l=_mount(self,"SleeveL",parts[2])
 foot_r=_mount(self,"BootR",parts[3])
 foot_l=_mount(self,"BootL",parts[4])
 neck=Node3D.new()
 torso.add_child(neck)
 neck.name="Collar"
 neck.position=Vector3(0,.813,0)
 var head=_mount(neck,"Head",parts[5])
 head.position-=neck.position
 eyes=_mount(head,"Eyes",parts[6])
 eyes.position=Vector3.ZERO
 open_eyes=parts[6][1]
 lids=parts[7][1]
 eyes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 pose(0.,0.,0.,true)

func pose(t,stride,action,still):
 var beat=t*cadence+phase
 var wave=action if visitor and not still else 0.
 var breath=0. if still else sin(beat*2.3)*.011
 torso.position.y=breath
 torso.rotation=Vector3(0,stride*.17,stride*.059)
 arm_r.position.y=.735+breath
 arm_l.position.y=.735+breath
 arm_r.rotation=Vector3(stride,0,.144)
 if visitor:
  arm_l.rotation=Vector3(-.2-stride*.9-wave*.246,0,-.135-wave*1.55)
 else:
  arm_l.rotation=Vector3(-.33-stride*.4-action,0,-.087)
 foot_r.rotation=Vector3(-stride,.088,0)
 foot_l.rotation=Vector3(stride,-.088,0)
 # A held salute looks up at the orthographic camera. In quiet mode
 # leave the body neutral, even if the user changed settings mid-blink.
 if still:
  neck.rotation=Vector3(-.056,0,0)
  if eyes.mesh!=open_eyes:eyes.mesh=open_eyes
  return
 var glance=sin(beat*.96)
 var blink=fposmod(beat,4.27)
 var shut=blink<.135 or (phase<2.1 and blink>.28 and blink<.38)
 var expression=lids if shut else open_eyes
 if eyes.mesh!=expression:eyes.mesh=expression
 neck.rotation=Vector3(-.07-.175*wave+breath*1.76+absf(stride)*.096,
  .143*glance-stride*.19,.051*sin(beat*1.41)-wave*.075-stride*.057)
