extends SceneTree
## Use a copy of a real 3.x slot as the only argument, never touch the source.
func _initialize(): check.call_deferred()
func check():
 var args=OS.get_cmdline_user_args()
 if args.size()!=1:
  printerr("Supply a 3.x farm JSON after --")
  quit(2)
  return
 var rootdir="user://migrate-%d/"%Time.get_ticks_usec()
 DirAccess.make_dir_recursive_absolute(rootdir)
 if DirAccess.copy_absolute(args[0],rootdir+"farm-1.json")!=OK:
  quit(3)
  return
 var a=preload("res://main.tscn").instantiate()
 a.storage._root=rootdir
 root.add_child(a)
 var old=a.storage.read(1)
 if not a.valid(old):
  quit(4)
  return
 a.load_local(1)
 if not a.playing:
  quit(5)
  return
 var s=a.farm.s
 a.execute("clock",["demo","",0,0,0,0],"")
 if not a.save_now():
  quit(6)
  return
 a.load_local(1)
 var loaded=a.farm.s
 if not a.valid(loaded) or not loaded.has("clock") or not a.valid(a.storage.read(1,true)):
  quit(7)
  return
 for key in old:
  if key not in ["view","reply"] and loaded[key]!=old[key]:
   printerr("Changed on import: ",key)
   quit(8)
   return
 print("Save migration verified. All ",old.size()," fields checked, ",s.plots.size()," plots, workshop and original backup intact.")
 a.playing=false
 quit()
