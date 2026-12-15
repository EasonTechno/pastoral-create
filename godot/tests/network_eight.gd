extends "res://tests/network_session.gd"
## Launch via node valley-server/test-godot.mjs <godot> --eight.
## All seven visitors must be connected before anyone can start building.
func _configure_farm() -> void:
	app.farm.s.inv.wheat = 8
	app.farm.s.inv.flour = 0
	app.net.chat.connect(_signal_guest)


func _connect_and_run(args) -> void:
	var dir: String = args[3]
	if not hosting:
		print("AUTH_READY")
		if not await _until(func(): return FileAccess.file_exists(dir.get_base_dir().path_join("release")), "auth barrier"):return
		print("AUTH_START")
	app.net.login(args[0], HOST if hosting else GUEST+args[1].right(1), "local-session-test", true)
	if not await _until(func(): return not app.net.username.is_empty(), "register"):
		return
	if hosting:
		await _host()
	else:
		await _visit_eight(args[2],int(args[1].right(1)))


var ready := {}
var ack := {}
var done := false
const COMPONENTS = ["water","shaft","small","large","speed","shaft","mill"]

func _signal_guest(who, msg):
	if msg == "ready":
		ready[who]=1
	if msg == "built":
		ack[who]=1
	if msg == "done" and who == HOST:
		done = true

func rev():
	return int(app.farm.s.get("clock",{}).get("rev",0))

func synced(s):
	if not app.valid(s) or s.farm_name!="共同的麦田" or s.money!=417 or s.day!=6 or s.inv.wheat!=6 or s.inv.flour!=1:
		return false
	for i in 7:
		if s.clock.cells[str(i)+",3"].id!=COMPONENTS[i]:
			return false
	return s.clock.cells["6,3"].count==1

func _host() -> void:
	app.host()
	if not await _until(func():return app.net.is_host,"host"):return
	print("ROOM ",app.net.room)
	if not await _until(func():return app.net.peers.size()==7 and ready.size()==7,"all online"):return
	print("Verified initial snapshots across ",ready.size()," peers")
	app.farm.s.day=6
	app.net.publish(app.farm.s)
	if not await _until(func():return rev()==7,"seven edits"):return
	if app.net.peers.size()!=7:
		_fail("not all online")
		return
	app.farm.tick(2.2)
	if not synced(app.farm.s):
		_fail("mechanical state")
		return
	print("Machine running, rev ",rev()," inventory wheat ",app.farm.s.inv.wheat," flour ",app.farm.s.inv.flour)
	app.net.publish(app.farm.s)
	if not await _until(func():return ack.size()==7,"all confirmed"):return
	print("All peers confirmed: ",ack.size()," / 7")
	app.net.say("done")
	if not await _until(func():return app.net.peers.is_empty(),"guest exits"):return
	app.leave()
	if not await _until(func():return app.net.room.is_empty(),"host closes"):return
	if not synced(app.storage.read(1)):
		_fail("host save")
		return
	print("PASS host")
	quit()

func _visit_eight(code,i):
	app.join(code)
	if not await _until(func():return app.guest and app.playing,"join"):return
	if app.farm.s.farm_name!="共同的麦田" or app.farm.s.money!=417 or app.farm.s.day!=1 or rev()!=0:
		_fail("initial state")
		return
	app.net.say("ready")
	if not await _until(func():return app.farm.s.day==6 and rev()==i-1,"edit turn"):return
	if app.net.peers.size()!=7:
		_fail("only "+str(app.net.peers.size())+" peers")
		return
	app.do("clock",["put",COMPONENTS[i-1],i-1,3,0,i-1])
	if not await _until(func():return rev()==7 and app.farm.s.inv.get("flour")==1,"mill replication"):return
	if not synced(app.farm.s):
		_fail("unexpected replica")
		return
	print("Installed ",COMPONENTS[i-1]," replicated machine ", rev())
	app.net.say("built")
	if not await _until(func():return done,"barrier"):return
	app.leave()
	if not await _until(func():return app.net.room.is_empty() and not app.guest,"guest exit"):return
	if FileAccess.get_sha256(save_path)!=original or app.storage.read(1).money!=732:
		_fail("guest save changed")
		return
	print("PASS guest",i)
	quit()
