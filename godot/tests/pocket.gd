extends SceneTree
## Phone-sized sheets must use the safe rectangle and keep content reachable.
var a
var failures=0
var count=0
var root_dir="user://pocket-%d/"%Time.get_ticks_usec()
func _initialize():go.call_deferred()

func audit(id):
 for i in 4:await process_frame
 count+=1
 var card=a.modal.get_child(-1).get_child(0).get_global_rect()
 var inner=a.body.get_combined_minimum_size()
 var width=a.scroll.size.x
 var overflow=inner.x>width+1 or card.position.distance_to(a.safe_area.position)>1. or card.size.distance_to(a.safe_area.size)>1.
 if overflow or OS.get_environment("ALL_SHEETS"):
  print("FAILED " if overflow else "    ",id," min ",inner," scroll ",a.scroll.size," sheet ",card," safe ",a.safe_area)
 if overflow:failures+=1

func go():
 root.size=Vector2i(1630,750)
 DirAccess.make_dir_recursive_absolute(root_dir)
 a=preload("res://main.tscn").instantiate()
 a.storage._root=root_dir
 root.add_child(a)
 a.settings.touch=true
 a.settings.reduced=true
 a.settings.survey=true
 a.ui.reduced=true
 a.world.detail=0
 a.new_farm({"text":"微光农庄"})
 a.set_process(false)
 a.farm.s.day=9
 a.animal="chick"
 a.machine_key="1,-7"
 for cut in [Rect2(71,0,1493,696),Rect2(70,0,1128,680),Rect2(94,0,1008,691)]:
  a.fit_interfaces(cut)
  for p in a.PAGES:
   if p in ["bench","works","decor","room"]:continue
   a.open(p)
   await audit(p)
   if p=="new":
    a.choose_start_mode()
    await audit("roam")
   if p=="school":
    for i in a.coach.chapters.size():
     if a.coach.chapters[i]:
      a.coach.section(a,i)
      await audit("chapter_"+str(i))
   a.close()
 a.queue_free()
 await process_frame
 print("Phone sheets: ",count," layouts, ",failures," failures")
 quit(int(failures!=0))
