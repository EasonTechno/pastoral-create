extends Control
## A single stored exposure on the left, today's live orthographic view
## on the right. Keep vertical field of view if the phone's aspect changes.
var paper:Texture2D
var cut=.46
var first=1
var second=2
const FONT=preload("res://assets/Valley.otf")

static func record(a):
 var w=a.world
 if not w.survey:return []
 return [a.farm.s.planet,w.survey_center.x,w.survey_center.y,w.survey_size,w.view_yaw(),w.view_pitch()]

static func possible(a,view):
 if not view is Array or view.size()!=6:return false
 for x in view:
  if not (x is int or x is float) or not is_finite(x):return false
 return a.world.survey and a.farm.s.planet==view[0] and absf(view[1])<=999940 and absf(view[2])<=999940 and view[3]>=5.5 and view[3]<=23.01 and view[5]>=.55 and view[5]<=1.5

func resume_scene(a,entry,tex):
 var v=entry.lens
 var w=a.world
 first=entry.day
 second=a.farm.s.day
 paper=tex
 # 6.2 recorded the raw camera angles, which were also the displayed
 # angles. The new six-number record still uses true projection angles.
 w.survey_size=w.survey_zoom(v[3])
 w.pan_to(Vector2(v[1],v[2]))
 w.align_view(wrapf(v[4],-PI,PI),v[5])
 set_anchors_and_offsets_preset(PRESET_FULL_RECT)
 resized.connect(queue_redraw)
 mouse_filter=MOUSE_FILTER_IGNORE

func release_scene(a):
 a.world.release_view()

func slide(x):
 cut=clampf(x/maxf(1.,size.x),.006,.994)
 queue_redraw()

func _draw():
 if not paper or size.y<=0:return
 var offset=size.x*cut
 var film=paper.get_size()
 var factor=size.y/film.y
 var start=maxf(0.,(size.x-film.x*factor)*.5)
 var stop=minf(size.x-start,offset)
 var uv=maxf(0.,(film.x-size.x/factor)*.5)
 if stop>start:
  var crop=Rect2(uv,0.,(stop-start)/factor,film.y)
  draw_texture_rect_region(paper,Rect2(start,0.,stop-start,size.y),crop)
 var center=Vector2(offset,size.y*.5)
 draw_line(Vector2(offset,0),Vector2(offset,size.y),Color("1d3838"),6.)
 draw_line(Vector2(offset,0),Vector2(offset,size.y),Color("ffda89"),2.)
 draw_circle(center,25.,Color("193e41"))
 draw_arc(center,23.,0.,TAU,48,Color("ffda89"),2.,true)
 for d in [-1.,1.]:
  draw_polyline(PackedVector2Array([center+Vector2(d*6.,-7),center+Vector2(d*13.,0),center+Vector2(d*6.,7)]),Color("ffe4a4"),3.,true)
 for i in 2:
  var label=("昔 · 第 %d 天"%first) if not i else ("今 · 第 %d 天"%second)
  var at=center+Vector2(-167. if not i else 37.,7)
  draw_string_outline(FONT,at,label,HORIZONTAL_ALIGNMENT_CENTER,130,19,7,Color("182932"))
  draw_string(FONT,at,label,HORIZONTAL_ALIGNMENT_CENTER,130,19,Color("ffeece"))
