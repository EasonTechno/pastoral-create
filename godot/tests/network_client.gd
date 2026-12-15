extends SceneTree
## Run via node valley-server/test-godot.mjs <path-to-godot>.
## Each instance is a separate native Godot process with its own WebSocket.
const Client = preload("res://src/network.gd")
var net = Client.new()
var host := false
var url := ""
var code := ""
var stage := 0
var initial := false
var has_pose := false
var has_chat := false
var has_action := false
var updated := false
var done := false
var farm = preload("res://src/farm.gd").new()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	url = args[0]
	host = args[1] == "host"
	code = "" if host else args[2]
	net.changed.connect(_changed)
	net.saved.connect(_saved)
	net.loaded.connect(_loaded)
	net.left.connect(_left)
	net.moved.connect(_moved)
	net.action.connect(_action)
	net.snapshot.connect(_snapshot)
	net.chat.connect(_chat)
	net.notice.connect(func(msg): print("notice ",msg))
	root.add_child(net)
	if host:
		farm.start()
		farm.s.money = 275
		for i in 480:
			farm.s.edits[str(i) + ",200"] = {"h":1, "type":"grass"}
		print("State bytes ", JSON.stringify(farm.s).to_utf8_buffer().size())
	net.login(url, "房主甲" if host else "访客乙", "local-test-password", true)


func _error(detail: String) -> void:
	push_error("NETWORK TEST FAILED · " + detail)
	done = true
	quit(1)


func _changed() -> void:
	if net.username.is_empty() or done:
		return
	match stage:
		0:
			if net.slots.size() != 3 or net.slots[3].rev != 0:
				_error("cloud metadata")
				return
			stage = 1
			if host:
				net.save_cloud(3, farm.s, "春季 · 第 3 天")
			else:
				net.join_room(code.to_lower())
		1:
			if net.room.is_empty():
				return
			if net.is_host != host or net.host_name != "房主甲":
				_error("role")
				return
			stage = 2
			if host:
				print("ROOM ", net.room)
			elif initial and net.peers.has("房主甲"):
				net.say("我来浇水")
				net.send_action({"op":"act","args":[3,3,"can","wheat",1]})
			else:
				_error("snapshot missing on join")
		2:
			if host and net.peers.has("访客乙"):
				net.say("欢迎")
			elif host and net.peers.is_empty() and has_action:
				stage = 3
				net.leave_room()
		4:
			if not net.room.is_empty():
				stage = 5
				print("DROP")


func _saved(slot: int, rev: int) -> void:
	if slot != 3 or rev != 1 or net.slots[3].summary != "春季 · 第 3 天":
		_error("cloud write")
		return
	net.load_cloud(3)


func _loaded(slot: int, state: Dictionary) -> void:
	if slot != 3 or not farm.validate(state) or state.edits.size() < 480:
		_error("cloud read")
		return
	farm.s = state
	net.create_room(farm.s)


func _moved(who: String, pose: Dictionary) -> void:
	var expected_x := -6.25 if host else 8.625
	var expected_look := 2 if host else 1
	if who == net.username or pose.x != expected_x or pose.look != expected_look or pose.planet != 2:
		_error("avatar")
		return
	has_pose = true


func _chat(who: String, message: String) -> void:
	if who == net.username:
		return
	if host and message == "确认同步" and has_action and has_pose and has_chat:
		net.kick(who)
	elif message == ("我来浇水" if host else "欢迎"):
		has_chat = true


func _action(who: String, command: Dictionary) -> void:
	if not host or who != "访客乙" or command.op != "act" or command.args[2] != "can":
		_error("action")
		return
	has_action = true
	var a = command.args
	farm.act(int(a[0]), int(a[1]), a[2], a[3], int(a[4]))
	if farm.s.plots["3,3"].wet <= 0 or not farm.validate(farm.s):
		_error("host simulation")
		return
	net.publish(farm.s)


func _snapshot(state: Dictionary) -> void:
	if host or not farm.validate(state) or state.edits.size() < 480:
		_error("world")
		return
	if not initial:
		initial = true
		# Reentrant sends must be blocked until the initial snapshot returns.
		net.send_action({"op":"sell", "args":[]})
		if state.money != 275 or state.plots["3,3"].wet != 0:
			_error("initial state")
	elif state.plots["3,3"].wet > 0 and state.stats.water == 1:
		updated = true


func _left(reason: String) -> void:
	if not net.room.is_empty() or not net.peers.is_empty() or net.is_host:
		_error("room cleanup")
		return
	if stage == 5 and host:
		if net.busy or not net.username.is_empty() or not net.slots.is_empty():
			_error("abrupt connection loss cleanup")
			return
	elif stage != 3 or net.username.is_empty() or (not host and "移出" not in reason):
		_error("unexpected leave")
		return
	elif host:
		# The runner stops the server after this second room opens.
		stage = 4
		net.create_room(farm.s)
		return
	print("PASS ", "host" if host else "guest")
	done = true
	if not net.username.is_empty():
		net.logout()
	quit(0)


func _process(_delta: float) -> bool:
	if done:
		return false
	if Time.get_ticks_msec() > 18000:
		_error("timeout stage %s · pose %s · chat %s · action %s · snapshot %s" %
			[stage,has_pose,has_chat,has_action,updated])
	elif stage == 2:
		net.move(8.625 if host else -6.25, -5.25, 1.625, 1 if host else 2, 2)
		if not host and updated and has_pose and has_chat:
			stage = 3
			net.say("确认同步")
	return false
