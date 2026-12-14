extends SceneTree
const F=preload("res://src/farm.gd")
const G=F.Galley
const R=F.Routes
const T=preload("res://src/registry.gd")
const GOALS=[100,300,150,60,120,100,80,300,1000,30,500,30,12]
var f=F.new()
var checks=0
var failures=0

func check(ok,note):
 checks+=1
 if not ok:
  if failures<24:print("FAILED ",note)
  failures+=1

func dish(op,i,n=1):
 return G.execute(f,[op,i,n,int(f.s.get("galley",G.EMPTY).rev),int(f.s.day)%1000000])

func route(op,i,j=0):
 return R.execute(f,[op,i,j,int(f.s.get("routes",R.EMPTY).rev),int(f.s.day)%1000000])

func _initialize():
 f.start()
 var s=f.s
 var bins=T.index(f)
 var all=0
 for i in bins.size():
  var unique={}
  for row in bins[i]:
   check(not unique.has(row[0]) and not row[0].is_empty(),"duplicate or empty entry "+row[0])
   unique[row[0]]=true
  print("%s %d unique / %d records"%[T.TITLES[i],unique.size(),bins[i].size()])
  all+=unique.size()
  check(unique.size()>=GOALS[i] and (i!=9 or unique.size()<=50),"goal "+T.TITLES[i])
 print("Unique catalog rows ",all)
 s.money=2000000
 var signatures={}
 for i in G.BOOK.size():
  var row=G.BOOK[i]
  var sig=JSON.stringify(row[2])
  check(not signatures.has(sig) and row[2].size()>=2 and row[1]>=0 and row[1]<36,"distinct ingredients "+sig)
  signatures[sig]=true
  var possible=true
  for k in row[2]:possible=possible and f.items.has(k) and f.price(k,true)>0 and row[2][k]>0
  check(possible,"unknown supply "+sig)
  if not possible:continue
  var money=s.money
  var cost=G.shopping(f,i,5)
  dish("supply",i,5)
  check(s.money==money-cost and G.shopping(f,i,5)==0,"supply "+sig)
  var inv=s.inv.duplicate()
  dish("cook",i,5)
  for k in row[2]:check(inv[k]-s.inv[k]==5*row[2][k],"measure "+sig)
  check(G.record(s,i)[1]==5,"stock "+str(i))
  if G.order(s,i)>=0:
   dish("order",i)
   check(G.order(s,i)<0,"one order per day")
  if row[1]!=31:
   s.energy=0
   dish("taste",i)
   check(s.energy==G.vigor(i),"taste "+row[0])
  money=s.money
  dish("sell",i)
  check(s.money==money+G.value(f,i),"sale "+row[0])
  dish("pin",i)
  check(G.record(s,i)[2]==1,"bookmark")
 check(s.stats.get("galley_orders")==3,"three orders")
 var old=JSON.stringify(s)
 G.execute(f,["cook",0,1,0,1])
 dish("sell",-1)
 dish("taste",0,10)
 check(JSON.stringify(s)==old,"no stale or malformed writes")
 var restored=JSON.parse_string(old)
 check(f.validate(restored),"shelf save")
 restored.galley.shelf["0"][1]=1000
 check(not f.validate(restored),"impossible shelf stock")
 s.inv.rocket=1
 var stamps={}
 for i in R.PLACES.size():
  var p=R.PLACES[i]
  var x=p[2]
  var z=p[3]
  f.travel(p[1])
  check(s.planet==p[1] and f.items.has(p[6]) and f.items.has(p[8]),"landfall "+p[0])
  var plan=R.I.MAPS[i]
  var hash_=hash(plan)
  check(not stamps.has(hash_) and plan.size()==27,"unique plan")
  stamps[hash_]=true
  var arable=0
  var farmed=false
  for dz in 27:
   check(plan[dz].length()==27,"row length")
   for dx in 27:
    var xx=x+dx-13
    var zz=z+dz-13
    var symbol=plan[dz][dx]
    check(R.I.cell(s,xx,zz)==symbol and F.World.base(s,xx,zz)==R.I.height(symbol),"site "+p[0])
    if symbol in [".","s"]:
     arable+=1
     if not farmed:
      s.energy=100
      f.act(xx,zz,"hoe","wheat",0,true)
      farmed=s.plots.has(F.World.key(xx,zz))
  check(arable>30 and farmed,"active farmland "+p[0])
  s.inv[p[6]]=3*p[7]
  for j in 3:
   var pos=R.I.marker(i,j)+Vector2i(x,z)
   check(R.I.cell(s,pos.x,pos.y)=="abc"[j] and F.World.protected_tile(s,pos.x,pos.y),"beacon "+p[0])
   var stock=s.inv[p[6]]
   route("light",i,j)
   route("light",i,j)
   check(stock-s.inv[p[6]]==p[7],"no duplicate fee")
  var stock=s.inv.get(p[8],0)
  route("collect",i)
  route("collect",i)
  check(R.mask(s,i)==7 and s.inv.get(p[8],0)==stock+p[9],"one daily product "+p[0])
  check(f.validate(JSON.parse_string(JSON.stringify(s))),"restore "+p[0])
 check(s.stats.get("wonder")==12 and s.stats.get("beacon")==36,"all restored")
 s.day+=1
 var chips=s.inv.chip
 route("collect",11)
 check(s.inv.chip==chips+2,"next day resets")
 var bad=s.duplicate(true)
 bad.routes.lights["1"]=1
 check(not f.validate(bad),"unearned claims")
 print("Expansion: %d checks, %d failures"%[checks,failures])
 quit(int(failures>0))
