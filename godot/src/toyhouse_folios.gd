extends "res://src/toyhouse_parts.gd"
## Four architectural plans for the cottage roof, the mill cap, the awning
## and the roofs of the observatory. All the small shutters and hardware are
## additional bits of geometry, not a front-facing photograph of the house.

func door(x,y,w,h,z):
 arch(x,y,w+.27,h+.12,z,INK,.11,WOOD)
 arch(x,y,w+.16,h+.056,z+.038,GOLD)
 arch(x,y,w,h,z+.063,BLUE)
 arch(x,y+.125,w-.192,h-.245,z+.072,TEAL)
 for i in [-1,0,1]:
  mark(x+w*i*.218,y+.06,x+w*i*.218,y+h-.34,.035,z+.089,BLUE)
 var y0=y+h-w*.5
 fan(x,y0,w*.293,z+.106)
 dot(x+w*.267,y+h*.364,.087,z+.122,BROWN)
 dot(x+w*.245,y+h*.38,.06,z+.131,SUN)
 for i in 2:
  rect(x,y+.048-.102*i,w+.3+.33*i,.12,z+.092+.178*i,WOOD,.2,BROWN)
  rect(x,y+.098-.103*i,w+.3+.33*i,.046,z+.098+.178*i,PALE)

func chimney(x,y,z,w):
 rect(x,y,w,1.22,z,BROWN,.33,INK)
 rect(x-.038,y,w-.093,1.12,z+.014,RED)
 for j in 3:
  rect(x-.07*pow(-1.,j),y+.18*j,w*.47,.067,z+.022,FLAME)
 rect(x,y+.49,w+.157,.16,z+.099,WALL,.31,DEEP)
 rect(x,y+.522,w+.18,.074,z+.122,WHITE)

func _eaves(x:float,w:float,y0:float,h:float,z:float,ridge:float):
 var span_x=w*.5
 # Dipped eaves, a carved roof, a curving broken pediment or a sharply
 # creased A-frame. j=0 is the outside edge and j=4 is the ridge.
 var shapes=[
  [],
  [[0.,.12],[.16,.128],[.36,.303],[.68,.77],[1.,1.]],
  [[0.,0.],[.17,.074],[.44,.302],[.51,.434],[1.,1.]],
  [[0.,.209],[.18,.138],[.45,.31],[.63,.625],[1.,1.]],
  [[0.,.043],[.29,.241],[.44,.362],[.69,.727],[1.,1.]]]
 var top=[]
 for side in [-1.,1.]:
  var outer=x+side*span_x
  var tip=x+ridge*w
  var s=shapes[style]
  var eaves=[]
  var bottom=[]
  for j in s.size():
   var dx=lerpf(outer,tip,s[j][0])
   var dy=y0+h*s[j][1]
   var end=Vector2(dx,dy)
   eaves.append(end)
   bottom.append(end+Vector2(-side*.115,-.24))
  var corner=Vector2(x+ridge*w,y0-.04)
  for j in 4:
   var a=eaves[j]
   var b=eaves[j+1]
   var p0=bottom[j]
   var p1=bottom[j+1]
   var roof=SHADE if side>0 else BLUE
   if style==4 and j in [0,2]:roof=TEAL if side<0 else BLUE
   if style==3:roof=[BLUE,TEAL,BLUE,SHADE][j] if side<0 else [SHADE,BLUE,SHADE,INK][j]
   cut([p0,p1,corner],z+.014,roof,0.,INK,true)
   cut([a,b,p1,p0],z+.047,INK,.068,INK,true)
   mark(a.x,a.y,b.x,b.y,.172,z+.064,GOLD if style!=4 else WHITE)
   mark(a.x,a.y+.052,b.x,b.y+.052,.058,z+.079,WHITE if side<0 or winter else WALL)
   mark(p0.x,p0.y,p1.x,p1.y,.066,z+.09,DEEP)
   if style==2:
    var d=(p0+p1)*.5
    mark(d.x,d.y,d.x-side*.082,d.y-.21,.071,z+.097,PALE,.012)
   if style==3:
    mark(a.x-.121*side,a.y-.085,b.x-.121*side,b.y-.085,.076,z+.098,FLAME,.024)
   if style==4:
    var c=corner.lerp(p0,.92)
    var high=(c+p1)*.5
    fold([p0,p1,corner],z+.016,high.x,high.y-.129,.157,[TEAL if side<0 else SHADE,BLUE,SKY if side<0 else TEAL])
   # Narrow fascia, curled metal ends and round copper rivets.
   if j==0:
    dot(a.x,a.y,.135,z+.09,BROWN)
    dot(a.x,a.y,.087,z+.112,SUN)
   if j==2:dot(a.x,a.y,.046,z+.1,WHITE)
   if side<0:
    top.push_back(a)
   else:
    top.push_back(eaves[4-j])
 top.push_back(Vector2(x+span_x,y0+h*shapes[style][0][1]))
 var body=top.duplicate()
 body.append(Vector2(x+span_x-.22,y0-.185))
 body.append(Vector2(x-span_x+.22,y0-.185))
 cut(body,z,BROWN,.91*thick,SHADE)
 if style!=4:
  # Fish-scale tile laps and hand-cut grooves.
  for side in [-1.,1.]:
   for j in range(1,4):
    var base_y=y0+h*(.126+j*.136)
    var width=w*(.29-j*.062)
    var cx=x+ridge*w*(j*.225)
    for i in 4:
     var dx=cx+side*(i+.42)*width/4.
     if style==2:
      mark(dx,base_y,dx-side*.118,base_y+.166,.036,z+.032,SKY,.008)
     else:
      mark(dx-.08,base_y+.04,dx,base_y,.037,z+.032,SKY,.017)
      mark(dx,base_y,dx+.087,base_y+.041,.025,z+.032,TEAL if style==3 else SKY,.012)
 rect(x,y0-.024,w-.43,.165,z+.068,INK)
 rect(x,y0+.028,w-.46,.067,z+.071,GOLD)
 if winter:
  for j in range(1,top.size()):
   var a=top[j-1]
   var b=top[j]
   mark(a.x,a.y+.102,b.x,b.y+.102,.114,z+.11,WHITE)

var flue=Vector3.ZERO

func cottage():
 begin(5.25,[-.15,-.29,.13,.38,0.][style])
 var ridge=[0.,-.11,0.,.09,-.06][style]
 # A little lean-to with its own tiled roof and a different vanishing axis.
 var twin=style in [1,3,4]
 var stack=1.38 if twin else 1.68
 chimney(stack,3.81,-.44,.44)
 flue=at(Vector2(stack,4.383),-.561)
 if style==3:chimney(1.84,3.53,-.48,.33)
 p([-2.48,-.18,2.47,-.18,2.53,2.52,-2.62,2.52],.34,PALE,1.68,WOOD)
 rect(0,.215,5.16,.55,.42,WOOD,.33,BROWN)
 rect(0,.5,5.08,.082,.453,WALL)
 for x in [-2.441,-1.488,-.543,.568,1.48,2.405]:
  mark(x,.364,x+.051,2.59,.157,.44,BROWN)
  mark(x-.035,.32,x+.029,2.46,.036,.454,GOLD)
 for side in [-1.,1.]:
  mark(.65*side,1.852,1.286*side,2.41,.141,.43,WOOD)
  mark(2.366*side,1.87,1.931*side,2.4,.146,.43,WOOD)
  strokes(side*1.116,.55,.52,.3,.432,WALL,5)
  window(side*1.047,.94,.661,1.092,.482,BLUE)
  flower_box(side*1.051,.831,.839,.63)
 rect(-.05,2.26,5.16,.16,.489,WOOD,.19,INK)
 var dz=.6
 _eaves(0.,5.82,2.39,2.307,dz,ridge)
 door(0.,.058,.917,1.926,.519)
 _porch()
 if twin:
  _eaves(-1.904,1.88,2.115,1.21,1.02,.039)
  rect(-1.91,1.04,1.28,2.23,.96,WALL,.9,BROWN)
  window(-1.933,.571,.848,1.317,1.123)
  flower_box(-1.94,.498,1.126,1.276)
  cog(-1.887,2.466,.218,1.175,9)
 else:
  window(-2.,.734,.648,1.365,.5)
  flower_box(-2.,.663,.756,.655)
 _conservatory()
 var rose=ridge*3.5
 _gable(rose)
 if style==4:
  var first=points.size()
  dot(rose,3.107,.502,.817,SHADE,22)
  inlay(first,.087)
  oval(rose,3.107,.494,.494,.888,BROWN,22,.223,INK)
 fan(rose,3.107,.453,.897)
 for side in [-1.,1.]:
  var tx=rose+side*.599
  mark(tx,3.08,tx+side*.392,3.124,.051,.932,GOLD,.012)
  glint(tx,3.093,.126,.936,SUN)
 flag(5.82*ridge,4.617,.618,.84)

func _gable(rose):
 # The round window sits in a different relief in each panel.
 match style:
  1:
   # A pair of little swallows, no stroke around the wing tips.
   for pair in [[.79,3.409,.23],[-.114,3.917,.168]]:
    var x=rose+pair[0]
    var y=pair[1]
    var r=pair[2]
    mark(x,y,x-r,y+r*.49,r*.305,.843,PALE,.0)
    mark(x,y,x+r*1.09,y+r*.723,r*.341,.843,WHITE,.0)
  2:
   # Sunburst cut in the carved lintel with a widening gouge.
   for i in range(1,16):
    var a=PI*i/16.
    var d=Vector2.from_angle(a)
    var r=.74+(.223 if i%2==0 else .048)+.158*d.y
    var c=Vector2(rose,3.107)
    var near=c+d*.472
    var far=c+d*r
    mark(near.x,near.y,far.x,far.y,.076,.886,WALL if i%2 else RED,.007)
   for side in [-1.,1.]:
    for j in 6:
     var x=side*(1.27+.123*j)
     mark(x,2.613,x+.193*side,3.115-.081*j,.034,.861,SKY,.0)
  3:
   # Spinning sunflower petals tucked behind the glass.
   for j in 15:
    var angle=j*TAU/15.
    var c=Vector2(rose,3.107)
    var leaf=[c+Vector2.from_angle(angle-.16)*.462,c+Vector2.from_angle(angle-.07)*.679,
     c+Vector2.from_angle(angle+.13)*(.813+.093*sin(j*2.27)),c+Vector2.from_angle(angle+.121)*.542]
    cut(leaf,.854,GOLD if j%2 else FLAME,.036,DEEP,true)
    mark(leaf[3].x,leaf[3].y,leaf[2].x,leaf[2].y,.067,.866,SUN,.009)
  4:
   for j in range(-1,2):
    var x=rose+j*.312
    var h=4.082-absf(j)*.201
    var r=.084 if j else .128
    fold([Vector2(x-r,h),Vector2(x,h-r*1.58),Vector2(x+r,h),Vector2(x,h+r*1.58)],.813,x,h,.122,[WHITE,WALL,SUN,GOLD])

func _porch():
 var arch_top=[2.847,2.85,2.765,2.642,2.756][style]
 var first=points.size()
 p([-.89,1.882,-.693,2.12,.009,arch_top,.871,1.953,.91,1.882],.773,INK)
 inlay(first,.177*thick)
 p([-.993,1.847,-.762,2.149,.009,arch_top,.93,1.988,.978,1.863],1.067,DEEP,.53,INK)
 p([-.917,1.962,-.743,2.155,.012,arch_top-.068,.915,1.997],1.089,RED)
 stroke([-.943,1.979,.012,arch_top,.966,1.97],.084,1.12,SUN)
 stroke([-.801,1.971,.021,arch_top-.127,.806,1.997],.036,1.13,PALE)
 rect(0,1.922,1.976,.094,1.097,WOOD)
 for x in [-.719,.718]:
  rect(x,.911,.113,1.926,1.014,BROWN,.153,INK)
  rect(x-.032,.948,.041,1.791,1.043,GOLD)
  rect(x,.211,.21,.322,1.063,RED)
  rect(x,.396,.235,.065,1.079,WHITE)
 glint(0,2.269,.163,1.14,WHITE)
 for j in range(-3,4):
  dot(j*.244,1.93,.027,1.123,PALE,7)

func _conservatory():
 var cx=2.037
 var r=.862
 var z=.986
 rect(cx,.737,r*1.73,1.586,z,BLUE,.94,BROWN)
 rect(cx,.286,r*1.87,.268,z+.042,TEAL)
 rect(cx,.161,r*1.935,.135,z+.087,BROWN)
 var q=[Vector2(cx-r,1.652),Vector2(cx+r,1.652)]
 var count=6 if style==4 else 10
 for j in range(1,count):
  var a=j*PI/count
  q.append(Vector2(cx+cos(a)*r,1.655+sin(a)*.93))
 cut(q,z+.009,GOLD,.451,BROWN,true)
 for j in range(count):
  var a=q[1+j]
  var b=q[(2+j)%q.size()]
  var c=Vector2(cx,1.652)
  cut([a,b,c],z+.027,[SKY,TEAL,BLUE,SKY,BLUE][j%5],0.,INK,true)
  if j>0:mark(a.x,a.y,c.x,c.y,.039,z+.032,SUN)
 for j in [-1.,0.,1.]:
  var x=cx+j*.439
  rect(x,.964,.372,1.065,z+.086,SKY)
  rect(x,.961,.27,.96,z+.097,LIGHT)
  mark(x-.121,1.412,x+.099,.934,.072,z+.108,WHITE,.006)
  rect(x,1.104,.37,.051,z+.117,TEAL)
 rect(cx,.451,1.614,.068,z+.121,GOLD)
 rect(cx,1.635,1.826,.123,z+.14,WOOD)
 rect(cx,1.684,1.849,.046,z+.149,SUN)
 dot(cx,2.62,.134,z+.035,GOLD)
 glint(cx,2.657,.169,z+.047,WHITE)

func market():
 begin(3.36,[-.1,-.203,.04,.215,-.086][style])
 # Shadowed stall and the folded cloth seen over the counter.
 rect(0.,.977,3.57,2.041,.372,TEAL,1.24,BROWN)
 rect(0.,1.317,3.293,1.356,.396,INK)
 for side in [-1.,1.]:
  var x=side*1.671
  rect(x,1.009,.168,2.098,.529,BROWN,.297)
  rect(x-.04,.962,.052,2.048,.541,GOLD)
  dot(x,2.026,.126,.45,SUN)
 for j in range(-3,4):
  var x=.394*j
  rect(x,1.269,.25,.47,.422,[TEAL,DEEP,BLUE][posmod(j,3)])
  rect(x,1.525,.293,.093,.448,WOOD)
  rect(x,1.311,.157,.148,.451,PALE)
 rect(0,1.006,3.36,.088,.46,WOOD)
 rect(0,.437,3.661,.814,.916,WOOD,.649,BROWN)
 for i in 11:
  var x=(i-5)*.325
  rect(x,.442,.289,.706,.933,WALL if i%2 else WOOD)
  mark(x-.12,.125,x-.12,.742,.037,.941,PALE,.008)
 rect(0,.116,3.797,.138,.99,DEEP,.66,BROWN)
 rect(0,.756,3.824,.128,1.017,GOLD,.634,BROWN)
 rect(0,.826,3.806,.052,1.037,WHITE)
 for k in range(-1,2):
  var cx=k*1.075
  var tones=[[RED,PINK,FLAME],[TEAL,LEAF,SUN],[GOLD,FLAME,SUN]][k+1]
  rect(cx,.948,1.003,.23,.994,BROWN)
  for j in 7:
   var x=cx+((j-3)*.128 if j<4 else (j-5)*.233)
   var y=.976+(.134 if j>3 else 0.)+.04*sin(x*21.)
   mark(x,y,x-.067,y+.211,.124,.849,LEAF,.008)
   dot(x,y,.141,.86+.009*j,tones[j%3],8)
   dot(x-.037,y+.062,.035,.866+.009*j,WHITE,6)
  rect(cx,.972,1.02,.057,1.005,PALE)
 var count=[0,9,7,9,7][style]
 if style==2:
  # Shop sign with two dovetailed uprights and punched corner rivets.
  for side in [-1.,1.]:
   rect(side*1.118,3.092,.131,.886,-.576,DEEP,.194,INK)
   dot(side*1.112,3.498,.097,-.515,GOLD)
  p([-1.398,3.117,-1.536,3.502,-.653,3.457,.0,3.734,.656,3.457,1.543,3.502,1.392,3.117],-.461,INK,.16,BROWN)
  for side in [-1.,1.]:
   mark(side*.379,3.341,side*1.386,3.397,.071,-.423,RED,.034)
   for j in 4:
    var x=side*(.57+.181*j)
    mark(x,3.266,x+side*.063,3.356,.047,-.416,PALE,.028)
  glint(.0,3.404,.215,-.391,SUN)
 for i in count:
  var u=float(i)/count-.5
  var width=1./count
  var x1=u*4.323
  var x2=(u+width)*4.323
  var top=2.956 if style==1 else 3.043
  var y1=top+_canopy(u)
  var y2=top+_canopy(u+width)
  var ya=_hem(u)
  var yb=_hem(u+width)
  var y0=(ya+yb)*.5
  var r=(x2-x1)*.5
  var dark=RED if i%2==0 else PALE
  var light=FLAME if i%2==0 else WHITE
  var low=DEEP if i%2==0 else WALL
  var back_a=at(Vector2(x1*.825,y1),-.64)
  var back_b=at(Vector2(x2*.825,y2),-.64)
  var middle_a=at(Vector2(x1*.887,y1-.115),.074)
  var middle_b=at(Vector2(x2*.887,y2-.115),.074)
  var outer_a=at(Vector2(x1,ya),1.031)
  var outer_b=at(Vector2(x2,yb),1.031)
  color(light)
  panel(back_a,back_b,middle_b,middle_a,Vector3.UP)
  color(dark)
  tri(middle_a,middle_b,outer_b,Vector3(0,.67,.75))
  color(light if style==4 else dark)
  tri(middle_a,outer_b,outer_a,Vector3(0,.67,.75))
  var q=[Vector2(x1,ya+.037),Vector2(x1,ya-.109)]
  if style==4 or style==2:
   q.append(Vector2(x1+r,y0-(.307 if style==2 else .392)))
  else:
   for j in range(1,7):
    var phase=PI*j/7.
    q.append(Vector2(x1+r-cos(phase)*r,lerpf(ya,yb,(1.-cos(phase))*.5)-.109-sin(phase)*.204))
  q.append(Vector2(x2,yb-.109))
  q.append(Vector2(x2,yb+.037))
  cut(q,1.051,low,.104,INK,true)
  mark(x1,ya+.01,x2,yb+.01,.064,1.079,SUN)
  dot(x1+r,y0-.177,.059,1.087,WHITE,8)
 for side in [-1.,1.]:
  var x=side*1.684
  rect(x,1.298,.056,.576,1.065,BROWN)
  oval(x,1.234,.136,.206,1.087,RED,9)
  oval(x,1.241,.081,.172,1.094,LIGHT,9)
  rect(x,1.029,.177,.087,1.097,GOLD)
 # Brass shop sign carries a rising sun, echoed by the first price label.
 rect(0.,2.41,1.118,.39,1.116,DEEP,.446,BROWN)
 cog(0.,2.384,.402,1.2,10)
 glint(0.,2.38,.154,1.239,WHITE)
 fan(0.,.413,.266,1.119)
 flag(-1.431,2.779,-.37,.794)

func _hem(t:float)->float:
 return 1.768+.078*cos(t*TAU)+(.058*sin(TAU*t) if style==3 else 0.)

func _canopy(t:float)->float:
 match style:
  1:return .134*cos(13.*t)-.206*absf(t)
  2:return -.129*absf(t)
  3:return .381*sin(6.283*t+.336)+.175*cos(9.*t)
  _:return -.852*absf(t)

func _balcony(y,w,z):
 var h=.408
 var count=ceili(4.*w)
 var first=points.size()
 rect(0.,y,w*.67,.272,.51,INK)
 inlay(first,.16*thick)
 rect(0.,y,w,.169,z,GOLD,.584,INK)
 rect(0.,y-.115,w-.142,.11,z-.026,WOOD,.232,INK)
 for j in count:
  var x=w*(float(j)/(count-1)-.5)
  rect(x,y+h*.5,.06,h,z+.02,BROWN)
  if j%2==0:
   mark(x,y+.067,x+w/(count-1),y+h*.95,.036,z+.024,RED)
   dot(x,y+h,.043,z+.088,SUN,7)
 rect(0.,y+h,w+.117,.103,z+.063,DEEP,.115,BROWN)
 rect(0.,y+h+.045,w+.149,.055,z+.076,FLAME)
 for s in [-1.,1.]:
  mark(s*w*.468,y-.103,s*w*.257,y-.593,.151,z-.119,BROWN)
  mark(s*w*.463,y-.104,s*w*.263,y-.493,.047,z-.116,WALL)

func _cap(y,w,h,z,teal:bool):
 var profile=[
  [],
  [[1.,0.],[.76,.153],[.599,.485],[.219,.801],[0.,1.]],
  [[1.,0.],[.644,.076],[.711,.442],[.336,.729],[0.,1.]],
  [[1.,0.],[.685,.28],[.561,.63],[.326,.747],[0.,1.]],
  [[1.,0.],[.672,.316],[.859,.383],[.435,.73],[0.,1.]]][style]
 var a=SKY if teal else FLAME
 var b=DEEP if not teal else SHADE
 var c=RED if not teal else BLUE
 for j in 4:
  var lo=profile[j]
  var hi=profile[j+1]
  var r=lo[0]*w*.5
  var r2=hi[0]*w*.5
  var y0=y+h*lo[1]
  var y1=y+h*hi[1]
  var a0=Vector2(-r,y0)
  var b0=Vector2(r,y0)
  var a1=Vector2(-r2,y1)
  var b1=Vector2(r2,y1)
  cut([a0,b0,b1,a1],z,INK,.89*thick,SHADE,true)
  for i in 6:
   var x=-1.+i/3.
   var q1=Vector2(x*r,y0)
   var q2=Vector2((x+1./3.)*r,y0)
   var q3=Vector2((x+1./3.)*r2,y1)
   var q4=Vector2(x*r2,y1)
   var t=[c,a,c,c,b,b][i]
   cut([q1,q2,q3,q4],z+.017,t,0.,INK,true)
   if style==4:
    var center=(q1+q3)*.5
    fold([q1,q2,q3,q4],z+.022,center.x,center.y,.08,[a if i<3 else c,t,c,b])
   elif style==2:
    mark(q1.x,y0,q4.x,y1,.067,z+.047,INK,.024)
   elif style==1 or style==3:
    mark(q1.x,y0,q4.x,y1,.063,z+.038,WALL if i<3 else WOOD,.012)
    if r>.45:strokes((q1.x+q2.x)*.5,y0,r*.14,y1-y0,z+.027,PALE if i<2 else b,3,-.4*x)
  if style==4 or j==0 or winter:
   rect(0,y0,r*2.+.07,.097,z+.115,INK)
   rect(0,y0+.043,r*2.+.09,.043,z+.125,WHITE if winter or style==4 else GOLD)
 mark(0.,y+h,0.,y+h+.329,.071,z,INK)
 dot(0,y+h+.304,.095,z+.033,GOLD)

func mill():
 begin(6.852,[0.,.34,.034,-.273,.107][style])
 var neck=[0.,1.065,1.23,.973,1.167][style]
 var y0=4.886
 p([-1.701,-.179,1.715,-.179,neck,y0,-neck,y0],.324,PALE,1.534,WOOD)
 p([.904,-.161,1.715,-.161,neck,y0,.644,y0],.353,WALL)
 for side in [-1.,1.]:
  mark(1.657*side,0.,(neck-.062)*side,y0,.149,.371,BROWN)
  mark(1.574*side,0.,(neck-.111)*side,y0,.053,.383,GOLD)
  mark(.476*side,2.188,1.202*side,3.032,.16,.376,WOOD)
  mark(.619*side,3.03,1.199*side,2.235,.095,.379,WOOD)
  window(side*.876,.843,.483,.817,.411)
  window(side*.773,3.291,.46,.835,.422,RED)
 for j in 6:
  strokes(-1.2+j*.397,.212+(j%2)*.163,.28,.407,.362,WALL,5)
 rect(0,.084,3.685,.248,.41,DEEP,.247,BROWN)
 rect(0,2.188,3.034,.117,.443,BROWN)
 rect(0,4.414,2.587,.198,.432,BLUE)
 rect(0,4.522,2.777,.089,.462,GOLD)
 _balcony(1.854,3.726,.891)
 door(-.069,.042,.798,1.563,.581)
 _cap(4.765,3.293,1.669,.515,false)
 flag(.028,6.456,.144,.682)
 socket=warp(Vector2(-.018,4.558))
 wheel=warp(Vector2(1.687,1.074))
 _spar(-1.699,1.966,1.026)

func _spar(x,y,z):
 rect(x,y+.284,.083,.849,z,WOOD)
 dot(x,y+.685,.098,z+.014,GOLD)
 rect(x,y+.423,.231,.309,z+.021,LIGHT)
 rect(x,y+.298,.28,.081,z+.034,BROWN)
 rect(x,y+.576,.28,.06,z+.038,RED)

func sails():
 begin()
 var blades=[0,4,4,5,4][style]
 for i in blades:
  orient(Vector2.ZERO,i*TAU/blades)
  var length=2.682 if style!=2 else 2.814
  mark(.13,0.,length,.0,.164,0.,INK,.116)
  mark(.13,.005,length,.0,.083,.01,GOLD,.046)
  match style:
   1:
    # A bent birch stave and a slack belly of canvas.
    p([.547,.012,2.646,.0,2.51,.735,2.206,.691,1.742,.529,1.251,.471,.84,.217],.016,WHITE,.044,DEEP)
    stroke([.566,.012,1.034,.334,1.732,.551,2.52,.742,2.648,0.],.061,.027,RED)
    for j in 6:
     var x=.848+.303*j
     mark(x,-.024,x-.095,(x-.44)*.362,.041,.032,WALL,.019)
    p([1.879,.024,2.186,.027,2.098,.604,1.795,.526],.052,RED)
   2:
    p([.541,-.013,2.752,-.071,2.966,.752,.928,.347],.027,INK,.095,BROWN)
    p([.685,.028,2.742,.028,2.851,.643,.976,.308],.038,PALE)
    for j in 7:
     var x=.938+.241*j
     mark(x,.013,x+.103,.242*x,.072,.051,RED if j<5 else INK,.042)
    mark(1.04,.204,2.862,.366,.065,.052,INK,.039)
    mark(.968,-.04,2.837,-.09,.092,.061,WALL)
   3:
    p([.413,0.,1.24,-.083,1.812,-.134,2.584,-.238,2.778,.51,2.448,.768,1.918,.789,1.454,.542,.902,.169],.021,FLAME,.084,DEEP)
    p([.522,.037,1.272,.036,2.082,-.046,2.507,-.148,2.689,.476,2.426,.652,1.939,.707,1.386,.403],.038,SUN)
    for j in 4:
     var y=.095+j*.125
     mark(.911+.22*j,.213*j,1.84,y,.05,.044,DEEP if not j else WHITE,.096)
     mark(1.84,y,2.654-.064*j,y-.058,.098,.056,WHITE,.023)
    mark(1.757,-.027,2.375,.68,.178,.068,RED,.059)
   4:
    # Two triangles fold toward different normals. Their shared crease
    # remains visible at every angle of the rotor.
    var q=[Vector2(.203,0.),Vector2(2.272,-.374),Vector2(2.771,.624),Vector2(1.628,.886)]
    cut(q,.024,DEEP,.123,BROWN,true)
    fold(q,.041,1.815,.117,.199,[RED,WHITE,FLAME,PALE])
    mark(2.266,-.373,2.774,.626,.064,.047,SUN)
  dot(.357,0.,.085,.089,GOLD,9)
 orient(Vector2.ZERO,0.)
 oval(0.,0.,.428,.428,.182,INK,23,.18,BROWN)
 cog(0.,0.,.426,.208,12)
 glint(0.,0.,.164,.241,WHITE)

func wheelwork():
 begin()
 var rad=1.013
 oval(0.,0.,rad,rad,.017,BROWN,24,.48,INK)
 dot(0.,0.,rad*.919,.033,TEAL,24)
 dot(0.,0.,rad*.824,.044,INK,24)
 for i in 12:
  orient(Vector2.ZERO,i*TAU/12.)
  rect(.465,.0,.891,.079,.053,WALL)
  rect(.99,.0,.181,.274,.107,WOOD,.601,BROWN)
  rect(1.061,.0,.044,.252,.122,GOLD)
  dot(.948,0.,.037,.136,SUN,7)
 orient(Vector2.ZERO,0.)
 cog(0.,0.,.362,.172,10)

func tower():
 begin(8.,[0.,-.21,0.,.313,0.][style])
 # Arched sorting room and starsmith's translucent observatory.
 p([-1.486,-.182,1.472,-.182,1.227,5.66,-1.243,5.66],.301,BLUE,1.397,INK)
 for sign_ in [-1.,1.]:
  var x=sign_*1.324
  mark(x,.022,x*.81,5.63,.242,.39,INK)
  mark(x,.18,x*.81,5.65,.087,.421,GOLD)
  for i in range(5):
   rect(x*(.983-.02*i),.26+.767*i,.303,.11,.432,PALE)
 rect(0.,.166,3.13,.367,.46,INK,.436,SHADE)
 rect(0.,.343,3.173,.077,.482,GOLD)
 door(.0,.08,1.044,1.815,.618)
 window(-.979,.779,.427,.813,.448,WOOD)
 window(.981,.779,.427,.813,.448,WOOD)
 _balcony(2.149,3.406,.896)
 for i in range(-1,2):
  window(i*.681,2.758,.517,.966,.382,TEAL)
 _balcony(3.923,3.208,.859)
 _cap(5.846,3.55,1.619,.54,true)
 var y=5.034
 var r=1.145
 var first=points.size()
 dot(0.,y,r,.637,INK,32)
 inlay(first,.163*thick)
 oval(0.,y,r,r,.83,INK,36,.413,BROWN)
 dot(0.,y,1.037,.87,GOLD,32)
 dot(0.,y,.952,.891,DEEP,32)
 dot(0.,y,.91,.91,PALE,32)
 dot(0.,y,.76,.927,LIGHT,32)
 for j in 24:
  var angle=j*TAU/24.
  var dx=cos(angle)
  var dy=sin(angle)
  var length=.64 if j%3==0 else .716
  mark(dx*length,y+dy*length,dx*.868,y+dy*.868,.085 if j%3==0 else .042,.949,INK)
 dot(0.,y,.599,.953,BLUE,24)
 for j in 8:
  var a=j*TAU/8.
  glint(.452*cos(a),y+.452*sin(a),.051,.967,WHITE)
 for x in [-1.261,1.266]:
  _spar(x,4.162,.987)
 glint(0.,7.875,.303,.648,LIGHT)
 socket=warp(Vector2(0.,y))

func hand(hour:bool):
 begin()
 var h=.56 if hour else .8
 p([-.086,-.166,.086,-.166,.051,h*.671,.112,h*.704,.0,h,-.112,h*.704,-.051,h*.671],.013,WHITE if not hour else SUN,.045,DEEP)
 dot(0.,0.,.115,.031,DEEP)
 dot(0.,0.,.063,.041,WHITE)

func merit(stage:int):
 begin()
 for i in range(-stage+1,stage,2):
  var x=i*.147
  p([x-.139,.08,x-.114,-.262,x,-.157,x+.113,-.262,x+.139,.08],.013,RED)
  dot(x,0.,.157,.026,BROWN)
  dot(x,0.,.112,.035,GOLD)
  glint(x,.01,.075,.046,LIGHT)

func _deck(x:float,z:float,w:float,d:float,y:float,tint):
 color(tint)
 var first=Vector3(x-w*.5,y,z-d*.5)
 var other=Vector3(x+w*.5,y,z+d*.5)
 panel(first,first+Vector3.RIGHT*w,other,other-Vector3.RIGHT*w,Vector3.UP)

func bridge():
 begin()
 # A low physical bridge, with the original walkable six-tile span.
 _deck(.0,.0,6.39,2.56,.013,BROWN)
 var count=16 if style!=2 else 12
 var width=6.32/count
 for j in count:
  var x=(j-(count-1)*.5)*width
  _deck(x,.0,width-.022,2.402,.037+sin(PI*j/count)*.012,WALL if j%2 else WOOD)
  _deck(x-width*.414,.0,.027,2.344,.051,PALE)
  if style!=4:
   _deck(x-.034,.415*sin(1.76*j),.021,1.02+.34*sin(j),.053,BROWN if j%2 else WALL)
   _deck(x-.053,.491*cos(1.76*j),.027,.586,.055,PALE if j%2 else WOOD)
 for side in [-1.,1.]:
  var z=1.21*side
  var paint=TEAL if style==1 or style==4 else RED
  rect(0.,-.103,6.44,.323,z,BROWN,.156,INK)
  rect(0.,.021,6.45,.091,z+.063,paint,.147,BROWN)
  var prev=Vector2.ZERO
  for i in 17:
   var x=(i-8)*.376
   var h=.377+.231*cos(x*.514)
   if style==3:h+=.066*sin(1.9*x)
   elif style==2:h=.595-.068*absf(x)
   var a=Vector2(x,h)
   rect(x,h*.5,.064,h,z,BROWN,.086,INK)
   if i:
    mark(prev.x,prev.y,x,h,.179,z+.032,BROWN)
    mark(prev.x,prev.y+.028,x,h+.028,.112,z+.059,paint)
    mark(prev.x,prev.y+.086,x,h+.086,.045,z+.083,SUN)
    if style==4:
     fold([prev,a,(prev+a)*.5-Vector2(0,.185)],z+.091,x-.184,h-.084,.068,[WALL,FLAME,GOLD])
    else:mark(prev.x,.102,x,h-.053,.057,z+.011,GOLD)
   prev=a
  for x in [-2.942,-1.49,1.49,2.942]:
   rect(x,.173,.213,1.084,z+.116,INK,.231,BROWN)
   rect(x-.032,.433,.116,.716,z+.154,paint)
   rect(x,.78,.312,.095,z+.176,GOLD,.31,BROWN)
   dot(x,.893,.11,z+.158,LIGHT,9)
  if side>0:fan(0.,.284,.382,z+.207)
 for x in [-2.906,2.906]:
  for side in [-1.,1.]:
   _spar(x,.746,1.264*side)
