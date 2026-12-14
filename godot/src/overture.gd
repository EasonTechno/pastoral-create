extends CanvasLayer
## The loading art is independent of the village resources. Draw it before
## starting the threaded request and keep it on top through shader warmup.
const Fit=preload("res://src/screen_fit.gd")
const GAME="res://main.tscn"
const DURATION=3.68
const OPENING=preload("res://src/overture_art.gd")
const Storage=preload("res://src/storage.gd")
const CHIME=preload("res://assets/audio/bell.wav")
const PLUCK=preload("res://assets/audio/pluck.wav")
var art=OPENING.new()
var stage=0
var intro=0.
var focus_time=0.
var skip=false
var game
var loading=0.
var feedback
var note=0
var volume=0.
var keyframes=[[.24,0,1.],[.63,0,1.26],[1.02,0,1.5],[1.48,1,.75],[2.26,1,1.]]
var idle_frames=0
var request_ok=false

func _ready():
 if DisplayServer.get_name()=="headless" and "--valley-keeper" in OS.get_cmdline_user_args():
  set_process(false)
  set_process_input(false)
  art.free()
  add_child(load("res://src/keeper.gd").new())
  return
 var prefs=Storage.new().settings()
 art.reduced=bool(prefs.get("reduced",false))
 var margin=prefs.get("margin",0)
 if margin is int or margin is float:art.extra_margin=clampi(int(margin),0,2)
 _fit_opening()
 get_viewport().size_changed.connect(_fit_opening)
 volume=clampf(float(prefs.get("volume",.54)),0.,1.) if prefs.get("music",true) else 0.
 add_child(art)
 art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 skip=art.reduced or DisplayServer.get_name()=="headless"
 feedback=Label.new()
 feedback.add_theme_font_override("font",preload("res://assets/Valley.otf"))
 feedback.add_theme_color_override("font_color",Color("fff2ba"))
 feedback.add_theme_color_override("font_outline_color",Color("19323b"))
 feedback.add_theme_constant_override("outline_size",8)
 feedback.add_theme_font_size_override("font_size",24)
 feedback.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 art.add_child(feedback)
 feedback.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
 feedback.offset_left=-400
 feedback.offset_right=400
 feedback.offset_top=-170
 feedback.offset_bottom=-110

func _fit_opening():
 art.safe_area=Fit.display(get_viewport(),art.extra_margin)

func _input(e):
 if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed) or (e is InputEventKey and e.pressed):
  if stage<0:
   feedback.text=""
   stage=0
  skip=true
 get_viewport().set_input_as_handled()

func _process(delta):
 var dt=minf(delta,.10)
 if int((intro+dt)*3.)!=int(intro*3.):_fit_opening()
 intro+=dt
 if stage<0:return
 if stage==0:
  idle_frames+=1
  if idle_frames>=3:
   request_ok=ResourceLoader.load_threaded_request(GAME,"PackedScene",false)==OK
   stage=1
 elif stage==1:
  var report=[]
  var status=ResourceLoader.load_threaded_get_status(GAME,report) if request_ok else ResourceLoader.THREAD_LOAD_FAILED
  if report:loading=maxf(loading,float(report[0])*.72)
  if status!=ResourceLoader.THREAD_LOAD_IN_PROGRESS and (intro>=.72 or skip):
   var scene=ResourceLoader.load_threaded_get(GAME) if status==ResourceLoader.THREAD_LOAD_LOADED else load(GAME)
   if not scene:
    stage=-1
    feedback.text="山谷暂时未能加载，请轻点屏幕重试"
    return
   game=scene.instantiate()
   get_tree().root.add_child(game)
   game.set_process_input(false)
   game.base.mouse_filter=Control.MOUSE_FILTER_IGNORE
   stage=2
   loading=.88
 elif stage==2:
  focus_time+=dt
  if focus_time>=.10:
   loading=1.
   if intro>=DURATION or skip:
    stage=3
    focus_time=0.
 elif stage==3:
  focus_time+=dt
  var fraction=minf(1.,focus_time/(.15 if skip else .52))
  art.modulate.a=1.-smoothstep(0.,1.,fraction)
  if not art.reduced:
   art.pivot_offset=art.size*.5
   art.scale=Vector2.ONE*(1.+.064*fraction*fraction)
  if fraction>=1.:
   game.set_process_input(true)
   game.base.mouse_filter=Control.MOUSE_FILTER_IGNORE
   get_tree().current_scene=game
   set_process(false)
   queue_free()
   return
 if not skip and volume>.001 and note<keyframes.size() and intro>=keyframes[note][0]:
  _strike(keyframes[note])
  note+=1
 art.clock=intro
 art.progress=move_toward(art.progress,loading,dt*(2.8 if skip else .45))
 art.ready_to_play=stage>=2 and art.progress>.995
 art.queue_redraw()

func _strike(beat):
 var sound=AudioStreamPlayer.new()
 sound.stream=PLUCK if beat[1]==0 else CHIME
 sound.pitch_scale=beat[2]
 sound.volume_db=linear_to_db(volume*.37)
 add_child(sound)
 sound.finished.connect(sound.queue_free)
 sound.play()
