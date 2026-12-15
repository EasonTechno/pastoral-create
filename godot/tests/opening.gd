extends SceneTree
## Render the boot image from the same painting used by the animation.
func _initialize():go.call_deferred()
func go():
 var intro=preload("res://src/overture_art.gd").new()
 var base=OS.get_environment("OVERTURE")
 root.add_child(intro)
 intro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 for ratio in [[1630,750],[2608,1200],[1440,810],[1440,648],[1080,810],[1512,648],[1404,648]]:
  root.size=Vector2i(ratio[0],ratio[1])
  for step in [0,1,2,3]:
   if not base and (step!=0 or ratio[0]!=1630 or ratio[1]!=750):continue
   intro.clock=[0.,.92,2.14,3.73][step]
   intro.progress=[0.,.37,.82,1.][step] if base else -1.
   intro.ready_to_play=step==3
   intro.queue_redraw()
   for i in 3:await process_frame
   await RenderingServer.frame_post_draw
   var path=base+"%dx%d-%d.png"%[ratio[0],ratio[1],step] if base else "res://assets/sunrise.png"
   var output=root.get_texture().get_image()
   if output.save_png(path)!=OK:
    quit(1)
    return
 print("Opening art: PASS")
 quit()
