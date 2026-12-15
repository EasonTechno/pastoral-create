extends Node
## Authoritative, graphics-free farm loop for the dedicated service. Only the
## local broker connects to players. Never load resources or code from a packet.
const Session = preload("res://src/session.gd")
const Codec = preload("res://src/network.gd")
const MAX_STATE = Codec.MAX_STATE
const MAX_WIRE = Codec.MAX_WIRE
var _link := WebSocketPeer.new()
var _farms := {}
var _serial := 0
var _ending := false
var _final_saves := []
var _finished := false


func _ready() -> void:
	var address := OS.get_environment("VALLEY_KEEPER_URL")
	var token := OS.get_environment("VALLEY_KEEPER_TOKEN")
	if not address.begins_with("ws://127.0.0.1:") or token.length() != 64:
		get_tree().quit(2)
		return
	_link.inbound_buffer_size = 8 * MAX_WIRE
	_link.outbound_buffer_size = 8 * MAX_WIRE
	_link.handshake_headers = PackedStringArray(["Authorization: Bearer " + token])
	if _link.connect_to_url(address) != OK:
		get_tree().quit(2)


func _send(packet: Dictionary) -> void:
	if _link.send_text(JSON.stringify(packet, "", false)) != OK:
		get_tree().quit(2)


func _discard(app) -> void:
	# Session.begin() would attach these to the rendered scene. Dedicated
	# sessions never enter the tree and must dispose their own detached nodes.
	for node in [app.world.camera, app.world.sun, app.world.home, app.world.shadows, app.world, app.net, app.audio, app]:
		node.free()


func _exit_tree() -> void:
	for row in _farms.values():
		_discard(row.app)
	_farms.clear()
	_link.close()


func _install(app, p) -> bool:
	if p.has("blob"):
		var compressed = Marshalls.base64_to_raw(p.blob)
		if compressed.is_empty() or compressed.size() > MAX_WIRE: return false
		var raw = compressed.decompress_dynamic(MAX_STATE, FileAccess.COMPRESSION_GZIP)
		if raw.is_empty(): return false
		var data = JSON.parse_string(raw.get_string_from_utf8())
		if not data is Dictionary or not app.valid(data): return false
		if not app.packs.apply(app.farm, app.story, data.mods): return false
		app.farm.s = data
	else:
		if not app.packs.valid(p.mods): return false
		app.seed_farm(p.title)
		if not app.packs.apply(app.farm, app.story, p.mods): return false
		app.farm.s.mods = p.mods
		app.farm.s.path_version = 1
	app.world.s = app.farm.s
	app.journey.begin(app.farm.s)
	app.playing = true
	app.net.is_host = true
	app.net.room = p.code
	app.net.host_name = p.owner
	app.net.username = p.owner
	# Replay a limited shutdown gap with the same fixed steps as live play.
	# Worlds continue to tick without any connected clients while running.
	if p.has("saved"):
		app.farm.tick(clampf(Time.get_unix_time_from_system() - p.saved / 1000.0, 0.0, 120.0))
	return app.valid(app.farm.s)


func _snapshot(code, row, request = 0) -> void:
	var app = row.app
	var s = app.farm.s
	var raw = JSON.stringify(s, "", false, true).to_utf8_buffer()
	var compressed = raw.compress(FileAccess.COMPRESSION_GZIP) if raw.size() <= MAX_STATE else PackedByteArray()
	if compressed.is_empty() or compressed.size() > MAX_WIRE or not app.valid(s):
		_send({"t":"fault", "code":code, "request":request})
		_discard(app)
		_farms.erase(code)
		return
	var blob = Marshalls.raw_to_base64(compressed)
	_send({"t":"snapshot", "code":code, "blob":blob, "request":request,
		"replies":row.replies, "summary":app.summary(s), "planet":s.planet})
	row.replies = {}
	row.age = 0.0
	row.period = maxf(0.45, blob.length() / 1000000.0)


func _command(row, p) -> void:
	var app = row.app
	app.net.peers = p.peers
	var op = p.command.op
	var args = p.command.args
	var owner_only = op in ["sleep", "travel", "program"] or (op == "clock" and args.size() > 0 and args[0] == "import")
	var previous = app.farm.s.seed
	var answer = "这项操作需要农庄主来安排"
	if not owner_only or p.who == app.net.host_name:
		answer = app.execute(op, args, "" if owner_only else p.who)
	app.farm.s.seed = previous
	app.world.trail.clear()
	app.world.changed.clear()
	_serial += 1
	row.replies[p.who] = {"n":_serial, "text":str(answer).left(180)}


func _receive(p) -> void:
	if p.t == "stop":
		_final_saves = _farms.keys()
		_ending = true
		return
	if p.t == "open":
		var app = Session.new()
		if _farms.has(p.code) or not _install(app, p):
			_discard(app)
			_send({"t":"fault", "code":p.code, "request":p.request})
			return
		_farms[p.code] = {"app":app, "age":0.0, "active":false, "replies":{}, "period":0.45}
		_snapshot(p.code, _farms[p.code], p.request)
		return
	if not _farms.has(p.code):
		_send({"t":"fault", "code":p.code, "request":p.get("request", 0)})
		return
	var row = _farms[p.code]
	match p.t:
		"action":
			_command(row, p)
		"active":
			row.active = p.value
		"read":
			_snapshot(p.code, row, p.request)


func _flush_and_stop() -> void:
	# Drain large farms incrementally so simultaneous shutdown saves cannot
	# exceed the socket queue. The broker closes only after the final commit.
	if _finished: return
	while not _final_saves.is_empty():
		if _link.get_current_outbound_buffered_amount() >= MAX_WIRE: return
		var code = _final_saves.pop_back()
		_snapshot(code, _farms[code])
	_send({"t":"stopped"})
	_finished = true


func _process(delta: float) -> void:
	_link.poll()
	match _link.get_ready_state():
		WebSocketPeer.STATE_CLOSED:
			get_tree().quit(0 if _ending else 2)
		WebSocketPeer.STATE_OPEN:
			if _ending:
				_flush_and_stop()
				return
			for i in mini(96, _link.get_available_packet_count()):
				if _link.get_current_outbound_buffered_amount() >= MAX_WIRE: break
				var packet = JSON.parse_string(_link.get_packet().get_string_from_utf8())
				if packet is Dictionary:
					_receive(packet)
					if _ending: return
			for code in _farms.keys():
				var row = _farms[code]
				row.app.farm.tick(delta)
				row.age += delta
				var period = row.period if row.active else 10.0
				if not row.replies.is_empty(): period = maxf(0.16, row.period - 0.3)
				if row.age >= period and _link.get_current_outbound_buffered_amount() < MAX_WIRE:
					_snapshot(code, row)
