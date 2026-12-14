extends RefCounted
## Account, room and cloud views. The caller owns navigation and game saves.
const LOCAL := "ws://127.0.0.1:8787"
const ACCESS = {"edit":"共同建设", "view":"仅参观", "closed":"暂停接待"}
const GREEN := "427142"
const MUTED := "795A40"
const Saves := preload("res://src/saves.gd")

var _endpoint := LOCAL
var _user := ""
var _code := ""
var _draft := ""
var _title_draft := ""
var _typing := false
var _entry: LineEdit


func reset() -> void:
	_code = ""
	_title_draft = ""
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


func _mobile(a) -> bool:
	return "touch" in a and a.touch


func _column(ui, parent) -> VBoxContainer:
	var card: VBoxContainer = ui.card(parent)
	if parent is HBoxContainer:
		ui.fill(card.get_parent())
	return card


func _focus(field: LineEdit) -> void:
	if is_instance_valid(field) and field.is_inside_tree() and field.editable:
		field.grab_focus()
		if not field.is_editing():
			field.edit()


func _login(a, body: VBoxContainer) -> void:
	var ui = a.ui
	var mobile := _mobile(a)
	var split = Saves.columns(ui, body) if mobile else body
	var server := _column(ui, split)
	var status := "正在连接…" if a.net.busy else "尚未登录"
	if mobile:
		server.add_theme_constant_override("separation", 14)
		Saves.cover(ui, server, 1, 216, "联机服务器", status)
	else:
		var row = _title(ui, server, "cloud", "联机服务器")
		ui.space(row)
		ui.label(row, status, 18, MUTED)
	var address_row = ui.h(server)
	var address: LineEdit = ui.field(address_row, "ws:// 或 wss:// 地址", _endpoint)
	ui.fill(address)
	address.max_length = 256
	address.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_URL
	address.editable = not a.net.busy
	address.text_changed.connect(func(v): _endpoint = v)
	var local = ui.btn(address_row, "恢复本机", func():
		_endpoint = LOCAL
		address.text = LOCAL
	, "", "plain", 126, 54 if mobile else 48)
	local.disabled = a.net.busy
	ui.label(server, "和朋友填写同一地址。若服务运行在电脑上，请输入电脑的局域网地址。" if mobile else "本机请运行联机服务。常驻农庄需配置 VALLEY_GAME，详见服务端说明。", 17, MUTED, true)
	ui.label(server, "ws:// 是明文连接，仅在可信网络使用。公网请连接可信的 wss:// 服务器。", 17, MUTED, true)
	if mobile:
		ui.label(server, "常驻农庄需在服务器配置 VALLEY_GAME。", 17, MUTED, true)
	var credentials := _column(ui, split)
	_title(ui, credentials, "seed", "农场账号")
	if mobile:
		credentials.add_theme_constant_override("separation", 16)
		ui.label(credentials, "首次来访请注册。已有账号可直接登录，使用云存档或加入房间。", 18, MUTED, true)
	var fields = credentials if mobile else ui.h(credentials, 14)
	if mobile:
		ui.space(credentials).size_flags_vertical = Control.SIZE_EXPAND_FILL
		ui.label(fields, "账号", 18, GREEN)
	var account: LineEdit = ui.field(fields, "账号 · 2 至 16 个字符", _user)
	if mobile:
		ui.label(fields, "密码", 18, GREEN)
	var password: LineEdit = ui.field(fields, "密码 · 8 至 128 个字符", "", true)
	password.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
	for field in [account, password]:
		ui.fill(field)
		field.editable = not a.net.busy
	account.max_length = 16
	password.max_length = 128
	account.text_changed.connect(func(v): _user = v)
	address.text_submitted.connect(func(_text): _focus(account))
	account.text_submitted.connect(func(_text): _focus(password))
	# Passwords live only in this field and the pending connection.
	var submit := func(create: bool):
		if not is_instance_valid(password) or not password.is_inside_tree() or a.net.busy:
			return
		_endpoint = address.text.strip_edges()
		_user = account.text.strip_edges()
		a.net.login(_endpoint, _user, password.text, create)
		if is_instance_valid(password) and a.net.busy:
			password.clear()
	password.text_submitted.connect(func(_text): submit.call(false))
	ui.label(credentials, "账号可用汉字、英文字母、数字、下划线或短横线。每台服务器的账号与存档相互独立。", 17, MUTED, true)
	if mobile:
		ui.space(credentials).size_flags_vertical = Control.SIZE_EXPAND_FILL
	var actions = ui.h(credentials)
	if a.net.busy:
		ui.fill(ui.btn(actions, "取消连接", a.net.logout))
	else:
		ui.fill(ui.btn(actions, "注册新账号", submit.bind(true), "leaf"))
		ui.fill(ui.btn(actions, "登录", submit.bind(false), "check", "green"))


func _hub(a, body: VBoxContainer) -> void:
	var ui = a.ui
	var net = a.net
	var mobile := _mobile(a)
	var account = ui.card(body)
	var row = ui.h(account)
	ui.sprite(row, "check", 36)
	var identity = ui.fill(ui.v(row, 2)) if mobile else row
	_short(ui, identity, net.username, 23, GREEN)
	if net.room.is_empty() or net.is_host:
		ui.btn(row, "云存档", a.open.bind("cloud"), "cloud", "gold")
	if net.room.is_empty():
		ui.btn(row, "退出账号", net.logout)
	_short(ui, identity if mobile else account, "已连接  " + _endpoint.get_slice("?", 0).get_slice("#", 0), 17)
	if not net.room.is_empty():
		var current := _column(ui, Saves.columns(ui, body) if mobile else body)
		if mobile:
			Saves.cover(ui, current, 1, 214, "房间  " + net.room)
		else:
			_title(ui, current, "home", "房间  " + net.room)
		ui.label(current, "房主 %s   ·   %d / 8 人在线" % [net.host_name, net.peers.size() + 1], 19, MUTED)
		ui.btn(current, "查看成员与聊天", a.open.bind("room"), "book", "green")
		return
	if net.keeper:
		_world(a, body)
	else:
		ui.label(body, "此服务器仅提供临时房间和云存档，暂未开启常驻农庄。", 17, MUTED, true)
	var split = Saves.columns(ui, body) if mobile else body
	var create := _column(ui, split)
	if mobile:
		Saves.cover(ui, create, 0, 92 if net.keeper else 216, "临时房间", "最多 8 人")
		ui.btn(create, "创建房间", a.host, "star", "green", 0, 56).disabled = not a.playing
	else:
		var top = _title(ui, create, "home", "临时房间  ·  邀请朋友来我的农场")
		ui.space(top)
		ui.btn(top, "创建房间", a.host, "star", "green", 175).disabled = not a.playing
	ui.label(create, "最多 8 人共享农场与物资。把房间码交给可信的朋友，房主离开时房间关闭。" if a.playing else "请先进入自己的农场，再创建房间邀请朋友。", 18, MUTED, true)
	var visit := _column(ui, split)
	if mobile:
		Saves.cover(ui, visit, 3, 92 if net.keeper else 216, "拜访朋友", "使用房间码")
	else:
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
	ui.btn(join_row, "加入房间", join, "leaf", "green", 158 if mobile else 175, 56 if mobile else 54)
	ui.label(visit, "请登录同一台服务器。临时房间与常驻农庄都使用六位房间码。", 18, MUTED, true)


func _world(a, body: VBoxContainer) -> void:
	var net = a.net
	var ui = a.ui
	var card = ui.card(body)
	var title = _title(ui, card, "sprinkler", "常驻农庄")
	ui.space(title)
	if net.my_world.is_empty():
		ui.label(title, "服务器托管  ·  每个账号一座", 18, GREEN)
		var row = ui.h(card)
		var field: LineEdit = ui.field(row, "给新农庄起个名字", _title_draft)
		ui.fill(field)
		field.max_length = 16
		field.text_changed.connect(func(v): _title_draft = v)
		var create := func():
			var farm_name := field.text.strip_edges()
			if farm_name.is_empty():
				a.toast("请给常驻农庄起个名字")
				return
			var who: String = net.username
			var mods: Array = a.packs.active()
			var note := "创建「%s」？从第一天开始，使用当前启用的 %d 个扩展包。持码访客可共同建设，之后可在房间里调整权限。" % [farm_name, mods.size()]
			a.ask(note, func():
				if net.username != who or not net.room.is_empty(): return
				if a.playing and not a.save_now(): return
				net.settle(farm_name, mods)
			)
		ui.btn(row, "创建常驻农庄", create, "leaf", "green", 186)
		field.text_submitted.connect(func(_text): create.call())
		ui.label(card, "即使所有人离开，服务器仍会照常推进季节、作物和生产。进度自动保存，与本机农场分开。", 17, MUTED, true)
		return
	var info: Dictionary = net.my_world
	ui.label(title, "%s   ·   %d / 8 人在线" % [info.code, int(info.online)], 18, GREEN)
	ui.btn(title, "刷新", net.refresh_worlds, "", "plain", 92, 44)
	var line = ui.h(card)
	var details = ui.fill(ui.v(line, 3))
	_short(ui, details, str(info.summary), 20, GREEN)
	_short(ui, details, "访客权限  ·  " + ACCESS.get(info.access, "") + "    自动存档，可在云存档中备份", 17)
	ui.btn(line, "进入农庄", a.join.bind(info.code), "home", "green", 171)


func _rights(a, card) -> void:
	var ui = a.ui
	var net = a.net
	var info: Dictionary = net.current_world
	var head = ui.h(card)
	_short(ui, head, "常驻  ·  %s    农庄主  ·  %s" % [info.title, net.host_name], 19, GREEN)
	if net.reconnecting:
		ui.label(head, "正在重连…", 18, MUTED)
		return
	ui.label(head, "访客  ·  " + ACCESS.get(info.access, ""), 18, MUTED)
	if not net.is_owner:
		ui.label(card, "只可走动和聊天。农庄主开放共建后即可一起耕种。" if info.access == "view" else "可共同建设，物资与进度共享。全队休息、星际航线和脚本由农庄主安排。", 17, MUTED, true)
		return
	var row = ui.h(card)
	ui.label(row, "访客权限", 18, MUTED)
	for mode in ACCESS:
		var selected: bool = mode == info.access
		var button = ui.fill(ui.btn(row, ACCESS[mode], _policy.bind(a, mode), "check" if selected else "", "green" if selected else "plain", 0, 45))
		button.disabled = selected
		if selected and _mobile(a):
			button.add_theme_color_override("font_disabled_color", Color("163930"))
	for who in info.get("blocked", []):
		var line = ui.h(card)
		_short(ui, line, "已移出  ·  " + str(who), 17)
		ui.btn(line, "允许再加入", net.allow.bind(who), "", "plain", 138, 42)


func _policy(a, mode: String) -> void:
	if mode == "closed":
		var code: String = a.net.room
		a.ask("暂停接待？当前访客将离开，在重新开放前只有你能进入。", func():
			if code == a.net.room: a.net.set_access(mode)
		)
	else:
		a.net.set_access(mode)


func _time_text(stamp: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(stamp)
	return "%04d-%02d-%02d %02d:%02d UTC" % [d.year, d.month, d.day, d.hour, d.minute]


func _cloud(a, body: VBoxContainer) -> void:
	var ui = a.ui
	var net = a.net
	var mobile := _mobile(a)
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
	var shelf = Saves.columns(ui, body) if mobile else body
	for index in range(1,4):
		var slot: Dictionary = net.slots.get(index, {})
		var rev := int(slot.get("rev", 0))
		var card := _column(ui, shelf)
		var line = card if mobile else ui.h(card, 14)
		if mobile:
			var tag := "版本 %d" % rev if rev else ""
			Saves.cover(ui, card, Saves.COVERS[index - 1], 151 if net.my_world else 234, "云存档  %02d" % index, tag)
		else:
			ui.sprite(line, "chest" if rev else "seed", 40)
			ui.label(line, "存档 %d" % index, 21)
		var details = ui.fill(ui.v(line, 3))
		if mobile:
			details.custom_minimum_size.y = 65
			details.alignment = BoxContainer.ALIGNMENT_CENTER
		if rev:
			var summary := str(slot.summary).strip_edges()
			_short(ui, details, summary if summary else "已保存的农场", 20, GREEN)
			var stamp := _time_text(slot.updated)
			_short(ui, details, stamp if mobile else "%s  ·  版本 %d" % [stamp, rev], 17 if mobile else 16)
		else:
			ui.label(details, "等待同步…" if slot.is_empty() else "空存档位", 19, MUTED)
		var actions = ui.h(card) if mobile else line
		var upload = ui.btn(actions, "覆盖" if rev else "上传", _upload.bind(a, index, rev), "", "gold" if rev else "plain", 108, 54 if mobile else 48)
		upload.disabled = not a.playing or slot.is_empty()
		var load_btn = ui.btn(actions, "读取", a.load_cloud.bind(index), "", "green", 108, 54 if mobile else 48)
		load_btn.disabled = rev == 0 or not net.room.is_empty()
		if mobile:
			ui.fill(upload)
			ui.fill(load_btn)
	if net.room.is_empty() and not net.my_world.is_empty():
		var copy = ui.card(body)
		var line = _title(ui, copy, "sprinkler", "常驻农庄备份")
		_short(ui, line, net.my_world.title, 18, GREEN)
		var note := "把服务器上的最新进度复制到云存档，再用「读取」转为本机农场。副本独立运行。"
		if not mobile:
			ui.label(copy, note, 17, MUTED, true)
		var targets = line if mobile else ui.h(copy)
		for slot in range(1, 4):
			var backup = ui.btn(targets, "备份至 %d 号档" % slot, _backup.bind(a, slot), "", "plain", 0, 50 if mobile else 46)
			backup.disabled = not net.slots.has(slot)
			if not mobile:
				ui.fill(backup)
		if mobile:
			ui.label(copy, note, 17, MUTED, true)


func _backup(a, slot: int) -> void:
	var net = a.net
	var code: String = net.my_world.code
	var rev: int = net.slots[slot].rev
	var note := "备份「%s」到云端 %d 号档？" % [net.my_world.title, slot]
	if rev > 0: note += "该位置已有的第 %d 版将被覆盖。" % rev
	a.ask(note, func():
		if net.my_world.get("code") == code and net.slots.get(slot, {}).get("rev") == rev:
			net.backup_world(slot)
		else: a.toast("存档已变化，请刷新后重试")
	)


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
	var mobile := _mobile(a)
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
	ui.label(top, "%d / 8 人" % (1 + net.peers.size()), 19, MUTED)
	ui.btn(top, "关闭房间" if net.is_host else "离开房间", a.leave, "", "red", 142, 48)
	if net.persistent: _rights(a, room)
	var split = Saves.columns(ui, body) if mobile else body
	var people = _column(ui, split) if mobile else room
	if mobile:
		_title(ui, people, "leaf", "房间成员")
	var roster = ui.grid(people, 2)
	var names: Array = [net.username]
	names.append_array(net.peers.keys())
	for who in names:
		var member = ui.h(roster, 6)
		ui.fill(member)
		ui.sprite(member, "star" if who == net.host_name else "leaf", 28)
		if who == net.host_name:
			ui.label(member, "房主", 17, GREEN)
		_short(ui, member, who + ("（我）" if who == net.username else ""), 19)
		if who != net.username and (net.is_host or net.is_owner):
			ui.btn(member, "移出", _kick.bind(a, who), "", "plain", 74 if mobile else 86, 50 if mobile else 42)
	var box := _column(ui, split)
	_title(ui, box, "book", "房间聊天")
	var history := ScrollContainer.new()
	history.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	history.custom_minimum_size.y = (202 if net.persistent else 277) if mobile else 116
	history.size_flags_vertical = Control.SIZE_EXPAND_FILL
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
	var caret := _entry.caret_column if _typing and is_instance_valid(_entry) else _draft.length()
	_entry = ui.field(compose, "和房间里的朋友说点什么", _draft)
	_entry.max_length = 160
	_entry.keep_editing_on_text_submit = mobile
	ui.fill(_entry)
	_entry.text_changed.connect(func(v): _draft = v)
	_entry.focus_entered.connect(func(): _typing = true)
	_entry.focus_exited.connect(_blur.bind(_entry), Object.CONNECT_DEFERRED)
	_entry.text_submitted.connect(func(_text): _send(a))
	ui.btn(compose, "发送", _send.bind(a), "leaf", "green", 120 if mobile else 136, 54 if mobile else 48)
	if _typing:
		_focus.call_deferred(_entry)
		_entry.caret_column = caret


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
	var note := "将 %s 移出房间？" % who
	note += "只有你解除限制后，该账号才能再加入。" if a.net.persistent else "本房间关闭前，该账号不能再次加入。"
	a.ask(note, func():
		if code == a.net.room and a.net.peers.has(who):
			a.net.kick(who)
	)
