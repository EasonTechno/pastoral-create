extends RefCounted
## The index is filled from live crafting, ecology and narrative data.
## It has no independent content counts or simulation state.
const D=preload("res://src/decor_book.gd")
const C=preload("res://src/garden_catalog.gd")
const F=preload("res://src/fauna_catalog.gd")
const S=preload("res://src/social.gd")
const W=preload("res://src/works_core.gd")
const G=preload("res://src/galley.gd")
const R=preload("res://src/routes.gd")
const TITLES=["田间作物","培育品种","花卉草木","畜牧与野生","水生生物","机械零件","工业设备","料理与加工","建筑装饰","居民","居民篇章","节日庆典","特色区域"]
const ICONS=["wheat","seed","leaf","milk","koi","gear","factory","stew","home","heart","book","trophy","map"]
const LINKS=["garden","garden","decor","fauna","fauna","works","works","galley","decor","social","social","social","routes"]
const SIZE=10
var catalog=[]
var category=-1
var find_text=""
var leaf=0

static func index(f):
 var bins=[]
 for i in TITLES.size():bins.append([])
 for id in C.ALL:
  bins[0].append([f.crops[id].name,[id,-1]])
  for j in C.NAMES[id].size():bins[1].append([C.NAMES[id][j]+" · "+f.crops[id].name,[id,j]])
 for i in D.TOTAL:bins[2 if D.flower(i) else 8].append([D.title(i),i])
 for i in F.BEASTS.size():bins[3].append([F.BEASTS[i][0],i])
 for i in F.FISH.size():bins[4].append([F.FISH[i][0],i+F.BEASTS.size()])
 for id in W.PART:
  var machine=W.JOBS.has(id) or id=="drill"
  bins[6 if machine else 5].append([W.PART[id][0],id])
 for i in G.BOOK.size():bins[7].append([G.BOOK[i][0],i])
 for i in S.CAST.size():
  var c=S.CAST[i]
  bins[9].append([c.name+" · "+c.job,i])
  for j in S.STORIES[i].size():bins[10].append([c.name+" · "+c.title+" %02d"%(j+1),i])
 for i in S.FIRES.size():bins[11].append([S.FIRES[i][0],i])
 for i in R.PLACES.size():bins[12].append([R.PLACES[i][0],i])
 return bins

func reset():
 category=-1
 leaf=0
 find_text=""

func turn(a,cat,n,query=""):
 category=cat
 leaf=n
 find_text=query.strip_edges().left(32)
 a.refresh(false)

func search(a,field):
 turn(a,-2,0,field.text)

func submit(text,a):
 turn(a,-2,0,text)

func visit(a,cat,id):
 var page=LINKS[cat]
 if a.journey.available(a.farm.s,page):
  match page:
   "works":a.works.requested=id
   "decor":a.decor.requested=id
   "social":
    if cat==11:a.panels.social.requested_festival=id
    else:a.panels.social.requested=id
   _:a.panels[page].requested=id
 a.open(page)

func render(a,_page,body):
 var u=a.ui
 if catalog.is_empty():catalog=index(a.farm)
 var top=u.h(body)
 if category!=-1:u.btn(top,"目录",turn.bind(a,-1,0),"book","plain",0,51)
 else:u.btn(top,"总览",a.open.bind("more"),"home","plain",0,51)
 var field=u.fill(u.field(top,"搜物品、品种、机械或人名",find_text))
 field.max_length=32
 field.text_submitted.connect(submit.bind(a),CONNECT_DEFERRED)
 u.btn(top,"查找",search.bind(a,field),"","green",110,52)
 if category==-1:
  var strip=u.h(body,9)
  for j in 4:
   var col=u.v(strip,8)
   u.fill(col)
   var photo=[0,6,2,11][j]
   R.print_tile(u,col,photo,["山谷物候","工艺图纸","风土人情","远行见闻"][j],turn.bind(a,[0,5,9,12][j],0),200,150 if a.touch else 114)
   for k in [[0,1,2,3],[5,6,7,8],[9,10,11],[4,12]][j]:
    var b=u.btn(col,TITLES[k]+"  "+str(catalog[k].size()),turn.bind(a,k,0),ICONS[k],"cream",0,66 if a.touch else 57)
    b.add_theme_font_size_override("font_size",18)
  u.label(body,"点分类翻阅，选条目直达工坊。居民篇章按阅读顺序解锁。",17,"75482b",true)
  return
 var hits=[]
 for cat in TITLES.size():
  if category>=0 and cat!=category:continue
  for row in catalog[cat]:
   if find_text and find_text not in row[0] and find_text not in TITLES[cat]:continue
   hits.append([cat,row])
 if hits.is_empty():
  u.label(u.card(body),"没找到「%s」。试试更短的名字，如小麦、风车或桃。"%find_text,19,"224f4a",true)
  return
 var last=floori((hits.size()-1)/float(SIZE))
 leaf=clampi(leaf,0,last)
 var nav=u.h(body)
 u.label(nav,("全卷" if category<0 else TITLES[category])+"   ·   %d 条"%hits.size(),19,"285143")
 u.space(nav)
 u.btn(nav,"上一页",turn.bind(a,category,posmod(leaf-1,last+1),find_text),"","plain",116,48)
 u.label(nav," %d / %d "%[leaf+1,last+1],18)
 u.btn(nav,"下一页",turn.bind(a,category,(leaf+1)%(last+1),find_text),"","plain",116,48)
 var grid=u.fill(u.grid(body,2))
 for hit in hits.slice(leaf*SIZE,(leaf+1)*SIZE):
  var row=hit[1]
  var cat=hit[0]
  var available=a.journey.available(a.farm.s,LINKS[cat])
  var line=u.fill(u.h(grid,6))
  var b=u.fill(u.btn(line,row[0],visit.bind(a,cat,row[1]),ICONS[cat] if available else "clock","cream" if available else "plain",0,68 if a.touch else 58))
  b.clip_text=true
  b.add_theme_font_size_override("font_size",18)
