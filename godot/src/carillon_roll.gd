extends Control
## A single scroll-safe touch surface shared by the puzzle and the piano roll.
## It owns the voices so switching pages cannot leave a hidden loop playing.
const AUDIO=preload("res://src/audio.gd")
const INK=Color("301e28")
const BRASS=Color("d68b41")
const HONEY=Color("ffdc82")
const LIGHT=Color("fff1ba")
const JADE=Color("51dcc4")
const LACQUER=Color("143338")
const JEWELS=[Color.TRANSPARENT,Color("ffba46"),Color("45dfbf"),Color("ff867e")]
const SAMPLES=["","bell","pluck","flute"]
var app
var desk
var score
var free_play=false
var playing=false
var model=false
var beat=-1
var phase=0.
var pulses=0.
var voices=[]
var active_finger=-2
var pin_start=Vector2.ZERO
var first=Vector2i(-1,-1)
var stroke={}
var paint=0
var blink=0.
var strike=-1
var hint=Vector2i(-1,0)
var last_column=-1
var last_paint=Vector2i(-1,-1)
var _restore_music=false

func setup(a,d,mix):
 app=a
 desk=d
 score=d.score
 free_play=mix
 mouse_filter=Control.MOUSE_FILTER_STOP
 mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 size_flags_horizontal=Control.SIZE_EXPAND_FILL
 size_flags_vertical=Control.SIZE_EXPAND_FILL
 custom_minimum_size=Vector2(498.,350.)
 set_process(false)

func _exit_tree():
 if stroke and is_instance_valid(desk):desk.write_score(app)
 stroke.clear()
 stop()
 for voice in voices:
  voice.stop()
  voice.stream=null
 voices.clear()

func _notification(what):
 if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
  if active_finger!=-2:
   active_finger=-2
   if stroke:
    desk.write_score(app)
    stroke.clear()
  if playing:
   stop()
   desk.sync_panel()

func _voice(id,note,gain):
 if not id or app.settings.volume<=0:return
 var v=null
 for p in voices:
  if not p.playing:
   v=p
   break
 if not v:
  if voices.size()>=36:
   v=voices.pop_front()
   v.stop()
   voices.append(v)
  else:
   v=AudioStreamPlayer.new()
   add_child(v)
   voices.append(v)
 var sample=AUDIO.SAMPLES[id]
 v.stream=sample[0]
 v.pitch_scale=pow(2.,(note-sample[1])/12.)
 var mix=app.audio._buses
 if mix.size():
  v.bus=mix[AUDIO.Track.DIRECT]
  v.volume_db=linear_to_db(gain)
 else:v.volume_db=linear_to_db(gain*app.settings.volume)
 v.play()

func _hit(row,instrument,scale=1.):
 var pitch=score.PITCHES[row]
 var strength=[0.,.31,.32,.24][instrument]*scale
 _voice(SAMPLES[instrument],pitch+(12 if instrument==1 else 0),strength)

func sound_ring(row):
 _hit(row,score.ink if free_play else 1)
 strike=row
 blink=.17
 set_process(true)
 queue_redraw()

func _strike():
 var chord=[]
 for row in 6:
  var id=score.sheets[score.slot].notes[row*16+beat] if free_play else score.targets[row][beat] if model else score.position(row,beat)
  if id:chord.append([row,id])
 for pair in chord:
  _hit(pair[0],pair[1],1./sqrt(float(chord.size())))
 if beat%4==0:_voice("wood",55 if beat%8==0 else 64,.082)
 desk.status_line()

func audition(original=false):
 if playing and model==original:
  stop()
 else:
  stop()
  # An audition intentionally cuts the background score, but never changes
  # preferences or re-enables a user's already muted score.
  _restore_music=app.settings.music and app.audio._music
  if _restore_music:app.audio.configure(app.settings.volume,false)
  model=original
  playing=true
  beat=0
  phase=0.
  _strike()
  set_process(true)
 desk.sync_panel()
 queue_redraw()

func stop():
 playing=false
 model=false
 beat=-1
 phase=0.
 for voice in voices:voice.stop()
 if _restore_music and is_instance_valid(app) and is_instance_valid(app.audio) and app.audio.is_inside_tree():
  app.audio.configure(app.settings.volume,app.settings.music)
 _restore_music=false
 queue_redraw()

func _process(delta):
 if playing:
  var speed=score.sheets[score.slot].speed if free_play else score.speed
  var step=30./score.SPEEDS[speed]
  phase+=minf(delta,.25)/step
  if phase>=1.:
   var count=16 if free_play else 8
   # Advance only once after a stalled frame. No catch-up chord bursts.
   phase=fposmod(phase,1.)
   beat+=1
   if beat>=count:
    if model:
     stop()
     desk.sync_panel()
     return
    beat=0
   _strike()
  pulses+=delta
 if blink>0:blink=maxf(0.,blink-delta)
 if not playing and not blink>0.:set_process(false)
 queue_redraw()

func _layout_values():
 var start=78. if free_play else 132.
 var end=size.x-(20. if free_play else 70.)
 return [start,(end-start)/8.,(size.y-49.)/6.]

func cell_pos(row,col):
 var f=_layout_values()
 return Vector2(f[0]+(col+.5)*f[1],37.+(row+.5)*f[2])

func _identify(pos):
 var layout=_layout_values()
 var row=floori((pos.y-37.)/layout[2])
 if pos.x<1. or pos.x>size.x-1. or row<0 or row>5:return Vector2i(-1,-1)
 if pos.x<layout[0]:
  return Vector2i(row,-3 if pos.x<layout[0]-58. or free_play else -1)
 var col=floori((pos.x-layout[0])/layout[1])
 if col>=8:return Vector2i(row,8) if not free_play else Vector2i(-1,-1)
 return Vector2i(row,col)

func _set_pin(pos):
 if pos.x<0 or pos.y<0 or pos.y>=8 or stroke.has(pos):return
 var index=pos.x*16+pos.y+score.bar*8
 var notes=score.sheets[score.slot].notes
 if not stroke:
  score.remember()
  paint=score.ink if notes[index]!=score.ink else 0
 stroke[pos]=true
 notes[index]=paint
 if paint and not playing and last_column!=pos.y:sound_ring(pos.x)
 last_column=pos.y
 desk.status_line()
 queue_redraw()

func _brush(pos):
 var key=_identify(pos)
 if key.x<0 or key.y<0:
  last_paint=Vector2i(-1,-1)
  return
 if last_paint.x>=0:
  var delta=key-last_paint
  var span=maxi(absi(delta.x),absi(delta.y))
  for j in range(1,span):
   var mid=Vector2(last_paint).lerp(Vector2(key),float(j)/span)
   _set_pin(Vector2i(mid.round()))
 _set_pin(key)
 last_paint=key

func _gui_input(event):
 if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION:return
 if not (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseButton or event is InputEventMouseMotion):return
 if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT:return
 var id=event.index if event is InputEventScreenTouch or event is InputEventScreenDrag else -1
 var pos=event.position
 if event is InputEventScreenDrag or event is InputEventMouseMotion:
  if id==active_finger and free_play and first.y>=0:
   _brush(pos)
   accept_event()
  return
 if event.pressed:
  if active_finger!=-2:return
  pin_start=pos
  active_finger=id
  first=_identify(pos)
  last_column=-1
  last_paint=Vector2i(-1,-1)
  if free_play and first.x>=0 and first.y>=0:_brush(pos)
 elif active_finger==id:
  active_finger=-2
  var key=_identify(pos)
  if stroke:
   if not (event is InputEventScreenTouch and event.canceled):_brush(pos)
   stroke.clear()
   desk.write_score(app)
   desk.sync_panel()
  elif (not event is InputEventScreenTouch or not event.canceled) and first.x>=0:
   if first.y==-3 and key==first:
    sound_ring(first.x)
   elif not free_play:
    var diff=pos-pin_start
    if absf(diff.x)>36. and absf(diff.x)>absf(diff.y)*1.5:
     desk.turn(first.x,signi(int(diff.x)))
    elif key==first and first.y in [-1,8]:
     desk.turn(first.x,-1 if first.y==-1 else 1)
    elif first==key:sound_ring(first.x)
 accept_event()

func _words(rect,title,sz,col):
 var font=app.ui.FONT
 var y=rect.get_center().y+(font.get_ascent(sz)-font.get_descent(sz))*.5
 draw_string(font,Vector2(rect.position.x,y),title,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,sz,col)

func _cap(rect,tone,edge,r=8,b=2):
 draw_style_box(app.ui.frame(tone,edge,r,b,0,0),rect)

func _wheel(p,r,angle=0.):
 var ring=PackedVector2Array()
 for tooth in 12:
  for shift in 4:
   var point=Vector2.from_angle(angle+(tooth+shift*.25)*TAU/12.)
   ring.append(p+point*r*(.82 if shift in [0,3] else 1.))
 draw_colored_polygon(ring,BRASS)
 draw_circle(p,r*.76,INK,true,-1.,true)
 draw_arc(p,r*.67,0.,TAU,30,HONEY,1.5,true)
 for arm in 6:
  draw_line(p,p+Vector2.from_angle(angle+arm*TAU/6.)*r*.65,BRASS,maxf(1.,r*.16),true)
 draw_circle(p,r*.3,HONEY,true,-1.,true)
 draw_circle(p,r*.15,INK,true,-1.,true)

func _arrow(at,dir,lit):
 var dim=Vector2(48.,minf(46.,(size.y-49.)/6.-4.))
 _cap(Rect2(at-dim*.5+Vector2(0,2),dim),"613426","231d27",9)
 _cap(Rect2(at-dim*.5,dim),"ffdf53" if lit else "f1b55b","fbe398" if lit else "a45b2e",9)
 draw_line(at+Vector2(-14,-dim.y*.5+4),at+Vector2(14,-dim.y*.5+4),LIGHT,1.4,true)
 var head=PackedVector2Array([at+Vector2(-5*dir,-10),at+Vector2(6*dir,0),at+Vector2(-5*dir,10)])
 draw_polyline(head,Color("582a20"),4.5,true)
 if lit:
  draw_arc(at,dim.x*.6,0,TAU,40,LIGHT,2.,true)

func _stud(at,r,id):
 var col=JEWELS[id]
 draw_circle(at+Vector2(1.,2.),r+1,INK,true,-1.,true)
 draw_circle(at,r,col.darkened(.48),true,-1.,true)
 draw_circle(at+Vector2(0,-r*.16),r*.83,col,true,-1.,true)
 var gleam=col.lightened(.74)
 draw_arc(at+Vector2(0,-r*.16),r*.66,PI*1.04,PI*1.6,13,gleam,1.7,true)
 var emblem=col.darkened(.47)
 if id==2:
  draw_circle(at,r*.35,emblem,true,-1.,true)
  draw_circle(at,r*.17,gleam,true,-1.,true)
 elif id==1:
  var diamond=PackedVector2Array([at-Vector2(0,r*.45),at+Vector2(r*.38,0),at+Vector2(0,r*.43),at-Vector2(r*.38,0)])
  draw_colored_polygon(diamond,emblem)
  draw_circle(at-Vector2(.6,.6),r*.16,gleam,true,-1.,true)
 else:
  for i in [-1,0,1]:
   draw_line(at+Vector2(r*i*.29,-r*.29),at+Vector2(r*i*.29,r*.29),emblem,2.,true)

func _draw():
 if not score or not app:return
 var f=_layout_values()
 var start=f[0]
 var pitch=f[1]
 var rh=f[2]
 var whole=Rect2(Vector2.ZERO,size)
 var show_beat=beat if not free_play else beat-score.bar*8
 _cap(whole,"4c3026","6b4129",15,2)
 _cap(whole.grow(-3),"143338","ffcf75",13,2)
 _cap(whole.grow(-7),"1b4546","392627",9,1)
 var groove=Rect2(start-3,36,pitch*8+6,rh*6+2)
 _cap(groove.grow(2),"b77536","ffcb6f",7,1)
 draw_rect(groove,LACQUER)
 var rot=0. if app.settings.reduced else pulses*1.45
 _wheel(Vector2(34,21),14,rot)
 _wheel(Vector2(size.x-34,21),14,-rot)
 for col in 8:
  var hot=show_beat==col
  var x=start+(col+.5)*pitch
  if col in [0,4]:
   draw_circle(Vector2(x-16,21),2.5,HONEY,true,-1.,true)
   draw_circle(Vector2(x+16,21),2.5,HONEY,true,-1.,true)
  var label=str(col+1+8*score.bar) if free_play else str(col+1)
  _words(Rect2(x-22.,7.,44.,26.),label,19,LIGHT if hot else HONEY)
  if col==3:draw_line(Vector2(x+pitch*.5,10),Vector2(x+pitch*.5,31),HONEY,2.)
 for row in 6:
  var y=37.+row*rh
  var cy=y+rh*.5
  var aligned=score.aligned(row) if not free_play else false
  draw_rect(Rect2(start-1,y,pitch*8+2,rh-2.),Color("285959") if aligned else Color("326064") if row%2==0 else Color("284e52"))
  draw_rect(Rect2(start-1,y+rh-7,pitch*8+2,5.),Color("08192345"))
  draw_rect(Rect2(start-1,y,pitch*8+2,3.),Color("ffe4ad35"))
  draw_line(Vector2(start,cy),Vector2(start+8*pitch,cy),Color("112b36"),2.5)
  draw_line(Vector2(start,cy+2),Vector2(start+8*pitch,cy+2),Color("ffda8f39"),1.)
  var tint=LIGHT if blink>0. and row==strike else JADE if aligned else HONEY
  var axle=Vector2(38.,cy)
  draw_circle(axle,21.,INK,true,-1.,true)
  draw_circle(axle,19.,tint,true,-1.,true)
  draw_circle(axle,16.,Color("235356") if aligned else Color("703e2f"),true,-1.,true)
  _words(Rect2(axle-Vector2(23,17),Vector2(46,34)),score.SOLFEGE[row],15 if row==0 else 18,tint)
  if not free_play:
   _arrow(Vector2(start-32.,cy),-1,hint==Vector2i(row,-1))
   _arrow(Vector2(size.x-36.,cy),1,hint==Vector2i(row,1))
   if row<5 and score.links[row]!=0:
    var joint=Vector2(63.,cy+rh*.5)
    var direct=score.links[row]>0
    var wire=JADE if direct else Color("ffaa77")
    draw_polyline(PackedVector2Array([axle+Vector2(19,7),joint+Vector2(0,-10),joint+Vector2(0,10),axle+Vector2(19,rh-7)]),wire,2.,true)
    draw_circle(joint,11.,wire,true,-1.,true)
    _words(Rect2(joint-Vector2(11,11),Vector2(22,22)),"同" if direct else "反",15,INK)
  for col in 8:
   var at=Vector2(start+(col+.5)*pitch,cy)
   var hot=col==show_beat
   var target=score.targets[row][col] if not free_play else 0
   var stud=score.sheets[score.slot].notes[row*16+score.bar*8+col] if free_play else target if model else score.position(row,col)
   var radius=minf(minf(rh,pitch)*.294,20.5)
   if col==4:draw_line(at-Vector2(.5*pitch,.5*rh),at+Vector2(-.5*pitch,.5*rh),Color("ddb37188"),2.)
   elif col!=0:draw_line(at-Vector2(.5*pitch,.5*rh),at+Vector2(-.5*pitch,.5*rh),Color("1027267a"),1.)
   if hot:
    var stripe=Rect2(at-Vector2(pitch,rh)*.5,Vector2(pitch,rh))
    draw_rect(stripe,Color("ffd26635"))
    draw_line(stripe.position,Vector2(stripe.position.x,stripe.end.y),Color("ffdc8190"),2.)
    draw_line(Vector2(stripe.end.x,stripe.position.y),stripe.end,Color("ffdc8190"),2.)
   draw_circle(at+Vector2(0,1),7.,Color("ffb96b70"),true,-1.,true)
   draw_circle(at,6.,Color("122f38"),true,-1.,true)
   if target:
    var color=JEWELS[target].lightened(.26)
    if not stud:draw_circle(at,radius+2,color*Color(1,1,1,.17),true,-1.,true)
    draw_arc(at,radius+4,0.,TAU,32,color,3. if target!=stud else 1.5,true)
   if stud:
    if hot:draw_circle(at,radius*1.7,Color("ffeea446"),true,-1.,true)
    var lift=1.+(.12*(1.-phase) if hot and not app.settings.reduced else 0.)
    _stud(at,radius*lift,stud)
 if show_beat>=0 and show_beat<8:
  var x=start+pitch*(show_beat+.5)
  draw_colored_polygon(PackedVector2Array([Vector2(x-9,31),Vector2(x,42),Vector2(x+9,31)]),LIGHT)
