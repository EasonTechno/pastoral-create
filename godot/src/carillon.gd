extends RefCounted
## The carillon lives in the player's notebook, outside the farm simulation.
## Recording a melody in a co-op world never changes the host's save.
const Score=preload("res://src/carillon_score.gd")
const Roll=preload("res://src/carillon_roll.gd")
const Routes=preload("res://src/routes.gd")
const TITLES=["校音台","自由编曲","曲集","玩法"]
var score=Score.new()
var app
var roll
var mode=0
var loaded=false
var controls={}
var bad_write=false

func reset():
 loaded=false
 if mode not in [0,1]:mode=0

func write_score(a):
 bad_write=not score.save()
 if bad_write:a.toast("乐谱写入失败，暂留在本次演奏中")
 status_line()

func render(a,id,body):
 if id!="carillon":return
 app=a
 if not loaded:
  score.load_book(a.storage,a.farm.s.day)
  loaded=true
 controls={}
 roll=null
 body.size_flags_vertical=Control.SIZE_EXPAND_FILL
 var u=a.ui
 var top=u.h(body,7)
 for i in TITLES.size():
  var icon=["gear","leaf","book","map"][i] if a.mobile_width()>1080 or i==mode else ""
  var tab=u.btn(top,TITLES[i],change_mode.bind(i),icon,"green" if i==mode else "cream",0,53)
  if a.mobile_width()>1080:tab.custom_minimum_size.x=144
 u.space(top)
 if mode==0:
  u.btn(top,"上曲",next_tune.bind(-1),"","plain",88,52)
  controls.title=u.label(top,"%02d   %s"%[score.number+1,score.title] if score.number!=Score.DAILY else score.title,21,"225044")
  u.btn(top,"下曲",next_tune.bind(1),"","plain",88,52)
 elif mode==1:
  u.label(top,"谱册",19)
  for i in Score.SLOTS.size():
   var art=score.sheets[i].notes.count(0)<96
   var b=u.btn(top,Score.SLOTS[i],change_slot.bind(i),"","green" if i==score.slot else "gold" if art else "cream",78,52)
   b.add_theme_font_size_override("font_size",18)
 else:
  var total=0
  for i in Score.PIECES.size():total+=score.progress.get(str(i),0)
  u.sprite(top,"star",35)
  u.label(top,"星章   %d / 36"%total,21,"754221")
 if mode>=2:
  if mode==2:catalog(body)
  else:guide(body)
  return
 var mid=u.h(body,12)
 mid.size_flags_vertical=Control.SIZE_EXPAND_FILL
 roll=Roll.new()
 roll.setup(a,self,mode==1)
 mid.add_child(roll)
 var card=u.panel(mid,u.frame("fff0c8","a76034",12,2,3,10))
 card.custom_minimum_size.x=clampf(a.mobile_width()*.244,239.,319.)
 var side=u.v(card,6)
 if mode==0:puzzle_sidebar(side)
 else:compose_sidebar(side)
 var bottom=u.h(body,8)
 controls.main=u.fill(u.btn(bottom,"演奏",roll.audition,"","green",0,55))
 if mode==0:
  controls.model=u.fill(u.btn(bottom,"听原曲",roll.audition.bind(true),"","sky",0,55))
  controls.undo=u.fill(u.btn(bottom,"撤回",undo,"","plain",0,55))
  controls.retry=u.fill(u.btn(bottom,"重新校音",retry,"","plain",0,55))
  controls.primary=u.fill(u.btn(bottom,"下一步提示",primary,"","gold",0,55))
 else:
  for p in [["copy","复制到后段"],["reverse","反转八拍"],["clear","擦除本段"]]:
   controls[p[0]]=u.fill(u.btn(bottom,p[1],transform.bind(p[0]),"","plain",0,55))
  controls.undo=u.fill(u.btn(bottom,"撤回",undo,"","plain",0,55))
 sync_panel()

func puzzle_sidebar(side):
 var u=app.ui
 var art=TextureRect.new()
 art.texture=Routes.photo(score.landscape)
 art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 art.custom_minimum_size.y=91 if app.touch else 64
 art.size_flags_vertical=Control.SIZE_EXPAND_FILL
 side.add_child(art)
 controls.medal=u.center(u.label(art,"",17,"fff0bd"))
 controls.medal.add_theme_stylebox_override("normal",u.frame("173b3adf","955534",2,0,0,2))
 u.anchor(controls.medal,0,1,1,1,0,-32,0,0)
 controls.status=u.label(side,"",19,"27504c")
 controls.status.clip_text=true
 controls.tip=u.label(side,"",18,"593728",true)
 controls.tip.custom_minimum_size.y=82
 var row=u.h(side,5)
 for i in 3:
  var dot=ColorRect.new()
  dot.custom_minimum_size=Vector2(13,13)
  dot.color=Roll.JEWELS[i+1]
  dot.size_flags_vertical=Control.SIZE_SHRINK_CENTER
  row.add_child(dot)
  u.fill(u.label(row,Score.TIMBRES[i],16,"594127"))
 controls.copy_song=u.btn(side,"改编原曲",copy_piece,"leaf","gold",0,49)

func compose_sidebar(side):
 var u=app.ui
 var tabs=u.h(side,6)
 controls.bar=[]
 for i in 2:
  controls.bar.append(u.fill(u.btn(tabs,"前八拍" if not i else "后八拍",change_bar.bind(i),"","cream",0,49)))
 controls.inks=[]
 var colors=["gold","green","red"]
 for i in 3:
  controls.inks.append(u.btn(side,Score.TIMBRES[i],change_ink.bind(i+1),"",colors[i],0,49))
 for button in controls.bar+controls.inks:
  button.add_theme_constant_override("icon_max_width",22)
  button.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 var row=u.h(side,6)
 controls.slower=u.btn(row,"−",tempo.bind(-1),"","plain",53,49)
 controls.tempo=u.fill(u.center(u.label(row,"",18,"285144")))
 controls.faster=u.btn(row,"+",tempo.bind(1),"","plain",53,49)
 controls.status=u.center(u.label(side,"",17,"624226"))
 controls.status.clip_text=true
 var preview=Control.new()
 preview.size_flags_vertical=Control.SIZE_EXPAND_FILL
 preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
 preview.draw.connect(draw_strip.bind(preview))
 side.add_child(preview)
 controls.preview=preview
 if app.touch:u.label(side,"轻点或沿格子划过来打孔，用同一音色再点一次擦掉。",17,"674123",true)

## Keep both bars visible while editing. The overview gives up its space
## to the classroom instructions on short screens.
func draw_strip(strip):
 if strip.size.y<29 or not is_instance_valid(roll) or mode!=1:return
 var height=minf(75.,strip.size.y)
 var y=(strip.size.y-height)*.5
 strip.draw_style_box(app.ui.frame("1d4548","a46637",6,2,0,0),Rect2(0,y,strip.size.x,height))
 var w=(strip.size.x-10.)/16.
 var h=(height-8.)/6.
 var song=score.sheets[score.slot].notes
 var at=5.+8.*w*score.bar
 strip.draw_rect(Rect2(at,y+4,8.*w,height-8.),Color("8de6c838"))
 strip.draw_rect(Rect2(at,y+height-4,8.*w,2.),Roll.HONEY)
 for beat in 16:
  var x=5.+beat*w
  if beat%4==0:strip.draw_line(Vector2(x,y+4),Vector2(x,y+height-4),Color("ffce873d"))
  if beat==roll.beat:strip.draw_rect(Rect2(x,y+4,w,height-8.),Color("ffdb7a94"))
  for row in 6:
   var gem=song[row*16+beat]
   if gem:strip.draw_rect(Rect2(x+1,y+5+h*row,w-2,maxf(1.5,h-2.)),Roll.JEWELS[gem])

func catalog(body):
 var u=app.ui
 var grid=u.grid(body,4)
 grid.size_flags_vertical=Control.SIZE_EXPAND_FILL
 for i in Score.PIECES.size():
  var p=Score.PIECES[i]
  var title="%02d  %s"%[i+1,p[0]]
  var badge=score.progress.get(str(i),0)
  if badge:title+=" · %d星"%badge
  var b=Routes.print_tile(u,grid,p[1],title,choose.bind(i),185,109,i==score.number)
  b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  b.size_flags_vertical=Control.SIZE_EXPAND_FILL
 var row=u.h(body)
 u.label(row,"前 3 首练单圈。第 4 首起加入同向、反向齿轮。",18,"604329",true)
 var text="今日加演   ·   第 %d 日"%score.day
 var prize=score.progress.get(score.board_key(Score.DAILY),0)
 if prize:text+="  %d 星"%prize
 u.btn(row,text,choose.bind(Score.DAILY),"sun","gold",0,52)

func guide(body):
 var u=app.ui
 var split=u.h(body,11)
 var topics=[
  ["gear","拨动黄铜转轮",[
   "每一行代表一个音高，从上到下由高到低。实心宝石是音钉，空圈是目标。",
   "点左右箭头，或横划一行，整行移动一格。最右边再向右会绕到最左边。让音钉对准同色空圈。",
   "齿轮之间的「同」让下一行跟着转一格，「反」让它倒转一格。只带动紧邻的下一行。",
   "点「听原曲」可预听目标八拍。按最少步数校好能得三星，多用三步内是两星。静音时也能看空圈解题。"
  ]],
  ["leaf","打孔，自由编曲",[
   "前后两段各有八拍，能同时响多个音。铜铃是金色菱形，拨弦是绿环，木笛是红色竖纹。",
   "选一种音色，点格子或沿着谱面划过。再次点同色音钉即可擦掉。点左边的唱名可试听。",
   "用「复制」把八拍写到另一段，再试试「反转八拍」。演奏时可切到后八拍查看当前音符。",
   "杏树、白帆、灯塔和星河是四本独立谱册。每次改动都在本机自动保存，不随农庄上传。校好一首后还可以改编它。"
  ]]
 ]
 for i in topics.size():
  var topic=topics[i]
  var box=u.card(split)
  u.fill(box.get_parent())
  var head=u.h(box)
  u.sprite(head,topic[0],36)
  u.label(head,topic[1],22,"165751")
  for line in topic[2]:u.label(box,line,18,"5d3d2b",true)
  u.btn(box,"返回校音台" if i==0 else "去编曲",change_mode.bind(i),"","green",0,53)

func change_mode(to):
 if app.page!="carillon":return
 if is_instance_valid(roll):roll.stop()
 mode=to
 app.refresh(false)

func choose(number):
 score.tune(number)
 write_score(app)
 change_mode(0)

func next_tune(direction):
 choose(posmod(score.number+direction,Score.DAILY+1))

func _retry():
 score.tune(score.number,true)
 write_score(app)
 change_mode(0)

func retry():
 if score.is_solved or not score.moves:_retry()
 else:app.ask("让这首曲子的转轮回到起点吗？已有星章会保留。",_retry)

func change_slot(i):
 if i==score.slot:return
 score.set_slot(i)
 write_score(app)
 change_mode(1)

func import_to(i):
 score.rework(i)
 write_score(app)
 change_mode(1)

func copy_piece():
 if not score.is_solved:return
 for i in score.sheets.size():
  if score.sheets[i].notes.count(0)==96:
   import_to(i)
   return
 app.ask("四本谱册都已有曲子。用「%s」覆盖「%s」吗？"%[score.title,Score.SLOTS[score.slot]],import_to.bind(score.slot))

func primary():
 if score.is_solved:
  next_tune(1)
  return
 if roll.model:roll.stop()
 roll.hint=score.advice()
 sync_panel()

func turn(row,dir):
 if score.is_solved:return
 if roll.model:roll.stop()
 roll.hint=Vector2i(-1,0)
 score.turn(row,dir)
 if score.is_solved:
  roll.stop()
  roll.audition(true)
 elif not roll.playing:roll.sound_ring(row)
 write_score(app)
 sync_panel()

func undo():
 if mode==0:
  if roll.model:roll.stop()
  score.undo_turn()
  roll.hint=Vector2i(-1,0)
 else:score.rollback()
 write_score(app)
 sync_panel()

func change_bar(i):
 score.bar=i
 sync_panel()

func change_ink(n):
 score.ink=n
 roll.sound_ring(2)
 sync_panel()

func tempo(by):
 var song=score.sheets[score.slot]
 var value=clampi(song.speed+by,0,Score.SPEEDS.size()-1)
 if song.speed==value:return
 score.remember()
 song.speed=value
 write_score(app)
 sync_panel()

func transform(action):
 if action=="clear":
  app.ask("擦除这八拍的所有音钉吗？",apply_transform.bind(action))
 elif action=="copy" and occupied(1-score.bar):
  app.ask("另一段已有音钉。要用这八拍替换它吗？",apply_transform.bind(action))
 else:apply_transform(action)

func occupied(bar):
 var notes=score.sheets[score.slot].notes
 for i in 6:
  for k in 8:
   if notes[i*16+8*bar+k]:return true
 return false

func apply_transform(action):
 score.transform(action)
 write_score(app)
 sync_panel()

func status_line():
 if not controls.has("status") or not is_instance_valid(controls.status) or not is_instance_valid(roll):return
 if controls.has("preview"):controls.preview.queue_redraw()
 if bad_write:
  controls.status.text="未写入 · 仅本次有效"
 elif roll.playing:
  var count=16 if mode==1 else 8
  var tempo_index=score.sheets[score.slot].speed if mode==1 else score.speed
  controls.status.text=("%02d / %02d 拍    ·    %d BPM"%[roll.beat+1,count,Score.SPEEDS[tempo_index]])
 elif mode==0:
  controls.status.text="%d 步    ·    三星 %d 步"%[score.moves,score.par]
 else:
  controls.status.text="本机自动存谱   ·   %d 音"%[96-score.sheets[score.slot].notes.count(0)]

func sync_panel():
 if not is_instance_valid(roll) or not roll.is_inside_tree():return
 controls.main.text="停止" if roll.playing and not roll.model else ("循环演奏" if mode==1 else "听当前")
 if mode==0:
  var prize=score.progress.get(score.board_key(score.number),0)
  controls.medal.text=("最佳   "+str(prize)+" 星") if prize else ("今日加演" if score.number==Score.DAILY else "风车曲集    %02d / 12"%(score.number+1))
  controls.model.text="停止" if roll.model else "听原曲"
  controls.undo.disabled=not score.history
  controls.primary.text="下一首" if score.is_solved else "下一步提示"
  controls.copy_song.disabled=not score.is_solved
  controls.copy_song.text="改编原曲" if score.is_solved else "校好后可改编"
  if score.is_solved:
   controls.tip.text="对齐了！获得 %d 星。%s"%[score.grade(),score.story]
  elif roll.model:
   controls.tip.text="正在播放原曲。记住各色音钉的位置，试听结束后再调整。"
  elif roll.hint.x>=0:
   controls.tip.text="从上往下第 %d 行，点亮起的%s箭头。最少还需 %d 步。"%[roll.hint.x+1,"左" if roll.hint.y==-1 else "右",score.distance()]
  elif score.number<3:
   controls.tip.text="点左右箭头，将每行宝石移进同色空圈。边缘可以绕回另一端。"
  else:
   controls.tip.text="转动一行，「同」带动下一行同向转一格，「反」带它反向转一格。"
 else:
  var song=score.sheets[score.slot]
  controls.undo.disabled=not score.edits
  controls.tempo.text="%d BPM"%Score.SPEEDS[song.speed]
  controls.slower.disabled=song.speed<=0
  controls.faster.disabled=song.speed>=Score.SPEEDS.size()-1
  controls.copy.text="复制到后段" if score.bar==0 else "复制到前段"
  for i in 2:controls.bar[i].icon=app.ui.texture("check") if i==score.bar else null
  for i in 3:
   var b=controls.inks[i]
   b.icon=app.ui.texture("check") if i+1==score.ink else null
   b.modulate=Color.WHITE if i+1==score.ink else Color("d6d6d6")
 status_line()
 roll.queue_redraw()
