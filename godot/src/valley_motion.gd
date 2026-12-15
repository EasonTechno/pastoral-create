extends RefCounted
## Physical blocking for the district schedule. Routes are cosmetic and never
## mutate a client's authoritative replica or become part of the save.
const W=preload("res://src/world.gd")
const Tram=preload("res://src/tram.gd")
const District=preload("res://src/district.gd")
const Visitors=preload("res://src/neighbors.gd")
const Cast=preload("res://src/neighbors_cast.gd")
const Social=preload("res://src/social.gd")
const Portrait=preload("res://src/social_portrait.gd")
const PLACES={
 "mill":Vector2i(4,-8),"market":Vector2i(-1,-8),"tower":Vector2i(-2,-16),
 "cottage":Vector2i(-6,-3),"bridge":Vector2i(8,-4),"dock":Vector2i(6,-5),
 "station":Vector2i(5,-3),"garden":Vector2i(-6,-1)}
const BOUNDS=Rect2i(-13,-20,28,30)
const SIDES=[Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT]
var cast=Cast.new()
var accessible={}
var roster=""
var paths={}
var phase={}
var rail
var cab
var wheel
var last_rev=-1
var last_note=-1
var flywheel=.3
var winding=-.55
var gauge=[]


func _home(v,id):
 if id.begins_with("fair_"):
  var at=PLACES[Social.PLACES[int(Social.CAST[int(id.trim_prefix("fair_"))].route[0])]]
  return Vector3(at.x,0,at.y)
 return Cast.LOC[id] if Cast.LOC.has(id) else v.LOC[id]

func reset(v):
 if not v.people.has("he"):
  for id in Cast.LOC:v.people[id]=cast.dress(v,id)
 roster=""
 last_rev=-1
 last_note=-1
 for id in v.people:
  phase[id]=0.
  v.people[id].position=_home(v,id)

func _free(s,p):
 if not BOUNDS.has_point(p) or s.plots.has(W.key(p.x,p.y)):return false
 if W.water(s,p.x,p.y) or W.solid(s,p.x,p.y) or s.machines.has(W.key(p.x,p.y)):return false
 if W.feature(s,p.x,p.y):return false
 return absf(W.height(s,p.x,p.y))<.5

func _walk(s,src,dest,taken):
 # A blocked destination (in particular the original flower bed) has
 # a best possible distance of at least one. Cache terrain per shift.
 var threshold=0 if _free(s,dest) and not taken.has(dest) else 1
 var q=[src]
 var parent={src:src}
 var closest=src
 var best=99999
 var i=0
 while i<q.size():
  var p=q[i]
  i+=1
  var dist=(p-dest).length_squared()
  if dist<best and not taken.has(p) and (p!=src or _free(s,src)):
   best=dist
   closest=p
   if best<=threshold:break
  for side in SIDES:
   var pos=p+side
   if parent.has(pos):continue
   if not accessible.has(pos):accessible[pos]=_free(s,pos)
   if not accessible[pos]:continue
   parent[pos]=p
   q.append(pos)
 taken[closest]=true
 var route=[]
 while closest!=src:
  route.append(Vector3(closest.x,0,closest.y))
  closest=parent[closest]
 return route

func _procession(v):
 var coming=[] if v.title or v.s.planet!=0 else Social.visitors(v.s)
 var ids={}
 for i in coming:
  var key="fair_"+str(i)
  ids[key]=true
  if v.people.has(key):continue
  var look=Portrait.STYLE[i]
  var actor=cast.dress(v,Portrait.CUT[look[0]],Portrait.dyes(i),Portrait.CUT[look[1]],key,look[7])
  actor.position=_home(v,key)
  phase[key]=0.
  v.people[key]=actor
 for key in v.people.keys():
  if key.begins_with("fair_") and not ids.has(key):
   v.people[key].queue_free()
   v.people.erase(key)
   paths.erase(key)
   phase.erase(key)

func _plan(v):
 _procession(v)
 accessible.clear()
 var taken={}
 var weather=v.game.farm.weather()
 for id in v.people:
  var dest
  if id.begins_with("fair_"):
   dest=Social.PLACES[Social.shift(v.s,int(id.trim_prefix("fair_")),weather in ["rain","snow"])]
  else:
   dest=Visitors.schedule(v.s,id,weather)[0] if Cast.LOC.has(id) else District.schedule(v.s,id,weather)[0]
  var loc=_home(v,id)
  var goal=PLACES.get(dest,Vector2i(loc.x,loc.z))
  # Leave the ornamental bird at the foot of the bridge visible.
  if dest=="bridge" and Cast.LOC.has(id):goal=Vector2i(10,-4)
  var p=v.people[id].position
  paths[id]=_walk(v.s,Vector2i(roundi(p.x),roundi(p.z)),goal,taken)

func _motion(v,dt):
 var s=v.s
 var time=int(s.hour>=6)+int(s.hour>=10)+int(s.hour>=14)+int(s.hour>=17)+int(s.hour>=21)
 var tick="%d:%d:%d:%d"%[s.day,time,s.get("district",{}).get("works",{}).size(),s.get("district",{}).get("seed",{}).size()]
 if s.has("neighbors"):
  tick+=":%s:%d:%d"%[s.neighbors.resident,s.stats.get("neighbor_chapter",0),s.neighbors.people.size()]
  tick+=":"+str(int(s.stats.get("neighbor_supper",0)))
  for p in s.neighbors.people.values():tick+=str(int(p.reply))
 if s.has("social"):tick+=":%d:%d:%d:%d"%[s.social.guest,s.stats.get("fair_friend",0),s.planet,int(v.title)]
 if roster!=tick:
  roster=tick
  _plan(v)
 var still="settings" in v.game and v.game.settings.get("reduced",false)
 for id in v.people:
  var actor=v.people[id]
  var path=paths[id]
  var p=actor.position
  p.y=0.
  var loc=_home(v,id)
  var angle=.0 if still else sin(v.time*.44+loc.x)*.49
  var stride=0.
  if path:
   var point=path.back()
   var heading=point-p
   angle=atan2(heading.x,heading.z)
   phase[id]+=dt*8.2
   stride=sin(phase[id])*.49
   p=p.move_toward(point,dt*1.68)
   if p.is_equal_approx(point):path.pop_back()
  # A visitor follows the farmer's approach, or waves while pointed at.
  var greet=0.
  if not path and not v.title:
   var toward=Vector2(s.player.x-p.x,s.player.z-p.z)
   var seen=v.focus.get("who","")==id
   if seen or (not v.survey and toward.length_squared()<7.):
    if not v.survey:angle=atan2(toward.x,toward.y)
    elif not still:
     var eye=v.camera.global_position-p
     angle=atan2(eye.x,eye.z)
    if not still:greet=1.2+.27*sin(v.time*6.83+loc.x)
  actor.salute=0. if still else lerpf(actor.salute,greet,1.-exp(-dt*12.))
  v.pose(actor,p,0.,lerp_angle(actor.rotation.y,angle,minf(1.,dt*11.)),stride,actor.salute)

func _point(k):
 var tile=Tram.cell(k)
 return Vector3(tile.x,0,tile.y)

func _beam(arr,p,q,width,height,col):
 var d=q-p
 var along=d.normalized()
 var across=Vector3.UP.cross(along)
 var basis=Basis(across,Vector3.UP,along)*Basis.from_scale(Vector3(width,height,d.length()))
 arr.append([Transform3D(basis,(p+q)*.5),Color(col)])

func _track(v,d):
 if rail:rail.queue_free()
 rail=Node3D.new()
 v.home.add_child(rail)
 last_rev=int(d.rev)
 gauge.clear()
 if d.route.is_empty():return
 var a=[]
 var ties={}
 for k in d.route:
  var p=_point(k)
  var prev=gauge.back() if gauge else p
  gauge.append(p)
  if prev==p:continue
  var delta=p-prev
  var side=Vector3.UP.cross(delta)*.236
  for i in [0.,.5,1.]:
   var at=prev+delta*i+Vector3.UP*.103
   if ties.has(at):continue
   ties[at]=true
   _beam(a,at-side*1.33,at+side*1.33,.156,.122,"753f29")
   _beam(a,at-side*1.3+Vector3.UP*.065,at+side*1.3+Vector3.UP*.065,.12,.012,"b56836")
  for sign_ in [-1,1]:
   var add=side*sign_+Vector3.UP*.212
   _beam(a,prev+add,p+add,.069,.108,"413031")
   _beam(a,prev+add+Vector3.UP*.061,p+add+Vector3.UP*.061,.063,.02,"ffca66")
 if a:v.batch(rail,a)
 var units=[]
 v.put(units,0,.4,0,.76,.14,.98,"453234")
 v.put(units,0,.52,0,.79,.115,1.02,"eb9a3b")
 v.put(units,0,.75,.16,.51,.38,.65,"bd3924")
 v.put(units,0,.86,-.23,.65,.56,.44,"156563")
 v.put(units,0,1.21,-.24,.85,.105,.68,"77352b")
 v.put(units,0,1.27,-.24,.77,.05,.62,"f4b84c")
 for x in [-.325,.325]:
  v.put(units,x,.932,-.235,.056,.244,.27,"ffec9d")
  v.put(units,x,.934,-.225,.079,.27,.035,"b76b2b")
 for r in [.06,.34]:v.put(units,0,.78,r,.534,.383,.076,"f6a443")
 v.put(units,0,1.074,.29,.234,.24,.238,"453539")
 v.put(units,0,1.22,.29,.3,.09,.31,"f8ba57")
 v.put(units,0,.743,.523,.288,.24,.116,"ffedaa")
 for i in d.jobs.size():
  v.put(units,(i-1)*.225,.682,-.489,.186,.15,.12,{"seed":"85b97d","reap":"ffe379","water":"7cd7e8","music":"f89776"}[d.jobs[i]])
 if "reap" in d.jobs:
  for i in 7:v.put(units,(i-3)*.144,.384,.603,.095,.086,.276,"ffc956")
 if "water" in d.jobs:
  v.put(units,0,.669,-.19,1.218,.08,.1,"edaf60")
  for x in [-.61,.61]:v.put(units,x,.629,-.19,.118,.198,.149,"78d2db")
 cab=v.batch(rail,units)
 cab.material_override=v.palette.objects
 wheel=[]
 for z in [-.288,.293]:
  var axle=[]
  for x in [-.318,.318]:
   for i in 8:
    var rot=Basis(Vector3.RIGHT,PI*i*.125)
    axle.append([Transform3D(rot*Basis.from_scale(Vector3(.179,.145,.366)),Vector3(x,0,0)),Color("352832")])
    if i%2==0:axle.append([Transform3D(rot*Basis.from_scale(Vector3(.196,.039,.304)),Vector3(x,0,0)),Color("d88033")])
   v.put(axle,x,0,0,.23,.087,.087,"ffd67d")
  var pair=v.batch(cab,axle)
  pair.position=Vector3(0,.378,z)
  wheel.append(pair)

func update(v,dt):
 if not v.home.visible:return
 var c=v.s.get("clock",{})
 var rpm=.31 if v.game.farm.weather()=="rain" else .23
 if c.get("cells",{}):
  rpm=0.
  var meters=v.game.farm.clockwork.report(v.s)
  for k in meters:
   if c.cells[k].id in ["water","wind","steam","spring"]:
    var value=meters[k].rpm
    if value:
     rpm=value*.019
     break
 flywheel=lerpf(flywheel,rpm,minf(1.,dt*2.75))
 winding=wrapf(winding-flywheel*dt,-PI,PI)
 v.rotor.rotation.z=winding
 _motion(v,dt)
 var d=Tram.state(v.s)
 if last_rev!=d.rev:_track(v,d)
 if gauge.is_empty():return
 var i=int(d.index)
 var moving=Tram.speed(v.s)
 var goal=gauge[i]
 if gauge.size()>1:
  var next=gauge[Tram.next(d)]
  var t=clampf((d.phase+absf(moving)*v.s.step_time*5.)/150.,0.,1.)
  goal=goal.lerp(next,t)
  var dir=next-gauge[i]
  cab.rotation.y=lerp_angle(cab.rotation.y,atan2(dir.x,dir.z),minf(1.,dt*12.))
 if cab.position.distance_to(goal)>1.35:cab.position=goal
 else:cab.position=cab.position.move_toward(goal,maxf(.15,absf(moving)/24.)*dt)
 for pair in wheel:pair.rotation.x+=dt*moving*.17
 var note=int(v.s.stats.get("rail_chime",0))
 if note!=last_note:
  if last_note>=0 and moving:v.game.audio.rail_note(int(absf(goal.x)+absf(goal.z)))
  last_note=note
