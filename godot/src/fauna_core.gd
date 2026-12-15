extends "res://src/fauna_catalog.gd"
## Farm-owned records. Species indices are stable and JSON keys canonical.
## All costs, useful actions and results are resolved on the farm authority.
## The client supplies a stopped hand coordinate, never a claimed catch size.
const RANGE=["水车牧坡","芦苇禽舍","果园驿站","榛子森林","白鹭浅滩","雪松山脊","雨竹园","琥珀草原"]
const WATERS=["水轮溪","莲花塘","青石湖","潮汐湾","珊瑚花园","风帆外海","极光冰湾","发条海沟"]
const BAITS=["麦粒","小虾","藻叶","银梭"]
const WATCH=["晨间","日间","黄昏","夜间"]
const MOTION=["缓游","巡游","回旋","冲刺"]
const TRACE=["足印","落叶","水声","鸣叫"]
const MAXIMUM=9007199254740991
const REV=1000000
const BLANK={"rev":0,"date":0,"stock":{},"wild":{},"school":{},"graze":-1,"trail":-1,"tank":[]}
const BAD="万灵牧场 · 操作无效"

static func state(s):
	return s.get("fauna",BLANK)

static func _number(v,lo=0,hi=MAXIMUM):
	return (v is int or v is float) and v>=lo and v<=hi and int(v)==v

static func _keys(records,lo,hi):
	if not records is Dictionary or records.size()>hi-lo+1:return false
	for k in records:
		if not k is String or k.length()>3 or str(int(k))!=k or int(k)<lo or int(k)>hi:return false
		if not records[k] is Array:return false
	return true

static func valid(s):
	if not s is Dictionary:return false
	if not s.has("fauna"):return true
	var d=s.fauna
	if not d is Dictionary or d.size()!=BLANK.size() or not _number(s.get("day"),1):return false
	if not _number(d.get("rev"),0,REV-1) or not _number(d.get("date"),1,s.day):return false
	if not _keys(d.get("stock"),0,23) or not _keys(d.get("wild"),24,BEASTS.size()-1) or not _keys(d.get("school"),0,FISH.size()-1):return false
	if not _number(d.get("graze"),-1,23) or not _number(d.get("trail"),-1,BEASTS.size()-1):return false
	if d.graze!=-1 and not d.stock.has(str(int(d.graze))):return false
	for k in d.stock:
		var p=d.stock[k]
		# Herd size, bond, last brushing, last feed, last birth, stored output.
		if p.size()!=6 or not _number(p[0],1,4) or not _number(p[1],0,12) or not _number(p[5],0,99):return false
		for j in [2,3,4]:
			if not _number(p[j],0,s.day):return false
		if (p[0]>1)!=(p[4]>0) or (p[5]>0 and p[3]==0):return false
	for k in d.wild:
		# Visits, familiarity, last encounter, last offering.
		var p=d.wild[k]
		if p.size()!=4 or not _number(p[0],1) or not _number(p[1],1,12) or not _number(p[2],1,s.day) or not _number(p[3],0,p[2]):return false
	if d.trail!=-1 and d.wild.get(str(int(d.trail)),[0,0])[1]<3:return false
	if not d.get("tank") is Array or d.tank.size()>4:return false
	var used={}
	for j in d.tank:
		if not _number(j,0,FISH.size()-1) or int(j) in used or not d.school.has(str(int(j))):return false
		used[int(j)]=true
	for k in d.school:
		# Captures, record in cm, latest size, last day observed.
		var p=d.school[k]
		if p.size()!=4 or not _number(p[0],1) or not _number(p[1],1,FISH[int(k)][8]) or not _number(p[2],1,p[1]) or not _number(p[3],1,s.day):return false
	return true

static func watch(s):
	if s.hour>=5. and s.hour<10.:return 0
	if s.hour>=10. and s.hour<17.:return 1
	if s.hour>=17. and s.hour<21.:return 2
	return 3

static func ticket(d):
	var unique={}
	var price=0
	for j in d.tank:
		var i=int(j)
		unique[i/16]=true
		price+=2+int(d.school[str(i)][1]>=FISH[i][8]*.85)
	return price+3*unique.size()

static func tick(f):
	var s=f.s
	if not s.has("fauna") or s.fauna.date==s.day:return
	var d=s.fauna
	d.date=int(s.day)
	var coin=ticket(d)
	if coin:
		s.money=mini(MAXIMUM,int(s.money)+coin)
		f.stat("tide_ticket",coin,0)
	if d.trail!=-1:
		var item=BEASTS[int(d.trail)][5]
		s.inv[item]=mini(MAXIMUM,int(s.inv.get(item,0))+1)
		f.stat("wild_visit",1,0)
	d.rev=(int(d.rev)+1)%REV

static func track(day,i):
	# A countable path of three to five tracks, with no repeated adjacent cue.
	var n=3+(i-24)/16
	var steps=[]
	var v=(int(day)%1000000*37+int(i)*523+int(i)*int(i)*7)%65521
	for j in n:
		v=(v*251+41)%65521
		var q=v%4
		if j and steps.back()==q:q=(q+1+v%3)%4
		steps.append(q)
	return steps

static func encode(steps):
	var v=1
	for step in steps:v=v*4+step
	return v

static func needed(i):
	return maxi(0,(int(i)/16-2)*2)

static func target(d,i,day):
	return 217+(int(day)%REV*37+i*227+int(d.school.get(str(i),[0])[0])%REV*71)%562

static func radius(s,i,bait):
	var q=FISH[i]
	return 105-q[7]*18+(54 if bait==q[5] else 0)+(28 if watch(s)==q[6] else 0)

static func catch_item(i):
	# Survey shots for protected, ornamental and fictional life. Other fish
	# go into existing kitchen grades, preserving the exact species in the log.
	if i in [5,32,96]:return "trout"
	if i in [0,1,3,4,7,19,20,21,22,23,24,34,35,37,40,41,42,43,44,48,49,50,51,52,53,54,82,83,97,98]:return "fish"
	return ""

static func _record(f,d):
	f.stat("fauna_record",1,8)
	# Discovered groups fund travel and farming.
	var n=d.stock.size()+d.wild.size()+d.school.size()
	if n%8:return ""
	var bonus=40+n/2
	f.s.money=mini(MAXIMUM,int(f.s.money)+bonus)
	f.stat("fauna_badge",1,10)
	return " · 研究金 +%d"%bonus

static func _award(f,item,n):
	f.s.inv[item]=mini(MAXIMUM,int(f.s.inv.get(item,0))+n)

static func execute(f,args):
	if not args is Array or args.size()!=6 or not args[0] is String:return BAD
	for n in range(1,6):
		if not _number(args[n],0,REV-1):return BAD
	var s=f.s
	if args[4]!=state(s).rev or args[5]!=int(s.day)%REV:return "牧场记录有变化，请核对后重试"
	var op=args[0]
	var i=int(args[1])
	var opt=int(args[2])
	var value=int(args[3])
	var k=str(i)
	var day=int(s.day)
	var d=state(s).duplicate(true)
	if not d.date:d.date=day
	var answer=""
	if op in ["adopt","brush","feed","birth","collect","graze"]:
		if i>=24 or value or opt>int(op=="feed"):return BAD
		var b=BEASTS[i]
		var p=d.stock.get(k,[1,0,0,0,0,0])
		if op!="adopt" and not d.stock.has(k):return "请先领养"
		match op:
			"adopt":
				if d.stock.has(k):return "已领养"
				if s.money<b[6]:return "星币不足"
				s.money=int(s.money)-b[6]
				d.stock[k]=p
				if d.graze==-1:d.graze=i
				f.stat("fauna_adopt",1,6)
				answer=b[0]+"在牧场安家了"+_record(f,d)
			"brush":
				if p[2]==day:return "今天已照护"
				p[2]=day
				p[1]=mini(12,int(p[1])+1)
				f.stat("fauna_groom",1,1)
				answer=b[0]+"亲近了你"
			"feed":
				if p[3]==day:return "今天已经喂过了"
				var qty=int(p[0])
				var bond=mini(12,int(p[1])+2-opt)
				var produce=qty+int(p[2]==day)+int(bond>=8)+int(watch(s)==b[7])
				if p[5]+produce>99:return "产物篮已满，先取走产物"
				if opt:
					if s.money<qty*10:return "星币不足"
					s.money=int(s.money)-qty*10
				else:
					if s.inv.get(b[4],0)<qty:return "还缺"+f.items[b[4]].name
					f._gain(b[4],-qty)
				p[3]=day
				p[1]=bond
				p[5]=int(p[5])+produce
				f.stat("fauna_feed",1,3)
				answer="产物篮新增 "+f.items[b[5]].name+" ×%d"%produce
			"birth":
				if p[0]>=4:return "已经住满四席"
				if p[4]==day or p[1]<5 or p[3]!=day:return "亲密满五点，喂过后每天繁育一次"
				if s.inv.get(b[4],0)<2:return "请备好两份"+f.items[b[4]].name
				f._gain(b[4],-2)
				p[0]=int(p[0])+1
				p[1]=int(p[1])-3
				p[4]=day
				f.stat("fauna_birth",1,9)
				answer="新成员来到牧场 · 下次多产一份"
			"collect":
				if not p[5]:return "产物篮还是空的"
				_award(f,b[5],int(p[5]))
				f.stat("fauna_output",int(p[5]),1)
				answer=f.items[b[5]].name+" ×%d 已入背包"%p[5]
				p[5]=0
			"graze":
				d.graze=i if d.graze!=i else -1
				answer=b[0]+("已回到栏舍" if d.graze==-1 else "在星穗谷散步")
	elif op in ["track","offer","trail"]:
		if i<24 or i>=BEASTS.size() or opt or (op!="track" and value):return BAD
		var b=BEASTS[i]
		var p=d.wild.get(k,[0,0,0,0])
		if op!="track" and not d.wild.has(k):return "先找到它的足迹"
		match op:
			"track":
				if p[2]==day:return "今天已经留影过了"
				if p[0]>=MAXIMUM:return "记录已满"
				if value!=encode(track(day,i)):return "足迹不匹配，请再观察一下"
				if s.energy<2:return "留影需要两点体力"
				s.energy=int(s.energy)-2
				p[0]=int(p[0])+1
				p[1]=mini(12,int(p[1])+1+int(watch(s)==b[7]))
				p[2]=day
				d.wild[k]=p
				f.stat("fauna_track",1,4)
				s.money=mini(MAXIMUM,int(s.money)+8)
				answer="留影成功 · 星币 +8"
				if p[0]==1:answer+=_record(f,d)
			"offer":
				if p[2]!=day or p[3]==day:return "当天留影后可支援栖地一次"
				if s.inv.get(b[4],0)<1:return "需要 "+f.items[b[4]].name
				f._gain(b[4],-1)
				_award(f,b[5],1)
				p[3]=day
				p[1]=mini(12,int(p[1])+2)
				f.stat("fauna_offer",1,2)
				answer="栖地补给完成 · 站长送来"+f.items[b[5]].name
			"trail":
				if p[1]<3:return "熟悉度达到三点才能邀请"
				d.trail=i if d.trail!=i else -1
				answer=b[0]+("回到野外了" if d.trail==-1 else "将在星穗谷探访，每天捎来一份回礼")
	elif op in ["cast","slow","show"]:
		if i>=FISH.size() or opt>3 or value>1000:return BAD
		var q=FISH[i]
		if op=="show":
			if opt or value or not d.school.has(k):return BAD
			var found=-1
			for j in d.tank.size():
				if d.tank[j]==i:found=j
			if found!=-1:
				d.tank.remove_at(found)
				answer="已收回幻灯片"
			else:
				if d.tank.size()>=4:return "展位已满，到潮汐馆收回一张"
				d.tank.append(i)
				answer=q[0]+"在潮汐馆展出了"
		else:
			if needed(i)>d.school.size():return "先在近水域记录 %d 种水生生物"%needed(i)
			var auto=op=="slow"
			if auto and (opt or value):return BAD
			var fee=5 if auto else 2
			if s.energy<fee:return "体力不足 · 需要 %d 点"%fee
			var p=d.school.get(k,[0,0,0,0])
			if p[0]>=MAXIMUM:return "记录已满"
			var delta=absi(target(d,i,day)-value)
			var span=radius(s,i,opt)
			s.energy=int(s.energy)-fee
			if not auto and delta>span:
				f.stat("fauna_escape",1,0)
				answer="错过了 · 指针进入金色区域时再按一次"
			else:
				var score=0.32 if auto else 1.-float(delta)/span
				var cm=maxi(1,roundi(q[8]*(.42+.58*score)))
				var prize=4+i/16+roundi(score*6)+int(watch(s)==q[6])*3
				s.money=mini(MAXIMUM,int(s.money)+prize)
				p[0]=int(p[0])+1
				p[1]=maxi(cm,int(p[1]))
				p[2]=cm
				p[3]=day
				d.school[k]=p
				var id=catch_item(i)
				f.stat("fauna_water",1,4)
				if id:
					_award(f,id,1)
					f.stat("fish",1,3)
					if s.has("catches"):s.catches[id]=mini(MAXIMUM,int(s.catches.get(id,0))+1)
				answer=q[0]+" %d 厘米 · "%cm+("已留影" if not id else f.items[id].name+" +1")+" · 星币 +%d"%prize
				if p[0]==1:answer+=_record(f,d)
	else:return BAD
	d.rev=(int(d.rev)+1)%REV
	s.fauna=d
	return answer

static func args_for(s,op,i,opt=0,value=0):
	return [op,i,opt,value,int(state(s).rev),int(s.day)%REV]
