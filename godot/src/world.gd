extends RefCounted

const Islands=preload("res://src/islands.gd")
const TREES = ["oak","pine","gold","pink"]
const ORCHARD={"-14,-2":"gold","-12,-1":"oak","-15,4":"pink","-13,8":"gold","-9,9":"oak","-6,10":"pink","-4,14":"gold"}
const HOUSES = {"cottage": [-7,-6,2.9,2.2,5.3], "market":[-1,-10,1.82,1.3,3.1], "mill":[4,-12,2.1,2.1,7.2], "tower":[-3,-19,1.8,1.8,8.4]}
const SPECIAL = {"-10,-3":"pink","-11,-9":"oak","-4,-8":"oak","-7,2":"oak","-8,6":"pink","-9,4":"pine","6,-6":"pink","7,5":"oak","7,8":"pine","-3,-13":"pine","0,-15":"pink","-6,-15":"gold","-7,-1":"stone","-6,7":"ore","5,6":"copper","-10,0":"ore","6,-2":"stone","-5,7":"coal","1,-3":"sign","-4,-3":"post","5,4":"post","-2,5":"post","3,-9":"post","-3,-9":"post","7,-3":"post","12,-5":"post"}
static func key(x:int,z:int)->String:
 return "%d,%d"%[x,z]

static func rand_at(x:int,z:int,seed_val:int=0)->float:
 var h=(x*1597334677 ^ z*3812015801 ^ seed_val*1103515245)&0xFFFFFFFF
 h=((h ^ (h>>16))*73244475)&0xFFFFFFFF
 h=((h ^ (h>>16))*73244475)&0xFFFFFFFF
 return ((h ^ (h>>16))&0xFFFFFFFF)/4294967296.0

static func noise(x:int,z:int,scale_val:float,salt:int)->float:
 var a=floori(x/scale_val)
 var b=floori(z/scale_val)
 var u=smoothstep(0.,1.,x/scale_val-a)
 var v=smoothstep(0.,1.,z/scale_val-b)
 return lerpf(lerpf(rand_at(a,b,salt),rand_at(a+1,b,salt),u),lerpf(rand_at(a,b+1,salt),rand_at(a+1,b+1,salt),u),v)

static func building(s:Dictionary,x:int,z:int)->String:
 if s.planet!=0:return ""
 for id in HOUSES:
  var p=HOUSES[id]
  if abs(x-p[0])<p[2] and abs(z-p[1])<p[3]: return id
 return ""

static func bridge(s:Dictionary,x:int,z:int)->bool:
 return s.planet==0 and x>=7 and x<=12 and z>=-5 and z<=-3

static func protected_tile(s:Dictionary,x:int,z:int)->bool:
 return Islands.cell(s,x,z) in ["X","a","b","c"] or building(s,x,z)!="" or bridge(s,x,z) or (s.planet==0 and x==0 and z==1)

static func base(s:Dictionary,x:int,z:int)->int:
 var mark=Islands.cell(s,x,z)
 if mark:return Islands.height(mark)
 var salt=int(s.planet)*3
 var dist=Vector2(x,z).length()
 if salt==0:
  var river=9.5+sin((z+4)*.18)*1.7+sin((z+4)*.47)*.55
  if abs(x-river)<2.4+sin(z*.61)*.55 and abs(z)<47:return -1
  if (abs(x+3)<=3 and abs(z+19)<=3) or dist<17:return 0
 var m=noise(x,z,18,salt+23)*9+noise(x,z,7,salt+41)*3+noise(x,z,41,salt+29)*7-8.1
 return maxi(-2,roundi(m*clampf((dist-(5 if salt else 17))/14.,0.,1.)))

static func elev(s:Dictionary,x:int,z:int)->int:
 var k=key(x,z)
 if s.edits.has(k):return int(s.edits[k].h)
 return base(s,x,z)

static func water(s:Dictionary,x:int,z:int)->bool:
 return not bridge(s,x,z) and not s.edits.has(key(x,z)) and base(s,x,z)<0

static func height(s:Dictionary,x:int,z:int)->float:
 if bridge(s,x,z):return 0.
 if water(s,x,z):return -.52
 return elev(s,x,z)

static func path(s:Dictionary,x:int,z:int)->bool:
 if Islands.cell(s,x,z)=="=":return true
 if s.planet==0 and s.get("grove",0)==1 and ((z==5 and x>=-14 and x<=-10) or (z>=6 and z<=11 and x==0)):return true
 return s.planet==0 and ((abs(x)<=1 and z>=-9 and z<=9) or (z<=-2 and z>=-3 and x>=-9 and x<=6) or (z==-4 and x>=5 and x<=14) or (z<=-4 and z>=-10 and x==5) or (z==-4 and x>=-8 and x<=-6) or (z==5 and x>=-10 and x<=4) or (z==-11 and x>=-10 and x<=-2))

static func terrain(s:Dictionary,x:int,z:int,known:int=-2147483648)->String:
 var edit=s.edits.get(key(x,z),{})
 if edit.get("type","")!="":return edit.type
 var h=known if known!=-2147483648 else elev(s,x,z)
 if h<0:return "stone" if edit else "sand"
 var mark=Islands.cell(s,x,z)
 if mark:
  if mark in ["X","=","a","b","c"]:return "path"
  if mark=="s":return "sand"
  return "grass"
 if path(s,x,z):return "path"
 if s.planet==2:return "stone" if h>4 else "sand"
 return "stone" if h>5 else "grass"

static func feature(s:Dictionary,x:int,z:int)->String:
 var k=key(x,z)
 if s.edits.has(k) or s.plots.has(k) or s.machines.has(k) or s.props.has(k):return ""
 var mark=Islands.cell(s,x,z)
 if mark:return Islands.OBJECTS.get(mark,"")
 if s.planet==0:
  if SPECIAL.has(k):return SPECIAL[k]
  if s.get("grove",0)==1:
   if ORCHARD.has(k):return ORCHARD[k]
   if x>=-15 and x<=-10 and z>=-1 and z<=7:return ""
   if x>=-5 and x<=0 and z>=8 and z<=12:return ""
  if z==4 and ((x>=-6 and x<=-3) or (x>=2 and x<=4)):return "rail"
  if abs(x)<=11 and z>=-15 and z<=11:return ""
 if x*x+z*z<17 or protected_tile(s,x,z) or path(s,x,z):return ""
 var a=rand_at(x,z,int(s.planet)+62)
 if a<.065 and elev(s,x,z)>=0:
  var t=rand_at(x,z,31+int(s.planet))
  if t<.1+s.planet*.14:return "crystal"
  if t<.38:return "ore"
  if t<.56:return "copper"
  if t<.75:return "coal"
  return "stone"
 if a>.88 and s.planet!=2 and elev(s,x,z)>=0:
  for i in range(-1,2):
   for j in range(-1,2):
    if rand_at(x+i,z+j,int(s.planet)+62)>a:return ""
  var t=noise(x,z,7,int(s.planet)+9)+rand_at(x,z)*.2
  if s.planet==1 or t<.32:return "pink"
  if t<.58:return "oak"
  if t<.7:return "gold"
  return "pine"
 return ""

static func solid(s:Dictionary,x:int,z:int)->bool:
 var k=key(x,z)
 if s.has("decor"):
  var design=s.decor.maps.get(str(int(s.planet)),{}).get(k,{})
  if design and design.id<1120:return true
 if Islands.cell(s,x,z)=="X" or building(s,x,z)!="" or s.props.has(k):return true
 if s.machines.has(k):return s.machines[k].id not in ["belt","fastBelt","cable"]
 return feature(s,x,z) in TREES
