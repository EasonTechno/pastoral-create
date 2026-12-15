extends RefCounted
## Android insets and cutouts are in display pixels. All UI and hit testing
## share the viewport's logical coordinates, even on fractional stretch ratios.
static func _geometry(size:Vector2,screen:Transform2D,reported:Rect2,cutouts:Array)->Rect2:
 var full=Rect2(Vector2.ZERO,size)
 if not full.has_area():return full
 var to_ui=screen.affine_inverse()
 # Some window managers have already moved the drawing surface beyond
 # the short-edge cutout. A global frame origin with an entire surface's
 # width must not be interpreted as another local horizontal inset.
 var pixels=screen*full
 if pixels.position.is_zero_approx() and reported.position.x>0 and absf(reported.size.x-pixels.size.x)<=1.:
  screen.origin.x=reported.position.x
  to_ui=screen.affine_inverse()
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
 return Rect2(lo,hi-lo)

static func resolve(size:Vector2,screen:Transform2D,reported:Rect2,cutouts:Array,extra:int=0)->Rect2:
 var area=_geometry(size,screen,reported,cutouts)
 var lo=area.position
 var hi=area.end
 # The manual reserve is per side in logical points, additive to physical
 # insets. It never affects camera zoom, background coverage or touch space.
 var margin=clampi(extra,0,2)
 var pad=Vector2(28.,8.)*margin
 lo=(lo+pad).ceil()
 hi=(hi-pad).floor()
 if hi.x<=lo.x or hi.y<=lo.y:return area
 return Rect2(lo,hi-lo)

# Keep the composited world and painted paper full bleed. Only the control
# layout uses this optical centre. Both landscape orientations share it, so
# flipping the handset does not move the map toolbar or the editor canvas.
static func phone(size:Vector2,screen:Transform2D,reported:Rect2,cutouts:Array,extra:int=0)->Rect2:
 var guard=_geometry(size,screen,reported,cutouts)
 if not guard.has_area():return guard
 # Android may report no insets at all on a rounded display. Reserve the
 # diagonal corner intrusions, not a second strip around existing insets.
 var unit=minf(size.x,size.y)/720.
 # Round the two *distances*, not the screen coordinates. A fractional
 # logical canvas must give exactly the same result on a 180° rotation.
 var sides=(Vector2(guard.position.x,size.x-guard.end.x)-Vector2.ONE*.001).ceil()
 var corner=ceilf(18.*unit)
 var reserve=ceilf(11.*unit)
 var space=clampi(extra,0,2)
 var gutter=maxf(corner,maxf(sides.x,sides.y))
 # Do not mirror an unusual, very wide dock (split screen or accessibility
 # tray). The true hardware inset remains mandatory on its own side.
 gutter=minf(gutter,floorf(size.x*.12))
 var x1=maxf(sides.x,gutter)+28.*space
 var x2=maxf(sides.y,gutter)+28.*space
 var y1=maxf(ceilf(guard.position.y-.001),reserve)+8.*space
 var y2=maxf(ceilf(size.y-guard.end.y-.001),reserve)+8.*space
 var bounds=Rect2(x1,y1,size.x-x1-x2,size.y-y1-y2)
 return bounds if bounds.has_area() else guard

static func display(viewport:Viewport,extra:int=0)->Rect2:
 var size=viewport.get_visible_rect().size
 if not OS.has_feature("mobile"):
  return resolve(size,Transform2D.IDENTITY,Rect2(),[],extra)
 return phone(size,viewport.get_screen_transform(),Rect2(DisplayServer.get_display_safe_area()),DisplayServer.get_display_cutouts(),extra)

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
