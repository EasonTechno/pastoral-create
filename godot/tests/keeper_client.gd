extends SceneTree
## Run through valley-server/keeper.test.mjs with an isolated Godot project.
const Session = preload("res://src/session.gd")

class Client extends Session:
	var callback: Callable
	var notices := []
	func ask(_message, action):
		callback = action
	func toast(message):
		notices.append(message)
	func open(id):
		page = id

var game
var lobby = preload("res://src/lobby.gd").new()
var body: VBoxContainer
var net
var visitor
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func check(condition, message: String) -> bool:
	if condition: return true
	failed = true
	push_error(message + " " + str(game.notices))
	quit(1)
	return false


func until(predicate: Callable, label: String) -> bool:
	var deadline = Time.get_ticks_msec() + 9000
	while not predicate.call():
		if Time.get_ticks_msec() > deadline:
			return check(false, label)
		await process_frame
	return true


func render(id: String) -> void:
	game.ui.clear(body)
	lobby.reset()
	lobby.render(game, id, body)
	for i in 3: await process_frame
	check(body.get_combined_minimum_size().x <= 874, "横向溢出 " + id)


func click(label: String) -> void:
	for b in body.find_children("*", "Button", true, false):
		if b.text == label and not b.disabled:
			b.pressed.emit()
			return
	check(false, "找不到 " + label)


func _run() -> void:
	var args = OS.get_cmdline_user_args()
	game = Client.new()
	game.settings.detail = 0
	game.storage._root = args[1]
	root.add_child(game)
	game.begin()
	game.seed_farm("我的本机存档")
	game.farm.s.money = 729
	game.start_play()
	if not check(game.save_now(), "本机存档写入"): return
	body = game.ui.v(root)
	body.size = Vector2(874, 0)
	net = game.net
	net.login(args[0], "春分小队", "keeper-test", true)
	if not await until(func():return net.keeper, "常驻服务未启用"): return
	await render("online")
	body.find_children("*", "LineEdit", true, false)[0].text = "海风农庄"
	click("创建常驻农庄")
	if not check(game.callback.is_valid(), "未请求确认"): return
	game.callback.call()
	if not await until(func():return game.guest and net.is_owner, "建庄失败"): return
	var code = net.room
	if not check(net.persistent and not net.is_host and game.farm.s.farm_name == "海风农庄", "所有权或进度错误"): return
	if not check(game.valid(game.farm.s) and not game.save_now(), "常驻副本不应写本机档"): return
	await render("room")
	click("仅参观")
	if not await until(func():return net.current_world.access == "view", "权限未更新"): return
	visitor = preload("res://src/network.gd").new()
	root.add_child(visitor)
	visitor.login(args[0], "细雨游客", "keeper-test", true)
	if not await until(func():return visitor.keeper, "访客登录失败"): return
	visitor.join_room(code)
	if not await until(func():return visitor.persistent and net.peers.has("细雨游客"), "访客未到达"): return
	if not check(not visitor.is_owner and visitor.current_world.access == "view", "访客权限错误"): return
	await render("room")
	click("共同建设")
	if not await until(func():return visitor.current_world.access == "edit", "未开放共建"): return
	visitor.send_action({"op":"field","args":[-3,0,-3,0,"收获","hoe","wheat",0]})
	if not await until(func():return game.farm.s.stats.get("harvest",0)==1, "访客收获未同步"): return
	game.do("sleep", [])
	if not await until(func():return game.farm.s.day == 2 and game.guest_nonce > 0, "未收到休息回执"): return
	var before = net._ticket
	net._ws.close()
	if not await until(func():return net.reconnecting, "未尝试自动重连"): return
	if not await until(func():return net.is_owner and net._ticket != before and not net.reconnecting, "重连失败"): return
	if not check(net.room == code and game.farm.s.day == 2 and game.farm.s.stats.harvest == 1, "重连回档"): return
	await render("room")
	click("移出")
	game.callback.call()
	if not await until(func():return visitor.room.is_empty() and net.peers.is_empty(), "移出失败"): return
	await render("room")
	click("允许再加入")
	if not await until(func():return net.current_world.blocked.is_empty(), "解除失败"): return
	game.leave()
	if not await until(func():return not game.guest and net.room.is_empty(), "未离开"): return
	await render("cloud")
	click("备份至 2 号档")
	game.callback.call()
	if not await until(func():return net.slots[2].rev == 1, "备份失败"): return
	if not check(game.storage.read(1).money == 729 and game.storage.read(2).is_empty(), "本机进度改变"): return
	await render("online")
	click("进入农庄")
	if not await until(func():return net.room == code and game.guest, "返回农庄失败"): return
	if not failed: print("PASS keeper")
	quit(int(failed))
