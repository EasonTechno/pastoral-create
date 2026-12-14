extends RefCounted

const Sheaves=preload("res://src/sheaves.gd")
const FONT=preload("res://assets/Valley.otf")
const ATLAS=preload("res://assets/icons.png")
const IDS=preload("res://src/atlas.gd").IDS
const TONES={
 "plain":["ffdf97","89482a","4d2c22"], "gold":["ffbd4f","693620","44231d"],
 "green":["347966","1c4943","fff6d3"], "red":["b64835","662524","fff0c7"],
 "dark":["393d3b","21262d","ffe3a8"], "cream":["ffefc9","85452b","553124"],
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
