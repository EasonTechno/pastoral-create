extends SceneTree
## Play all authored tunes, exercise every day of the yearly seed range,
## and control the live board through the same GUI path as a touch device.
const Score=preload("res://src/carillon_score.gd")
var panel=preload("res://src/carillon.gd").new()
var ui=preload("res://src/ui.gd").new()
var audio=preload("res://src/audio.gd").new()
var storage=preload("res://src/storage.gd").new()
var farm={"s":{"day":5}}
var touch=false
var page="carillon"
var settings={"volume":.4,"music":true,"reduced":false}
var width=944
var height=490
var scroll
var body
var checks=0
var failures=0
var output=OS.get_environment("BELLS")
var path="user://carillon-test-%d/"%Time.get_ticks_usec()
var confirm

func _initialize():
 run.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  print("FAILED ",label)

func mobile_width():return width

func ask(_message,cb):confirm=cb

func toast(_text):pass

func refresh(_keep=false):
 ui.clear(body)
 panel.render(self,page,body)
 scroll.scroll_vertical=0

func frame(n=4):
 for i in n:await process_frame

func shot(id):
 await frame()
 var m=body.get_combined_minimum_size()
 check(m.x<=width+1. and m.y<=height+1.,id+" min "+str(m)+" available "+str(Vector2(width,height)))
 if output:
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(output+id+".png")

func touch_at(pos,down):
 var e=InputEventScreenTouch.new()
 e.position=pos
 e.pressed=down
 root.push_input(e,true)

func drag(pos):
 var e=InputEventScreenDrag.new()
 e.position=pos
 root.push_input(e,true)

func exercise():
 var s=Score.new()
 s.load_book(storage,8)
 for i in 377:
  if i<12:s.tune(i,true)
  else:
   s.day=i-11
   s.tune(12,true)
  check(not s.is_solved and s.par>0,"detuned "+str(i))
  var dist=s.distance()
  while dist:
   var step=s.advice()
   s.turn(step.x,step.y)
   check(s.distance()==dist-1,"optimal step "+str(i))
   if s.distance()!=dist-1:break
   dist-=1
  check(s.is_solved and s.grade()==3 and s.moves==s.par,"solved "+str(i))
  for row in 6:
   check(s.aligned(row),"aligned "+str(row))
   for col in 8:check(s.position(row,col)==s.targets[row][col],"goal "+str(col))
  s.undo_turn()
  check(not s.is_solved and s.distance()==1,"undo")
 s.tune(0,true)
 s.turn(4,1)
 check(s.is_solved,"tutorial")
 s.rework(2)
 var original=s.sheets[2].notes.duplicate()
 s.transform("reverse")
 s.transform("reverse")
 check(original==s.sheets[2].notes,"involution")
 s.transform("copy")
 check(s.bar==1,"bar switches")
 for row in 6:
  for c in 8:check(s.sheets[2].notes[16*row+c]==s.sheets[2].notes[16*row+c+8],"same bar")
 s.transform("clear")
 s.rollback()
 check(s.sheets[2].notes.count(0)<96,"restore notes")
 s.tune(8,true)
 s.turn(4,1)
 check(s.save(),"write")
 var read=Score.new()
 read.load_book(storage,s.day)
 check(read.slot==2 and read.phases==s.phases and read.moves==1 and read.sheets==s.sheets,"complete round trip")
 check(not Score.valid_sheet({"speed":true,"notes":null}),"invalid sheet")
 var song=Score.empty_sheet()
 song.notes[2]=4
 check(not Score.valid_sheet(song),"invalid voice")
 storage._root=path+"clean/"
 DirAccess.make_dir_recursive_absolute(storage._root)

func run():
 storage._root=path
 DirAccess.make_dir_recursive_absolute(path)
 exercise()
 root.size=Vector2i(1630,750)
 audio.render_without_device=true
 root.add_child(audio)
 audio.configure(settings.volume,true)
 var paper=ColorRect.new()
 paper.size=Vector2(1565.,720.)
 paper.color=Color("f3d299")
 root.add_child(paper)
 scroll=ScrollContainer.new()
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 paper.add_child(scroll)
 body=ui.fill(ui.v(scroll,10))
 panel.reset()
 refresh()
 for w in [944,960,1512]:
  touch=w!=944
  width=w
  height=491 if not touch else 567 if w==960 else 609
  scroll.position=Vector2((1564.-w)/2.,(720.-height)/2.)
  scroll.size=Vector2(w,height)
  panel.choose(0)
  await shot("puzzle"+str(w))
  panel.change_mode(2)
  await shot("album"+str(w))
  panel.change_mode(3)
  await shot("help"+str(w))
  panel.change_mode(1)
  await shot("writing"+str(w))
 panel.choose(0)
 await frame()
 var r=panel.roll
 var p=r.get_global_transform()*Vector2(r.size.x-36.,r.cell_pos(4,2).y)
 touch_at(p,true)
 touch_at(p,false)
 await frame()
 check(panel.score.is_solved,"arrow via touch")
 check(r.model and r.playing and not audio._music,"audition")
 await shot("win")
 panel.copy_piece()
 await frame()
 check(audio._music and panel.mode==1,"score restored")
 check(panel.score.sheets[0].notes.count(0)<96,"remix")
 panel.change_slot(1)
 await frame()
 r=panel.roll
 panel.change_ink(2)
 var start=r.get_global_transform()*r.cell_pos(4,0)
 var end=r.get_global_transform()*r.cell_pos(4,7)
 touch_at(start,true)
 drag(end)
 touch_at(end,false)
 check(panel.score.sheets[1].notes.count(2)==8,"paint eight notes")
 touch_at(start,true)
 touch_at(start,false)
 check(panel.score.sheets[1].notes.count(2)==7,"tap to erase")
 panel.undo()
 check(panel.score.sheets[1].notes.count(2)==8,"undo stroke")
 panel.transform("copy")
 check(panel.score.bar==1 and panel.score.sheets[1].notes.count(2)==16,"copy second bar")
 panel.transform("clear")
 check(panel.score.sheets[1].notes.count(2)==16 and confirm.is_valid(),"destructive confirmation")
 confirm.call()
 check(panel.score.sheets[1].notes.count(2)==8,"confirmed")
 panel.change_slot(0)
 await frame()
 panel.roll.audition()
 await frame(11)
 check(panel.roll.playing and not audio._music,"song playing")
 await shot("compose")
 panel.choose(9)
 await frame()
 panel.primary()
 await shot("hint")
 check(panel.roll.hint.x>=0,"hint lit")
 settings.volume=0.
 audio.configure(0.,true)
 panel.roll.audition()
 check(panel.roll.voices.is_empty(),"silent")
 panel.change_mode(1)
 await frame()
 check(audio._music,"music reset on exit")
 panel.reset()
 refresh()
 await frame()
 check(panel.score.sheets[1].notes.count(2)==8,"loaded holds")
 ui.clear(body)
 audio.queue_free()
 paper.queue_free()
 await frame()
 print("Carillon: ",checks," checks, ",failures," failures")
 quit(int(failures>0))
