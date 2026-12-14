extends SceneTree
## UI smoke test. No network or user files are needed.
var ui = preload("res://src/ui.gd").new()
var net = preload("res://src/network.gd").new()
var lobby = preload("res://src/lobby.gd").new()
var slot := 1
var playing := true
var messages: Array[String] = []
var body: VBoxContainer
var result := ""
var confirmation: Callable
var page := ""
var failed := false


func _initialize() -> void:
	root.add_child(net)
	var bg := ColorRect.new()
	bg.color = Color("ffe2a1")
	bg.size = Vector2(1280,720)
	root.add_child(bg)
	body = ui.v(bg)
	body.position = Vector2(100,50)
	body.size = Vector2(874, 0)
	_run.call_deferred()


func open(p: String) -> void:
	page = p
	lobby.reset()
	ui.clear(body)
	lobby.render(self, p, body)


func ask(_prompt: String, callback: Callable) -> void:
	confirmation = callback


func toast(text: String) -> void:
	result = text


func host() -> void:
	result = "host"


func join(code: String) -> void:
	result = "join-" + code


func leave() -> void:
	result = "leave"


func save_cloud(i: int) -> void:
	result = "save-" + str(i)


func load_cloud(i: int) -> void:
	result = "load-" + str(i)


func _check(value: bool, reason: String) -> void:
	if not value:
		failed = true
		push_error("Lobby test failed · " + reason)


func _click(text: String) -> void:
	for button in body.find_children("*", "Button", true, false):
		if button.text == text and not button.disabled:
			button.pressed.emit()
			return
	_check(false, "Missing button " + text)


func _layout(tag: String) -> void:
	for i in 4:
		await process_frame
	print(tag, " · ", body.get_combined_minimum_size())
	_check(body.get_combined_minimum_size().x <= 874, tag + " horizontal overflow")
	if not OS.get_cmdline_user_args().is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/"+tag+".png")


func _run() -> void:
	open("online")
	await _layout("login")
	var fields := body.find_children("*", "LineEdit", true, false)
	_check(fields.size() == 3 and fields[2].secret, "password field")
	net.username = "星穗谷农场"
	net.slots = {1:{"rev":1, "updated":1758914325, "summary":"春 · 第 16 天  |  20000 星币"},
		2:{"rev":0}, 3:{"rev":8, "updated":1758974325, "summary":"花".repeat(96)}}
	open("online")
	await _layout("online")
	_click("创建房间")
	_check(result == "host", "host")
	body.find_children("*", "LineEdit", true, false)[0].text = "Abc789"
	_click("加入房间")
	_check(result == "join-ABC789", "join")
	_click("云存档")
	await _layout("cloud")
	_click("上传")
	_check(result == "save-2", "empty slot")
	_click("覆盖")
	_check(confirmation.is_valid() and result == "save-2", "overwrite confirmation")
	confirmation.call()
	_check(result == "save-1", "overwrite")
	_click("读取")
	# Session prompts for the destination slot after receiving a valid save.
	_check(result == "load-1", "request download")
	net.room = "ZH7TY6"
	net.is_host = true
	net.host_name = net.username
	net.peers = {"风".repeat(16):{},"栗子":{},"海边散步":{}}
	messages = ["星穗谷农场 · 嗨，欢迎来玩！", "栗子 · 东边的番茄已经成熟了", "山河 · " + "水".repeat(160), "海边散步 · 我去浇水"]
	open("room")
	await _layout("room")
	var entry = body.find_children("*", "LineEdit", true, false)[0]
	entry.text = "你好"
	entry.text_changed.emit(entry.text)
	entry.grab_focus()
	ui.clear(body)
	lobby.render(self, page, body)
	await _layout("refreshed")
	entry = body.find_children("*", "LineEdit", true, false)[0]
	_check(entry.text == "你好" and entry.has_focus(), "chat draft and focus")
	_click("关闭房间")
	_check(result == "leave", "leave")
	net.is_host = false
	net.host_name = "栗子"
	open("room")
	await _layout("guest")
	_click("离开房间")
	_check(result == "leave", "guest leave")
	if not failed:
		print("PASS lobby")
	quit(int(failed))
