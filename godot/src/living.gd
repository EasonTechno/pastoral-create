extends Control
## Project small illustrations onto the moving valley without adding emitters or
## input targets. One short timeline per successful action, never per particle.
const W = preload("res://src/world.gd")
const TOOLS = {"hoe":"hoe", "mine":"pick", "chop":"axe", "build":"hammer"}
const INK = Color("323440")
const LIGHT = Color("fff8cf")
const AQUA = Color("66dbef")
const GOLD = Color("ffcf51")
const WINGS = [["ffbd40","fff0ac"],["78e4f6","f2ffde"],["ff8053","ffd57e"],["b4c8fc","fffaff"]]
const FLY = 1.03
var app
var bursts: Array[Dictionary] = []
var catch_up: Dictionary = {}
var clock := 0.0
var batch := 0
var last_map := -1
var last_view := false
var paint_time := 0.0
var ambient := false
var roost := Vector3.ZERO
var flock_path := Vector3.ZERO
var flock_id := -1
var skimmer=preload("res://src/art_wind.gd").new()
var petal=PackedVector2Array([Vector2(-3,0),Vector2(-1,-2),Vector2(2,-2),Vector2(5,0),Vector2(2,2),Vector2(-1,2)])
var cam: Camera3D
var mobile := false
var banks: Dictionary = {}
var next_poll := 0.
var habitat := -1
var wing := PackedVector2Array([Vector2(0,0),Vector2(3,-6),Vector2(9,-8),Vector2(10,-5),Vector2(8,0),Vector2(5,1),Vector2(7,4),Vector2(5,7),Vector2(2,6)])
var feather := PackedVector2Array([Vector2(0,3),Vector2(0,-3),Vector2(7,-5),Vector2(18,4),Vector2(9,1),Vector2(5,1)])
var glint := PackedVector2Array([Vector2(0,-1.3),Vector2(.23,-.26),Vector2(1,0),Vector2(.23,.26),Vector2(0,1.3),Vector2(-.23,.26),Vector2(-1,0),Vector2(-.23,-.26)])

func setup(a):
 app = a
 cam = a.world.camera
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(PRESET_FULL_RECT)
 texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
 _sync_view()

func _sync_view():
 var map := int(app.farm.s.planet) + (4 if app.playing else 0)
 if map != last_map or last_view != app.world.survey:
  last_map = map
  last_view = app.world.survey
  bursts.clear()
  catch_up.clear()
  batch = 0
  clock = 0.
  paint_time = 0.
  flock_id = -1
  banks.clear()
  next_poll = 0.
  ambient = false
  queue_redraw()
 mobile = app.world.detail == 0

func action(x, z, kind, item):
 if not app.playing or app.settings.get("reduced",false): return
 _sync_view()
 if app.page == "fish" and kind == "fish":
  catch_up = {"x":x,"z":z,"item":item}
  return
 if app.page or app.confirm.get_child_count(): return
 var cap := 7 if mobile else 11
 if batch >= cap: return
 # Distribute a brush stroke over a few frames. Spare the first pickup when
 # multiple cells are being harvested at once.
 var travel: bool = kind in ["fish","harvest"]
 var flights := 0
 if travel:
  for old in bursts:
   if old.fly: flights += 1
  travel = flights < (2 if mobile else 3)
 if bursts.size() >= cap:
  var oldest := 0
  while oldest < cap-1 and bursts[oldest].fly: oldest += 1
  bursts.remove_at(oldest)
 var y := -.23 if kind == "fish" else W.height(app.farm.s,x,z)+.08
 bursts.append({"pos":Vector3(x,y,z),"kind":kind,"item":item,"fly":travel,
    "age":-batch*.022,"phase":W.rand_at(int(x),int(z),77)*TAU,
    "end":1.19 if travel else .83,"lead":batch==0})
 batch += 1
 queue_redraw()

func animate(dt):
 _sync_view()
 var reduced: bool = app.settings.get("reduced",false)
 if reduced or app.page or app.confirm.get_child_count():
  if reduced or app.page != "fish": catch_up.clear()
  if ambient or bursts:
   ambient = false
   bursts.clear()
   queue_redraw()
  batch = 0
  return
 if catch_up:
  action(catch_up.x,catch_up.z,"fish",catch_up.item)
  catch_up.clear()
 batch = 0
 clock += dt
 paint_time -= dt
 var active := not bursts.is_empty()
 for i in range(bursts.size()-1,-1,-1):
  var b := bursts[i]
  b.age += dt
  if b.age >= b.end: bursts.remove_at(i)
 var wild: bool = last_view
 if active or ambient != wild or (wild and paint_time <= .001):
  paint_time = (1./24. if mobile else 1./40.)
  ambient = wild
  queue_redraw()

func _draw():
 if not is_instance_valid(cam) or not cam.is_inside_tree(): return
 if ambient: _wildlife()
 if bursts.is_empty(): return
 var bag := _destination()
 var crowded := bursts.size() > (3 if mobile else 6)
 for b in bursts:
  if b.age < 0 or cam.is_position_behind(b.pos): continue
  var p := cam.unproject_position(b.pos)
  if not Rect2(Vector2.ZERO,size).grow(85.).has_point(p): continue
  var unit := clampf(cam.unproject_position(b.pos + cam.global_basis.x).distance_to(p),29.,74.)
  var squash := clampf(absf(cam.global_basis.z.y),.36,1.)
  var t: float = b.age
  var brief: bool = crowded and not b.lead
  match b.kind:
   "water","fish":
    _spray(p,unit,squash,t,b.phase,b.kind=="fish",brief)
   "plant":
    _sow(p,unit,t,b.phase)
   _:
    if b.kind in TOOLS and b.lead and not crowded:
     _swing(p,unit,t,TOOLS[b.kind])
    _scatter(p,unit,squash,b,brief)
  if b.fly: _collect(p,bag,unit,b)

func _destination() -> Vector2:
 var icon = app._icons.get("bag")
 if is_instance_valid(icon) and icon.is_visible_in_tree(): return icon.get_global_rect().get_center()
 var button = app.hud_targets.get("bag")
 if is_instance_valid(button) and button.is_visible_in_tree(): return button.get_global_rect().get_center()
 return Vector2(maxf(size.x*.6,size.x-469.),44.)

func _spark(p:Vector2,r:float,c:Color):
 if r < .4: return
 draw_set_transform(p,0.,Vector2.ONE*r)
 draw_colored_polygon(glint,c)
 draw_set_transform(Vector2.ZERO)

func _icon(id,p:Vector2,diameter:float,turn:float,a:float,mirror:=false):
 var tex:Texture2D = app.ui.texture(id)
 var box := Rect2(Vector2.ONE*(-diameter*.5),Vector2.ONE*diameter)
 var flip := Vector2(-1,1) if mirror else Vector2.ONE
 draw_set_transform(p,turn,flip)
 draw_texture_rect(tex,Rect2(box.position+Vector2(0,2.5).rotated(-turn)*flip,box.size),false,Color(.12,.09,.16,a*.4))
 draw_texture_rect(tex,box,false,Color(1,1,1,a))
 draw_set_transform(Vector2.ZERO)

func _landing(p:Vector2,r:float,squash:float,c:Color,width:float):
 draw_set_transform(p,0.,Vector2(1,squash))
 draw_arc(Vector2.ZERO,r,-.85,1.92,13,c,width,true)
 draw_arc(Vector2.ZERO,r,2.35,4.9,13,c,width*.76,true)
 draw_set_transform(Vector2.ZERO)

func _swing(p:Vector2,u:float,t:float,tool:String):
 if t >= .34: return
 var wind := smoothstep(.0,.12,t)
 var recover := smoothstep(.14,.34,t)
 var angle := .62 - wind*2.13 + recover*.55
 var hand := p + Vector2(.56,-.48-.16*recover)*u
 if t>.04 and t<.235:
  var a := 1.-smoothstep(.11,.235,t)
  draw_arc(hand,.72*u,4.54-2.13*wind,4.55,14,Color(LIGHT,a*.78),u*.09,true)
  draw_arc(hand,.83*u,4.41-1.95*wind,4.42,14,Color(LIGHT,a*.65),1.5,true)
 _icon(tool,hand+Vector2(-.26,-.26).rotated(angle)*u,u*.94,angle,1.-recover,true)

func _scatter(p:Vector2,u:float,squash:float,b,brief:bool):
 var harvest: bool = b.kind == "harvest"
 var t: float = b.age - (0. if harvest else .094)
 if t<0. or t>.73: return
 var tint:Color = {"mine":Color("bceafb"),"chop":Color("f5bc69"),"hoe":Color("cc8446")}.get(b.kind,GOLD)
 if t<.3 and not brief:
  _landing(p,(.12+.52*ease(t/.3,.38))*u,squash,Color(LIGHT,(1.-t/.3)*.85),2.)
  _spark(p+Vector2.UP*.14*u, u*.25*(1.-t/.3), LIGHT)
 var n := 4 if brief else (7 if mobile else 10)
 for i in n:
  var phi: float = b.phase + 2.4*i
  var f := fposmod(.618*i+phi*.015,1.)
  var q := t/(.32+.21*f)
  if q >= 1.43: continue
  var a := 1.-smoothstep(.79,1.43,q)
  var height := 4.*q*(1.-q) if q<1. else (q-1.)*(1.43-q)*3.
  var d := Vector2(cos(phi),sin(phi)*squash)*(.34+.38*f)*minf(q,1.16)
  var at := p+(d-Vector2(0,height*(.26+.46*f+(.16 if harvest else 0.))))*u
  var r := u*(.047+.038*f)*a
  if i%3==0 and b.kind!="hoe":
   _spark(at,r*1.7,Color(LIGHT,a))
  elif i%3==1 and not harvest:
   draw_circle(at,r*1.85,Color("ffdda5",.53*a),true,-1.,true)
   draw_circle(at-Vector2.ONE*r*.53,r*.86,Color("fff5d8",.56*a))
  else:
   var axis := Vector2.from_angle(phi+q*5.)*r
   draw_line(at-axis,at+axis,Color("56342c",a),r*1.85,true)
   draw_line(at-axis,at+axis,Color(tint,a),r*1.18,true)

func _spray(p:Vector2,u:float,squash:float,t:float,phase:float,fish:bool,brief:bool):
 if t>.83: return
 var n := 4 if brief else (7 if mobile else 10)
 for i in n:
  var angle := phase+i*2.4
  var f := fposmod(i*.38+phase*.07,1.)
  var time := t-f*.132
  if time<0.: continue
  var delta := Vector2(cos(angle),sin(angle)*squash)*(.35+.29*f)
  var q := (time-(.0 if fish else .15))/(.32+.11*f)
  if q>=1.55: continue
  var at := p
  var direction := Vector2.UP
  if q<0.:
   var k := time/.15
   at += (Vector2(.53,-.86)*(1.-k)+delta*.24*k+Vector2.UP*.4*k*(1.-k))*u
   direction = Vector2(-.5,.46+k*.8).normalized()
  else:
   var h := .34+f*.4+(.31 if fish else 0.)
   var lift := 4.*q*(1.-q) if q<1. else (q-1.)*(1.55-q)*2.
   at += (delta*(q+(0. if fish else .24)) + Vector2.UP*h*lift)*u
   direction = (delta + Vector2.DOWN*h*(8.*q-4. if q<1. else 4.*q-5.1)).normalized()
   if q>1. and i%3==1:
    _landing(at+Vector2.DOWN*h*lift*u,(q-1.)*u*.52,squash,Color("e7ffff",(1.55-q)*1.3),1.4)
  var r := (.055+.034*f)*(1.-smoothstep(.94,1.55,q))*u
  if r<.38: continue
  draw_line(at-direction*r,at,Color("388fc7"),r*2.25,true)
  draw_circle(at,r,AQUA,true,-1.,true)
  draw_circle(at-Vector2(.28,.38)*r,r*.47,Color.WHITE)
 if t>.14 and t<.62 and not brief:
  var k := (t-.14)/.48
  _landing(p,(.1+.55*ease(k,.48))*u,squash,Color("ecffff",1.-k),1.8)

func _sow(p:Vector2,u:float,t:float,phase:float):
 if t<.22:
  var q := t/.22
  var pos := p + Vector2(.36*cos(phase)*(1.-q),-.68*(1.-q*q))*u
  _icon("seed",pos,u*.64,q*1.9,1.-q*q)
  return
 var q := (t-.22)/.61
 var a := 1.-smoothstep(.56,1.,q)
 var grow := (1.-exp(-7.*q)*cos(q*12.))*a
 if grow < .001: return
 var stem := p - Vector2(.04*sin(phase+q*5.),.27)*grow*u
 draw_line(p,stem,Color("2c6b3e",a),u*.077,true)
 for sign_x in [-1.,1.]:
  var tip := Vector2(sign_x*.24,-.23-.07*sign_x)*grow*u
  var half := tip.orthogonal()*.34
  var mid := stem+tip*.55
  draw_colored_polygon(PackedVector2Array([stem,mid+half,stem+tip,mid-half]),Color("276346",a))
  draw_line(mid-half*.4,stem+tip*.8,Color("cefa69",a),u*.085,true)
  _spark(stem+tip*1.45,u*.095*sin(q*PI),LIGHT)

func _collect(p:Vector2,bag:Vector2,u:float,b):
 var t: float = b.age
 var fish: bool = b.kind=="fish"
 var scale0 := clampf(u,33.,53.)
 var high := p - Vector2(0,scale0*(1.47 if fish else 1.16))
 var k := clampf((t-.44)/(FLY-.44),0.,1.)
 var center := high
 var pop := minf(t/.44,1.)
 var angle := sin(t*8.)*.15
 if t<.44:
  center = p.lerp(high,1.-(1.-pop)*(1.-pop)* (1.-pop))
  center.y -= sin(PI*pop)*(.62 if fish else .31)*scale0
  angle += (.66 if fish else .32)*(1.-pop)
 else:
  # The horizontal component accelerates while gravity turns the toss down.
  var bow := Vector2(clampf((bag.x-high.x)*.18,-65.,65.),-minf(142.,high.y*.43))
  for i in range(4,-1,-1):
   var f := maxf(k-.037*i,0.)
   var d := f*f*(1.38-.38*f)
   center = high.lerp(bag,d) + bow*4.*d*(1.-d)
   if i>0 and f>0.:
    var r := (5.-i)*1.09*(1.-smoothstep(.86,1.,k))
    if r>.35:
     draw_circle(center,r*1.6,Color(GOLD,.46))
     _spark(center,r*1.35,LIGHT)
  angle += k*.42
 if t<FLY:
  var a := 1.-smoothstep(.88,1.,k)
  var radius := scale0*(.36+.15*smoothstep(0.,.13,t))*(1.-k*.42)
  draw_circle(center,radius*1.15,Color(GOLD,.22*a),true,-1.,true)
  draw_circle(center,radius*.85,Color(LIGHT,.77*a),true,-1.,true)
  _icon(b.item,center,radius*1.93,angle,a)
  _spark(center+Vector2(-.78,-.48)*radius,6.*sin(PI*pop),LIGHT)
 elif t<1.19:
  var q := (t-FLY)/.16
  for i in 5:
   _spark(bag+Vector2.from_angle(b.phase+i*TAU/5.)*(23.+q*14.),5.*(1.-q),LIGHT)

# Daylight, rain and winter take turns. A sparse, deterministic patch grid
# anchors the insects to the ground so a pan never drags them with the HUD.

func _wildlife():
 var daylight: float = app.farm.daylight()
 var season: int = app.farm.season()
 var weather: String = app.farm.weather()
 var wet := weather=="rain"
 var winter := season==3
 var nocturnal := daylight<.34
 if not wet and not nocturnal and weather!="snow":
  _swifts(daylight,season)
 if app.farm.s.planet==2:return
 if app.farm.s.planet==1 and not winter and not wet:_petals(daylight)
 if winter: return
 var region := 4 if wet else 5 if nocturnal else season
 if region != habitat:
  banks.clear()
  habitat = region
  next_poll = 0.
 var scale0 := clampf(19./app.world.survey_size,.86,1.54)
 var limit := (4 if mobile else 7) if wet or nocturnal else (2 if mobile else 3)
 if clock>=next_poll and banks.size()<limit:
  _settle(6 if wet or nocturnal else 9,limit)
 for key in banks.keys():
  var spot:Dictionary = banks[key]
  var f:float = spot.f
  var phase := f*TAU
  var world:Vector3 = spot.home
  var wave := clock*(.7+f*.37)+phase
  var q := fposmod(wave,.97)/.97
  if wet:
   world += Vector3(1.6*cos(floorf(wave/.97)+phase),0.,1.5*sin(floorf(wave/.97)+phase))
  else:
   world += Vector3(1.42*sin(wave*1.06),.54+.17*sin(wave*3.7),.96*cos(wave*1.8))
  var at := cam.unproject_position(world)
  var a := _edge(at)
  if a<=.02:
   banks.erase(key)
   continue
  a *= smoothstep(0.,.46,clock-spot.started)
  if wet:
   if q<.59:
    _landing(at,(1.+q*17.)*scale0,absf(cam.global_basis.z.y),Color("c3eeff",a*(.59-q)),1.36)
  elif nocturnal:
   a *= (1.-smoothstep(.09,.34,daylight))*pow(.5+.5*sin(wave*3.),2.)
   draw_circle(at,9.*scale0,Color(GOLD,.12*a))
   draw_circle(at,4.*scale0,Color(GOLD,.5*a))
   draw_circle(at,1.85*scale0,Color("fffad3",a),true,-1.,true)
  else:
   a *= smoothstep(.34,.59,daylight)
   _butterfly(at,wave,phase,scale0,a,season if f>.48 else (season+1)%3)


func _settle(cell:int,limit:int):
 # Only search for new visitors when a slot opens. Keep the rest in place
 # across patch boundaries and fade in new arrivals at the edge.
 next_poll = clock+.32
 var center:Vector2 = app.world.survey_center
 var patch := Vector2i(roundi(center.x/cell),roundi(center.y/cell))
 for i in 25:
  var offset := Vector2i((i%5)*2%5,(i/5)*2%5)
  if offset.x>2: offset.x-=5
  if offset.y>2: offset.y-=5
  var key := (patch+offset)*cell
  if banks.has(key):continue
  var f := W.rand_at(key.x,key.y,914)
  var phase := f*TAU
  var x := key.x+roundi(cos(phase)*cell*.31)
  var z := key.y+roundi(sin(phase)*cell*.31)
  var pos := Vector3(x,0,z)
  if _edge(cam.unproject_position(pos))<.45: continue
  var h := W.height(app.farm.s,x,z)
  pos.y = h+.09 if h>=0. else -.24
  if _edge(cam.unproject_position(pos))<.45: continue
  banks[key] = {"home":pos,"f":f,"started":0. if clock<3. else clock}
  if banks.size()>=limit:break

func _edge(p:Vector2) -> float:
 var left := 40. if app.playing else .39*size.x
 var right := 115. if app.playing else 15.
 var top := 130. if app.playing and p.x<372. else 75.
 var distance := minf(minf(p.x-left,size.x-right-p.x),minf(p.y-top,size.y-138.-p.y))
 return smoothstep(0.,60.,distance)

func _butterfly(p:Vector2,wave:float,phase:float,k:float,a:float,s:int):
 var flap := .21+.79*absf(cos(clock*13.4+phase+sin(wave*3.)*.4))
 var tilt := .94*cos(wave*1.06)+.17*sin(wave*3.7)
 var rim := Color("473736",a)
 var hue := Color(WINGS[s][0],a)
 var spot := Color(WINGS[s][1],a)
 draw_set_transform(p+Vector2(3,8)*k,0.,Vector2(k,k*.43))
 draw_circle(Vector2.ZERO,6.,Color(INK,.2*a))
 for side in [-1.,1.]:
  var stretch := Vector2(side*flap,1.)*k
  draw_set_transform(p,tilt,stretch)
  draw_colored_polygon(wing,rim)
  draw_set_transform(p,tilt,stretch*.78)
  draw_colored_polygon(wing,hue)
  draw_circle(Vector2(5.5,-3.5),1.7,spot)
  draw_circle(Vector2(4,3.6),1.5,spot)
 draw_set_transform(p,tilt,Vector2.ONE*k)
 draw_line(Vector2(0,-4),Vector2(0,4),rim,2.2,true)
 draw_set_transform(Vector2.ZERO)

func _petals(daylight):
 # Falling blossoms share their logical cells across camera turns.
 var grid:=Vector2i((app.world.survey_center/7.).round())
 var k:=clampf(19./cam.size,.71,1.41)
 var tint=Color("ffb4b8").lerp(Color("ffefdd"),daylight*.49)
 for i in (20 if mobile else 35):
  var id=grid+Vector2i(i%7-3,i/7-2)
  var seed=W.rand_at(id.x,id.y,121)
  var t=fposmod(clock*(.145+.07*seed)+seed,1.)
  var phase=TAU*(seed+t)
  var at=Vector3(id.x*7.+4.*t+cos(phase),4.1-4.*t,id.y*7.+sin(phase*1.72)+seed*4.)
  var point=cam.unproject_position(at)
  var alpha=_edge(point)*smoothstep(0.,.12,t)*(1.-smoothstep(.76,1.,t))
  if alpha<.045:continue
  draw_set_transform(point,1.78*phase,Vector2(1.,.46+.42*sin(phase*3.))*k)
  draw_colored_polygon(petal,Color(tint,alpha))
 draw_set_transform(Vector2.ZERO)

func _swifts(daylight:float,season:int):
 var cycle := 16. if season==2 else 23.
 var sand: bool = app.farm.s.planet==2
 var elapsed := clock+(1.84 if sand else .86 if not app.playing else 0.)
 var step := floori(elapsed/cycle)
 var q := fposmod(elapsed,cycle)/(9.6 if sand else 6.2)
 if q>=1.: return
 # A flock keeps the heading of its takeoff even while the player rotates.
 if step != flock_id:
  flock_id = step
  var left := 1. if step%2==0 else -1.
  var origin := Vector2(.5-left*.63,.34+.21*W.rand_at(step,5))*size
  roost = cam.project_position(origin,34.)
  roost += cam.global_basis.z*((3.5-roost.y)/maxf(.3,cam.global_basis.z.y))
  flock_path = cam.global_basis.x*(left*1.27*size.x*app.world.survey_size/size.y)
  flock_path += cam.global_basis.z.cross(cam.global_basis.x).slide(Vector3.UP).normalized()*2.5
 var angle := (cam.unproject_position(roost+flock_path)-cam.unproject_position(roost)).angle()
 var n := 1 if sand else (3 if mobile else 5) if season==2 else (2 if mobile else 3)
 var brightness := smoothstep(.34,.66,daylight)
 var scale0 := clampf(19./app.world.survey_size,.78,1.46)
 var ortho := flock_path.normalized().cross(Vector3.UP)
 for i in n:
  var wave := clock*3.3+i*5.
  var trail := (i+1)/2
  var spread := (1. if i%2==0 else -1.)*trail
  var world := roost + flock_path*q - flock_path.normalized()*(trail*1.21+i*.25)
  world += ortho*(spread*1.23+.22*sin(wave*.72))
  world.y += sin(wave)*.16
  var p := cam.unproject_position(world)
  var a := _edge(p)*brightness*smoothstep(0.,.1,q)*(1.-smoothstep(.87,1.,q))
  if a<.01: continue
  var k := scale0*(1.-i*.048)
  var turn := angle+PI*.5+sin(wave)*.05
  var shadow := cam.unproject_position(Vector3(world.x+.3,0.,world.z+.12))
  if sand:
   skimmer.draw(self,p,shadow,turn,k,wave*.37,a*.94)
   return
  if _edge(shadow)>.0:
   draw_set_transform(shadow,turn,Vector2(k,k*.37))
   draw_circle(Vector2.ZERO,9.,Color(INK,.14*a*_edge(shadow)))
  var beat := sin(clock*13.+i*1.9)*smoothstep(-.4,.17,sin(wave*.62))
  var ink := Color("22354b",a)
  for side in [-1.,1.]:
   draw_set_transform(p,turn,Vector2(k*side*(.77+.3*beat),k*(.84-.36*beat)))
   draw_colored_polygon(feather,ink)
   draw_line(Vector2(2,-1),Vector2(7,-3),Color("627e92",a),1.7,true)
  draw_set_transform(p,turn,Vector2.ONE*k)
  draw_line(Vector2(0,-5),Vector2(0,4),ink,4.8,true)
  draw_line(Vector2(0,1),Vector2(-3,9),ink,2.,true)
  draw_line(Vector2(0,1),Vector2(3,9),ink,2.,true)
  draw_circle(Vector2(0,-5.5),2.55,ink)
  draw_line(Vector2(-.9,-2),Vector2(-.9,2),Color("f4e9c8",a),1.5,true)
  draw_set_transform(Vector2.ZERO)
