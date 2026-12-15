extends RefCounted
const NAMES=["经典","水彩","版画","油画","纸雕"]
const TITLES=["鎏金童话","雨后花笺","靛青套色","向日厚彩","裁光剧场"]
const NOTES=["清晰墨线与暖色铜釉","疏朗高视点，枝叶晕开在留白里","正面排景，靛蓝木刻与朱砂套色","低斜视点，金光越过蓝紫长影","反向俯看，折边、叠纸和投影"]
const PLATES=[preload("res://assets/print.gdshader"),preload("res://assets/wash.gdshader"),preload("res://assets/relief.gdshader"),preload("res://assets/impasto.gdshader"),preload("res://assets/scissors.gdshader")]
const VALUE_STUDY=preload("res://assets/values.gdshader")
var values=false
const PITCH=[.73,1.,1.41]
var valley:WeakRef
var plate=ColorRect.new()
var selected=-1
var pitch=-1
var last_sun=-1.

func mount(a):
 valley=weakref(a.world)
 plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
 plate.material=ShaderMaterial.new()
 a.layer.add_child(plate)
 a.layer.move_child(plate,0)
 a.Fit.cover(plate)
 apply(a.settings.paint,a.settings.strokes,a.farm.daylight())

func apply(which,brush,sun):
 selected=clampi(int(which),0,PLATES.size()-1)
 pitch=clampi(int(brush),0,2)
 var m=plate.material
 RenderingServer.global_shader_parameter_set("valley_medium",selected)
 if valley and valley.get_ref():valley.get_ref().choose_art(selected)
 m.shader=VALUE_STUDY if values else PLATES[selected]
 last_sun=-1.
 if values:return
 if selected!=0:
  m.set_shader_parameter("stock",preload("res://assets/rag.png"))
  if selected==3:m.set_shader_parameter("strokes",preload("res://assets/filbert.png"))
  m.set_shader_parameter("scale_of_mark",PITCH[pitch])
  light(sun)

func study(enabled:bool,sun):
 if values==enabled:return
 values=enabled
 apply(selected,pitch,sun)

func light(sun):
 if values:return
 if selected>0 and absf(last_sun-sun)>.002:
  last_sun=sun
  plate.material.set_shader_parameter("sunlight",sun)
