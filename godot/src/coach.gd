extends "res://src/classroom.gd"
## A single non-modal field card. No timeout, no auto-navigation, and no
## pointer is stolen from the map, thumb stick or editor canvas.
var hud_root
var strip
var head_button
var editor
var fingers={}
var pointer
var aims=[]
var update_aim=0.

func header(a,top,id):
 head_button=a.ui.btn(top,"学堂",header_click.bind(a,id),"book","gold",134,52)
 head_button.add_theme_font_size_override("font_size",18)

func header_click(a,id):
 if a.playing and active:fold(a)
 else:browse(a,id)

func dock(a,col,id):
 strip=null
 if id in ["school","new"]:return
 strip=a.ui.v(col,0)
 strip.hide()
 draw_strip(a)

func draw_strip(a):
 if not is_instance_valid(strip) or not strip.is_inside_tree():return
 var u=a.ui
 u.clear(strip)
 var running=a.playing and active!=""
 strip.visible=running and not folded
 if is_instance_valid(head_button):head_button.text=("展开跟学" if folded else "收起跟学") if running else "学堂"
 if not strip.visible:return
 var row=u.h(u.panel(strip,u.frame("21524f","b77c40",10,2,2,10)),9)
 var col=u.fill(u.v(row,0))
 var title=u.label(col,line_title()+("    ·    提示" if peek else ""),19,"ffdf88")
 title.clip_text=true
 u.label(col,step()[3 if peek else 2],18,"fff4d3",true)
 u.btn(row,"步骤" if peek else "提示",hint,"","cream",80,52)
 var jump_label=caption(a)
 if jump_label:u.btn(row,jump_label,jump.bind(a),"","green",0,52)
 u.btn(row,action_label(),advance.bind(a,1),"","gold",96,52)
 u.btn(row,"学堂",browse.bind(a),"","plain",85,52)

func build(a):
 hud_root=Control.new()
 a.base.add_child(hud_root)
 hud_root.mouse_filter=Control.MOUSE_FILTER_IGNORE
 a.ui.anchor(hud_root,0,0,1,1)
 pointer=Control.new()
 pointer.mouse_filter=Control.MOUSE_FILTER_IGNORE
 a.base.add_child(pointer)
 a.ui.anchor(pointer,0,0,1,1)
 pointer.draw.connect(indicate.bind(a))
 draw_hud(a)
 update_aim=0.

func command(a,id,title,handler,r,tone):
 var b=a._button(hud_root,"learn_"+id,handler)
 a._framed(b,a.ui.frame(tone,"513022",12,2,3,0),a.ui.frame("e9b059","513022",12,2,1,0))
 var l=a.ui.center(a.ui.label(b,title,18,"224440"))
 a.ui.anchor(l,0,0,1,1)
 b.position=r.position
 b.size=r.size
 return b

func draw_hud(a):
 if not is_instance_valid(hud_root) or not hud_root.is_inside_tree():return
 var u=a.ui
 u.clear(hud_root)
 var showing=active!="" and not folded
 for id in ["quest","journey"]:a.hud_targets[id].visible=not showing
 if not active:return
 if folded:
  command(a,"fold","展开跟学  ·  %d/%d"%[point(active)+1,index[active][4].size()],fold.bind(a),Rect2(24,283,183,51),"ffdc87")
  return
 var width=348.
 var page=command(a,"explain","",hint,Rect2(23,121,width,155),"153e40f5")
 a._framed(page,u.frame("123b3df6","e3b45c",13,2,3,0),u.frame("245451","e3b45c",13,2,1,0))
 var t=u.label(page,line_title() if not peek else "小窍门   ·   再点返回步骤",19,"ffe09a")
 t.clip_text=true
 u.anchor(t,0,0,1,0,15,7,-12,38)
 var detail=u.label(page,step()[3 if peek else 2],18,"fff2d7",true)
 u.anchor(detail,0,0,1,1,15,40,-15,-12)
 var h=maxf(147.,detail.get_minimum_size().y+53.)
 page.size.y=h
 var y=h+129
 var dest_name=caption(a)
 command(a,"book","学堂",browse.bind(a),Rect2(23,y,70,52),"ffe8ab")
 command(a,"hint",dest_name if dest_name else "步骤" if peek else "提示",jump.bind(a) if dest_name else hint,Rect2(99,y,116,52),"a2e4c5")
 command(a,"next",action_label(),advance.bind(a,1),Rect2(221,y,79,52),"ffd176")
 command(a,"fold","收起",fold.bind(a),Rect2(306,y,65,52),"f8e5be")

func attach_editor(a):
 fingers.clear()
 editor=PanelContainer.new()
 editor.add_theme_stylebox_override("panel",a.ui.frame("153c3ef3","e2ac50",12,2,3,9))
 a.layer.add_child(editor)
 a.layer.move_child(editor,a.confirm.get_index())
 editor.hide()
 draw_editor(a)

func draw_editor(a):
 if not is_instance_valid(editor):return
 var u=a.ui
 u.clear(editor)
 editor.visible=active!="" and a.page in EDITORS
 if not editor.visible:return
 var factor=minf(1.,minf(a.safe_area.size.x/1280.,a.safe_area.size.y/674.))
 editor.scale=Vector2.ONE*factor
 var w=188. if folded else clampf(a.safe_area.size.x/factor*.49,620.,854.)
 var row=u.h(editor,6)
 if folded:
  u.fill(u.btn(row,"展开跟学",fold.bind(a),"book","gold",0,46))
 else:
  var text=u.fill(u.v(row,1))
  var label=u.label(text,line_title(),18,"ffde90")
  label.clip_text=true
  # Give wrapped text a real width before measuring it. With no hint,
  # a one-character initial layout becomes a permanently tall panel.
  var copy=u.label(text,step()[3 if peek else 2],17,"fff3cd",true)
  copy.size.x=maxf(150.,w-280.-(155. if caption(a) else 0.))
  u.btn(row,"步骤" if peek else "提示",hint,"","plain",72,48)
  if caption(a):u.btn(row,caption(a),jump.bind(a),"","green",0,48)
  u.btn(row,action_label(),advance.bind(a,1),"","gold",85,48)
  u.btn(row,"收起",fold.bind(a),"","plain",72,48)
 editor.size=Vector2(w,1)
 editor.position=a.safe_area.position+Vector2((a.safe_area.size.x-editor.size.x*factor)*.5,80.*factor)

# Let Godot's GUI own the entire pointer sequence that started on the ribbon.
# Canvas presses that later drift across it still belong to the editor.
func guards(e):
 if not is_instance_valid(editor) or not editor.visible:return false
 if not (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):return false
 var i=e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else -1
 if e is InputEventMouseButton or e is InputEventScreenTouch:
  if e.pressed:
   fingers.erase(i)
   if editor.get_global_rect().has_point(e.position):fingers[i]=true
  elif fingers.erase(i):return true
 return fingers.has(i)

func tick(a,dt):
 if is_instance_valid(editor) and editor.visible:
  # Containers adjust upward automatically, but never shrink when a
  # shorter instruction replaces the previous one.
  var h=editor.get_combined_minimum_size().y
  if h>0. and editor.size.y>h+.5:editor.size.y=h
 elapsed+=dt
 ticks-=dt
 if last!=a.page:
  last=a.page
  dirty=true
  fingers.clear()
 if active and a.playing and ticks<=0.:
  ticks=.13
  check(a)
 if dirty:
  dirty=false
  update_aim=0.
  draw_strip(a)
  remark(a)
  draw_editor(a)
  if a.playing:draw_hud(a)
 if not is_instance_valid(pointer):return
 var tracking=a.playing and not folded and active=="first" and not a.page and not a.has_prompt()
 if not tracking:
  if pointer.visible:pointer.hide()
  return
 pointer.show()
 update_aim-=dt
 if update_aim<=0.:
  update_aim=.25
  find_plots(a)
 pointer.queue_redraw()

func find_plots(a):
 aims=[]
 var n=point(active)
 if n not in [0,1,3,5]:return
 var plots=a.farm.s.plots
 var best=INF
 var goal
 var player=a.farm.s.player
 var focus=Vector2(-5.25,0) if a.world.survey else Vector2(player.x,player.z)
 if a.world.survey and a.world.survey_center.distance_to(focus)>8:focus=a.world.survey_center
 for key in plots:
  var p=plots[key]
  if n<2 and (not p.id or p.growth<1.):continue
  if n==3 and p.id:continue
  if n==5 and (not p.id or p.growth>=1. or not a.farm._needs_water(p)):continue
  var pair=key.split(",")
  var pos=Vector2(int(pair[0]),int(pair[1]))
  var score=pos.distance_squared_to(focus)
  if n<2 and p.id!="wheat":score+=4.
  if score>=best:continue
  var y=a.W.height(a.farm.s,int(pos.x),int(pos.y)) + (.76 if n<2 else .16)
  var marker=Vector3(pos.x,y,pos.y)
  if a.world.camera.is_position_behind(marker):continue
  var screen=a.world.camera.unproject_position(marker)
  if not a.safe_area.grow(-18).has_point(screen) or a.hud_touch_at(screen):continue
  best=score
  goal=marker
 if goal!=null:aims.append(goal)

func indicate(a):
 if active!="first" or folded or a.page or not is_instance_valid(pointer):return
 var n=point(active)
 var pulse=0. if a.settings.reduced else sin(elapsed*4.)*3.
 var targets=[]
 var radius=21.
 if n in [2,4] or (n==3 and a.tool!="seed") or (n==5 and a.tool!="can"):
  var idx=2 if n in [2,3] else 1
  if idx<a.key_buttons.size():targets.append(a.key_buttons[idx][0].get_global_rect().get_center())
  radius=40.
 else:
  for p in aims:targets.append(a.world.camera.unproject_position(p))
 for pos in targets:
  var pt=pointer.get_global_transform().affine_inverse()*pos
  var ring=radius+pulse*.5
  pointer.draw_arc(pt,ring,0,TAU,48,Color("4b2614da"),7.,true)
  pointer.draw_arc(pt,ring,0,TAU,48,Color("ffdf65"),4.,true)
  pointer.draw_arc(pt,ring-2.,0,TAU,48,Color("ffface"),1.4,true)
  var tip=pt-Vector2(0,ring+7+pulse)
  var arrow=PackedVector2Array([tip+Vector2(-11,-14),tip,tip+Vector2(11,-14)])
  pointer.draw_polyline(arrow,Color("613016"),10.,true)
  pointer.draw_polyline(arrow,Color("ffdf60"),6.,true)

# Highlight only a unique, enabled button explicitly quoted by the lesson.
# Repeated rows (e.g. purchases) and off-screen buttons remain untouched.
var emphasized
func remark(a):
 if is_instance_valid(emphasized):
  emphasized.hide()
  emphasized.queue_free()
 emphasized=null
 if folded or not active or not a.playing or not a.page or a.page in EDITORS+["school","new"] or not is_instance_valid(a.body):return
 var words=step()[2].split("「")
 if words.size()<2:return
 var options=a.body.find_children("*","Button",true,false)
 for text in words.slice(1):
  var key=text.get_slice("」",0)
  if key.length()<2:continue
  var match_one=null
  for b in options:
   if b.disabled or b.text.strip_edges()!=key or not b.is_visible_in_tree():continue
   if match_one:
    match_one=null
    break
   match_one=b
  if match_one:
   emphasized=Control.new()
   match_one.add_child(emphasized)
   emphasized.mouse_filter=Control.MOUSE_FILTER_IGNORE
   emphasized.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
   emphasized.draw.connect(gild.bind(emphasized))
   return

func gild(mark):
 var r=Rect2(Vector2.ZERO,mark.size).grow(-2)
 mark.draw_rect(r,Color("93551c"),false,6.)
 mark.draw_rect(r,Color("ffdf57"),false,3.)
