extends RefCounted

const Sheaves=preload("res://src/sheaves.gd")
const FONT=preload("res://assets/Valley.otf")
const ATLAS=preload("res://assets/icons.png")
const IDS=preload("res://src/atlas.gd").IDS
const TONES={
 "plain":["ffdf97","89482a","4d2c22"], "gold":["fdb947","693620","44231d"],
 "green":["237361","123f3b","fff6d3"], "red":["b64835","662524","fff0c7"],
 "dark":["393d3b","21262d","ffe3a8"], "cream":["fff0c9","85452b","553124"],
 "glass":["192d33df","1f3236","fff0c9"],"sky":["356e86","184656","fff6d3"]}
var reduced=false
var defer_buttons=OS.has_feature("mobile")
var cache={}
var frames={}

func texture(id):
 id=str(id).trim_prefix("rare_").trim_prefix("seed_")
 if id in Sheaves.EXTRA:
  if not cache.has(id):cache[id]=Sheaves.new().icon(id)
  if cache[id]:return cache[id]
 if not id in IDS:id="star"
 if not cache.has(id):
  var i=IDS.find(id)
  var a=AtlasTexture.new()
  a.atlas=ATLAS
  a.region=Rect2(i%12*48,i/12*48,48,48)
  a.filter_clip=true
  cache[id]=a
 return cache[id]

func frame(bg,edge="683b2a",radius=10,border=2,shade=3,pad=10):
 var key=str([bg,edge,radius,border,shade,pad])
 if frames.has(key):return frames[key]
 var style=StyleBoxFlat.new()
 style.bg_color=Color(bg)
 style.border_color=Color(edge)
 style.set_border_width_all(border)
 style.border_width_bottom=border+shade
 style.set_corner_radius_all(radius)
 style.content_margin_left=pad
 style.content_margin_right=pad
 style.content_margin_top=pad*.64
 style.content_margin_bottom=pad*.64+shade
 style.corner_detail=5
 if shade>0:
  style.shadow_color=Color(0.09,0.05,0.05,.24)
  style.shadow_offset=Vector2(0,2)
  style.shadow_size=4
 frames[key]=style
 return style

func h(parent,gap=10):
 var c=HBoxContainer.new()
 c.add_theme_constant_override("separation",gap)
 parent.add_child(c)
 return c

func v(parent,gap=8):
 var c=VBoxContainer.new()
 c.add_theme_constant_override("separation",gap)
 parent.add_child(c)
 return c

func grid(parent,cols=4):
 var c=GridContainer.new()
 c.columns=cols
 c.add_theme_constant_override("h_separation",9)
 c.add_theme_constant_override("v_separation",9)
 parent.add_child(c)
 return c

func panel(parent,style):
 var p=PanelContainer.new()
 p.add_theme_stylebox_override("panel",style)
 parent.add_child(p)
 return p

func card(parent):return v(panel(parent,frame("fff0c9","d6a264",11,2,2,16)),8)

func label(parent,text,size=20,color="503320",wrap=false):
 var node=Label.new()
 node.text=str(text)
 node.add_theme_font_override("font",FONT)
 node.add_theme_font_size_override("font_size",size)
 node.add_theme_color_override("font_color",Color(color))
 node.mouse_filter=Control.MOUSE_FILTER_IGNORE
 node.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 if wrap:
  node.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  node.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 parent.add_child(node)
 return node

func btn(parent,text,callback,icon_id="",kind="plain",width=0,height=54):
 var b=Button.new()
 b.text=str(text)
 b.add_theme_font_override("font",FONT)
 b.add_theme_font_size_override("font_size",20 if height>=50 else 17)
 var tone=TONES.get(kind,TONES.plain)
 for state in ["normal","hover","pressed","focus","disabled"]:
  var col=Color(tone[0])
  if state=="hover":col=col.lightened(.12)
  if state=="pressed":col=col.darkened(.09)
  if state=="disabled":col=col.lerp(Color("c7b6a1"),.66)
  var style=frame(col,tone[1],10,2,1 if state=="pressed" else 4,8 if width<65 and width else 14)
  if state=="focus":style=StyleBoxEmpty.new()
  b.add_theme_stylebox_override(state,style)
  b.add_theme_color_override("font_"+("" if state=="normal" else state+"_")+"color",Color(tone[2]) if state!="disabled" else Color("835d48"))
 b.custom_minimum_size=Vector2(width,height)
 b.focus_mode=Control.FOCUS_NONE
 b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 if icon_id:
  b.icon=texture(icon_id)
  b.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
  b.add_theme_constant_override("icon_max_width",mini(38,height-16) if not text else mini(30,height-16))
  b.add_theme_constant_override("h_separation",9)
  b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER if not text else HORIZONTAL_ALIGNMENT_LEFT
  if text:b.alignment=HORIZONTAL_ALIGNMENT_CENTER
 # A touch release may still be bubbling through a ScrollContainer when
 # its button swaps screens. Let the viewport finish routing it first.
 if text and height>=41:b.draw.connect(_enamel.bind(b,kind))
 b.button_down.connect(_squish.bind(b,true))
 b.button_up.connect(_squish.bind(b,false))
 if callback:b.pressed.connect(callback,CONNECT_DEFERRED if defer_buttons else 0)
 parent.add_child(b)
 return b

func sprite(parent,id,size=36):
 var node=TextureRect.new()
 node.texture=texture(id)
 node.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 node.custom_minimum_size=Vector2(size,size)
 node.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 node.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 node.mouse_filter=Control.MOUSE_FILTER_IGNORE
 node.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 parent.add_child(node)
 return node

func fill(node):
 node.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 return node

func space(parent):
 var node=Control.new()
 parent.add_child(node)
 return fill(node)

func field(parent,placeholder,value="",secret=false):
 var c=LineEdit.new()
 c.placeholder_text=placeholder
 c.text=str(value)
 c.secret=secret
 c.custom_minimum_size=Vector2(174,52)
 c.add_theme_stylebox_override("normal",frame("fff9de","b88045",8,2,0,13))
 c.add_theme_stylebox_override("focus",frame("fff9de","298975",8,3,0,13))
 c.add_theme_font_override("font",FONT)
 c.add_theme_font_size_override("font_size",20)
 c.add_theme_color_override("font_color",Color("522f22"))
 c.add_theme_color_override("font_placeholder_color",Color("997151"))
 c.add_theme_color_override("caret_color",Color("37473b"))
 c.add_theme_color_override("font_selected_color",Color.WHITE)
 parent.add_child(c)
 return c

func anchor(node,left,top,right,bottom,x=0,y=0,endx=0,endy=0):
 node.anchor_left=left
 node.anchor_top=top
 node.anchor_right=right
 node.anchor_bottom=bottom
 node.offset_left=x
 node.offset_top=y
 node.offset_right=endx
 node.offset_bottom=endy
 return node

func clear(parent):
 for child in parent.get_children():
  parent.remove_child(child)
  child.queue_free()

func _squish(b,down):
 if not is_instance_valid(b):return
 if b.has_meta("motion"):
  var old=b.get_meta("motion")
  if is_instance_valid(old):old.kill()
 if reduced:
  b.scale=Vector2.ONE
  return
 b.pivot_offset=b.size*.5
 var tw=b.create_tween()
 b.set_meta("motion",tw)
 tw.tween_property(b,"scale",Vector2.ONE*(.967 if down else 1.),.07 if down else .2).set_trans(Tween.TRANS_QUAD if down else Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func fade(node):
 if reduced:
  node.modulate.a=1.
  return
 node.modulate.a=0.
 var tw=node.create_tween().set_parallel()
 tw.tween_property(node,"modulate:a",1.,.16)
 if node.get_parent() is CenterContainer:
  var start=func():
   if not is_instance_valid(node):return
   node.pivot_offset=node.size*.5
   node.scale=Vector2(.967,.952)
   node.create_tween().tween_property(node,"scale",Vector2.ONE,.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
  start.call_deferred()

func center(node):
 node.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 return node

# Draw on the surface itself so the frame never intercepts drag or tap events.
func engrave(panel_node,crest):
 panel_node.draw.connect(_fillet.bind(panel_node,crest))

func _fillet(p,crest):
 var ink=Color("f7bf60" if crest else "874522")
 var bright=Color("fff0a1" if crest else "fff4c1")
 var bed=Color("0e2f36" if crest else "ae6d36")
 var rect=Rect2(Vector2(5,5),p.size-Vector2(10,13))
 var frame_=frame("00000000",ink,7 if crest else 13,1 if crest else 2,0,0)
 p.draw_style_box(frame_,rect)
 if not crest:
  p.draw_style_box(frame("00000000",bright,9,1,0,0),rect.grow(-3))
  for i in 4:
   var dir=Vector2(1 if i%2 else -1,1 if i>1 else -1)
   var corner=p.size*.5+(p.size*.5-Vector2(13,14))*dir
   p.draw_circle(corner,5.1,Color("683526"),true,-1,true)
   p.draw_circle(corner-Vector2(.3,.5),3.7,Color("e79b30"),true,-1,true)
   p.draw_circle(corner-Vector2(1,2),1.5,bright,true,-1,true)
   for v in [Vector2(dir.x,0),Vector2(0,dir.y)]:
    p.draw_line(corner-v*7,corner-v*35,bed,1.,true)
 else:
  var center=Vector2(p.size.x*.5,6)
  for s in [1,-1]:
   var base=center+Vector2(0,0 if s==1 else p.size.y-15)
   for j in 7:
    var pt=base+Vector2((j-3)*12,2*s)
    var h=Vector2(0,s*(8 if j==3 else 4))
    var w=Vector2(4 if j==3 else 3,0)
    p.draw_colored_polygon([pt,pt+w+h*.5,pt+h,pt-w+h*.5],bright if j==3 else ink)

func _enamel(b,kind):
 if b.size.x<74 or b.size.y<41 or b.disabled:return
 var dark=kind in ["green","sky","dark","glass","red"]
 var hi=Color("ffdc8e80" if dark else "fffce5bb")
 var lo=Color("15292970" if dark else "c86d2966")
 var end=b.size.x-13
 b.draw_line(Vector2(12,4),Vector2(end,4),hi,1.7,true)
 var at=b.size.y-(5 if b.button_pressed else 8)
 b.draw_line(Vector2(12,at),Vector2(end,at),lo,1.,true)
 if b.size.x>175 and b.size.y>=50:
  for x in [8,b.size.x-8]:
   var p=Vector2(x,b.size.y*.5-1)
   b.draw_circle(p,2.6,Color("8e4d2e" if not dark else "eabe70"),true,-1,true)
   b.draw_circle(p-Vector2(.5,.75),1.35,Color("fff5c8"),true,-1,true)
