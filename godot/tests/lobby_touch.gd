extends "res://tests/network_lobby.gd"
## UI-only touch regression. Use -- <existing directory> for screenshots.
const Keyboard := preload("res://src/phone_keyboard.gd")

class Preview:
	var last_error := ""
	var slots := {
		1: {"farm_name":"风铃山谷", "money":7328, "day":17, "level":7, "story":{"chapter":3}},
		2: {"farm_name":"满月邮局", "money":230, "day":2, "level":3},
	}
	var backups := {1: {"farm_name":"风铃山谷", "day":16}}
	func read(i: int, backup := false) -> Dictionary:
		last_error = ""
		return (backups if backup else slots).get(i, {})
	func modified(i: int) -> int:
		return 1758914325 if slots.has(i) else 0


var touch := true
var guest := false
var storage := Preview.new()
var saves := preload("res://src/saves.gd").new()
var farm := {"s": storage.slots[1]}
var scroll := ScrollContainer.new()
var new_slot := 0
var width := 960


func _initialize() -> void:
	root.add_child(net)
	var bg := ColorRect.new()
	bg.color = Color("f3d299")
	bg.size = Vector2(1680, 720)
	root.add_child(bg)
	bg.add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.position = Vector2(32, 36)
	body = ui.fill(ui.v(scroll, 10))
	ui.defer_buttons = false
	_run.call_deferred()


func mobile_width() -> float:
	return width


func open(p: String) -> void:
	page = p
	lobby.reset()
	saves.reset()
	refresh(false)


func refresh(keep: bool) -> void:
	ui.clear(body)
	if not keep:
		scroll.scroll_vertical = 0
	if page == "saves":
		saves.render(self, page, body)
	elif page != "new":
		lobby.render(self, page, body)


func _layout(tag: String) -> void:
	for i in 5:
		await process_frame
	var bounds := body.get_combined_minimum_size()
	print(tag, " ", width, " · ", bounds)
	_check(bounds.x <= body.size.x and body.size.x <= width, tag + " horizontal overflow")
	for button in body.find_children("*", "Button", true, false):
		_check(button.size.y >= 42, tag + " small button " + button.text)
		_check(button.get_global_rect().end.x <= scroll.get_global_rect().end.x, tag + " button clipped " + button.text)
		_check(button.get_global_rect().end.y <= scroll.get_global_rect().end.y, tag + " button requires scrolling " + button.text)
	if not OS.get_cmdline_user_args().is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var path := OS.get_cmdline_user_args()[0].path_join("%s-%d.png" % [tag, width])
		_check(root.get_texture().get_image().save_png(path) == OK, "screenshot")


func _keyboard(field: LineEdit) -> void:
	var margin := Keyboard.new()
	body.add_child(margin)
	margin.set_process(false)
	field.grab_focus()
	var top := int((scroll.get_screen_transform() * Vector2(0, 155)).y)
	for frame in 5:
		margin._adjust(top, field)
		await process_frame
	_check(scroll.scroll_vertical > 0, "keyboard should move field")
	_check((field.get_screen_transform() * Vector2(0, field.size.y)).y <= top, "keyboard overlap")
	field.release_focus()
	margin._adjust(top, null)
	await process_frame
	_check(not margin.visible, "keyboard spacer retained")


func _run() -> void:
	for size in [960, 1400]:
		width = size
		# Headless renders each line as 3 em rather than the imported font metrics.
		scroll.size = Vector2(width, 840 if DisplayServer.get_name() == "headless" else 545)
		net.username = ""
		net.room = ""
		net.keeper = false
		net.persistent = false
		net.my_world = {}
		net.is_host = false
		playing = true
		open("saves")
		await _layout("saves")
		_click("管理")
		await _layout("manage")
		_click("恢复备份")
		_check(confirmation.is_valid(), "backup confirmation")
		_click("收起")
		_click("新建")
		_check(page == "new" and new_slot == 3, "new slot")
		storage.backups[3] = storage.slots[2]
		open("saves")
		await _layout("restore")
		storage.backups.erase(3)
		open("online")
		await _layout("login")
		var fields := body.find_children("*", "LineEdit", true, false)
		_check(fields.size() == 3 and fields[2].secret, "masked password")
		_check(fields[2].virtual_keyboard_type == LineEdit.KEYBOARD_TYPE_PASSWORD, "password keyboard")
		fields[1].text_submitted.emit("")
		_check(fields[2].has_focus(), "account to password")
		await _keyboard(fields[2])
		# The real draw pass also refreshes an already-visible scrollbar.
		if DisplayServer.get_name() != "headless":
			var pad = ui.space(body)
			pad.custom_minimum_size.y = 440
			body.move_child(pad, 0)
			for frame in 4: await process_frame
			await _keyboard(fields[2])
		fields[2].text = "test only"
		refresh(true)
		_check(body.find_children("*", "LineEdit", true, false)[2].text.is_empty(), "password retained")
		net.username = "海洋邮差"
		net.slots = {1:{"rev":9,"summary":"风铃山谷 · 第 17 天","updated":1758914325}, 2:{"rev":0}, 3:{"rev":1,"summary":"云".repeat(96),"updated":1758914325}}
		open("online")
		await _layout("online")
		_click("创建房间")
		_check(result == "host", "host")
		body.find_children("*", "LineEdit", true, false)[0].text = "Abc789"
		_click("加入房间")
		_check(result == "join-ABC789", "join")
		net.keeper = true
		open("online")
		await _layout("keeper")
		net.my_world = {"access":"edit","title":"风铃山谷","code":"ABCD12","summary":"晨钟 · 第 4 天","online":1}
		open("online")
		await _layout("world")
		_click("云存档")
		await _layout("cloud")
		_click("上传")
		_check(result == "save-2", "empty slot")
		_click("覆盖")
		confirmation.call()
		_check(result == "save-1", "overwrite")
		net.host_name = net.username
		net.room = "ABCD12"
		net.peers = {"海洋".repeat(8):{}, "栗子":{}, "风笛":{}, "贝壳":{}, "海边散步":{}, "飞鸟":{}, "浅滩":{}}
		net.is_owner = true
		net.persistent = true
		net.current_world = net.my_world
		messages = ["海洋邮差 · 嗨，欢迎来玩！", "栗子 · 我去给番茄浇水", "飞鸟 · 好！"]
		open("room")
		await _layout("room")
		var entry = body.find_children("*", "LineEdit", true, false)[0]
		entry.text = "你好"
		entry.text_changed.emit("你好")
		entry.grab_focus()
		entry.caret_column = 1
		refresh(true)
		await _layout("refreshed")
		entry = body.find_children("*", "LineEdit", true, false)[0]
		_check(entry.text == "你好" and entry.has_focus() and entry.caret_column == 1, "chat draft and focus")
		_click("离开房间")
		_check(result == "leave", "guest leave")
		open("saves")
		await _layout("preview")
		_check(body.find_children("*", "Button", true, false).size() == 2, "online protection")
	if not failed:
		print("PASS touch lobby")
	quit(int(failed))
