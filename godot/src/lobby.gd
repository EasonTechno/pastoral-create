extends RefCounted
## Account, room and cloud views. The caller owns navigation and game saves.
const LOCAL := "ws://127.0.0.1:8787"
const GREEN := "427142"
const MUTED := "795A40"

var _endpoint := LOCAL
var _user := ""
var _code := ""
var _draft := ""
var _typing := false
var _entry: LineEdit


func reset() -> void:
	_code = ""
	_draft = ""
	_typing = false
	_entry = null


func render(a, page: String, body: VBoxContainer) -> void:
	if a.net.username.is_empty():
		_login(a, body)
	elif page == "room" and not a.net.room.is_empty():
		_room(a, body)
	elif page == "cloud" and (a.net.room.is_empty() or a.net.is_host):
		_cloud(a, body)
	else:
		_hub(a, body)


func _title(ui, parent, icon: String, text: String) -> HBoxContainer:
	var line: HBoxContainer = ui.h(parent)
	ui.sprite(line, icon, 34)
	ui.label(line, text, 24)
	return line


func _short(ui, parent, text: String, size: int = 19, color: String = MUTED) -> Label:
	var label: Label = ui.label(parent, text, size, color)
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.set_meta("tip", text)
	ui.fill(label)
	return label


func _login(a, body: VBoxContainer) -> void:
	var ui = a.ui
	var server = ui.card(body)
	var row = _title(ui, server, "cloud", "联机服务器")
	ui.space(row)
	ui.label(row, "正在连接…" if a.net.busy else "尚未登录", 18, MUTED)
	var address_row = ui.h(server)
	var address: LineEdit = ui.field(address_row, "ws:// 或 wss:// 地址", _endpoint)
	ui.fill(address)
	address.max_length = 256
	address.editable = not a.net.busy
	address.text_changed.connect(func(v): _endpoint = v)
	var local = ui.btn(address_row, "恢复本机", func():
		_endpoint = LOCAL
		address.text = LOCAL
	, "", "plain", 126, 48)
	local.disabled = a.net.busy
	ui.label(server, "本机请运行 node valley-server/server.mjs。局域网地址示例为 ws://192.168.1.8:8787。", 17, MUTED, true)
	ui.label(server, "ws:// 是明文连接，仅在可信网络使用。公网请连接可信的 wss:// 服务器。", 17, MUTED, true)
	var credentials = ui.card(body)
	_title(ui, credentials, "seed", "农场账号")
	var fields = ui.h(credentials, 14)
	var account: LineEdit = ui.field(fields, "账号 · 2 至 16 个字符", _user)
	var password: LineEdit = ui.field(fields, "密码 · 8 至 128 个字符", "", true)
	for field in [account, password]:
		ui.fill(field)
		field.editable = not a.net.busy
	account.max_length = 16
	password.max_length = 128
	account.text_changed.connect(func(v): _user = v)
	address.text_submitted.connect(func(_text): account.grab_focus())
	account.text_submitted.connect(func(_text): password.grab_focus())
	# Passwords live only in this field and the pending connection.
	var submit := func(create: bool):
		_endpoint = address.text.strip_edges()
		_user = account.text.strip_edges()
		a.net.login(_endpoint, _user, password.text, create)
	password.text_submitted.connect(func(_text): submit.call(false))
	ui.label(credentials, "账号可用汉字、英文字母、数字、下划线或短横线。每台服务器的账号与存档相互独立。", 17, MUTED, true)
	var actions = ui.h(credentials)
	if a.net.busy:
		ui.fill(ui.btn(actions, "取消连接", a.net.logout))
	else:
		ui.fill(ui.btn(actions, "注册新账号", submit.bind(true), "leaf"))
		ui.fill(ui.btn(actions, "登录", submit.bind(false), "check", "green"))


func _hub(a, body: VBoxContainer) -> void:
	var ui = a.ui
	var net = a.net
	var account = ui.card(body)
	var row = ui.h(account)
	ui.sprite(row, "check", 36)
	_short(ui, row, net.username, 23, GREEN)
	if net.room.is_empty() or net.is_host:
		ui.btn(row, "云存档", a.open.bind("cloud"), "cloud", "gold")
	if net.room.is_empty():
		ui.btn(row, "退出账号", net.logout)
	_short(ui, account, "已连接  " + _endpoint, 17)
	if not net.room.is_empty():
		var current = ui.card(body)
		_title(ui, current, "home", "房间  " + net.room)
		ui.label(current, "房主 %s   ·   %d / 4 人在线" % [net.host_name, net.peers.size() + 1], 19, MUTED)
		ui.btn(current, "查看成员与聊天", a.open.bind("room"), "book", "green")
		return
	var create = ui.card(body)
	var top = _title(ui, create, "home", "邀请朋友来我的农场")
	ui.space(top)
	ui.btn(top, "创建房间", a.host, "star", "green", 175).disabled = not a.playing
	ui.label(create, "最多 4 人共享农场与物资。把房间码交给可信的朋友，房主离开时房间关闭。" if a.playing else "请先进入自己的农场，再创建房间邀请朋友。", 18, MUTED, true)
	var visit = ui.card(body)
	_title(ui, visit, "map", "拜访朋友")
	var join_row = ui.h(visit)
	var code: LineEdit = ui.field(join_row, "输入 6 位房间码", _code)
	ui.fill(code)
	code.max_length = 6
	code.text_changed.connect(func(v): _code = v)
	var join := func():
		var value := code.text.strip_edges().to_upper()
		if value.length() != 6:
			a.toast("请输入 6 位房间码")
			return
		a.join(value)
	code.text_submitted.connect(func(_text): join.call())
	ui.btn(join_row, "加入房间", join, "leaf", "green", 175)
	ui.label(visit, "双方需登录同一台服务器。访客的操作会改变房主的农场。", 18, MUTED, true)


func _time_text(stamp: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(stamp)
	return "%04d-%02d-%02d %02d:%02d UTC" % [d.year, d.month, d.day, d.hour, d.minute]


func _cloud(a, body: VBoxContainer) -> void:
	var ui = a.ui
	var net = a.net
	var row = ui.h(body)
	ui.sprite(row, "cloud", 34)
	_short(ui, row, net.username, 22, GREEN)
	ui.btn(row, "刷新列表", net.refresh_slots, "", "plain", 128, 46)
	ui.btn(row, "返回联机", a.open.bind("online"), "", "plain", 128, 46)
	if not net.room.is_empty():
		ui.label(body, "联机期间可上传当前农场。请先关闭房间，再读取其他农场。", 17, MUTED, true)
	elif a.playing:
		ui.label(body, "当前为本机存档 %d。上传前请查看云端的更新时间与版本。" % a.slot, 17, MUTED, true)
	else:
		ui.label(body, "读取后可继续游戏。先进入自己的农场，才能上传进度。", 17, MUTED, true)
	for index in range(1,4):
		var slot: Dictionary = net.slots.get(index, {})
		var rev := int(slot.get("rev", 0))
		var card = ui.card(body)
		var line = ui.h(card, 14)
		ui.sprite(line, "chest" if rev else "seed", 40)
		ui.label(line, "存档 %d" % index, 21)
		var details = ui.v(line, 3)
		ui.fill(details)
		if rev:
			var summary := str(slot.summary).strip_edges()
			_short(ui, details, summary if summary else "已保存的农场", 20, GREEN)
			_short(ui, details, "%s  ·  版本 %d" % [_time_text(slot.updated), rev], 16)
		else:
			ui.label(details, "空存档位", 19, MUTED)
		var upload = ui.btn(line, "覆盖" if rev else "上传", _upload.bind(a, index, rev), "", "gold" if rev else "plain", 108, 48)
		upload.disabled = not a.playing or slot.is_empty()
		var load_btn = ui.btn(line, "读取", a.load_cloud.bind(index), "", "green", 108, 48)
		load_btn.disabled = rev == 0 or not net.room.is_empty()


func _upload(a, index: int, rev: int) -> void:
	if rev == 0:
		a.save_cloud(index)
		return
	var net = a.net
	var user: String = net.username
	var prompt := "用当前农场覆盖云端存档 %d（版本 %d）？原云端进度将被替换。" % [index, rev]
	a.ask(prompt, func():
		if user != net.username or net.slots.get(index, {}).get("rev", -1) != rev:
			a.toast("账号或云存档已变化，请重新选择")
			return
		a.save_cloud(index)
	)


func _room(a, body: VBoxContainer) -> void:
	var ui = a.ui
	var net = a.net
	var room = ui.card(body)
	var top = ui.h(room)
	ui.sprite(top, "home", 36)
	ui.label(top, "房间码", 20, MUTED)
	ui.label(top, net.room, 28, GREEN)
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		ui.btn(top, "复制", func():
			DisplayServer.clipboard_set(net.room)
			a.toast("已复制房间码")
		, "", "plain", 90, 44)
	ui.space(top)
	ui.label(top, "%d / 4 人" % (1 + net.peers.size()), 19, MUTED)
	ui.btn(top, "关闭房间" if net.is_host else "离开房间", a.leave, "", "red", 142, 48)
	var roster = ui.grid(room, 2)
	var names: Array = [net.username]
	names.append_array(net.peers.keys())
	for who in names:
		var member = ui.h(roster, 6)
		ui.fill(member)
		ui.sprite(member, "star" if who == net.host_name else "leaf", 28)
		if who == net.host_name:
			ui.label(member, "房主", 17, GREEN)
		_short(ui, member, who + ("（我）" if who == net.username else ""), 19)
		if who != net.username and net.is_host:
			ui.btn(member, "移出", _kick.bind(a, who), "", "plain", 86, 42)
	var box = ui.card(body)
	_title(ui, box, "book", "房间聊天")
	var history := ScrollContainer.new()
	history.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	history.custom_minimum_size.y = 116
	box.add_child(history)
	var messages = ui.v(history, 4)
	ui.fill(messages)
	if a.messages.is_empty():
		ui.label(messages, "还没有消息，和朋友打个招呼吧。", 18, MUTED, true)
	else:
		for message in a.messages:
			var label: Label = ui.label(messages, str(message), 18, "503320", true)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		history.get_v_scroll_bar().changed.connect(func():
			history.scroll_vertical = int(history.get_v_scroll_bar().max_value)
		)
	var compose = ui.h(box)
	_entry = ui.field(compose, "和房间里的朋友说点什么", _draft)
	_entry.max_length = 160
	ui.fill(_entry)
	_entry.text_changed.connect(func(v): _draft = v)
	_entry.focus_entered.connect(func(): _typing = true)
	_entry.focus_exited.connect(_blur.bind(_entry), Object.CONNECT_DEFERRED)
	_entry.text_submitted.connect(func(_text): _send(a))
	ui.btn(compose, "发送", _send.bind(a), "leaf", "green", 136, 48)
	if _typing:
		_entry.grab_focus.call_deferred()
		_entry.caret_column = _draft.length()


func _blur(field) -> void:
	if is_instance_valid(field) and field == _entry:
		_typing = false


func _send(a) -> void:
	if not is_instance_valid(_entry):
		return
	var message := _entry.text.strip_edges()
	if not message.is_empty():
		a.net.say(message)
		_draft = ""
		if is_instance_valid(_entry):
			_entry.clear()
			_entry.grab_focus()


func _kick(a, who: String) -> void:
	var code: String = a.net.room
	a.ask("将 %s 移出房间？本房间关闭前，该账号不能再次加入。" % who, func():
		if code == a.net.room and a.net.peers.has(who):
			a.net.kick(who)
	)
