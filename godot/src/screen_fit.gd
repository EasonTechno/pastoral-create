extends RefCounted
## Android insets and cutouts are in display pixels. All UI and hit testing
## share the viewport's logical coordinates, even on fractional stretch ratios.
static func resolve(size:Vector2,screen:Transform2D,reported:Rect2,cutouts:Array,extra:int=0)->Rect2:
 var full=Rect2(Vector2.ZERO,size)
 if not full.has_area():return full
 var to_ui=screen.affine_inverse()
 var area=(to_ui*reported).intersection(full) if reported.has_area() else full
 # During a resume or rotation Android may briefly report the old orientation.
 if area.size.x<size.x*.60 or area.size.y<size.y*.60:area=full
 var lo=area.position
 var hi=area.end
 for raw in cutouts:
  var cut=(to_ui*Rect2(raw)).intersection(full)
  if not cut.has_area():continue
  var p=cut.position
  var q=cut.end
  # For a corner camera reserve only the nearest short edge.
  var distances=[q.x,size.x-p.x,q.y,size.y-p.y]
  var depth=distances.min()
  if depth>minf(size.x,size.y)*.23:continue
  match distances.find(depth):
   0:lo.x=maxf(lo.x,q.x)
   1:hi.x=minf(hi.x,p.x)
   2:lo.y=maxf(lo.y,q.y)
   3:hi.y=minf(hi.y,p.y)
 # The manual reserve is per side in logical points, additive to physical
 # insets. It never affects camera zoom, background coverage or touch space.
 var margin=clampi(extra,0,2)
 var pad=Vector2(28.,8.)*margin
 lo=(lo+pad).ceil()
 hi=(hi-pad).floor()
 if hi.x<=lo.x or hi.y<=lo.y:return full
 return Rect2(lo,hi-lo)

static func display(viewport:Viewport,extra:int=0)->Rect2:
 var size=viewport.get_visible_rect().size
 if not OS.has_feature("mobile"):
  return resolve(size,Transform2D.IDENTITY,Rect2(),[],extra)
 return resolve(size,viewport.get_screen_transform(),Rect2(DisplayServer.get_display_safe_area()),DisplayServer.get_display_cutouts(),extra)

static func place(node:Control,area:Rect2,minimum:=Vector2(1280.,650.)):
 if not area.has_area():return
 var factor=minf(1.,minf(area.size.x/minimum.x,area.size.y/minimum.y))
 node.set_anchors_preset(Control.PRESET_TOP_LEFT)
 node.scale=Vector2.ONE*factor
 node.position=area.position
 node.size=area.size/factor

static func cover(node:Control):
 # Fractional canvas stretch can round a full-size rectangle inward by one
 # physical pixel. Let the viewport clip the extra border on all four sides.
 node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 node.offset_left=-2.
 node.offset_top=-2.
 node.offset_right=2.
 node.offset_bottom=2.
