extends Node
## Native WebSocket client. Add this node to the tree before calling login().
## Slots are 1..3, peers excludes self, and the server supplies all sender names.
## Only the host runs the world simulation. A guest receives its first snapshot
## before changed() and before any outbound movement or action can be sent.

signal changed()
signal notice(message: String)
signal moved(who: String, pose: Dictionary)
signal chat(who: String, message: String)
signal snapshot(state: Dictionary)
signal action(who: String, command: Dictionary)
signal loaded(slot: int, state: Dictionary)
signal saved(slot: int, rev: int)
signal left(reason: String)

const DEFAULT_URL := "ws://127.0.0.1:8787"
const MAX_STATE := 2 * 1024 * 1024
const PACKET_LIMIT := 3 * 1024 * 1024

var username := ""
var room := ""
var is_host := false
var host_name := ""
var busy := false
var peers: Dictionary = {}
var slots: Dictionary = {}

var _ws: WebSocketPeer
var _auth: Dictionary = {}
var _last_received := 0
var _last_ping := 0
var _playing := false
var _pending_room := false
var _leaving := false
var _last_pose: Dictionary = {}
var _next_move := 0
var _next_publish := 0
var _pending_state: Dictionary = {}
var _pending_replies: Dictionary = {}
var _last_blob := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	if _ws != null:
		_ws.close()


func login(url: String, user: String, password: String, create: bool = false) -> void:
	if busy or not username.is_empty():
		notice.emit("请等待登录完成，或先退出当前账号")
		return
	var endpoint := url.strip_edges()
	if not (endpoint.begins_with("ws://") or endpoint.begins_with("wss://")) or "@" in endpoint:
		notice.emit("服务器地址需要以 ws:// 或 wss:// 开头")
		return
	user = user.strip_edges()
	if user.length() < 2 or user.length() > 16:
		notice.emit("账号需为 2 至 16 个字符")
		return
	if password.length() < 8 or password.length() > 128:
		notice.emit("密码长度须为 8 至 128 个字符")
		return
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = 8 * 1024 * 1024
	_ws.outbound_buffer_size = 4 * 1024 * 1024
	if _ws.connect_to_url(endpoint) != OK:
		_disconnect("连接失败，请检查服务器地址")
		return
	busy = true
	_auth = {"t":"auth", "v":1, "username":user, "password":password, "register":create}
	_last_received = Time.get_ticks_msec()
	_last_ping = _last_received
	changed.emit()


func logout() -> void:
	_disconnect("已退出账号")


func _reset_room() -> void:
	_playing = false
	_pending_room = false
	_leaving = false
	is_host = false
	host_name = ""
	room = ""
	peers = {}
	_last_pose = {}
	_next_move = 0
	_next_publish = 0
	# The pending dictionary may still belong to the game. Never clear it.
	_pending_state = {}
	_pending_replies = {}
	_last_blob = ""


func _disconnect(reason: String) -> void:
	if _ws != null:
		_ws.close()
	_ws = null
	_auth = {}
	username = ""
	slots = {}
	busy = false
	var was_playing := not room.is_empty()
	_reset_room()
	if was_playing:
		left.emit(reason)
	notice.emit(reason)
	changed.emit()


func _send(packet: Dictionary) -> bool:
	if _ws == null or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		notice.emit("请先连接服务器并登录")
		return false
	var text := JSON.stringify(packet, "", false)
	if _ws.send_text(text) != OK:
		_disconnect("网络发送失败，请重新登录")
		return false
	return true


func _pack(state: Dictionary) -> String:
	var data := JSON.stringify(state, "", false, true).to_utf8_buffer()
	if state.is_empty() or data.size() > MAX_STATE:
		notice.emit("农场数据为空或超过 2 MiB，无法同步")
		return ""
	return Marshalls.raw_to_base64(data.compress(FileAccess.COMPRESSION_GZIP))


func _unpack(packet: Dictionary) -> Dictionary:
	var blob: Variant = packet.get("blob")
	if blob is String and blob.length() <= PACKET_LIMIT:
		var data := Marshalls.base64_to_raw(blob).decompress_dynamic(MAX_STATE, FileAccess.COMPRESSION_GZIP)
		if not data.is_empty():
			var state: Variant = JSON.parse_string(data.get_string_from_utf8())
			if state is Dictionary and not state.is_empty():
				return state
	_disconnect("收到的农场数据损坏，已断开连接")
	return {}


func refresh_slots() -> void:
	_send({"t":"slots"})


func save_cloud(slot: int, state: Dictionary, summary: String = "") -> void:
	if not slots.has(slot):
		notice.emit("请登录后选择存档位")
		return
	var blob := _pack(state)
	if not blob.is_empty():
		_send({"t":"save", "slot":slot, "rev":slots[slot].rev, "blob":blob, "summary":summary.left(96)})


func load_cloud(slot: int) -> void:
	_send({"t":"load", "slot":slot})


func create_room(state: Dictionary) -> void:
	if _pending_room or not room.is_empty():
		return
	var blob := _pack(state)
	if not blob.is_empty():
		_pending_room = _send({"t":"create", "blob":blob})


func join_room(code: String) -> void:
	if _pending_room or not room.is_empty():
		return
	_pending_room = _send({"t":"join", "code":code.strip_edges().to_upper()})


func leave_room() -> void:
	if not room.is_empty() and not _leaving and _send({"t":"leave"}):
		_leaving = true
		_playing = false


func kick(who: String) -> void:
	if is_host and _playing:
		_send({"t":"kick", "who":who})


func say(message: String) -> void:
	if _playing and not message.strip_edges().is_empty():
		_send({"t":"chat", "message":message.strip_edges()})


func move(x: float, z: float, yaw: float, look: int, planet: int = 0) -> void:
	var now := Time.get_ticks_msec()
	if not _playing or now < _next_move:
		return
	_next_move = now + 80
	var packet := {"t":"move", "x":snappedf(x,0.001), "z":snappedf(z,0.001),
		"yaw":snappedf(yaw,0.001), "look":look, "planet":planet}
	if packet != _last_pose and _send(packet):
		_last_pose = packet


func send_action(command: Dictionary) -> void:
	if _playing and not is_host:
		_send({"t":"action", "command":command})


func publish(state: Dictionary, replies: Dictionary = {}) -> void:
	# Coalesce fast simulation ticks. Only encode the most recent state.
	if is_host and _playing:
		_pending_state = state
		_pending_replies.merge(replies, true)


func _flush_state(now: int) -> void:
	if not is_host or not _playing or _pending_state.is_empty() or now < _next_publish:
		return
	if _ws.get_current_outbound_buffered_amount() > 64 * 1024:
		return
	# The farm belongs to the local save. Add feedback only to a wire copy,
	# retaining the latest answer per guest across coalesced simulation ticks.
	var outgoing := _pending_state
	if not _pending_replies.is_empty():
		outgoing = _pending_state.duplicate()
		outgoing.reply = _pending_replies
		_pending_replies = {}
	var blob := _pack(outgoing)
	_pending_state = {}
	# Large farms sync at a lower frequency to keep bandwidth bounded.
	_next_publish = now + maxi(250, ceili(blob.length() / 1200.0))
	if blob.is_empty() or blob == _last_blob:
		return
	if _send({"t":"state", "blob":blob}):
		_last_blob = blob


func _read_slot(info: Dictionary) -> void:
	var slot := int(info.get("slot", 0))
	if slot >= 1 and slot <= 3:
		slots[slot] = {"rev":int(info.get("rev",0)), "updated":int(info.get("updated",0)),
			"summary":str(info.get("summary",""))}


func _read_peers(packet: Dictionary) -> void:
	var others: Variant = packet.get("peers")
	if others is Dictionary:
		others.erase(username)
		peers = others
		for who in _pending_replies.keys():
			if not peers.has(who):
				_pending_replies.erase(who)
		_last_pose = {}


func _receive(p: Dictionary) -> void:
	match p.get("t"):
		"error":
			var message := str(p.get("message", "请求失败"))
			if busy:
				_disconnect(message)
				return
			if p.get("op") in ["join", "create"]:
				_pending_room = false
			notice.emit(message)
		"welcome", "slots":
			if p.t == "welcome":
				busy = false
				username = str(p.username)
			slots = {}
			for info in p.slots:
				_read_slot(info)
			changed.emit()
			notice.emit("已登录 · " + username if p.t == "welcome" else "云存档列表已刷新")
		"saved":
			_read_slot(p)
			saved.emit(int(p.slot), int(p.rev))
			changed.emit()
			notice.emit("已保存至云端 · 存档 %d" % int(p.slot))
		"loaded":
			var state := _unpack(p)
			if not state.is_empty():
				_read_slot(p)
				loaded.emit(int(p.slot), state)
				changed.emit()
		"room":
			_pending_room = false
			is_host = bool(p.host)
			host_name = str(p.hostName)
			room = str(p.code)
			_read_peers(p)
			if not is_host:
				var state := _unpack(p)
				if state.is_empty():
					return
				snapshot.emit(state)
			if room.is_empty() or _leaving:
				return
			_playing = true
			changed.emit()
		"peers":
			_read_peers(p)
			changed.emit()
		"move":
			if peers.has(p.who) and p.pose is Dictionary:
				peers[p.who] = p.pose
				moved.emit(p.who, p.pose)
		"chat":
			chat.emit(p.who, p.message)
		"state":
			if _playing and not is_host:
				var state := _unpack(p)
				if not state.is_empty():
					snapshot.emit(state)
		"action":
			if _playing and is_host and peers.has(p.who):
				action.emit(p.who, p.command)
		"left":
			var reason := str(p.get("reason", "已离开房间"))
			_reset_room()
			left.emit(reason)
			changed.emit()
			notice.emit(reason)


func _process(_delta: float) -> void:
	var socket := _ws
	if socket == null:
		return
	socket.poll()
	var now := Time.get_ticks_msec()
	var status := socket.get_ready_state()
	if status == WebSocketPeer.STATE_CLOSED:
		_disconnect("连接失败，请检查地址与服务器" if busy else "与服务器的连接已断开")
		return
	if status == WebSocketPeer.STATE_OPEN:
		if not _auth.is_empty():
			if not _send(_auth):
				return
			_auth = {}
		for i in mini(48, socket.get_available_packet_count()):
			var bytes := socket.get_packet()
			if not socket.was_string_packet() or bytes.size() > PACKET_LIMIT:
				_disconnect("服务器协议不匹配")
				return
			var packet: Variant = JSON.parse_string(bytes.get_string_from_utf8())
			if not packet is Dictionary:
				_disconnect("服务器数据无效")
				return
			_last_received = now
			_receive(packet)
			if socket != _ws:
				return
		if not busy and now - _last_ping >= 8000:
			_last_ping = now
			if not _send({"t":"ping"}):
				return
		_flush_state(now)
	if socket == _ws and now - _last_received > (15000 if busy else 30000):
		_disconnect("服务器连接超时，请重新登录")
