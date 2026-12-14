extends RefCounted
## Account, room and cloud views. The caller owns navigation and game saves.
const LOCAL := "ws://127.0.0.1:8787"
const ACCESS = {"edit":"共同建设", "view":"仅参观", "closed":"暂停接待"}
const GREEN := "427142"
const MUTED := "795A40"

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
	ui.label(server, "本机请运行联机服务。常驻农庄需配置 VALLEY_GAME，详见服务端说明。", 17, MUTED, true)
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
		ui.label(current, "房主 %s   ·   %d / 8 人在线" % [net.host_name, net.peers.size() + 1], 19, MUTED)
		ui.btn(current, "查看成员与聊天", a.open.bind("room"), "book", "green")
		return
	if net.keeper:
		_world(a, body)
	else:
		ui.label(body, "此服务器仅提供临时房间和云存档，暂未开启常驻农庄。", 17, MUTED, true)
	var create = ui.card(body)
	var top = _title(ui, create, "home", "临时房间  ·  邀请朋友来我的农场")
	ui.space(top)
	ui.btn(top, "创建房间", a.host, "star", "green", 175).disabled = not a.playing
	ui.label(create, "最多 8 人共享农场与物资。把房间码交给可信的朋友，房主离开时房间关闭。" if a.playing else "请先进入自己的农场，再创建房间邀请朋友。", 18, MUTED, true)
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
	if net.room.is_empty() and not net.my_world.is_empty():
		var copy = ui.card(body)
		var line = _title(ui, copy, "sprinkler", "常驻农庄备份")
		_short(ui, line, net.my_world.title, 18, GREEN)
		ui.label(copy, "把服务器上的最新进度复制到云存档，再用「读取」转为本机农场。副本独立运行。", 17, MUTED, true)
		var targets = ui.h(copy)
		for slot in range(1, 4):
			ui.fill(ui.btn(targets, "备份至 %d 号档" % slot, _backup.bind(a, slot), "", "plain", 0, 46)).disabled = not net.slots.has(slot)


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
		if who != net.username and (net.is_host or net.is_owner):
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
	var note := "将 %s 移出房间？" % who
	note += "只有你解除限制后，该账号才能再加入。" if a.net.persistent else "本房间关闭前，该账号不能再次加入。"
	a.ask(note, func():
		if code == a.net.room and a.net.peers.has(who):
			a.net.kick(who)
	)
