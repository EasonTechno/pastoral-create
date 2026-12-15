extends RefCounted

const I=preload("res://src/islands.gd")
const PLACES=I.PLACES
const ATLAS=preload("res://assets/expanse.png")
const EMPTY={"rev":0,"lights":{},"paid":{}}
var requested=-1
var selected=0

static func whole(n,m):
 return (n is int or n is float) and n==int(n) and n>=0 and n<=m

static func valid(s):
 if not s.has("routes"):return true
 var r=s.routes
 if not r is Dictionary or r.size()!=3 or not whole(r.get("rev"),999999):return false
 if not r.get("lights") is Dictionary or not r.get("paid") is Dictionary:return false
 for key in r.lights:
  if not key is String or not key.is_valid_int() or str(int(key))!=key or not whole(int(key),PLACES.size()-1) or not whole(r.lights[key],7):return false
 for key in r.paid:
  if r.lights.get(key)!=7 or not whole(r.paid[key],s.day):return false
 return true

static func mask(s,i):
 return int(s.get("routes",EMPTY).lights.get(str(i),0))

static func execute(f,args):
 var s=f.s
 var b=s.get("routes",EMPTY)
 var i=int(args[1])
 var j=int(args[2])
 if i<0 or i>=PLACES.size() or args[3]!=b.rev or args[4]!=int(s.day)%1000000:return "航图有变化，请重选"
 var p=PLACES[i]
 if p[1]!=s.planet:return "请先抵达"+f.regions[p[1]]
 var lights=mask(s,i)
 var msg=""
 if args[0]=="light":
  if j<0 or j>2 or (lights&(1<<j)):return "航标已经点亮"
  if s.inv.get(p[6],0)<p[7]:return "需要%s ×%d"%[f.items[p[6]].name,p[7]]
  if not s.has("routes"):b=EMPTY.duplicate(true)
  f._gain(p[6],-p[7])
  b.lights[str(i)]=lights|(1<<j)
  f.stat("beacon",1,8)
  msg=p[10][j]+" · 航标已亮"
  if b.lights[str(i)]==7:
   f.stat("wonder",1,32)
   msg=p[0]+"已复苏，轻点地标领取每日特产"
 elif args[0]=="collect":
  if lights!=7 or j!=0 or b.paid.get(str(i))==s.day:return "今日没有待领的特产"
  b.paid[str(i)]=s.day
  f._gain(p[8],p[9])
  msg=p[0]+"送来%s ×%d"%[f.items[p[8]].name,p[9]]
 else:return "未知的航图操作"
 b.rev=(int(b.rev)+1)%1000000
 s.routes=b
 return msg

static func interact(a,x,z):
 var s=a.farm.s
 var i=I.site(s,x,z)
 if i<0:return false
 var mark=I.cell(s,x,z)
 if mark not in ["X","a","b","c"]:return false
 var p=PLACES[i]
 var j="abc".find(mark)
 if j<0 or mask(s,i)&(1<<j):
  a.panels.routes.requested=i
  a.open("routes")
  return true
 if not a.journey.available(s,"routes"):
  a.open("routes")
  return true
 var b=s.get("routes",EMPTY)
 if s.inv.get(p[6],0)<p[7]:
  a.toast("修复"+p[10][j]+"需要%s ×%d"%[a.farm.items[p[6]].name,p[7]])
 else:
  a.ask("在%s的%s交付%s ×%d，点亮航标？"%[p[0],p[10][j],a.farm.items[p[6]].name,p[7]],a.do.bind("routes",["light",i,j,int(b.rev),int(s.day)%1000000]))
 return true

func reset():
 if requested>=0:selected=requested
 requested=-1

static func photo(i):
 var t=AtlasTexture.new()
 t.atlas=ATLAS
 var cell=ATLAS.get_size()/Vector2(4,3)
 t.region=Rect2((Vector2(i%4,floori(i/4.))*cell).round()+Vector2(9,10),cell.floor()-Vector2(18,20))
 t.filter_clip=true
 return t

static func print_tile(u,row,i,title,callback,width,height,active=false,locked=false):
 var b=u.btn(row,"",callback,"","gold" if active else "dark",width,height)
 var art=TextureRect.new()
 art.texture=photo(i)
 art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 art.mouse_filter=Control.MOUSE_FILTER_IGNORE
 b.add_child(art)
 art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,5)
 if locked:art.modulate=Color("c2b9ad")
 var caption=u.label(b,title,19 if height>125 else 17,"473021" if active else "fff0c6")
 caption.add_theme_stylebox_override("normal",u.frame("ffca61f1" if active else "173737eb","a96632",5,0,0,2))
 caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 u.anchor(caption,0,1,1,1,4,-37,-4,-5)
 return u.fill(b)

func choose(a,i):
 selected=i
 a.refresh(false)

func fly(a,i,j):
 var p=PLACES[i]
 if p[1]!=a.farm.s.planet:
  if a.guest:
   a.toast("请房主安排跨星航行")
   return
  a.do("travel",[p[1]])
  if p[1]!=a.farm.s.planet:return
 var dest=Vector2i(p[2],p[3])
 if j>=0:dest+=I.marker(i,j)
 a.survey_to(dest.x,dest.y)
 a.toast(p[0]+"  ·  "+("轻点旗座上的物资标记" if j>=0 else "轻点物资标记，修复航标"))

func render(a,_page,body):
 var f=a.farm
 var s=f.s
 var u=a.ui
 var b=s.get("routes",EMPTY)
 var p=PLACES[selected]
 var level=mask(s,selected)
 var row=u.h(body,13)
 var maps=u.v(row,8)
 for y in 3:
  var strip=u.h(maps,7)
  for x in 4:
   var i=y*4+x
   print_tile(u,strip,i,PLACES[i][0]+("  ✓" if mask(s,i)==7 else ""),choose.bind(a,i),int(a.mobile_width()*.152) if a.touch else 134,159 if a.touch else 125,i==selected)
 var bottom=u.h(maps)
 u.label(bottom,"已复苏  %d / 12"%int(s.stats.get("wonder",0)),18,"28574b")
 u.space(bottom)
 u.btn(bottom,"回到着陆点",a.survey_to.bind(0,-2),"home","green",0,53)
 var side=u.fill(u.panel(row,u.frame("fff1cb","945729",13,2,4,14)))
 var card=u.v(side,9)
 var heading=u.h(card)
 u.label(heading,p[0],24,"1b514b")
 u.space(heading)
 u.label(heading,f.regions[p[1]],18,"95572d")
 u.label(card,p[5],18,"66412b",true)
 u.label(card,"每处交付  %s × %d   ·   持有 %d"%[f.items[p[6]].name,p[7],int(s.inv.get(p[6],0))],17,"954225",true)
 var marks=u.h(card,4)
 for j in 3:
  var lit=(level&(1<<j))!=0
  u.fill(u.btn(marks,p[10][j],fly.bind(a,selected,j),"","green" if lit else "plain",0,48))
 u.label(card,"选地点定位，点旗座上方的标记交付。三处都点亮后，每天可领%s ×%d。"%[f.items[p[8]].name,p[9]],17,"385c50",true)
 if level==7 and s.planet==p[1]:
  var paid=b.paid.get(str(selected))==s.day
  u.btn(card,"今日已领取" if paid else "领取特产",a.do.bind("routes",["collect",selected,0,int(b.rev),int(s.day)%1000000]),p[8],"gold",0,50).disabled=paid
 var cross=s.planet!=p[1]
 u.btn(card,"星际飞行 · "+p[0] if cross else "前往"+p[0],fly.bind(a,selected,-1),"rocket" if cross else "map","green",0,54)
 if cross and not s.inv.get("rocket",0):u.label(card,"跨星旅行需要在工坊制造星际飞船。",16,"9e3e22",true)
