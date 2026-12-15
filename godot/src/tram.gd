extends RefCounted
## The surveyor draws a single continuous gauge through the valley. Layout and
## carriage position are authoritative. Sign and speed come from the bench.
const W = preload("res://src/world.gd")
const ORIGIN = Vector2i(-15,-3)
const SIZE = Vector2i(23,15)
const MAX_RAIL = 96
const JOBS = {"reap":"割台", "water":"喷头", "seed":"播种器", "music":"音锤"}
const LIMIT = 9007199254740991
const BLANK = {"route":[], "jobs":["reap","water"], "index":0, "step":1, "last_sign":1, "phase":0, "rev":0, "on":true, "laps":0, "worked":0, "journey":0}
const TRIAL = ["-6,1","-3,1","-3,2","-6,2","-6,3","-3,3","-3,5","2,5","2,3","4,3","4,1","2,1"]

static func state(s):
	return s.get("tram", BLANK)

static func cell(k):
	return Vector2i(k.get_slice(",",0).to_int(),k.get_slice(",",1).to_int())

static func key(pos):
	return W.key(pos.x,pos.y)

static func _int(n,lo,hi):
	return (n is int or n is float) and is_finite(n) and n>=lo and n<=hi and int(n)==n

static func valid(s):
	if not s.has("tram"):return true
	var d=s.tram
	if not d is Dictionary or d.size()!=BLANK.size():return false
	for k in BLANK:
		if not d.has(k):return false
	if not d.route is Array or d.route.size()>MAX_RAIL or not d.jobs is Array or d.jobs.size()>3 or not d.on is bool:return false
	if not _int(d.index,0,maxi(0,d.route.size()-1)) or not _int(d.rev,0,999999) or not _int(d.journey,0,2):return false
	if not (d.phase is int or d.phase is float) or not is_finite(d.phase) or d.phase<0 or d.phase>=150:return false
	if d.route.size()<2 and (d.phase!=0 or d.journey!=0):return false
	if not _int(d.laps,0,LIMIT) or not _int(d.worked,0,LIMIT):return false
	if not _int(d.step,-1,1) or not _int(d.last_sign,-1,1) or d.step==0 or d.last_sign==0:return false
	for job in d.jobs:
		if not job is String or job not in JOBS or d.jobs.count(job)>1:return false
	var prev
	for k in d.route:
		if not k is String or k.length()>7 or k.count(",")!=1:return false
		var pos=cell(k)
		if key(pos)!=k or not Rect2i(ORIGIN,SIZE).has_point(pos):return false
		if prev!=null and (pos-prev).length_squared()!=1:return false
		prev=pos
	return true

static func _extend(route,target):
	if not route:
		route.append(key(target))
		return true
	var p=cell(route.back())
	while p!=target:
		if route.size()>=MAX_RAIL:return false
		if p.x!=target.x:p.x+=signi(target.x-p.x)
		else:p.y+=signi(target.y-p.y)
		route.append(key(p))
	return true

static func _face_inward(d):
	if int(d.index)==0:d.step=1
	elif int(d.index)==d.route.size()-1:d.step=-1

static func execute(f,args):
	if not args is Array or args.size()!=5 or not args[0] is String or not args[1] is String:return "无效调度"
	if not _int(args[2],-1000000,1000000) or not _int(args[3],-1000000,1000000) or not _int(args[4],0,999999):return "无效调度"
	var s=f.s
	if s.planet!=0:return "先回星穗谷，再改田间轨道"
	var old=state(s)
	if args[4]!=old.rev:return "线路刚被改动，请再试一次"
	var d=old.duplicate(true)
	var msg=""
	var route=d.route
	match args[0]:
		"add":
			var pos=Vector2i(args[2],args[3])
			if not Rect2i(ORIGIN,SIZE).has_point(pos):return "请在谷地内铺轨"
			if route and key(pos)==route.back():return "这里已经是终点"
			if not _extend(route,pos):return "轨道已达 96 节，请回退几节"
			msg="已铺至 %d，%d"%[pos.x,pos.y]
		"demo":
			route.clear()
			for k in TRIAL:_extend(route,cell(k))
			d.index=0
			d.step=1
			msg="麦田穿梭线就绪"
		"back","erase":
			if not route:return "还没铺轨"
			if args[0]=="back":route.pop_back()
			else:route.clear()
			d.index=mini(int(d.index),maxi(0,route.size()-1))
			msg="收回铁轨"
		"toggle":
			d.on=not d.on
			msg="放开驻车闸" if d.on else "已驻车"
		"job":
			var id=args[1]
			if id not in JOBS:return "未知车厢"
			if id in d.jobs:
				d.jobs.erase(id)
				msg="已摘下"+JOBS[id]
			else:
				if d.jobs.size()>=3:return "最多三节，先摘下一节"
				d.jobs.append(id)
				msg="已接上"+JOBS[id]
		_:return "无效调度"
	if args[0] in ["add","demo","back","erase"]:
		d.phase=0.
		_face_inward(d)
		# Require a complete start -> far terminal -> start trip on one
		# unchanged route. Returning early must not count as a full lap.
		d.journey=1 if d.index==0 and d.route.size()>1 else 0
	d.rev=(int(old.rev)+1)%1000000
	s.tram=d
	return msg

static func speed(s):
	var rpm=float(s.get("clock",{}).get("traction",0))
	return rpm if s.planet==0 and state(s).on and state(s).route.size()>1 else 0

static func _service(f,d,k):
	var p=cell(k)
	var s=f.s
	for job in d.jobs:
		if job=="music":
			f.stat("rail_chime",1,0)
			continue
		var plot=s.plots.get(k)
		if not plot:continue
		match job:
			"reap":
				if not plot.id or plot.growth<1:continue
				var qty=int(f.crops[plot.id]["yield"])+int(plot.genes[0]>0)
				if s.inv.get(plot.id,0)>LIMIT-qty:continue
				var out=f._auto_harvest(p.x,p.y)
				if not out:continue
				for id in out:f._gain(id,out[id])
			"water":
				if not f._water(p.x,p.y):continue
				f.stat("water",1,0)
			"seed":
				if plot.id or s.inv.get("seed_"+s.seed,0)<1:continue
				f._gain("seed_"+s.seed,-1)
				s.plots[k]=f._plot(s.seed,0.,f._wild(),plot.wet)
				preload("res://src/seasons.gd").carry(plot,s.plots[k])
				f.stat("plant",1,0)
				f.dirty.emit(k)
		d.worked=mini(LIMIT,int(d.worked)+1)

static func next(d):
	if d.route.size()<2:return 0
	var i=int(d.index)+int(d.step)
	if i<0 or i>=d.route.size():return int(d.index)-int(d.step)
	return i

static func tick(f):
	var rpm=speed(f.s)
	if not rpm:return
	var d=f.s.tram
	var direction=int(signf(rpm))
	if direction!=int(d.last_sign):
		if d.phase:
			# Represent the same point on the same rail in reverse.
			var previous=int(d.index)
			d.index=next(d)
			d.phase=150.-float(d.phase)
			d.step=previous-int(d.index)
		else:
			d.step=-int(d.step)
		_face_inward(d)
		d.last_sign=direction
	# 30 rpm corresponds to one tile per second at 5 simulation steps/s.
	# Fractional ratios from a reduction train must also move the carriage.
	d.phase=float(d.phase)+absf(rpm)
	if d.phase<150:return
	d.phase-=150
	d.index=next(d)
	# Service only on arrival. A sign reversal may have introduced a
	# virtual departure point that the carriage never actually visited.
	_service(f,d,d.route[int(d.index)])
	_face_inward(d)
	if d.index==0:
		if d.journey==2:d.laps=mini(LIMIT,int(d.laps)+1)
		d.journey=1
	elif d.index==d.route.size()-1 and d.journey==1:
		d.journey=2
