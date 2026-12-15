extends Node3D
## A deliberately shallow proscenium. Pitch opens it on the map, while
## depth at the lapels and brim still reads from the walking camera.
var style=0
var parts=[]
var pet=""
var torso
var face
var eyes
var arms=[]
var feet=[]
var was_back=false
var old_layers=1
var facing=1.
const MIRROR=Basis(Vector3(-1.,0,0),Vector3.UP,Vector3.BACK)
const OPENING=[0.,.72,.86,.74,.79]
const TURN=[0.,.45,.28,.49,.43]
const LEAN=[0.,-.032,0.,.033,-.008]
const WIDTH=[1.,.97,1.065,1.027,1.]
const HEIGHT=[1.,1.048,1.,1.018,1.]

func _piece(title,parent):
 var part=MeshInstance3D.new()
 parent.add_child(part)
 part.name=title
 return part

func setup(actor,species):
 name="Puppet"
 pet=species
 torso=_piece("Coat",self)
 if pet:
  old_layers=actor.layers
  actor.layers=0
  return
 for piece in [actor.torso,actor.arm_l,actor.arm_r,actor.foot_l,actor.foot_r]:
  piece.hide()
 face=_piece("Face",self)
 eyes=_piece("Lashes",face)
 eyes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 arms=[_piece("SleeveR",self),_piece("SleeveL",self)]
 feet=[_piece("BootR",self),_piece("BootL",self)]

func restore(actor,hand):
 if pet:
  actor.layers=old_layers
  return
 if is_instance_valid(hand) and not hand.is_queued_for_deletion() and hand.get_parent()==arms[1]:
  hand.reparent(actor.arm_l,false)
 for piece in [actor.torso,actor.arm_l,actor.arm_r,actor.foot_l,actor.foot_r]:
  piece.show()

func animate(actor,heading,up,hand):
 var turn=wrapf(actor.rotation.y-heading,-PI,PI)
 var lateral=sin(turn)
 var tilt=clampf(up,0.,1.48)
 # The camera-facing plane has depth and a finite yaw range. Instead of
 # collapsing to a single line edge-on, show a separate cut of the back.
 var animal=not pet.is_empty()
 var rear=not animal and cos(turn)<(-.17 if was_back else -.35)
 var angle=lateral*TURN[style]*(.55 if animal else 1.)
 var proscenium=Basis(Vector3.UP,-turn)*Basis(Vector3.RIGHT,-OPENING[style]*tilt)
 # In steep overhead views shorten the vertical axis but keep the feet
 # attached to the original tile. All directions remain pickable.
 var size=Vector3(WIDTH[style],HEIGHT[style],1.)
 size*=1.-.19*smoothstep(.28,1.21,tilt)
 if animal:size*=1.12
 basis=proscenium*Basis(Vector3.UP,angle)*Basis(Vector3.BACK,LEAN[style])*Basis.from_scale(size)
 if animal:
  _use(torso,parts[0])
  if absf(lateral)>.1:facing=signf(lateral)
  torso.basis=MIRROR if facing<0. else Basis.IDENTITY
  return
 var look=parts[1 if rear else 0]
 _use(torso,look[0])
 _use(face,look[1])
 eyes.visible=not rear
 if not rear:_use(eyes,look[3] if actor.eyes.mesh==actor.lids else look[2])
 var bob=actor.torso.position.y
 var rock=actor.torso.rotation.z
 var pitch=actor.neck.rotation.x
 var glance=actor.neck.rotation.y
 var drift=-lateral*.042+bob*.5
 var mirror=MIRROR if rear else Basis.IDENTITY
 torso.position=Vector3(rock*.38,bob,0)
 torso.rotation.z=-rock*.93
 face.position=Vector3(rock*.49+drift,.813+bob,.04)
 face.rotation=Vector3(pitch*.42,glance*.72+lateral*.064,actor.neck.rotation.z*.97+rock*.51)
 for k in 2:
  var i=1-k*2
  var arm=actor.arm_r if k==0 else actor.arm_l
  var foot=actor.foot_r if k==0 else actor.foot_l
  var palm=arms[k]
  var shoe=feet[k]
  _use(palm,parts[2+k])
  _use(shoe,parts[4+k])
  var action=arm.rotation.x
  var side=i*(-1 if rear else 1)
  var stride=foot.rotation.x
  palm.position=Vector3(side*.267+rock*.42,.699+bob,.029 if not rear else -.03)
  # Set the entire basis together: decomposing negative scale through
  # Euler angles on the next frame would reflect the glove upside down.
  var swing=(arm.rotation.z+(.08*i if style==4 else .032*i)+.21*action)*(-1 if rear else 1)
  palm.basis=Basis.from_euler(Vector3(action*.39,0.,swing))*mirror
  shoe.position=Vector3(side*.128,.346+absf(stride)*.045,-.055-.055*stride)
  shoe.basis=Basis.from_euler(Vector3(stride*.51,0.,-stride*(.34+lateral*.28)))*mirror
 if is_instance_valid(hand) and not hand.is_queued_for_deletion() and hand.get_parent()!=arms[1]:
  hand.reparent(arms[1],false)
 was_back=rear

func _use(socket,sheet):
 if socket.mesh!=sheet:socket.mesh=sheet
