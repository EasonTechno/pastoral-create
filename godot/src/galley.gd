extends RefCounted

const BOOK=preload("res://src/galley_book.gd").BOOK
const PLATES=preload("res://assets/larder.png")
const EMPTY={"rev":0,"shelf":{},"last":0,"orders":0}
const FILTERS=["全部","可制作","有库存","今日订单","未收录","已收藏"]
const PAGE=9
var requested=-1
var pick=0
var mode=0
var leaf=0
var count=1

static func integer(n,cap):
 return (n is int or n is float) and n>=0 and n<=cap and n==int(n)

static func valid(s):
 if not s.has("galley"):return true
 var b=s.galley
 if not b is Dictionary or b.size()!=4 or not integer(b.get("rev"),999999) or not integer(b.get("last"),s.day) or not integer(b.get("orders"),7):return false
 if not b.get("shelf") is Dictionary or b.shelf.size()>BOOK.size():return false
 for k in b.shelf:
  if not k is String or not k.is_valid_int() or str(int(k))!=k or not integer(int(k),BOOK.size()-1):return false
  var r=b.shelf[k]
  if not r is Array or r.size()!=3 or not integer(r[0],1000000000) or not integer(r[1],r[0]) or not integer(r[2],1):return false
 return true

static func record(s,i):
 return s.get("galley",EMPTY).shelf.get(str(i),[0,0,0])

static func order(s,i):
 var b=s.get("galley",EMPTY)
 for j in 3:
  if i==((int(s.day)-1)*29+109*j)%BOOK.size():
   if b.last==s.day and (int(b.orders)&(1<<j)):return -1
   return j
 return -1

static func shopping(f,i,n):
 var total=0
 for k in BOOK[i][2]:
  var missing=n*BOOK[i][2][k]-int(f.s.inv.get(k,0))
  if missing>0:total+=missing*maxi(1,f.price(k,true))
 return total

static func value(f,i):
 var total=0
 for k in BOOK[i][2]:total+=f.price(k)*BOOK[i][2][k]
 return maxi(1,roundi(total*(1.18+BOOK[i][2].size()*.04)))

static func vigor(i):
 return mini(95,14+4*(i%3)+6*BOOK[i][2].size()+BOOK[i][1]%14)

static func execute(f,args):
 var s=f.s
 var b=s.get("galley",EMPTY)
 var op=args[0]
 var i=int(args[1])
 var n=int(args[2])
 if i<0 or i>=BOOK.size() or n not in [1,5,10] or args[3]!=b.rev or args[4]!=int(s.day)%1000000:return "账本已更新，请重选"
 var row=BOOK[i]
 var r=record(s,i)
 var msg=""
 match op:
  "supply":
   var cost=shopping(f,i,n)
   if cost<=0:return "食材已齐"
   if cost>s.money:return "还差 %d 星币"%(cost-s.money)
   for k in row[2]:
    var missing=row[2][k]*n-int(s.inv.get(k,0))
    if missing>0:f.trade(k,missing,true)
   msg="补齐 %d 份用料 · −%d 星币"%[n,cost]
  "cook":
   if shopping(f,i,n)>0:return "原料不足，先补齐用料"
   if r[0]+n>1000000000:return "工坊记录已满"
   for k in row[2]:f._gain(k,-row[2][k]*n)
   r[0]+=n
   r[1]+=n
   msg=("收录新配方 · " if r[0]==n else "制成 · ")+row[0]+" ×%d"%n
   f.stat("galley",n,10 if r[0]==n else n)
  "sell","order","taste":
   if r[1]<n:return "成品不足"
   if op=="taste":
    if n!=1 or row[1]==31:return "这件手工品不能食用"
    var gain=mini(100-int(s.energy),vigor(i))
    if gain<=0:return "体力已满"
    s.energy+=gain
    msg=row[0]+" · 体力 +%d"%gain
   else:
    var money=value(f,i)*n
    if op=="order":
     var slot=order(s,i)
     if n!=1 or slot<0:return "今日订单已收齐"
     if b.last!=s.day:b.orders=0
     b.last=s.day
     b.orders=int(b.orders)|(1<<slot)
     money*=2
     f.stat("galley_orders",1,12)
    s.money+=money
    f.stat("sell",n,n)
    msg="交货 · +%d 星币"%money
   r[1]-=n
  "pin":
   r[2]=1-int(r[2])
   msg="已收藏" if r[2] else "已取下书签"
  _:return "未知的厨房操作"
 if not s.has("galley"):b=EMPTY.duplicate(true)
 b.shelf[str(i)]=r
 b.rev=(int(b.rev)+1)%1000000
 s.galley=b
 return msg

func reset():
 mode=0
 leaf=0
 pick=maxi(0,requested)
 leaf=pick/PAGE
 requested=-1
 count=1

func choose(a,m,p,i,n):
 mode=m
 leaf=p
 pick=i
 count=n
 a.refresh(false)

func dispatch(a,op,i,n,rev,day):
 a.do("galley",[op,i,n,rev,day])

static func icon(i):
 var tex=AtlasTexture.new()
 tex.atlas=PLATES
 var cell=PLATES.get_size()/6.
 tex.region=Rect2(Vector2(i%6,floori(i/6.))*cell+Vector2.ONE*3,cell-Vector2.ONE*6)
 tex.filter_clip=true
 return tex

func render(a,_page,body):
 var f=a.farm
 var u=a.ui
 var s=f.s
 var b=s.get("galley",EMPTY)
 var top=u.h(body,6)
 var all=[]
 var seen=0
 for i in BOOK.size():
  var r=record(s,i)
  if r[0]>0:seen+=1
  match mode:
   1:
    if shopping(f,i,1)>0:continue
   2:
    if not r[1]:continue
   3:
    if order(s,i)<0:continue
   4:
    if r[0]>0:continue
   5:
    if not r[2]:continue
  all.append(i)
 for j in FILTERS.size():
  u.fill(u.btn(top,FILTERS[j],choose.bind(a,j,0,-1,1),"","green" if mode==j else "cream",0,48))
 u.label(top,"  %d / %d "%[seen,BOOK.size()],18,"703a21")
 if not all:
  u.label(u.card(body),["","尚未凑齐用料，可去「全部」采购。","还没有成品，先试做一道菜。","今日三份订单都送到了，明天再来吧！","配方已经全部收录！","轻触配方旁的收藏按钮，把喜欢的味道留在这一页。"][mode],20,"285447",true)
  return
 var last=floori((all.size()-1)/float(PAGE))
 leaf=clampi(leaf,0,last)
 var choices=all.slice(leaf*PAGE,(leaf+1)*PAGE)
 if pick not in choices:pick=choices[0]
 var spread=u.h(body,13)
 var left=u.v(spread,9)
 left.custom_minimum_size.x=525
 var grid=u.grid(left,3)
 for i in choices:
  var r=record(s,i)
  var box=u.v(grid,2)
  var btn=u.btn(box,"",choose.bind(a,mode,leaf,i,1),"","gold" if i==pick else "cream",int(a.mobile_width()*.18) if a.touch else 169,105 if a.touch else 84)
  var art=TextureRect.new()
  art.texture=icon(BOOK[i][1])
  art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  art.mouse_filter=Control.MOUSE_FILTER_IGNORE
  art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
  btn.add_child(art)
  art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,6)
  if r[0] or order(s,i)>=0:
   var badge=u.label(btn," 订单 " if order(s,i)>=0 else " ×%d "%r[1],15,"fff2cd")
   badge.add_theme_stylebox_override("normal",u.frame("b4422a" if order(s,i)>=0 else "245d54","753923",6,0,0,1))
   badge.position=Vector2(4,4)
  var label=u.label(box,BOOK[i][0],17,"225147" if i==pick else "633822")
  label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 var nav=u.h(left)
 u.btn(nav,"上一页",choose.bind(a,mode,posmod(leaf-1,last+1),-1,1),"","plain",122,48)
 u.space(nav)
 u.label(nav,"%d  /  %d"%[leaf+1,last+1],19)
 u.space(nav)
 u.btn(nav,"下一页",choose.bind(a,mode,(leaf+1)%(last+1),-1,1),"","plain",122,48)
 var side=u.fill(u.panel(spread,u.frame("fff0cb","915327",14,2,4,14)))
 var card=u.v(side,8)
 var line=u.h(card)
 var rec=record(s,pick)
 var day=int(s.day)%1000000
 u.label(line,BOOK[pick][0],22,"224f46")
 u.space(line)
 u.btn(line,"已收藏" if rec[2] else "收藏",dispatch.bind(a,"pin",pick,1,int(b.rev),day),"","gold" if rec[2] else "plain",0,44)
 var hand=BOOK[pick][1]==31
 u.label(card,"库存 %d   ·   累计 %d   ·   "%[rec[1],rec[0]]+("手工制品" if hand else "体力 +%d"%vigor(pick)),16,"8a4b2f")
 var amounts=u.h(card)
 for n in [1,5,10]:u.fill(u.btn(amounts,"%d 份"%n,choose.bind(a,mode,leaf,pick,n),"","green" if count==n else "cream",0,44))
 for k in BOOK[pick][2]:
  var part=u.h(card)
  var need=count*BOOK[pick][2][k]
  var own=int(s.inv.get(k,0))
  u.sprite(part,k,29)
  u.label(part,f.items[k].name,18)
  u.space(part)
  u.label(part,"%d  /  %d"%[own,need],17,"a53927" if own<need else "26735a")
 var cost=shopping(f,pick,count)
 if cost:u.btn(card,"补齐用料  ·  %d 星币"%cost,dispatch.bind(a,"supply",pick,count,int(b.rev),day),"coin","gold",0,50).disabled=cost>s.money
 else:u.btn(card,"制作 ×%d"%count,dispatch.bind(a,"cook",pick,count,int(b.rev),day),"","green",0,50)
 var bar=u.h(card)
 if not hand:u.btn(bar,"品尝",dispatch.bind(a,"taste",pick,1,int(b.rev),day),"","cream",0,48).disabled=not rec[1] or s.energy>=100
 u.fill(u.btn(bar,"卖 %d 份 · %d"%( [count,value(f,pick)*count] ),dispatch.bind(a,"sell",pick,count,int(b.rev),day),"coin","plain",0,48)).disabled=rec[1]<count
 if order(s,pick)>=0:u.btn(card,"今日双倍交单 · 1 份换 %d"%[2*value(f,pick)],dispatch.bind(a,"order",pick,1,int(b.rev),day),"","gold",0,48).disabled=not rec[1]
