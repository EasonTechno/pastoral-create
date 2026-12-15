"""Draw the orchard stencils from paths; no input images. Python 3 + Pillow.

X follows the bough, Y descends from the crown. Each species gets twin
variants. Three independent paper masters are stacked by src/canopy.gd.
Run this before importing in Godot to rebuild the tree, crop and shadow atlases.
"""
from pathlib import Path
from math import sin,cos,hypot,pi,tau,atan2,sqrt
from random import Random
from functools import lru_cache
from PIL import Image,ImageDraw,ImageChops,ImageFilter
dest=Path(__file__).resolve().parents[1]/'godot/assets'
R=Random()
S=3
u=R.uniform
def between(a,b,t):return (a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t)
def add(a,b,t=1):return (a[0]+b[0]*t,a[1]+b[1]*t)
def ellipse(x,y,w,h,a=0,n=27):
 return [(x+w*cos(t)*cos(a)-h*sin(t)*sin(a),y+w*cos(t)*sin(a)+h*sin(t)*cos(a)) for t in [tau*i/n for i in range(n)]]
@lru_cache(None)
def c(s):return tuple(bytes.fromhex(s)) if type(s)==str else s
def mix(a,b,t):return tuple(round(x+(y-x)*min(1,max(0,t))) for x,y in zip(c(a),c(b)))
def poly(points,col,stroke=None,sw=1):
 v=[(round(x*S),round(y*S)) for x,y in points]
 pen.polygon(v,c(col))
 if stroke:pen.line(v+v[:1],c(stroke),width=round(sw*S),joint='curve')
def line(points,col,sw=1):
 pen.line([(round(x*S),round(y*S)) for x,y in points],c(col),width=max(1,round(sw*S)),joint='curve')
def dot(x,y,r,col):pen.ellipse(((x-r)*S,(y-r)*S,(x+r)*S,(y+r)*S),c(col))
def plate(n):
 global pen
 pen=pens[n]
def curve(a,m,b,n=9):
 return [between(between(a,m,i/n),between(m,b,i/n),i/n) for i in range(n+1)]
def stroke(a,m,b,w,col,fat=.28):
 # curved tapered mark, generating both broad filbert tips and knife marks
 v=curve(a,m,b,8)
 half=[]
 for i,q in enumerate(v):
  x,y=v[min(8,i+1)]
  s,t=v[max(i-1,0)]
  k=(.5*w)*((1-fat)*sin(pi*i/8)+fat)/max(.01,hypot(x-s,y-t))
  half.append((k*(t-y),k*(x-s)))
 poly([add(q,h) for q,h in zip(v,half)]+[add(q,h,-1) for q,h in zip(v,half)][::-1],col)
def leaf(x,y,a,w,h,col,shine=None,fold=.35):
 p=(x-w*.5*cos(a),y-w*.5*sin(a))
 q=(x+w*.5*cos(a),y+w*.5*sin(a))
 shift=(-sin(a)*h,cos(a)*h)
 m=(x,y)
 blade=curve(p,add(m,shift,-.87),q)
 over=curve(q,add(m,shift,1.06),p)
 poly(blade+over,col)
 if shine:poly(blade+[between(m,p,fold)],shine)
def bloom(x,y,r,n,col,heart):
 for i in range(n):
  a=tau*i/n+.4
  poly(ellipse(x+.56*r*cos(a),y+.56*r*sin(a),r*.59,r*.38,a,9),col)
 dot(x,y,r*.26,heart)
def scallop(x,y,w,h,n,amount=.12,kink=.0):
 pts=[]
 for i in range(n*7):
  a=tau*i/(n*7)
  z=1+amount*(abs(sin(n*a*.5))**.72-.57)+kink*sin(3*a+.6)
  pts.append((x+cos(a)*z*w,y+sin(a)*z*h))
 return pts
def drift(x,y,w,h,ripple=.07):
 phase=u(0,tau)
 pts=[]
 for i in range(65):
  a=tau*i/65
  t=1+ripple*(u(-.74,.74)+sin(4*a+phase)+.57*sin(7*a+phase)+.56*cos(11*a))
  pts.append((x+cos(a)*w*t,y+sin(a)*h*t))
 return pts
def stars(x,y,r,ink):
 v=[]
 for i in range(8):
  t=tau*i/8
  s=r if not i%2 else r*.29
  v.append((x+cos(t)*s*.77,y+sin(t)*s))
 poly(v,ink)
cream='fff2ba'
gold='eca23e'
scarlet='cc4729'
# Deepest notch through to sunlight; each medium has its own pigments.
dyes=[
 ['0f4256 17565b 27806c 70a860 a5c767 cbdf74 fff7c5','18325c 1f576c 288e88 5db6a0 8fc7aa bfd89d fee7a8',
  '723145 9c5129 d77f29 f29e33 f2c544 f4e56b fff4bd','553d64 974568 c75967 ed8c8b f6b6ac f9d8c2 fff4ed'],
 ['102339 123139 195351 2f7660 72a05e c2c265 fce1a5','101d32 112434 183942 18605a 347a75 7da77f f5d89f',
  '172134 542936 ab4e28 e79233 f4b73b fad073 f6dfaa','151e30 4e2833 b7352c db4a30 f57846 f8a264 ffe1a6'],
 ['19265c 123259 13746a 549844 a6b943 dccc37 fbf79c','152052 1a3473 1d537a 177670 418c70 9cbd63 e4d665',
  '472058 9a393a cb6322 f6a820 f8cb30 fee650 fff3ae','4c245e 98335f de3f4b ff7246 f89b7c ffcaae fff6e8'],
 ['163449 1c4f51 247a60 429d69 86c351 b8d366 f3eea6','102938 153b44 175956 218174 48a687 75c4a1 e1ebad',
  '713837 9e4735 ca5c29 ef8a32 f8b33c f6d563 ffeeb3','512b45 8d3551 be4659 ee6e60 fb9082 ffb99d ffe5d5']]
def bark(coords,width,branch=0):
 base=['4b4a49','192534','24204b','522e36'][style]
 face=['a67352','9e522d','ac4c31','9f5236'][style]
 gleam=['dfa965','f7cd74','ffc34a','edb66f'][style]
 a,m,b=coords
 v=curve(a,m,b)
 left=[]; right=[]
 for j,o in enumerate(v):
  d=width*((1-j/9)**.92+.087)*(1+.21*sin(j*1.2))
  if j==0:d*=1.75
  left.append(add(o,(-d,-.12*d)))
  right.append(add(o,(d,.12*d)))
 poly(left+right[::-1],base)
 if width>2.2:
  poly(left[:-2]+v[:-2][::-1],face)
  for f in range(4 if style in [1,2] else 1):
   vs=[between(l,q,.07+.21*f) for l,q in zip(left,v)]
   line(vs[1:6+f],gleam if f%2==0 else base,width*.094)
 if branch and style!=3:
  p=between(a,m,.85)
  z=-1 if b[0]<a[0] else 1
  stroke(p,add(p,(z*width*6,-6)),add(p,(z*width*8,-26)),width*.43,base)
def tree_stem(points):
 plate(0)
 off=(16 if variant else -9)
 if style==1:off*=2.08
 if style==2:off*=1.55
 base=(119,281)
 end=(119+off*.46,100)
 mid=(119-off,219)
 trunk=[8,12,12,11][style]
 for x,y,*_ in points:
  a=curve(base,mid,end)[min(8,round((277-y)*.043))]
  bend=(between(a,(x,y),.31)[0]+(x-a[0])*.51,a[1]+.06*(y-a[1]))
  if style==2:bend=(a[0]+.38*(x-a[0]),a[1]+.10*(y-a[1]))
  bark((a,bend,(x,y)),trunk*(.29 if style==0 else .41),1)
 bark((base,mid,end),trunk)
 for i in range(7):
  x=u(-1,1)
  leaf(120+x*23,275-u(1,8),1.5+x,23+u(0,14),u(6,11),P[1],P[R.choice([2,3,4])])
 for x in (-31,-26,25,29):
  bloom(120+x,272+u(-4,5),u(3,5),5,cream,gold)
def wash(x,y,w,h,k):
 # Light and dark washes share the same fibre direction. The edges of
 # the diluted pools are granulated independently from the large stains.
 hue=min(5,max(2,k))
 poly(drift(x,y,w,h,.094),P[hue-2])
 for i in range(39):
  z=u(0,tau)
  r=sqrt(u(0,1))
  a=x+cos(z)*r*w*.92; b=y+sin(z)*r*h*.9
  v=2.2-(b-y)/h*2+.2*(hue-3)+u(-.91,.88)
  v=max(0,min(5.48,v))
  pigment=mix(P[int(v)],P[int(v)+1],v-int(v))
  t=u(.17,.5)
  poly(drift(a,b,w*t,h*t*.9,.15),pigment,mix(pigment,P[0],.17),.8)
 # openings and slim branchwork over the glaze
 for j in [0,1,-1]:
  a,b=(x+w*.06,y+h*.89),(x+w*.61*j,y-h*u(.13,.48))
  s=(x+w*j*.48,y+h*.24)
  stroke(a,s,b,w*.041,mix(P[0],P[1],.3))
  m=between(s,b,.31)
  stroke(m,add(m,(w*.12,-1)),add(m,(w*.22,-h*.26)),1.3,P[1])
 for j in range(95):
  z=u(0,tau)
  r=sqrt(u(.13,1.39))
  a=x+w*r*cos(z); b=y+h*r*sin(z)
  v=round(u(1.7,5.5)-sin(z)*1.45)
  shade=P[max(0,min(6,v))]
  if j%5==1 or j%7==0:
   dot(a,b,u(.47,2.45),shade)
  elif r<.88 or j%3==0:
   leaf(a,b,z+u(-1.21,1.20),u(2,w*.28),u(1.7,5.8),shade)
  if n==3 and j%9==0:bloom(a,b,u(3,7),5,cream,scarlet)
def print_pad(x,y,w,h,k):
 # Fans of gouged contours: cut short as they approach each ridge.
 dark=P[0]; cream=P[-1]
 pal=max(2,min(k,5))
 shape=scallop(x,y,w,h,12,.143,.064)
 poly(shape,P[1],dark,4)
 for i in range(6):
  q=x+(i-2.5)*w*.288
  b=y-h*(.64+.24*cos((i-2.5)/1.71))
  sw=w*u(.23,.36)
  sh=h*u(.41,.59)
  poly(scallop(q,b+sh*.61,sw,sh,7,.132,.022),P[pal],dark,2.55)
  for j in range(4):
   r=.93-.173*j
   arc=[(q+sw*r*cos(t),b+sh*(.64+r*sin(t))) for t in [pi*(1.02+u0*.075+.061*j) for u0 in range(9)]]
   line(arc,cream if not j else P[pal-1],1.7 if not j else 1.2)
 for j in range(9):
  t=j/9.; q=x-w*.87+t*w*1.79
  b=y+.74*h*(1-(2*t-1)**2)**.5
  stroke((q-9,b),(q+1,b-4),(q+w*.106,b-h*.55),3.5,P[2])
 for i in range(18):
  t=i/18; a=x+(t-.5)*1.72*w
  b=y+h*(.063+.139*sin(t*9))
  leaf(a,b,-.91,w*.227,h*.158,P[1] if i%3==1 else P[min(5,pal+1)])
 if n in [2,3]:
  for i in range(5):
   a=x+w*u(-.7,.7); b=y+u(-.55,.66)*h
   bloom(a,b,u(4,8),5,cream,dark)
def oil(x,y,w,h,k):
 # Counter-rotating currents of impasto. Follow a bent ellipse with
 # individual short marks instead of adding noise in screen coordinates.
 phase=u(0,tau)
 poly(drift(x,y,w,h,.057),P[0])
 for j in range(180):
  t=u(0,tau); r=(1-j/190)**.48*u(.85,1)
  ratio=(w/h)
  a=x+cos(t)*w*r; b=y+sin(t)*h*r
  a+=w*.13*sin((b-y)*.058+phase)
  wind=t+1.66+sin(phase+.062*a+.07*b)*.22
  d=u(7,19)*max(.52,w*.011)
  m=u(3.01,7.91)*max(.69,w*.011)
  breath=.81*sin(phase+r*18+t*.48)-1.47*sin(t)-.38*cos(t)
  v=max(.1,min(5.02,(k-1.035)+breath+u(-1.37,1.06)))
  color=mix(P[int(v)],P[int(v)+1],v%1)
  tip=mix(color,P[-1],u(.20,.7))
  sh=mix(color,P[0],u(.24,.67))
  head=(a+sin(wind)*d*.26,b-cos(wind)*d*.26)
  tail=(a-sin(wind)*d*.48,b+cos(wind)*d*.48)
  p=(a-cos(wind)*d,b-sin(wind)*d)
  q=(a+cos(wind)*d,b+sin(wind)*d)
  stroke(p,add(tail,(0,2)),q,m+2.1,sh)
  stroke(p,tail,q,m,color,.29)
  if j%4!=1:stroke(add(p,(0,-.74)),between(head,tail,.65),q,m*.249,tip,.095)
  if j%7==1:stroke(add(p,(0,1)),add(tail,(0,2)),q,m*.111,P[0],.12)
def paper(x,y,w,h,k):
 # Folded construction: the facing flap, its exposed edge and its
 # umbra are separate colours inside each articulated layer.
 lobes=10 if n!=3 else 7
 amount=.14 if n!=3 else .25
 shift=.013 if variant else .031
 for m,d,v,q in [(1,7,0,0),(1,4,1,0),(.99,0,k,0),(.84,2,k-1,0),(.84,-3,min(5,k+1),1)]:
  s=scallop(x+d*.62,y+d,w*m,h*m,lobes,amount,shift)
  poly(s,P[v])
  if q:
   line(s[:len(s)//2],mix(P[0],P[k],.46),1.28)
   line(s[len(s)//2:]+s[:1],P[6],2.09)
 trunk=(x,y+h*.89)
 line([trunk,(x,y+h*.44),(x,y-h*.57)],P[0],3.11)
 line([add(trunk,(-1,0)),(x-1,y+h*.22),(x-1,y-h*.53)],P[1],1.67)
 for sign in [-1.,1.]:
  for j in range(3):
   b=y+h*(-.45+.388*j)
   a=x+w*sign*(.27+.131*min(j,1))
   v=atan2(b-(b+h*.48),a-x)
   line([(x,b+h*.53),(a,b)],P[0],2.08)
   leaf(a+2,b+3,v,w*.48,h*.24,P[1])
   leaf(a,b,v,w*.48,h*.24,P[k],P[-1])
 if n in [2,3]:
  for i in [-1,1]:
   a=x+w*i*.42; b=y+h*(.14*i-.25)
   bloom(a+2,b+3,h*.24,5,P[1],P[1])
   bloom(a,b,h*.235,5,P[6],P[2])
 elif k>=3:
  stars(x,y-h*.55,w*.129,P[-1])
def fir_tip():
 # Different silhouettes, not the same spruce painted four times.
 if style==0:
  center=126 if variant else 109
  plate(0)
  bark(((116,279),(127 if variant else 115,141),(center,21)),6)
  for j in range(13):
   t=j/12
   k=int(j%4!=0)
   plate(k)
   x,y=between((center,20),(118,208),t)
   w=14+65*t**.7+u(-6,9)
   l=(-1)**j
   for z in (-1,1):
    q=1 if l==z else .78
    ax=x+w*z*q
    v=(ax,y+u(7,34))
    stroke((x,y),(x+w*z*.51,y+28),v,3.2,P[0])
    for i in range(34):
     t1=u(.12,.94)
     a,b=x+w*z*t1*q,y+t1*24+u(-8,12)
     points=[(a+u(-5,5),b-u(2,16)),(a+w*.4*z,b+10),(a-w*.07*z,b+u(11,27))]
     poly(points,P[R.choice([0,1,2,2,3,4]+([4,5] if z<0 else [1]))])
     if i%2==0:dot(a+w*.43*z,b+u(5,19),u(.2,2),P[R.randint(1,4)])
   if j%2:
    plate(2)
    for i in range(14):
     a=x+u(-.43,.35)*w
     leaf(a,y+u(-1,13),u(-2.,.3),u(8,20),u(3,8),P[R.choice([0,2,3,5])])
 elif style==1:
  pts=[(58,167,44,32,3),(159,107,46,27,3),(116,48,47,29,4),(91,112,43,28,4),(174,169,43,29,4)]
  if variant:pts=[(56,174,42,27,3),(81,77,42,28,3),(153,38,41,24,4),(172,115,39,30,3),(135,179,49,28,4)]
  tree_stem(pts)
  for i,sprig in enumerate(pts):
   plate(1 if i in [1,2] else 2)
   x,y,w,h,k=sprig
   for a in range(13):
    z=(a-6)/6
    stroke((x,y+h),(x+z*w,y+2),(x+z*w,y-6),2.4,P[0])
   print_pad(*sprig)
 elif style==2:
  plate(0)
  bark(((116,278),(131,178),(114,52)),12)
  for j in range(4):
   plate([0,1,1,2][j])
   x,y,h,w=[(121,244,228,74),(72,235,144,32),(167,236,191,33),(110,251,161,38)][j]
   def cy(t):
    return x+w*.19*sin(8.7*t+.64*j+variant*5)+w*.198*sin(4.6*t+1.42*j)
   def cw(t):return w*(sin(t*pi)**.669)*(.44+.312*t)*(1+.24*sin(t*15.89+j))
   shape=[]
   for z in [-1,1]:
    for i in (range(33) if z==1 else range(32,-1,-1)):
     t=i/32
     shape.append((cy(t)+z*cw(t),y-h*t))
   poly(shape,P[0],P[0],2)
   for i in range(262):
    t=u(.05,.987)
    r=u(-1.031,1.031)
    a=cy(t)+cw(t)*r
    b=y-h*t
    v=max(0,min(5,int((1-r)*1.65+u(-1.23,1.76)+.68*sin(9*r+17*t))))
    z=(cy(t+.05)-cy(t))*.86
    m=(a-z+u(-8,8),b-7)
    end=(a+z+u(-4,4),b-u(11,21))
    stroke((a,b),m,end,u(3,7),P[v])
    if i%3==0:stroke((a-1,b),add(m,(-1,0)),end,1.25,P[min(v+2,5)])
 else:
  plate(0)
  bark(((119,279),(121,176),(120,37)),12)
  for i,(w,y,h) in enumerate([(94,235,128),(81,187,124),(63,137,118)]):
   plate(i)
   x=120+(i*6-6 if variant else 0)
   pts=[(x,y-h),(x-w*.54,y-h*.366),(x-w*.44,y-h*.42),(x-w,y-h*.036),(x-w*.73,y-h*.088),(x-w*.76,y+h*.026),(x-w*.58,y-h*.016),(x-w*.29,y+h*.041),(x-w*.15,y-h*.026),(x,y+h*.062),(x+w*.32,y-h*.026),(x+w*.27,y+h*.023),(x+w*.78,y-h*.053),(x+w*.73,y-h*.14),(x+w,y-h*.085),(x+w*.41,y-h*.50),(x+w*.6,y-h*.45)]
   poly([add(pt,(4,7)) for pt in pts],P[0])
   poly([add(pt,(2,4)) for pt in pts],P[1])
   poly(pts,P[i+1])
   poly(pts[:10],P[i+3])
   poly([pts[0],pts[9],pts[5],(x-w*.41,y-h*.36)],P[i+2])
   poly([pts[0],pts[9],pts[11],(x+w*.142,y-h*.42)],P[i+3])
   line(pts[:10],P[-1],1.44)
   line([pts[0],pts[9]],P[-1],1.68)
   for z in [-1,1]:
    for t in [.54,.71,.88]:
     a=x+z*w*(t-.37)*.56
     b=y-h*(1-t)
     v=[(x+z*2,b+8),(a,b-5),(a+z*3,b+1),(x+z*2,b+14)]
     poly(v,P[i+1] if z<0 else P[i+4])
   if i==2:stars(x,y-h+9,13,cream)
def tree():
 # Dissimilar horizons and empty spaces give each method its own rhythm.
 if n==1:fir_tip();return
 pts=[
  [[(73,170,51,42,2),(151,154,53,54,2),(99,75,57,48,5),(171,93,34,41,4),(68,109,39,33,5),(116,138,43,36,4)],
   [(87,140,59,51,3),(172,177,35,35,3),(152,82,49,60,4),(62,84,36,39,5),(95,181,32,30,2),(147,139,45,38,4)]],
  [[(73,163,55,38,3),(152,146,57,46,2),(78,91,52,40,4),(146,64,57,40,5),(153,127,51,32,4),(111,159,33,23,4)],
   [(157,163,52,31,3),(85,141,58,39,2),(110,71,71,42,4),(164,105,42,31,4),(66,131,37,31,5),(124,171,40,23,3)]],
  [[(76,168,46,53,2),(159,161,51,60,2),(119,81,64,57,4),(65,112,38,36,4),(162,109,46,51,4),(115,145,46,39,3)],
   [(75,163,54,48,2),(152,146,51,67,3),(82,80,41,59,4),(144,67,51,43,4),(163,129,47,38,3),(91,150,43,41,4)]],
  [[(73,159,54,52,1),(158,164,56,52,1),(132,86,67,72,3),(69,113,51,50,4),(166,138,45,49,3),(112,171,50,48,2)],
   [(144,160,67,58,1),(71,154,48,47,2),(137,71,52,60,3),(79,96,55,58,3),(166,135,47,48,4),(117,172,40,44,2)]]
 ][style][variant]
 if n==2:pts=[(x,132+(y-132)*1.03,w*.83,h*1.051,k) for x,y,w,h,k in pts]
 if n==3:pts=[(x,112+(y-112)*.83,w*1.037,h*.98,k) for x,y,w,h,k in pts]
 tree_stem(pts)
 for i,(x,y,w,h,k) in enumerate(pts):
  plate(i//2)
  [wash,print_pad,oil,paper][style](x,y,w,h,k)
 # Fruit bunches and fallen blossoms have their own depth and move
 # independently of the bough underneath them.
 plate(2)
 for x,y,w,h,k in pts[3:]:
  for j in range(4 if n==3 else 2):
   a=x+u(-.53,.53)*w
   b=y+u(-.26,.84)*h
   if n==3:
    size=u(4,8)
    bloom(a,b,size,5,'fff2dc',scarlet)
    if style==3:bloom(a+8,b+10,size*.61,5,'ffdbc0',scarlet)
   elif n==2 or not variant:
    rr=u(3,6)
    dot(a+2,b+2,rr+1,P[0])
    dot(a,b,rr,scarlet if n==0 else gold)
    dot(a-rr*.3,b-rr*.38,rr*.45,'ffeea0')
    leaf(a+rr*.6,b-rr,-.4,rr*1.9,rr*.7,'153841','4a8f56')
def start(size,layers,seed):
 global canvas,pens
 R.seed(seed)
 canvas=[Image.new("RGBA",(size[0]*S,size[1]*S)) for _ in range(layers)]
 pens=[ImageDraw.Draw(x) for x in canvas]
 plate(0)
def place(target,row,col,size):
 for i,canvas_sheet in enumerate(canvas):
  # Keep empty gutters between neighbouring sprites for the mip sampler.
  gap=4
  sheet=canvas_sheet.resize((size[0]-gap*2,size[1]-gap*2),Image.Resampling.LANCZOS)
  target.paste(sheet,(col*size[0]+gap,(row+i)*size[1]+gap))
if __name__=='__main__':
 shadows=Image.new('L',(8*96,4*120))
 for style in range(4):
  atlas=Image.new('RGBA',(8*240,3*300))
  for n in range(4):
   P=dyes[style][n].split()
   for variant in [0,1]:
    start((240,300),3,163*style+n*23+variant)
    tree()
    place(atlas,0,n*2+variant,(240,300))
  atlas.save(dest/('canopy%d.png'%(style+1)))
  # Shadow silhouettes share a small single-channel mask on all platforms.
  source=atlas.getchannel('A')
  bands=[source.crop((0,y,1920,y+300)) for y in (0,300,600)]
  cast=ImageChops.lighter(bands[0],ImageChops.lighter(bands[1],bands[2]))
  cast=cast.resize((768,120),Image.Resampling.LANCZOS)
  shadows.paste(cast.filter(ImageFilter.GaussianBlur([1.31,.52,.97,.42][style])),(0,style*120))
 shadows.save(dest/'canopy_cast.png')
# Small two-layer studies. The same plot has a contact rosette below
# the standing leaves; each is projected into an independent plane.
ITEMS='wheat rice pumpkin potato carrot beet berry tomato grape corn melon cotton shoot sprig bud germ'.split()
def daub(a,b,r,color):
 bend=add(between(a,b,.5),(-.23*r,.13*r))
 if style==0:
  for t in (.36,.28,.32):
   t0=(u(-.21,.21)*r,u(-.19,.19)*r)
   stroke(add(a,t0),bend,add(b,t0),r*t,mix(color,cream,u(0,.27)),.21)
 elif style==1:
  stroke(a,bend,b,r,'131f30',.65)
  stroke(add(a,(0,-.18*r)),bend,b,r*.43,color,.48)
 elif style==2:
  for j in range(3):
   t0=(j*r*.19,j*r*.132)
   stroke(add(a,t0),bend,add(b,t0),r*(1-.32*j),mix(color,R.choice([cream,'962b36','fbdf4a']),.27),.2)
 else:
  poly([a,add(bend,(-r*.47,.02*r)),b,add(bend,(r*.47,-.14*r))],color)
  poly([a,add(bend,(-r*.47,.02*r)),b],mix(color,cream,.41))
def frond(a,b,w,dy=3):
 t=atan2(b[1]-a[1],b[0]-a[0])
 m=between(a,b,.5)
 h=hypot(b[0]-a[0],b[1]-a[1])
 shade=F[dy]
 if style==0:
  leaf(*m,t,h*.99,w,shade,mix(shade,cream,.25))
  leaf(*add(m,(u(-4,4),u(-4,4))),t+.073,h,w*.7,mix(F[dy-2],shade,.43))
  for _ in range(7):
   q=between(a,b,u(.6,1.1))
   dot(q[0]+u(-6,6),q[1]+u(-5,5),u(.8,2.4),F[R.choice([dy-1,dy+2])])
 elif style==1:
  leaf(*m,t,h,w+6,F[0])
  leaf(*m,t,h*.86,w*.97,shade,F[min(5,dy+2)])
  for i in range(4):
   z=between(a,b,.17+.158*i)
   line([z,add(z,(cos(t+.84),sin(t+.84)),w*.51)],F[0],1.6)
 elif style==2:
  leaf(*m,t,h,w+2,F[0])
  for k in range(6):
   q=add(m,(sin(t),-cos(t)),u(-w*.56,w*.56))
   stroke(a,q,add(b,(u(-4,4),u(-4,4))),u(3,w*.45),F[R.randint(max(1,dy-2),dy+1)],.23)
 else:
  leaf(*add(m,(1,5)),t,h,w,F[0])
  leaf(*m,t,h,w,shade,F[min(6,dy+2)])
  line([a,b],F[dy-2],1.68)
def grain(rice):
 global F
 F=('632e28 9a4d16 c66a12 e9921b f6b826 ffdf4b fff6a5' if not rice else '414131 656429 91a134 c3ac3a dcc851 f0de7e fffca3').split()
 knots=[
 [(93,130,33,45),(101,126,103,12),(98,144,166,49),(100,151,93,48),(105,149,139,65)],
 [(91,151,35,48),(108,141,102,19),(90,148,158,54)],
 [(71,141,23,72),(85,129,57,23),(117,135,115,21),(132,155,176,54),(88,149,104,59)],
 [(106,133,44,44),(98,130,149,38),(99,151,97,15)]
 ][style]
 for j,(a,b,x,y) in enumerate(knots):
  if rice:y+=11; x=a+(x-a)*1.06
  plate(int(j>=len(knots)-2))
  foot=(a,b);tip=(x,y)
  mid=between(foot,tip,.47)
  mid=add(mid,[(12,-21),(-9,-7),(-15,-5),(0,2)][style])
  stroke(foot,mid,tip,[5,12,9,10][style],F[0] if style else F[1])
  stroke(foot,mid,tip,[3,6,4,5][style],F[4])
  axis=atan2(y-b,x-a)
  side=(-sin(axis),cos(axis))
  n=(cos(axis),sin(axis))
  fat=([11,17,11,16][style])*(.73 if rice else 1.)
  for z in (-1,1):
   r=add(tip,n,-16)
   line([r,add(add(tip,n,7),side,z*7)],F[4],2.2)
  for g in range(5 if rice else 4):
   for z in [-1.,1.]:
    r=add(tip,n,-(g*11+15+z*2.5))
    al=axis+z*(.47 if style!=3 else .65)
    q=add(r,(cos(al),sin(al)),21)
    if style in [1,3]:leaf(*r,al,34,fat+5,F[0] if style==1 else F[1])
    leaf(*r,al,28,fat,F[4] if z<0 else F[3],F[6] if z<0 else F[5])
    line([add(r,n,-8),add(r,(cos(al),sin(al)),9)],F[2],1.35)
    if style==2:daub(add(r,side,1),q,5,F[6])
    if not style:line([r,q],F[5],1.4)
  leaf(*tip,axis,20,fat*.74,F[4],F[6])
 plate(0)
 for j in range(11):
  q=(u(74,124),u(132,154))
  a=(u(16,188),u(56,111))
  frond(q,a,u(14,28),R.randint(2,4))
 plate(1)
 for j in range(5):
  t=j/4
  frond((96+22*t,166),(34+138*t,109+21*sin(t*7)),21,4 if j%2 else 3)
def globe(x,y,w,h,pal,ridges=False):
 ink='162337' if style==1 else pal[0]
 sh=3.6 if style in [1,3] else 1.4
 if style==3:poly(ellipse(x+1,y+5,w+1,h+1),ink)
 poly(ellipse(x,y,w,h),pal[1],ink,sh)
 if ridges:
  for i in (-2,2,-1,1,0):
   a=x+i*w*.308
   u1=(1-.05*abs(i))
   shape=ellipse(a,y,w*.382,h*u1,-i*.14 if style==0 else i*.06)
   poly(shape,pal[2],ink if style==1 else pal[1],sh-.38)
   poly(ellipse(a-w*.068,y-h*.167,w*.24,h*u1*.78),pal[3])
   stroke((a,y-h*.96),(a-w*.51,y-h*.43),(a-w*.19,y+h*.324),w*.114,pal[-1])
 else:
  poly(ellipse(x-w*.10,y-h*.138,w*.88,h*.78),pal[2])
  poly(ellipse(x-w*.18,y-h*.234,w*.745,h*.583),pal[3])
 if style==0:
  for i in range(21):
   a=u(0,tau)
   q=(x+w*.86*cos(a),y+h*.86*sin(a))
   poly(drift(*q,w*.138,h*.136,.27),mix(pal[3],pal[0] if q[1]>y else pal[-1],u(.05,.54)))
 elif style==1:
  for j in range(9):
   t=j/9
   q=(x+w*(t*1.39-.74),y+h*(.8-.11*cos(t*6)))
   line([q,add(q,(w*.156,-h*.25))],ink,2.5)
 elif style==2:
  for i in range(29):
   a=u(0,tau)
   t=u(.2,.94)
   q=(x+cos(a)*w*t,y+sin(a)*h*t)
   daub(q,add(q,(-sin(a),cos(a)),u(4,w*.38)),u(3.,max(3.,w*.15)),pal[R.randint(1,4)])
 elif not ridges:
  poly([(x,y-h),(x+w*.70,y-h*.70),(x+w*.94,y-h*.16),(x,y)],pal[2])
  poly([(x,y),(x+w*.76,y+h*.58),(x,y+h*.95)],pal[2])
 leaf(x-w*.47,y-h*.46,-.988,w*.54,h*.23,pal[-1])
def produce(name):
 global F
 F=P
 if name in ('wheat','rice'):return grain(name=='rice')
 x=100
 y=114
 for j in range(11):
  ax=36+(j%6)*24+u(-7,7)
  b=33+u(4,40)
  if j>=6:b+=28
  if name in ('beet','carrot','potato'):ax=63+j%6*14
  frond((x+u(-13,13),y+u(-3,19)),(ax,b),u(31,49),R.randint(2,4))
 plate(1)
 if name in ('pumpkin','melon'):
  pal=('753026 b54814 ea7117 f59b22 ffd069 ffe398' if name=='pumpkin' else '25462e 305e2e 478538 94c340 bbd661 f7faaa').split()
  globe(100,107,65,56,pal,True)
  stem=(101,55)
  stroke((96,74),(93,49),(118,25),16,F[0])
  stroke((94,70),(93,48),(117,25),9,F[3])
  stroke((99,63),(66,74),(52,48),5,F[1])
  frond((97,56),(55,35),30,4)
  frond((103,57),(151,26),24,3)
  poly(ellipse(97,70,7,4),F[0])
  bloom(144,48,8,5,cream,gold)
 if name=='corn':
  F='70311e a54c12 c9671b eca029 f6c141 f5de65 fff399'.split()
  globe(103,99,34,69,F)
  for x in range(3):
   for y in range(7):
    poly(ellipse(85+x*16,48+y*14,7,7),F[4+x%2],F[2],2)
  F=P
  frond((104,160),(35,73),32,3)
  frond((112,157),(168,40),39,3)
 if name in ['beet','carrot','potato']:
  pal={'carrot':'7b3023 b73917 e7741e f09a24 faed81','potato':'5a3028 b2561c e38c34 e8a74b ffe99f','beet':'58193b a51f4e cb2649 db435a ff8970'}[name].split()
  for px,py in [(61,105),(138,112),(99,115)]:
   if name=='carrot':
    poly([(px-29,87),(px+30,87),(px-1,166)],pal[2],pal[0],3)
    globe(px,85,29,25,pal)
    line([(px-13,127),(px+2,129)],pal[0],3)
   else:
    globe(px,py,33,37,pal)
    if name=='beet':stroke((px,139),(px+8,156),(px-8,167),8,pal[1])
    else:dot(px+3,py,4,pal[1])
   leaf(px-6,py-42,-1.8,39,21,F[1],F[3])
 if name in ('tomato','berry','grape','cotton'):
  pal={'tomato':'661d2e 94281f dc4322 f45f28 ff916a','berry':'641139 8d183c c61135 fd3351 ffbb69','grape':'2a153c 4f295c 704485 9964a9 e2beb3','cotton':'582f2c 866150 f1c582 fbeed1 fffef1'}[name].split()
  if name=='grape':
   for j in range(4):
    for i in range(4-j):globe(53+i*32+j*16,63+j*29,18,20,pal)
  else:
   for x,y in [(65,84),(131,80),(111,130)]:
    globe(x,y,32,34,pal)
    if name!='cotton':
     for s in (0,1,-1):leaf(x+11*s,y-32,s*1.1,22,12,F[1],F[2])
    if name=='berry':
     for i in range(9):
      a=u(0,tau)
      dot(x+u(.3,.91)*28*cos(a),y+u(.3,.91)*27*sin(a),2,cream)
    elif name=='cotton':bloom(x,y,30,5,'ffffde','e5cca1')
 F=P
 for j in range(4):
  sign=1 if j%2 else -1
  a=100+sign*(48+u(0,11)); b=u(148,163)
  frond((a,b),(a+sign*u(19,32),b-u(25,61)),u(22,32),R.randint(2,4))
# Botanical families share early foliage. The last budding layer is
# keyed by species so a ripening carrot still reads beside a beet.
ITEMS += ['tuft','rosette','vine','shrub'] + ['flower_'+x for x in ITEMS[:12]]
def young(category,age,species=None):
 global F
 F=P
 count=[2,4,7][age]
 if category==0:
  for i in range(count):
   plate(i%2)
   a=100+(i-(count-1)*.5)*16
   x=100+(a-100)*[2.8,2.5,1.4][age]
   y=[89,61,24][age]+u(-11,12)+abs(x-100)*.43
   frond((a,166),(x,y),[21,19,16][age] if species!='corn' else 25,3+i%2)
   if age==2 and i%2==1:
    axis=atan2(y-166,x-a)
    for j in range(3):
     leaf(x,y+9*j,axis+.6*(2*(j%2)-1),25,15,'d1d75e' if species!='rice' else 'a5c16d',cream)
  return
 if category==2:
  for sign in (-1,1):
   e=(100+sign*[47,74,79][age],129-13*age)
   plate(0)
   stroke((100,165),(e[0],158),e,7,F[1])
   stroke((100,165),(e[0],158),e,3,F[4])
   a=[(e[0]+(22-i*.58)*cos(i*.39),e[1]-4+(20-i*.5)*sin(i*.39)) for i in range(24)]
   line(a,F[2],4)
 for i in range(count):
  plate(i%2)
  t=i/(count-1)
  x=100+(t-.5)*([88,123,148][age])
  y=[98,74,41][age]+u(-11,11)+abs(x-100)*[0,.72,.93,.41][category]
  if category==2 and i in [0,count-1]:y+=19
  if category==3:
   plate(0)
   stroke((96,161),(100,97),(x,y),6,F[0])
   stroke((96,161),(100,97),(x,y),2,F[4])
   plate(i%2)
  leafwidth=[0,22,48,37][category]
  frond((98+u(-15,16),162),(x,y),leafwidth+u(-4,7),R.randint(2,4))
 if age==2:
  plate(1)
  color={'tomato':'ffdf48','potato':'c791ed','carrot':'ff8731','beet':'ef4c7c',
         'melon':'fff2a5','berry':'fff7db','pumpkin':'ffae36','cotton':'ffd5ad','grape':'a4e474'}[species]
  for x,y in [(74,88),(127,67),(137,125)]:
   bloom(x,y,21 if species!='grape' else 16,6,color,cream)
if __name__=='__main__':
 for style in range(4):
  atlas=Image.new('RGBA',(8*192,8*192))
  for n,name in enumerate(ITEMS):
   P=dyes[style][0].split()
   start((200,200),2,744+style*823+n*129)
   if n<12:produce(name)
   elif n<20:young((n-12)%4,(n-12)//4)
   else:young([0,0,2,1,1,1,3,3,3,0,2,3][n-20],2,ITEMS[n-20])
   place(atlas,(n//8)*2,n%8,(192,192))
  atlas.save(dest/('canopy_field%d.png'%(style+1)))
