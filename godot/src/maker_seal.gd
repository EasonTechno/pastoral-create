extends RefCounted
## Each earned stamp has a different matrix. Ink wears at the outside
## edge and at the ridges. The rest of the photograph stays untouched.
static func segment(p,a,b):
 var edge=b-a
 return (p-a-edge*clampf((p-a).dot(edge)/edge.length_squared(),0.,1.)).length()

static func incised(n,q):
 var x=q.x
 var y=q.y
 var r=q.length()
 var theta=atan2(x,-y)
 match n:
  1:
   if absf(x)<.049 and y>-.43 and y<.65:return true
   if absf(x)*1.5+absf(y+.5)<.23:return true
   for j in 3:
    if segment(Vector2(absf(x),y),Vector2(.11,.32-.24*j),Vector2(.36,.11-.24*j))<.082:return true
  2:
   var pt=Vector2(absf(x),y)
   return pt.distance_to(Vector2(.196,-.351))<.137 or pt.distance_to(Vector2(.477,-.095))<.124 or (pt-Vector2(.14,.244)).length()<.261 or (pt-Vector2(.0,.1)).length()<.232
  3:
   if absf(y+.45-absf(x)*.77)<.088 and absf(x)<.56:return true
   return absf(x)<.41 and y>=0 and y<.43 and (absf(x)>.113 or y<.168)
  4:return r<.11 or (r>.24 and r<(.617 if cos(8.*theta)>.27 else .467))
  5:
   return (q.distance_to(Vector2(-.1,.02))<.525 and q.distance_to(Vector2(.132,-.131))>.44) or absf((x-.322)*(y+.131))<.007 and absf(x-.322)+absf(y+.131)<.269
  6:
   var t=q.rotated(.5)
   return absf(t.x)*2.64+absf(t.y)<.67 or r>.452 and r<.51
 return false

static func sign_image(pic,n):
 if n<1 or n>6:return
 var d=clampi(roundi(pic.get_height()*.072),36,124)
 var pad=roundi(d*.65)
 if min(pic.get_width(),pic.get_height())<pad+d:return
 var origin=pic.get_size()-Vector2i.ONE*(d+pad)
 var red=Color("b22919")
 var white=Color("ffedbf")
 var rng=RandomNumberGenerator.new()
 rng.seed=1499+n
 for y in d:
  for x in d:
   var pixel=origin+Vector2i(x,y)
   var q=((Vector2(x,y)+Vector2.ONE*.5)*2./d-Vector2.ONE).rotated(.087)
   var r=q.length()+rng.randf_range(-.014,.014)
   if r>.924:continue
   var cream=r>.871 or (r>.698 and r<.753) or incised(n,q)
   var alpha=rng.randf_range(.69,.99)
   if rng.randf()<.048:alpha*=.28
   pic.set_pixelv(pixel,pic.get_pixelv(pixel).lerp(white if cream else red,alpha))
