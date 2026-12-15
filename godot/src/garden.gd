extends RefCounted
## The ledger is sparse. Normal produce uses Farm inventory, registered
## specimens are kept separately so a sale or machine cannot spend them.
const Catalog=preload("res://src/garden_catalog.gd")
const BLANK={"rev":0,"books":{},"active":{}}
const REV=1000000
const LIMIT=9007199254740991
const INVALID="苗圃指令无效"
const CONDITIONS=["晴天","多云","阵雨","飘雪","日间","夜间","湿土","旱地","覆草","授粉","沃土 ≥80","当季"]
const LINE=["风信","蜜穗","星冠"]
const INK="503320"
const TEAL="286653"
const MUTED="795e40"
const GOLD="a45719"

static func _integer(n,hi:=LIMIT):
	return (n is int or n is float) and is_finite(n) and n>=0 and n<=hi and int(n)==n

static func _key(id,line):
	return id+"/"+str(int(line))

static func entry(s,id,line):
	return s.get("garden",BLANK).books.get(_key(id,line),{})

static func chosen(s,id):
	return int(s.get("garden",BLANK).active.get(id,-1))

static func _valid_plots(s,plots):
	if not plots is Dictionary:return false
	for p in plots.values():
		if not p is Dictionary:return false
		if not p.has("cultivar"):continue
		if not _integer(p.cultivar,2) or not p.get("id") is String or p.id not in Catalog.NAMES:return false
		if not entry(s,p.id,p.cultivar):return false
	return true

static func valid(s):
	if not s is Dictionary:return false
	var d=s.get("garden",BLANK)
	if not d is Dictionary or d.size()!=3 or not _integer(d.get("rev"),REV-1):return false
	if not d.get("books") is Dictionary or not d.get("active") is Dictionary:return false
	for key in d.books:
		if not key is String:return false
		var id=key.get_slice("/",0)
		var line=int(key.get_slice("/",1))
		if id not in Catalog.NAMES or line<0 or line>2 or key!=_key(id,line):return false
		var b=d.books[key]
		if not b is Dictionary or b.size()!=4 or not b.get("genes") is Array or b.genes.size()!=3:return false
		for g in b.genes:
			if not _integer(g,2):return false
		for stat in ["seeds","fruit","picks"]:
			if not _integer(b.get(stat)):return false
		if b.fruit>b.picks*3:return false
		if line>0:
			var prev=entry(s,id,line-1)
			if not prev is Dictionary or not _integer(prev.get("picks")) or prev.picks==0:return false
	for id in d.active:
		if not id is String or id not in Catalog.NAMES or not _integer(d.active[id],2):return false
		if entry(s,id,d.active[id]).get("seeds",0)<1:return false
	if not _valid_plots(s,s.get("plots",{})) or not s.get("worlds",{}) is Dictionary:return false
	for land in s.get("worlds",{}).values():
		if not land is Dictionary or not _valid_plots(s,land.get("plots")):return false
	return true

static func _rev(d):
	d.rev=(int(d.rev)+1)%REV

static func draw_seed(s,id,line):
	var b=entry(s,id,line)
	b.seeds-=1
	if b.seeds<1:s.garden.active.erase(id)
	_rev(s.garden)
	return b.genes.duplicate()

static func recover(s,p):
	var b=entry(s,p.id,p.cultivar)
	b.seeds=mini(LIMIT,int(b.seeds)+1)
	s.garden.active[p.id]=int(p.cultivar)
	_rev(s.garden)

# Each registration has its own growing window, bonus and partner crop.
# Fixed offsets keep save files independent of localization, weather and RNG.
static func window(id,line):
	return (Catalog.ALL.find(id)*5+int(line)*7)%12

static func _in_window(f,p,sky):
	var l=p.get("loam",{})
	match window(p.id,p.cultivar):
		0:return sky=="sun"
		1:return sky=="cloud"
		2:return sky=="rain"
		3:return sky=="snow"
		4:return f.s.hour>=6 and f.s.hour<18
		5:return f.s.hour<6 or f.s.hour>=18
		6:return p.wet>0
		7:return p.wet<=0
		8:return l.get("straw",false)
		9:return l.get("bee",false)
		10:return l.get("rich",60)>=80
		_:return f.season()==f.crops[p.id].season

static func _speed(id):
	return 26+int(absi(hash(id))%13)

static func rate(f,p,sky):
	var mult=1.0+(_speed(p.id)*.01 if int(p.cultivar)==0 else .08)
	return mult*(1.25 if _in_window(f,p,sky) else 1.)

static func harvest(f,p):
	var line=int(p.cultivar)
	var b=entry(f.s,p.id,line)
	var extra=_in_window(f,p,f.weather())
	b.picks=mini(LIMIT,int(b.picks)+1)
	b.fruit=mini(LIMIT,int(b.fruit)+1+int(extra)+int(line==2))
	_rev(f.s.garden)
	f.stat("garden_pick",1,6)
	return (2+int(extra)) if line==1 else 0

static func quote(f,id,line):
	return maxi(1,roundi(f.price(id)*([1.20,1.55,2.05][line]+(absi(hash(id))%26)*.01)))

static func fee(f,id,line):
	return [16,34,60][line]+int(f.price("seed_"+id,true))

static func partner(id,line):
	return "" if not line else Catalog.ALL[(Catalog.ALL.find(id)+[0,17,47][line])%Catalog.ALL.size()]

# Phenotypes are inherited across loci. A takes the yield allele and B
# takes speed. The third allele is selected for drought tolerance.
static func cross(a,b,line):
	var child=[int(a[0]),int(b[1]),mini(int(a[2]),int(b[2]))]
	match line:
		0:child[1]=mini(2,child[1]+1)
		1:child[0]=mini(2,child[0]+1)
		2:child[2]=0
	return child

# JSON networking may convert ints to floats. Fingerprint the integer alleles,
# not the host's array representation. No RNG consumed by a menu preview.
static func _stamp(s,id):
	var result=s.bank[id].size()
	for sample in s.bank[id]:
		for allele in sample:result=(result*31+int(allele)+1)%REV
	return result

static func args_for(f,op,id,line:=0,left:=0,right:=1):
	return [op,id,line,left,right,int(f.s.get("garden",BLANK).rev),_stamp(f.s,id),quote(f,id,line)%REV]

static func _in_field(s,id,line):
	var fields=[s.plots]
	for world in s.worlds.values():fields.append(world.plots)
	for plots in fields:
		for bed in plots.values():
			if bed.id==id and bed.get("cultivar",-1)==line:return true
	return false

static func blocked(f,id,line,a,b):
	var s=f.s
	var name=f.crops[id].name
	var bank=s.bank[id]
	if line>0 and entry(s,id,line-1).get("picks",0)<1:
		return "先手收「%s」"%Catalog.NAMES[id][line-1]
	if bank.size()<2:return "再收获 %d 株%s，留作亲本"%[2-bank.size(),name]
	if a==b or maxi(a,b)>=bank.size():return "选择两份不同的亲本"
	var record=entry(s,id,line)
	if record and record.genes!=cross(bank[a],bank[b],line):
		if record.seeds>0:return "先播完旧种，才能更换基因"
		if record.fruit>0:return "先处理全部留果，才能更换基因"
		if _in_field(s,id,line):return "田里仍有旧种，收回后才能更换基因"
	var donor=partner(id,line)
	if donor and s.inv.get(donor,0)<1:return "需要 1 份%s作配料"%f.crops[donor].name
	if s.money<fee(f,id,line):return "还差 %d 星币"%(fee(f,id,line)-s.money)
	if record.get("seeds",0)>LIMIT-3:return "种袋已满"
	return ""

static func execute(f,args):
	if not args is Array or args.size()!=8 or not args[0] is String or not args[1] is String or args[1] not in Catalog.NAMES:return INVALID
	for i in range(2,8):
		if not _integer(args[i],REV-1):return INVALID
	var op=args[0]
	var id=args[1]
	var line=int(args[2])
	var a=int(args[3])
	var b=int(args[4])
	if line>2 or a>7 or b>7:return INVALID
	var s=f.s
	var d=s.get("garden",BLANK)
	if int(args[5])!=d.rev or int(args[6])!=_stamp(s,id):return "苗圃已更新，请核对留样"
	if d==BLANK:d=BLANK.duplicate(true)
	var rec=entry(s,id,line)
	var title=Catalog.NAMES[id][line]
	var note=""
	match op:
		"register":
			var reason=blocked(f,id,line,a,b)
			if reason:return reason
			var partner_id=partner(id,line)
			if partner_id:f._gain(partner_id,-1)
			s.money-=fee(f,id,line)
			if not rec:
				rec={"seeds":0,"picks":0,"fruit":0,"genes":[]}
				d.books[_key(id,line)]=rec
				f.stat("garden_breed",1,16)
			rec.seeds+=3
			rec.genes=cross(s.bank[id][a],s.bank[id][b],line)
			d.active[id]=line
			s.seed=id
			f.stat("breed",1,4)
			note="育成「%s」×3 · 已装入播种袋"%title
		"save":
			if rec.get("fruit",0)<1 or rec.seeds>LIMIT-2:return "手收留果后可取种"
			rec.fruit-=1
			rec.seeds+=2
			d.active[id]=line
			s.seed=id
			note="「%s」取种 ×2 · 已装入播种袋"%title
		"sell":
			if rec.get("fruit",0)<1:return "暂无留果"
			var unit=quote(f,id,line)
			if args[7]!=unit%REV:return "报价已变化，请重新确认"
			var n=mini(int(rec.fruit),10)
			var total=n*unit
			if s.money>LIMIT-total-40:return "钱袋已满"
			rec.fruit-=n
			s.money+=total
			f.Seasons.sold(f,id,n)
			f.stat("sell",n,0)
			f.stat("garden_sales",n,1)
			note="售出「%s」×%d · +%d 星币"%[title,n,total]
		"select":
			if rec.get("seeds",0)<1:return "先育种或从留果中取种"
			d.active[id]=line
			s.seed=id
			note="下次优先播种「%s」"%title
		"clear":
			if chosen(s,id)<0:return "未装入特种"
			d.active.erase(id)
			note="已收起特种，保存在苗圃中"
		_:return INVALID
	_rev(d)
	s.garden=d
	return note

static func tick(_f):pass

const Ink=preload("res://src/garden_ink.gd")
const Sheaves=preload("res://src/sheaves.gd")
const PAPER="fff0c9"
const DEEP="204e48"
const BRASS="c78a41"
const PALE="b7ebcf"
const PALETTE=["sky","gold","dark"]
var requested=[]
var _filter=-1
var _page=0
var _id=""
var _tier=0
var _parents=[0,1]
var _stamp_seen=-1
var _editing=false
var _icons={}

func reset():
	_filter=-1
	_page=0
	_id=""
	_tier=0
	if requested is Array and requested.size()==2 and requested[0] is String and requested[0] in Catalog.NAMES:
		_id=requested[0]
		_tier=int(requested[1]) if _integer(requested[1],2) else -1
	requested=[]
	_parents=[0,1]
	_stamp_seen=-1
	_editing=false

func _ink(id,line:=-1):
	var key=_key(id,line)
	if not _icons.has(key):
		# Only retain one spread of the book plus a few recent specimens.
		if _icons.size()>=32:_icons.erase(_icons.keys()[0])
		_icons[key]=Sheaves.new().icon(id,line)
	return _icons[key]

func _ready_list(f):
	var list=[]
	for id in Catalog.ALL:
		if f.s.bank[id].size()>=2:list.append(id)
	return list

func _filtered(f):
	if _filter==4:return _ready_list(f)
	var list=[]
	for id in Catalog.ALL:
		if f.crops[id].season==_filter:list.append(id)
	return list

func _set_id(f,id):
	_id=id
	_parents=[0,1]
	_stamp_seen=_stamp(f.s,id)
	_editing=false
	_tier=chosen(f.s,id)
	if _tier<0:
		_tier=0
		for i in 3:
			if entry(f.s,id,i).get("picks",0):_tier=mini(i+1,2)

func _go(a,what,value):
	var f=a.farm
	match what:
		"filter":
			_filter=value
			_page=0
			var ids=_filtered(f)
			if ids:_set_id(f,ids[0])
		"page":
			_page=value
			_set_id(f,_filtered(f)[value*9])
		"crop":_set_id(f,value)
		"line":
			_tier=value
			_editing=false
		"parents":_editing=not _editing
		"parent":
			if _parents.has(value):_parents.erase(value)
			else:
				if _parents.size()==2:_parents.pop_front()
				_parents.append(value)
	a.refresh(false)

func _command(a,op):
	var pair=_parents if _parents.size()==2 else [0,0]
	return a.do.bind("garden",args_for(a.farm,op,_id,_tier,pair[0],pair[1]))

func _paper(u,parent,bg:=PAPER,padding:=10,gap:=7):
	var p=u.fill(u.panel(parent,u.frame(bg,BRASS,13,2,3,padding)))
	return u.v(p,gap)

func _button(u,row,text,callback,kind:="cream",icon:="",height:=46):
	var btn=u.fill(u.btn(row,text,callback,icon,kind,0,height))
	btn.add_theme_font_size_override("font_size",17)
	return btn

func _collection(u,f,parent):
	var panel=u.panel(parent,u.frame(DEEP,"142f2b",14,2,3,12))
	panel.custom_minimum_size.x=434
	var left=u.v(panel,7)
	var title=u.h(left,6)
	u.sprite(title,"leaf",27)
	u.label(title,"种质图鉴",20,"ffeca7")
	u.space(title)
	var total=0
	for id in Catalog.ALL:total+=int(f.s.stats.get("harvest_"+id,0)>0)
	u.label(title,"收获 %d / 108    育成 %d / 324"%[total,f.s.get("garden",BLANK).books.size()],16,PALE)
	return left

func _species_button(a,parent,id):
	var f=a.farm
	var u=a.ui
	var selected=id==_id
	var card=_button(u,parent,"",_go.bind(a,"crop",id),"gold" if selected else "cream","",92)
	card.custom_minimum_size.x=127
	card.set_meta("tip",f.crops[id].name+" · 亲本 %d 份"%f.s.bank[id].size())
	var stack=u.v(card,0)
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.offset_top=1
	stack.offset_bottom=-5
	stack.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var art=TextureRect.new()
	art.texture=_ink(id)
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size.y=59
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stack.add_child(art)
	var count=0
	for i in 3:count+=int(not entry(f.s,id,i).is_empty())
	var name=f.crops[id].name
	if count:name+=" · %d"%count
	u.center(u.label(stack,name,17,INK))
	var stock=f.s.bank[id].size()
	if stock>=2:
		var seal=u.panel(card,u.frame("31765e","215342",7,1,0,4))
		seal.position=Vector2(9,8)
		seal.mouse_filter=Control.MOUSE_FILTER_IGNORE
		u.label(seal,"%d"%stock,13,PAPER)

func _shelf(a,parent):
	var u=a.ui
	var f=a.farm
	var col=_collection(u,f,parent)
	var row=u.h(col,6)
	for i in 5:
		var label="有样" if i==4 else f.seasons[i]+"季"
		var button=_button(u,row,label,_go.bind(a,"filter",i),"gold" if _filter==i else "green","",43)
		button.disabled=_ready_list(f).is_empty() if i==4 else not _has_season(f,i)
	var ids=_filtered(f)
	var total=maxi(1,ceili(ids.size()/9.))
	_page=clampi(_page,0,total-1)
	var grid=u.grid(col,3)
	grid.add_theme_constant_override("h_separation",6)
	grid.add_theme_constant_override("v_separation",6)
	for id in ids.slice(_page*9,_page*9+9):
		_species_button(a,grid,id)
	var pager=u.h(col,8)
	_button(u,pager,"上一页",_go.bind(a,"page",posmod(_page-1,total)),"green","",43).disabled=total<=1
	u.label(pager,"%d  /  %d"%[_page+1,total],18,"ffefb9")
	_button(u,pager,"下一页",_go.bind(a,"page",posmod(_page+1,total)),"green","",43).disabled=total<=1
	u.center(u.label(col,"角标为可用亲本数，手收特种后可留果取种",16,PALE))

func _has_season(f,season):
	for id in Catalog.ALL:
		if int(f.crops[id].season)==season:return true
	return false

func _amount(n):
	if n>=100000000:return "%.1f亿"%(n/100000000.)
	if n>=100000:return "%.1f万"%(n/10000.)
	return str(int(n))

func _plate(a,col,b):
	var u=a.ui
	var f=a.farm
	var s=f.s
	var crop=f.crops[_id]
	var panel=u.panel(col,u.frame(DEEP,"173630",11,2,2,7))
	var top=u.h(panel,6)
	var view=Ink.new()
	view.init(_ink(_id,_tier),_tier,not b.is_empty(),u.reduced)
	top.add_child(view)
	var info=u.fill(u.v(top,4))
	var title=u.h(info,4)
	u.label(title,crop.name,22,"fff0be")
	u.space(title)
	u.sprite(title,"coin",24)
	u.label(title,"留果 %s / 份"%_amount(quote(f,_id,_tier)),16,"fdd371")
	var subtitle="%s季  ·  %d 秒  ·  产量 %d  ·  亲本 %d/8"%[f.seasons[int(crop.season)],crop.seconds,crop["yield"],s.bank[_id].size()]
	u.label(info,subtitle,16,PALE)
	var seed="seed_"+_id
	var active=chosen(s,_id)
	var n=int(s.inv.get(seed,0))+s.strains[_id].size()
	var status="普通及优选种 %s 粒"%_amount(n)
	if active>=0:status="优先播下「%s」 ×%s"%[Catalog.NAMES[_id][active],_amount(entry(s,_id,active).seeds)]
	u.label(info,status,17,"ffeca7")
	var controls=u.h(info,6)
	var cost=f.price(seed,true)*2
	_button(u,controls,"买 2 粒 · %d"%cost,a.do.bind("trade",[seed,2,1]),"gold").disabled=s.money<cost
	_button(u,controls,"去播种",a.equip.bind(seed),"green","seed").disabled=n<=0 and active<0

func _tabs(a,col):
	var u=a.ui
	var tabs=u.h(col,6)
	for i in 3:
		var name=Catalog.NAMES[_id][i]
		var kind=PALETTE[i] if i==_tier else "cream"
		var prefix=["Ⅰ","Ⅱ","Ⅲ"][i]
		var btn=_button(u,tabs,prefix+"  "+name,_go.bind(a,"line",i),kind)
		btn.set_meta("tip",LINE[i]+"种")

func _line_info(a,col,b):
	var f=a.farm
	var u=a.ui
	var s=f.s
	var title=u.h(col,5)
	var label=LINE[_tier]+"种"
	var perk=["生长 +%d%%"%_speed(_id),"手收多得 2 份","手收多留 1 果"][_tier]
	u.label(title,label+"  ·  "+perk,19,TEAL)
	u.space(title)
	u.label(title,"已登记" if b else "未登记",16,GOLD)
	var weather=CONDITIONS[window(_id,_tier)]
	var extra="、产量 +1" if _tier==1 else ""
	u.label(col,"%s再加速 25%%，手收时留果 +1%s。"%[weather,extra],16,MUTED,true)
	var donor=partner(_id,_tier)
	var pair=_parents if _parents.size()==2 else [0,0]
	var why=blocked(f,_id,_tier,pair[0],pair[1])
	var enough=donor=="" or s.inv.get(donor,0)>0
	var row=u.h(col,7)
	var sample="亲本 %d + %d"%[pair[0]+1,pair[1]+1] if s.bank[_id].size()>=2 and pair[0]!=pair[1] else "选择亲本"
	_button(u,row,sample,_go.bind(a,"parents",0),"cream","flask").disabled=s.bank[_id].size()<2
	if donor:
		var cost=f.price(donor,true)
		var text=f.items[donor].name+" ×1" if enough else "购入 %d"%cost
		var material=_button(u,row,text,a.do.bind("trade",[donor,1,1]),"cream" if enough else "gold",donor)
		material.disabled=enough or s.money<cost
	var price=fee(f,_id,_tier)
	var register=_button(u,row,"育成 3 粒 · %d"%price,_command(a,"register"),"green")
	register.disabled=why!=""
	if not why:why="将用所选亲本"+("和 1 份"+f.crops[donor].name if donor else "")+"，培育 3 粒同基因特种。"
	u.label(col,why,16,GOLD if register.disabled else TEAL,true)
	if not b:
		var footer=_paper(u,col,"f7e3b5",8,3)
		u.label(footer,"育种札记",17,GOLD)
		u.label(footer,"收获两株同种作物留样。登记后在田里播种，亲手收获即可解锁下一代。机器收普通果，不留特种果。",16,INK,true)
		return
	var stash=u.h(col,7)
	u.label(stash,"种子 %s   留果 %s   手收 %s"%[_amount(b.seeds),_amount(b.fruit),_amount(b.picks)],17,TEAL)
	u.space(stash)
	u.label(stash,f.gene_name(b.genes),16,MUTED)
	var acts=u.h(col,6)
	if chosen(s,_id)==_tier:
		_button(u,acts,"收起特种",_command(a,"clear"),"plain")
	else:
		_button(u,acts,"装入种袋",_command(a,"select"),"green").disabled=b.seeds<1
	_button(u,acts,"取种 ×2",_command(a,"save"),"cream").disabled=b.fruit<1
	var n=mini(10,int(b.fruit))
	var sell="售 %d · %s"%[n,_amount(n*quote(f,_id,_tier))] if n else "无留果"
	_button(u,acts,sell,_command(a,"sell"),"gold").disabled=not n

func _breeder(a,col):
	var u=a.ui
	var f=a.farm
	var bank=f.s.bank[_id]
	u.label(col,"甲传丰产，乙传早熟，耐旱取优。点已选样本可取消。",16,MUTED,true)
	var samples=u.grid(col,4)
	samples.add_theme_constant_override("h_separation",6)
	samples.add_theme_constant_override("v_separation",6)
	for i in bank.size():
		var k=_parents.find(i)
		var prefix=["甲","乙"][k] if k>=0 else str(i+1)
		var btn=_button(u,samples,prefix+"\n"+f.gene_name(bank[i]),_go.bind(a,"parent",i),"green" if k>=0 else "cream","",60)
		btn.add_theme_font_size_override("font_size",15)
	if _parents.size()==2 and _parents.max()<bank.size():
		var genes=cross(bank[_parents[0]],bank[_parents[1]],_tier)
		u.label(col,"后代 "+f.gene_name(genes)+"  ·  "+f.gene_info(genes),16,TEAL,true)
	else:u.label(col,"选两份留样，预览后代性状。",16,TEAL)
	_button(u,col,"返回育种台",_go.bind(a,"parents",0),"green")

func render(a,_name,body):
	var f=a.farm
	var s=f.s
	var u=a.ui
	if not _id or _id not in Catalog.NAMES:
		_set_id(f,s.seed if s.seed in Catalog.NAMES else "wheat")
	if _filter<0:
		if _tier<0:_set_id(f,_id)
		_filter=int(f.crops[_id].season)
		_page=floori(_filtered(f).find(_id)/9.)
	if _stamp_seen!=_stamp(s,_id):
		_stamp_seen=_stamp(s,_id)
		_parents=[0,1]
	if _filter==4 and _ready_list(f).is_empty():_filter=int(f.crops[_id].season)
	var row=u.h(body,10)
	_shelf(a,row)
	var col=_paper(u,row,PAPER,11,7)
	var b=entry(s,_id,_tier)
	_plate(a,col,b)
	_tabs(a,col)
	if _editing:_breeder(a,col)
	else:_line_info(a,col,b)
