extends SceneTree
## Two full sessions. Run via node valley-server/test-godot.mjs <godot> --session
## The launcher gives the host and guest separate empty storage directories.
const Session = preload("res://src/session.gd")
const HOST := "麦田小满"
const GUEST := "山间小雨"
const PLOT := "-3,0"
const MACHINE := "5,-6"


class ObservedSession extends Session:
	var closed_machine := false
	var refreshed_missing := false

	func close():
		if page == "machine":
			closed_machine = true
		page = ""

	func refresh(_keep=true):
		if page == "machine" and not farm.s.machines.has(machine_key):
			refreshed_missing = true


var app
var hosting := false
var save_path := ""
var original := ""
var stage := "setup"


func _initialize() -> void:
	_start.call_deferred()


func _fail(why: String) -> void:
	push_error("SESSION FAILED · " + stage + " · " + why)
	quit(1)


func _until(test: Callable, title: String) -> bool:
	stage = title
	var deadline := Time.get_ticks_msec() + 12000
	while not test.call():
		if Time.get_ticks_msec() >= deadline:
			_fail("timeout, feedback = " + str(app.feedback))
			return false
		await process_frame
	return true


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 4:
		_fail("run with the valley-server test-godot.mjs launcher")
		return
	hosting = args[1] == "host"
	var dir := args[3]
	save_path = dir.path_join("farm-1.json")
	app = ObservedSession.new()
	app.storage._root = dir
	app.packs = preload("res://src/packs.gd").new(dir.path_join("mods.json"))
	app.settings.detail = 0
	app.settings.volume = 0
	app.settings.music = false
	root.add_child(app)
	app.begin()
	app.net.notice.connect(func(text): print("notice ",text))
	app.look = 1 if hosting else 3
	app.seed_farm("共同的麦田" if hosting else "访客独立存档")
	app.farm.s.money = 417 if hosting else 732
	app.farm.s.seed = "beet" if hosting else "wheat"
	# Simulate a previous session with a higher sequence number.
	app.guest_nonce = 300
	app.farm.s.player = {"x":1.5, "z":-2.25, "face":0.5}
	_configure_farm()
	app.start_play()
	if not app.valid(app.farm.s) or not app.save_now():
		_fail("could not create local fixture")
		return
	original = FileAccess.get_sha256(save_path)
	if original.is_empty():
		_fail("missing local save")
		return
	await _connect_and_run(args)


func _configure_farm() -> void:
	pass


func _connect_and_run(args) -> void:
	app.net.login(args[0], HOST if hosting else GUEST, "local-session-test", true)
	if not await _until(func(): return not app.net.username.is_empty(), "register"):
		return
	if hosting:
		await _host()
	else:
		await _visit(args[2])


func _process(_delta: float) -> bool:
	if app and app.playing and not app.net.room.is_empty():
		var p = app.farm.s.player
		app.net.move(p.x, p.z, p.face, app.look, int(app.farm.s.planet))
		if hosting:
			# Fast periodic updates must not displace pending guest feedback.
			app.net.publish(app.farm.s)
	return false


func _host() -> void:
	app.host()
	if not await _until(func(): return app.net.is_host, "host room"):
		return
	if app.guest_nonce != 0:
		_fail("old host sequence survived a room change")
		return
	print("ROOM ", app.net.room)
	if not await _until(func(): return app.net.peers.get(GUEST,{}).get("x") == -1.25, "guest position"):
		return
	app.world.players(0.016)
	if not app.world.peers.has(GUEST) or app.net.peers[GUEST].look != 3:
		_fail("missing visitor avatar")
		return
	app.page = "machine"
	app.machine_key = MACHINE
	app.net.say("收割开始")
	if not await _until(func(): return "等待第六天" in str(app.messages), "locked features"):
		return
	if app.farm.s.has("apiary") or app.journey.stage(app.farm.s)!=5:
		_fail("guest bypassed host progression")
		return
	app.farm.s.day=6
	if not await _until(func(): return "访客验证通过" in str(app.messages), "guest commands"):
		return
	if not _shared_ok(app.farm.s) or app.farm.s.player.x != 1.5 or app.farm.s.seed != "beet":
		_fail("host state changed unexpectedly")
		return
	app.net.say("允许离开")
	if not await _until(func(): return app.net.peers.is_empty(), "guest removal"):
		return
	app.world.players(0.016)
	if not app.world.peers.is_empty():
		_fail("lingering guest avatar")
		return
	app.leave()
	if not await _until(func(): return app.net.room.is_empty(), "close room"):
		return
	if not app.playing or app.guest or app.guest_nonce != 0 or not _shared_ok(app.storage.read(1)):
		_fail("host progress was not saved")
		return
	print("PASS host")
	quit(0)


func _harvest_ok(s: Dictionary) -> bool:
	return app.valid(s) and s.plots[PLOT].id == "" and s.stats.get("harvest") == 1 and \
		s.stats.get("plant",0) == 0 and s.energy == 99 and s.inv.get("wheat",0) >= 2 and s.day == 1


func _final_ok(s: Dictionary) -> bool:
	return app.valid(s) and not s.has("reply") and s.plots[PLOT].id == "carrot" and \
		s.stats.get("harvest") == 1 and s.stats.get("plant") == 1 and s.energy == 98 and \
		not s.machines.has(MACHINE) and app.closed_machine and not app.refreshed_missing


func _shared_ok(s: Dictionary) -> bool:
	return _final_ok(s) and app.journey.claimed(s,1) and s.apiary.beds[0].is_empty() and \
		s.theatre.cast[app.theatre.CAST[0]].path=="1" and s.voyage.runs==1 and s.voyage.trip.day==6 and \
		s.has("clock") and s.clock.cells.has("1,3") and s.clock.rev==1 and s.get("tram",{}).get("route",[]).size()>1 and \
		s.get("district",{}).get("works",{}).has("station") and s.get("airship",{}).get("deck","").begins_with("d")


func _visit(code: String) -> void:
	app.join(code)
	if not await _until(func(): return app.guest and app.playing, "guest enters"):
		return
	if app.guest_nonce != 0 or app.farm.s.farm_name != "共同的麦田" or app.farm.s.money != 417:
		_fail("initial farm")
		return
	app.farm.s.player = {"x":-1.25,"z":0.5,"face":0.2}
	app.farm.s.seed = "carrot"
	app.farm.s.dir = 2
	if not await _until(func(): return "收割开始" in str(app.messages), "host ready"):
		return
	app.world.players(0.016)
	if not app.world.peers.has(HOST) or app.net.peers[HOST].look != 1:
		_fail("missing host avatar")
		return
	# A second use on the just-harvested tile would plant a seed. The stale
	# signature must instead reject the duplicate without consuming energy.
	var action := [-3,0,"seed","wheat",0,app.tile_signature(PLOT)]
	app.do("place",action)
	app.do("place",action)
	if not await _until(func(): return "地块已变化" in app.feedback, "duplicate rejection"):
		return
	if not _harvest_ok(app.farm.s):
		_fail("duplicated action or invalid replica")
		return
	if app.farm.s.player.x != -1.25 or app.farm.s.seed != "carrot" or app.farm.s.dir != 2:
		_fail("guest controls were overwritten by host")
		return
	app.do("sleep",[])
	if not await _until(func(): return "房主" in app.feedback, "host-only operation"):
		return
	app.do("act",[450,450,"hoe","wheat",0,app.tile_signature("450,450")])
	if not await _until(func(): return "走近" in app.feedback, "out-of-range operation"):
		return
	app.do("field", [-3,0,-3,0,"播种","seed","carrot",0])
	if not await _until(func(): return app.farm.s.plots[PLOT].id == "carrot", "guest planting"):
		return
	app.page = "machine"
	app.machine_key = MACHINE
	app.do("dismantle", [MACHINE])
	if not await _until(func(): return not app.farm.s.machines.has(MACHINE), "machine removal"):
		return
	if not _final_ok(app.farm.s) or app.farm.s.seed != "carrot":
		_fail("selection, ephemeral feedback or panel lifecycle")
		return
	# The host sets the clock. An early request must be refused, then the
	# exact same visitor can operate all three venues on the shared farm.
	app.do("apiary",["cut","flower",0,0])
	if not await _until(func(): return "尚未开放" in app.feedback, "host gates apiary"):
		return
	app.net.say("等待第六天")
	if not await _until(func(): return app.farm.s.day==6, "host advances day"):
		return
	var bread=int(app.farm.s.inv.get("bread",0))
	app.do("parcel",[1])
	app.do("parcel",[1])
	if not await _until(func(): return "已领取" in app.feedback, "parcel replay"):
		return
	if app.farm.s.inv.get("bread",0)!=bread+2:
		_fail("duplicate parcel")
		return
	var stamp=app.apiary._stamp(app.apiary._state(app.farm.s))
	app.do("apiary",["cut","flower",0,stamp])
	if not await _until(func(): return app.farm.s.has("apiary"),"shared harvest"):
		return
	var play=app.theatre._number(app.theatre._ledger(app.farm.s),6)
	app.do("theatre",["choose",app.theatre.CAST[0],1,play])
	if not await _until(func(): return app.farm.s.has("theatre"),"shared rehearsal"):
		return
	app.do("voyage",["launch","6",0,0])
	if not await _until(func(): return app.farm.s.has("voyage"),"shared voyage"):
		return
	await create_timer(1.1).timeout
	app.do("clock",["demo","",0,0,0,0])
	if not await _until(func(): return app.farm.s.has("clock"),"build a shared bakery"):return
	app.do("clock",["play","",0,0,0,0])
	if not await _until(func(): return "变化" in app.feedback,"stale edit declined"):return
	app.do("tram",["demo","",0,0,0])
	app.do("district",["build","station",0,6])
	app.do("airship",["fit","0d",0,6])
	if not await _until(func(): return _shared_ok(app.farm.s),"tram and ship replicated"):return
	if not _shared_ok(app.farm.s) or app.farm.s.inv.get("bread",0)!=bread+1:
		_fail("new features failed to replicate")
		return
	app.save_local(2)
	if app.save_now() or not app.storage.read(2).is_empty() or FileAccess.get_sha256(save_path) != original:
		_fail("guest data overwrote a local slot")
		return
	app.net.say("访客验证通过")
	if not await _until(func(): return "允许离开" in str(app.messages), "host acknowledged"):
		return
	app.leave()
	if not await _until(func(): return app.net.room.is_empty() and not app.guest, "leave"):
		return
	if app.playing or app.current_code or app.guest_nonce != 0 or not app.messages.is_empty() or not app.world.peers.is_empty():
		_fail("stale room data")
		return
	if FileAccess.get_sha256(save_path) != original or app.storage.read(1).money != 732:
		_fail("guest storage changed on leave")
		return
	print("PASS guest")
	quit(0)
