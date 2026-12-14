extends "res://src/fauna_core.gd"
## Keeper's field journal. Selection is local to each player; only actions
## touch the shared save. Current pages remember one animal per habitat.
const Lens=preload("res://src/fauna_ink.gd")
const TABS=["牧养","寻踪","垂钓","潮汐馆"]
const FIRST=[0,24,0]
const COUNT=[24,40,128]
const TEAL="256656"
const OCHRE="97462a"
var _tab=0
var _at=[0,24,0]
var _bait=0
var _steps=[]
var _date=0
var requested=-1
var _map=false

func reset():
	_map=false
	_tab=0
	_at=[0,24,0]
	_bait=0
	_steps.clear()
	if requested>=0 and requested<BEASTS.size()+FISH.size():
		_tab=0 if requested<24 else 1 if requested<BEASTS.size() else 2
		_at[_tab]=requested-BEASTS.size() if _tab==2 else requested
	requested=-1

func _visit(a,tab,i=-1):
	_map=false
	_tab=tab
	if i>=0:_at[_tab]=i
	_steps.clear()
	a.refresh(false)

func _choose(a,bait):
	_bait=bait
	a.refresh(false)

func _follow(a,i,step):
	if _date!=a.farm.s.day or _tab!=1 or i!=_at[1]:
		_steps.clear()
		a.refresh()
		return
	var clues=track(_date,i)
	if clues[_steps.size()]!=step:
		_steps.clear()
		a.toast("小路走偏了 · 从第一处足迹再试试")
	elif _steps.size()+1==clues.size():
		var value=encode(_steps+[step])
		_steps.clear()
		a.do("fauna",args_for(a.farm.s,"track",i,0,value))
		return
	else:_steps.append(step)
	a.refresh()

func _cast(a,lens,args):
	if is_instance_valid(lens) and lens.is_inside_tree() and not lens.reeling:
		lens.reeling=true
		args[3]=lens.hand
		# Record the visible needle immediately, defer only the panel rebuild.
		a.do.call_deferred("fauna",args)

func _flip_map(a):
	_map=not _map
	a.refresh(false)

func _destinations(a,v,records):
	var u=a.ui
	var waters=_tab==2
	var heading=u.h(v,6)
	u.label(heading,"选择水域" if waters else "选择栖地",23)
	u.space(heading)
	u.btn(heading,"返回",_flip_map.bind(a),"","plain",82,40)
	var base=FIRST[_tab]
	var n=16 if waters else 8
	var chart=u.v(v,1 if waters else 5)
	for j in COUNT[_tab]/n:
		var i=base+j*n
		var count=0
		for k in n:count+=int(records.has(str(i+k)))
		var habitat=WATERS[j] if waters else RANGE[i/8]
		var style="green" if _at[_tab]/n==i/n else "cream"
		if waters:
			var line=u.h(chart,5)
			u.fill(u.label(line,"%s  %d/16"%[habitat,count],17))
			for side in 2:
				u.btn(line,"前八种" if not side else "后八种",_visit.bind(a,2,i+8*side),"",style,108,41)
		else:
			_button(a,chart,"%s      %d / 8"%[habitat,count],_visit.bind(a,_tab,i),style,"leaf")


func _button(a,h,title,cb,kind="cream",icon="",enabled=true,height=47):
	var b=a.ui.fill(a.ui.btn(h,title,cb,icon,kind,0,height))
	b.disabled=not enabled
	return b

func _press(a,h,title,op,i,kind="green",icon="",enabled=true,opt=0):
	return _button(a,h,title,a.do.bind("fauna",args_for(a.farm.s,op,i,opt)),kind,icon,enabled)

func _notice(u,v,title,ink=TEAL):
	return u.label(v,title,17,ink,true)

func _paper(u,row):
	var p=u.fill(u.panel(row,u.frame("ffefc8","bc7940",14,2,3,14)))
	return u.v(p,8)

func _header(u,v,q,detail):
	var h=u.h(v,6)
	u.label(h,q[0],25,"523025")
	u.space(h)
	u.label(h,detail,17,TEAL)
	u.label(v,q[-1],18,"80502d",true)

func render(a,_page,body):
	var s=a.farm.s
	var u=a.ui
	var d=state(s)
	if _date!=s.day:
		_date=int(s.day)
		_steps.clear()
	var tabs=u.h(body,7)
	var groups=[d.stock,d.wild,d.school,d.tank]
	for t in 4:
		var count=[24,40,128,4][t]
		_button(a,tabs,"%s  %d/%d"%[TABS[t],groups[t].size(),count],_visit.bind(a,t),"green" if _tab==t else "cream",["egg","leaf","fish","star"][t],true,46)
	var clock=u.center(u.label(u.panel(tabs,u.frame("f8d693","89482a",10,2,3,8)),"%s · 体力 %d"%[WATCH[watch(s)],s.energy],17,TEAL))
	var row=u.h(body,10)
	var left=u.v(u.panel(row,u.frame("714531","4e3028",14,2,3,8)),4)
	var right=_paper(u,row)
	var lens=Lens.new()
	lens.setup(a,_tab,0 if _tab==3 else _at[_tab],_bait)
	lens.clock_label=clock
	if _tab==3:
		left.add_child(lens)
		_exhibit(a,left,right,d)
		return
	var i=_at[_tab]
	var items=FISH if _tab==2 else BEASTS
	var habitat=WATERS[i/16] if _tab==2 else RANGE[i/8]
	var num=(i-FIRST[_tab])/8
	var total=COUNT[_tab]/8
	var pager=u.h(left,6)
	var off=i-FIRST[_tab]
	u.btn(pager,"上页",_visit.bind(a,_tab,FIRST[_tab]+posmod(off-8,COUNT[_tab])),"","gold",74,41)
	_button(a,pager,"%s  %02d/%02d · 换区"%[habitat,num+1,total],_flip_map.bind(a),"green","",true,41)
	u.btn(pager,"下页",_visit.bind(a,_tab,FIRST[_tab]+posmod(off+8,COUNT[_tab])),"","gold",74,41)
	left.add_child(lens)
	for r in 4:
		var h=u.h(left,5)
		for c in 2:
			var j=i-i%8+r*2+c
			var known=groups[_tab].has(str(j))
			_button(a,h,items[j][0],_visit.bind(a,_tab,j),"green" if j==i else "plain" if known else "cream","star" if known else "",true,41)
	if _map:
		_destinations(a,right,groups[_tab])
		return
	match _tab:
		0:_herd(a,right,d,i)
		1:_watching(a,right,d,i)
		2:_water(a,right,d,i,lens)

func _herd(a,v,d,i):
	var u=a.ui
	var f=a.farm
	var s=f.s
	var b=BEASTS[i]
	var active=d.stock.has(str(i))
	var p=d.stock.get(str(i),[1,0,0,0,0,0])
	var food=f.items[b[4]].name
	var produce=f.items[b[5]].name
	_header(u,v,b,"亲密 %d / 12   ·   家族 %d / 4"%[p[1],p[0]] if active else "领养许可 · %d 星币"%b[6])
	var detail=u.v(u.panel(v,u.frame("f5d99b","d19a5a",9,1,0,10)),4)
	var h=u.h(detail,8)
	u.sprite(h,b[4],32)
	u.label(h,"偏爱%s ×%d  ·  库存 %d"%[food,p[0],s.inv.get(b[4],0)],18)
	h=u.h(detail,8)
	u.sprite(h,b[5],32)
	u.label(h,"产出%s  ·  %s喂食多一份"%[produce,WATCH[b[7]]],18)
	if not active:
		_notice(u,v,"每天先照护再喂食，可额外获得一份产物。喜欢的食物增加两点亲密，混合饲料增加一点。")
		_notice(u,v,"亲密满 5 可繁育，满 8 产量再加一份。还可邀请伙伴来农庄散步。",OCHRE)
		_press(a,v,"领养%s   ·   %d 星币"%[b[0],b[6]],"adopt",i,"green",b[5])
		return
	h=u.h(v,8)
	_press(a,h,"已照护" if p[2]==s.day else "照护  +1","brush",i,"green","heart",p[2]!=s.day)
	_press(a,h,"收回伙伴" if d.graze==i else "放牧散步","graze",i,"cream")
	h=u.h(v,8)
	if p[3]!=s.day:
		_press(a,h,"喂%s ×%d"%[food,p[0]],"feed",i,"green",b[4])
		_press(a,h,"混合粮 · %d 币"%(p[0]*10),"feed",i,"plain","",true,1)
	else:
		_notice(u,h,"今天已经吃饱了，明天再来。")
	_press(a,v,"取走%s ×%d"%[produce,p[5]] if p[5] else "产物篮已空","collect",i,"gold",b[5],p[5]>0)
	_press(a,v,"繁育  ·  %s ×2  亲密 -3"%food if p[0]<4 else "家族已满员","birth",i,"cream","",p[0]<4 and p[1]>=5 and p[3]==s.day and p[4]!=s.day)
	_notice(u,v,"先照护再喂食，产量 +1。喂过且亲密 ≥5 可繁育。",OCHRE)

func _watching(a,v,d,i):
	var u=a.ui
	var s=a.farm.s
	var b=BEASTS[i]
	var p=d.wild.get(str(i),[0,0,0,0])
	var found=p[2]==s.day
	var food=a.farm.items[b[4]].name
	var gift=a.farm.items[b[5]].name
	_header(u,v,b,"留影 %d 次   ·   熟悉 %d / 12"%[p[0],p[1]])
	if not found:
		_notice(u,v,"按线索顺序追踪  ·  留影 −2 体力  ·  %s更亲近"%WATCH[b[7]])
		var path=u.h(v,4)
		var clues=track(s.day,i)
		for j in clues.size():
			var tone="377363" if j<_steps.size() else "a54c2c" if j==_steps.size() else "dfa554"
			var box=u.fill(u.panel(path,u.frame(tone,"864628",8,1,0,3)))
			u.center(u.label(box,TRACE[clues[j]],18,"ffefca" if j<=_steps.size() else "614229"))
		var choices=u.h(v,6)
		for t in 4:_button(a,choices,TRACE[t],_follow.bind(a,i,t))
	else:
		_notice(u,v,"今日留影完成  ·  明天会留下新线索。")
	_notice(u,v,"留影后可支援栖地  ·  %s库存 %d  ·  回礼%s"%[food,s.inv.get(b[4],0),gift],OCHRE)
	_press(a,v,"今日已支援" if p[3]==s.day else "支援%s ×1  ·  熟悉 +2"%food,"offer",i,"gold",b[4],found and p[3]!=s.day)
	_press(a,v,"送回栖地" if d.trail==i else "邀请探访  ·  熟悉满 3","trail",i,"green","leaf",p[1]>=3)
	_notice(u,v,"一位受邀伙伴会来农庄，每天清晨送来一份回礼。")

func _water(a,v,d,i,lens):
	var u=a.ui
	var q=FISH[i]
	var p=d.school.get(str(i),[0,0,0,0])
	_header(u,v,q,"%s   ·   %s   ·   喜%s"%[WATCH[q[6]],MOTION[q[7]],BAITS[q[5]]])
	_notice(u,v,"留档 %d 次   ·   最近 %d 厘米   ·   纪录 %d 厘米"%[p[0],p[2],p[1]])
	if needed(i)>d.school.size():
		_notice(u,v,"航线尚未开放  ·  先在近水域记录 %d 种生物，已有 %d 种。"%[needed(i),d.school.size()],OCHRE)
		_button(a,v,"返回水轮溪",_visit.bind(a,2,0),"green","fish")
		return
	_notice(u,v,"挑选仿饵  ·  喜爱的仿饵和活跃时段会放宽金区。",OCHRE)
	var row=u.h(v,5)
	for t in 4:_button(a,row,BAITS[t],_choose.bind(a,t),"green" if t==_bait else "cream")
	var food=catch_item(i)
	_notice(u,v,"指针入金区时点画面或收线。越靠中心个体越大。"+("可获得"+a.farm.items[food].name+"。" if food else "仅留影放归。"))
	row=u.h(v,6)
	var capture=_cast.bind(a,lens,args_for(a.farm.s,"cast",i,_bait))
	var reel=_button(a,row,"收线 · 2 体力",Callable(),"gold","fish")
	reel.pressed.connect(capture)
	var touch=Button.new()
	touch.flat=true
	touch.focus_mode=Control.FOCUS_NONE
	touch.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for key in ["normal","hover","pressed","focus"]:touch.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	lens.add_child(touch)
	touch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch.pressed.connect(capture)
	_press(a,row,"稳钓 · 5 体力","slow",i,"cream")
	var shown=false
	for n in d.tank:shown=shown or n==i
	_press(a,v,"收回幻灯片" if shown else "在潮汐馆展出" if p[0] else "首次记录后可展出","show",i,"sky","star",p[0]>0)
	_notice(u,v,"稳钓必定成功。展出不同水域的纪录能增加票房。",OCHRE)

func _exhibit(a,left,v,d):
	var u=a.ui
	var n=d.stock.size()+d.wild.size()+d.school.size()
	u.center(u.label(left,"潮汐馆   ·   黄铜幻灯机",23,"ffe9b0"))
	u.center(u.label(left,"明早票房  +%d 星币"%ticket(d),19,"ffe9b0"))
	u.label(v,"馆藏手记   %d / %d"%[n,BEASTS.size()+FISH.size()],25)
	_notice(u,v,"每 8 种新记录可得研究金。每日展出每种 2 币，纪录达体长上限的 85% 多得 1 币，每片不同水域另加 3 币。")
	for j in 4:
		var row=u.h(v,6)
		if d.tank.size()>j:
			var i=int(d.tank[j])
			_button(a,row,"%s  ·  %d 厘米"%[FISH[i][0],d.school[str(i)][1]],_visit.bind(a,2,i),"green")
			u.btn(row,"收回",a.do.bind("fauna",args_for(a.farm.s,"show",i)),"","cream",88,46)
		else:_button(a,row,"空展位  ·  去垂钓",_visit.bind(a,2),"cream","fish")
	_notice(u,v,"放牧  ·  "+("暂无" if d.graze==-1 else BEASTS[int(d.graze)][0])+"     来访  ·  "+("暂无" if d.trail==-1 else BEASTS[int(d.trail)][0]),OCHRE)
