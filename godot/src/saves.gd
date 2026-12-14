extends RefCounted
## Local farm selection and management. The app owns validation, replacement,
## and the live game. This view reads slot summaries only when it is opened.

const GREEN := "276c58"
const MUTED := "7e583c"
const RED := "a1372a"
const SEASONS := ["春", "夏", "秋", "冬"]
const SEASON_ICONS := ["wheat", "melon", "pumpkin", "cotton"]
const Story := preload("res://src/story.gd")

var _expanded := 0


func reset() -> void:
	_expanded = 0


func _online(a) -> bool:
	return a.guest or not a.net.room.is_empty()


func _current(a, slot: int) -> bool:
	return a.playing and not a.guest and int(a.slot) == slot


func _available(a) -> bool:
	if _online(a):
		a.toast("请先离开联机房间")
		return false
	return true


func render(a, page: String, body: VBoxContainer) -> void:
	if page != "saves":
		return
	var ui = a.ui
	var online := _online(a)
	var line = ui.h(body)
	ui.sprite(line, "home", 34)
	var hint := "每栏保留上一次备份，在「管理」中复制或恢复农场。"
	if online:
		hint = "联机中。离开房间后可切换或管理本机农场。"
	elif a.playing:
		hint = "当前农场  " + _name(a.farm.s) + "   ·   存档 %d" % a.slot
	_short(ui, line, hint, 19, MUTED)
	if not a.guest:
		ui.btn(line, "云存档", a.open.bind("cloud"), "cloud", "plain", 130, 46)
	ui.btn(line, "联机", a.open.bind("online"), "map", "plain", 112, 46)
	for index in range(1, 4):
		_slot_card(a, body, index, online)


func _short(ui, parent, text: String, size: int, color: String) -> void:
	var label: Label = ui.label(parent, text, size, color)
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ui.fill(label)


func _name(data: Dictionary) -> String:
	var title: Variant = data.get("farm_name")
	if title is String:
		var clean: String = title.strip_edges().replace("\n", " ").replace("\r", " ")
		if not clean.is_empty():
			return clean.left(32)
	return "星穗农场"


# A damaged save still needs a working card so the player can recover it.
func _number(data: Dictionary, key: String, fallback: int = 0) -> int:
	var value: Variant = data.get(key)
	if (value is float or value is int) and value >= 0 and value <= 9007199254740991:
		return int(value)
	return fallback


func _season(day: int) -> int:
	return floori((day - 1) / 7.0) % 4


func _summary(data: Dictionary) -> String:
	var day := maxi(1, _number(data, "day", 1))
	var story: Variant = data.get("story")
	var chapter := _number(story, "chapter") if story is Dictionary else 0
	var progress := "主线完成" if chapter >= Story.MAIN.size() else "第%d章" % (chapter + 1)
	return "%s季 · 第%d天  ·  农庄%d级  ·  %d星币  ·  %s" % [
		SEASONS[_season(day)], day, _number(data, "level", 1), _number(data, "money"), progress,
	]


func _timestamp(stamp: int) -> String:
	var offset := int(Time.get_time_zone_from_system().bias) * 60
	var d := Time.get_datetime_dict_from_unix_time(stamp + offset)
	return "%04d-%02d-%02d  %02d:%02d" % [d.year, d.month, d.day, d.hour, d.minute]


func _slot_card(a, body: VBoxContainer, index: int, online: bool) -> void:
	var ui = a.ui
	var data: Dictionary = a.storage.read(index)
	var warning: bool = not a.storage.last_error.is_empty()
	var modified: int = a.storage.modified(index)
	var current := _current(a, index)
	var occupied := modified > 0 or not data.is_empty() or warning
	var backup := {}
	if not online and (_expanded == index or data.is_empty()):
		backup = a.storage.read(index, true)
	var card = ui.card(body)
	var row = ui.h(card, 12)
	var badge = ui.panel(row, ui.frame("347966" if current else "ffdf97",
		"1c4943" if current else "d6a264", 10, 2, 2, 8))
	badge.custom_minimum_size = Vector2(48, 56)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ui.center(ui.label(badge, "%02d" % index, 21, "fff6d3" if current else "744126"))
	var icon := "seed"
	if not data.is_empty():
		icon = SEASON_ICONS[_season(maxi(1, _number(data, "day", 1)))]
	elif not backup.is_empty():
		icon = "chest"
	ui.sprite(row, icon, 46)
	var info = ui.fill(ui.v(row, 3))
	var title = ui.h(info, 8)
	if current:
		ui.label(title, "当前", 17, GREEN)
	if not data.is_empty():
		_short(ui, title, _name(data), 22, "503320")
		if warning:
			ui.label(title, "主文件损坏 · 显示备份", 16, RED)
		elif modified:
			ui.label(title, _timestamp(modified), 16, MUTED)
		_short(ui, info, _summary(data), 17, MUTED)
	elif occupied:
		_short(ui, title, "存档无法读取", 22, RED)
		_short(ui, info, "请检查备份或重新保存进度", 17, MUTED)
	else:
		_short(ui, title, "空存档位", 22, MUTED)
		var detail := "备份  " + _name(backup) if not backup.is_empty() else "在这里开始一座新农场"
		_short(ui, info, detail, 17, MUTED)
	if online:
		ui.label(row, "仅预览", 18, MUTED)
		return

	var actions = ui.h(row, 7)
	actions.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not data.is_empty():
		var text := "恢复" if warning else ("读取" if a.playing else "继续")
		ui.btn(actions, text, _load.bind(a, index, warning), "", "green", 88, 50)
	elif not occupied:
		ui.btn(actions, "新建", _new.bind(a, index), "leaf", "green", 102, 50)
	if a.playing:
		ui.btn(actions, "保存", _save.bind(a, index, occupied), "", "gold", 88, 50)
	if occupied:
		var expanded := _expanded == index
		ui.btn(actions, "收起" if expanded else "管理", _toggle.bind(a, index), "", "plain", 88, 50)
		if expanded:
			_management(a, card, index, backup, not data.is_empty())
	elif not backup.is_empty():
		ui.btn(actions, "恢复备份", _load.bind(a, index, true), "", "plain", 118, 50)


func _management(a, card: VBoxContainer, index: int, backup: Dictionary, readable: bool) -> void:
	var ui = a.ui
	var line = ui.h(card, 8)
	var detail := "尚无备份"
	if not backup.is_empty():
		detail = "备份  %s · 第 %d 天" % [_name(backup), _number(backup, "day", 1)]
	_short(ui, line, detail, 17, MUTED)
	ui.btn(line, "恢复备份", _load.bind(a, index, true), "", "plain", 110, 46).disabled = backup.is_empty()
	for target in range(1, 4):
		if target == index:
			continue
		var copy = ui.btn(line, "复制到 %d" % target, _copy.bind(a, index, target), "", "plain", 105, 46)
		copy.disabled = not readable or _current(a, target)
	var remove = ui.btn(line, "删除", _erase.bind(a, index), "", "red", 88, 46)
	remove.disabled = _current(a, index)
	if a.playing:
		ui.label(card, "正在游玩的存档会自动保存，返回标题后可删除或用副本覆盖。", 16, MUTED, true)


func _toggle(a, slot: int) -> void:
	_expanded = 0 if _expanded == slot else slot
	a.refresh(true)


func _new(a, slot: int) -> void:
	if _available(a):
		a.new_slot = slot
		a.open("new")


func _load(a, slot: int, backup: bool) -> void:
	if not _available(a):
		return
	if not a.playing and not backup:
		a.load_local(slot)
		return
	var prompt := "恢复存档 %d 的备份并进入农场？" % slot if backup else "读取存档 %d？" % slot
	if a.playing:
		prompt += "当前未保存的进度会丢失。"
	a.ask(prompt, func():
		if _available(a):
			a.load_local(slot, backup)
	)


func _save(a, slot: int, occupied: bool) -> void:
	if not _available(a) or not a.playing:
		return
	if not occupied:
		a.save_local(slot)
		return
	a.ask("用「%s」的当前进度覆盖存档 %d？本栏将保留上一份可读备份。" % [_name(a.farm.s), slot], func():
		if _available(a) and a.playing:
			a.save_local(slot)
	)


func _copy(a, source: int, target: int) -> void:
	if not _available(a) or _current(a, target):
		return
	var prompt := "将存档 %d 复制到存档 %d？" % [source, target]
	if a.storage.modified(target) > 0:
		prompt += "目标存档将被覆盖。"
	a.ask(prompt, func():
		if not _available(a) or _current(a, target):
			return
		if not a.storage.duplicate_slot(source, target):
			a.toast(a.storage.last_error)
			return
		reset()
		a.refresh(true)
		a.toast("已复制到存档 %d" % target)
	)


func _erase(a, slot: int) -> void:
	if not _available(a) or _current(a, slot):
		return
	a.ask("删除存档 %d？原进度将移到备份，替换该栏之前的备份。" % slot, func():
		if not _available(a) or _current(a, slot):
			return
		if not a.storage.erase(slot):
			a.toast(a.storage.last_error)
			return
		reset()
		a.refresh(true)
		a.toast("已清空存档 %d，可从备份恢复" % slot)
	)
