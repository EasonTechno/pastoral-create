extends SceneTree
## Optional scale test. Build three automated farms, then stress transport
## with every bin at capacity and all cargo types in rotation. Uses isolated slots.
const W=preload("res://src/works_core.gd")
const Session=preload("res://src/session.gd")
var session
var f
var net
var store_
var failures=0
func verify(ok,id):
	if not ok:
		print("FAILED ",id)
		failures+=1

func _initialize():
	session=Session.new()
	session.packs=preload("res://src/packs.gd").new("")
	session.seed_farm("压力测试")
	f=session.farm
	net=session.net
	store_=session.storage
	store_._root="user://scale-%d/"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(store_._root)
	for id in f.items:f.s.inv[id]=200
	f.s.inv.wheat=500000
	f.s.tech=3
	f.s.money=50000
	print(f.Cosmos.execute(f,["found",0,0,0]))
	print(f.Neighbors.execute(f,f.Neighbors.args(f.s,"talk","ting","")))
	print(f.Seasons.execute(f,f.Seasons.args_for(f.s,"tend","feed","0/-5,0",9)))
	print(f.clockwork.execute(f,["demo","",0,0,2,0]))
	print(f.tram.execute(f,["demo","",0,0,0]))
	print(f.program.install(f,"on produce\n  set batches $batches amount +\nend\non pulse\n  relay 2 @wheat 6 >=\nend",{}))
	verify(session.valid(f.s),"legacy fixture")
	for i in 5:f.tick(.2)
	bench(100,"baseline")
	var template
	for region in 3:
		if region:f.travel(region)
		build()
		if region==0:
			template=W.land(f.s).cells.keys()[0]
			var q=W.pos(template)
			W.execute(f,["copy","",q.x,q.y,q.x+60,q.y+16,region,W.state(f.s).rev])
			print("blueprint=",W.state(f.s).plan.size())
			bench(150,"active_1536")
		elif region==2:bench(50,"active_1536_total_4608")
		snapshot("normal_%d"%region)
	f.travel(0)
	verify(session.valid(f.s),"return home")
	disk_roundtrip("normal_3planets")
	var original=f.s.duplicate(true)
	# Synthetic bins test the same validator and encoder without requiring
	# several hundred thousand command ticks. Every cargo entry has quantity 1.
	for i in 3:
		var m=f.s.works.maps[str(i)]
		for k in m.cells:
			var bin=W._install(W.spec("bin"))
			fill(bin,k)
			m.cells[k]=bin
		snapshot("stress_%d_mixed_bin_planets"%(i+1))
		if i==0 or i==2:disk_roundtrip("mixed_%dplanets"%(i+1))
	print("items=",W.CARGO.size())
	f.s=original
	for i in 3:
		var m=f.s.works.maps[str(i)]
		for k in m.cells:
			var bin=W._install(W.spec("bin"))
			fill(bin,k)
			m.cells[k]=bin
		if i==0:
			f.s.works.maps.erase("1")
			f.s.works.maps.erase("2")
			snapshot("one_planet_only_1536_mixed_bins")
			break
	print("FAILURES=",failures)
	session.net.free()
	for n in [session.world.camera,session.world.sun,session.world.home,session.world.shadows]:n.free()
	session.world.free()
	session.audio.free()
	session.free()
	quit(0 if not failures else 1)

func fill(bin,k):
	# A bin stores exactly 120 items. Rotate the accepted cargo window
	# across bins so all items are covered, including specialised outputs.
	var offset=absi(hash(k))%W.CARGO.size()
	for j in 120:W._accept(bin,W.CARGO[(offset+j)%W.CARGO.size()])
	verify(W.qty(bin.out)==120 and bin.out.size()==120,"mixed bins at capacity")

func bench(n,tag):
	var times=[]
	var count=int(f.s.stats.get("works_produce",0))
	var moved=int(f.s.stats.get("works_move",0))
	var goods=int(f.s.inv.bread)
	for i in n:
		var t0=Time.get_ticks_usec()
		f.tick(.2)
		times.append((Time.get_ticks_usec()-t0)/1000.)
	times.sort()
	var total=0.
	for dt in times:total+=dt
	print("%s n=%d avg_ms=%.3f p50=%.3f p95=%.3f max=%.3f batches=%d deliveries=%d netbread=%d"%[tag,n,total/n,times[n/2],times[floori(.95*n)],times.back(),int(f.s.stats.get("works_produce",0))-count,int(f.s.stats.get("works_move",0))-moved,int(f.s.inv.bread)-goods])

func build():
	var candidate=0
	var count=0
	while count<192 and candidate<5000:
		var pos=Vector2i(100+10*(candidate%16),100+4*(candidate/16))
		candidate+=1
		var result=W.execute(f,["stamp","2",pos.x,pos.y,0,0,f.s.planet,W.state(f.s).rev])
		if result.begins_with("已铺设"):count+=1
	var active=0
	for meter in W.report(f).values():
		if meter.rpm!=0:active+=1
	var message=W.execute(f,["put","shaft",0,0,0,0,f.s.planet,W.state(f.s).rev])
	print("planet=",f.s.planet," units=",W.land(f.s).cells.size()," spinning=",active," blocked_part_1537=",message)
	verify(active==1536,"full load")
	verify(W.land(f.s).cells.size()==1536,"capacity")

func snapshot(tag):
	var t0=Time.get_ticks_usec()
	var raw=JSON.stringify(f.s,"",false,true).to_utf8_buffer()
	var serial_ms=(Time.get_ticks_usec()-t0)/1000.
	t0=Time.get_ticks_usec()
	var local_ok=store_._json_value(f.s) and raw.size()<=store_.SLOT_LIMIT
	var valid=session.valid(f.s)
	var validation_ms=(Time.get_ticks_usec()-t0)/1000.
	t0=Time.get_ticks_usec()
	var blob=net._pack(f.s)
	var pack_ms=(Time.get_ticks_usec()-t0)/1000.
	t0=Time.get_ticks_usec()
	var parsed=net._unpack({"blob":blob}) if blob else JSON.parse_string(raw.get_string_from_utf8())
	var valid2=session.valid(parsed)
	var unpack_ms=(Time.get_ticks_usec()-t0)/1000.
	var repacked=JSON.stringify(parsed,"",false,true).to_utf8_buffer().size()
	print("%s bytes=%d after_reload=%d b64=%d valid=%s parsed_valid=%s local=%s net=%s JSON_ms=%.1f validator_ms=%.1f pack_ms=%.1f unpack_validate_ms=%.1f"%[tag,raw.size(),repacked,blob.length(),valid,valid2,local_ok,bool(blob.length()),serial_ms,validation_ms,pack_ms,unpack_ms])
	verify(local_ok and valid and valid2,tag+" local/validation")
	verify(blob.length()>0 and repacked<=net.MAX_STATE,tag+" network")


func disk_roundtrip(tag):
	var success=store_.write(1,f.s)
	var loaded=store_.read(1)
	verify(success and not loaded.is_empty() and session.valid(loaded),tag+" data")
	var net_after=net._pack(loaded)
	var second=store_.write(2,loaded)
	var raw=JSON.stringify(loaded,"",false,true).to_utf8_buffer()
	var max_len=net.MAX_STATE
	print("DISK: ",tag," saved=",success," valid=",session.valid(loaded)," after_bytes=",raw.size()," repacked=",net_after.length()," remaining=",max_len-raw.size()," local_resave=",second)
	verify(second,tag+" resave")
	verify(net_after.length()>0 and session.valid(net._unpack({"blob":net_after})), tag+" network after reload")
