extends RefCounted
const NAMES=["经典","水彩","版画","油画"]
const TITLES=["鎏金童话","雨后花笺","靛青套色","向日厚彩"]
const NOTES=["清晰墨线与暖色铜釉","洇开的湿边，冷压纸的留白","靛蓝刀线，朱砂与藤黄错印","弧形笔触与凸起的刀痕"]
const PLATES=[preload("res://assets/print.gdshader"),preload("res://assets/wash.gdshader"),preload("res://assets/relief.gdshader"),preload("res://assets/impasto.gdshader")]
const PITCH=[.73,1.,1.41]
var plate=ColorRect.new()
var selected=-1
var pitch=-1
var last_sun=-1.

func mount(a):
 plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
 plate.material=ShaderMaterial.new()
 a.layer.add_child(plate)
 a.layer.move_child(plate,0)
 a.Fit.cover(plate)
 apply(a.settings.paint,a.settings.strokes,a.farm.daylight())

func apply(which,brush,sun):
 selected=clampi(int(which),0,3)
 pitch=clampi(int(brush),0,2)
 var m=plate.material
 RenderingServer.global_shader_parameter_set("valley_medium",selected)
 m.shader=PLATES[selected]
 last_sun=-1.
 if selected!=0:
  m.set_shader_parameter("stock",preload("res://assets/rag.png"))
  if selected==3:m.set_shader_parameter("strokes",preload("res://assets/filbert.png"))
  m.set_shader_parameter("scale_of_mark",PITCH[pitch])
  light(sun)

func light(sun):
 if selected>0 and absf(last_sun-sun)>.002:
  last_sun=sun
  plate.material.set_shader_parameter("sunlight",sun)
