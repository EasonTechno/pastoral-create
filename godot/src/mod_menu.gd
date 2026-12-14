extends RefCounted
## Local extensions configure future farms. The live save always shows and
## exports its own embedded definitions, even if the local copies changed.

const INK = "503320"
const QUIET = "78553b"
const GREEN = "31694c"
const RED = "a83e30"
const COLOR_NAMES = {"grass": "草地", "water": "水面", "wood": "木材"}

var _saved = false
var _selected = ""
var _editing = false
var _draft = ""
var _editor: TextEdit
var _status: Label
var _bytes: Label
var _dialog: FileDialog

func reset() -> void:
	_saved = false
	_selected = ""
	_editing = false
	_draft = ""
	_editor = null
	_status = null
	_bytes = null
	if is_instance_valid(_dialog):
		_dialog.queue_free()
	_dialog = null

func render(a, _page: String, body: VBoxContainer) -> void:
	if _editing:
		_render_editor(a, body)
		return
	_saved = _saved and a.playing
	var rows: Array = a.farm.s.mods if _saved else a.packs.list_all()
	for row in rows:
		if row.id == _selected:
			_details(a, body, row, _definition(a, row))
			return
	_selected = ""
	_catalog(a, body, rows)

func _definition(a, row: Dictionary) -> Dictionary:
	return row if _saved else a.packs.definition(row.id)

func _show_list(a, saved: bool) -> void:
	_saved = saved
	_selected = ""
	_editing = false
	a.refresh(false)

func _details_for(a, id: String) -> void:
	_selected = id
	a.refresh(false)

func _toggle(a, id: String) -> void:
	var message = a.packs.toggle(id)
	a.refresh()
	a.toast(message)

func _remove(a, id: String, title: String) -> void:
	a.ask("移除本机的「%s」？已有存档里的副本会保留。" % title, func():
		var message = a.packs.remove_pack(id)
		if a.packs.last_error == "":
			_selected = ""
		a.refresh(false)
		a.toast(message)
	)

func _begin_edit(a, text: String) -> void:
	_draft = text
	_editing = true
	a.refresh(false)

func _end_edit(a) -> void:
	_editing = false
	_editor = null
	a.refresh(false)

func _icon(doc: Dictionary) -> String:
	for id in doc.get("crops", {}):
		return id
	for id in doc.get("crafts", {}):
		return id
	return "book"

func _counts(doc: Dictionary) -> String:
	var pairs = [["crops","作物"], ["crafts","配方"], ["quests","委托"], ["colors","配色"]]
	var counts = ["发条谱"] if doc.has("script") else []
	for pair in pairs:
		var n = doc.get(pair[0], {}).size()
		if n > 0:
			counts.append("%s %d" % [pair[1], n])
	return "   ·   ".join(counts)

func _switch(ui, parent, a, row: Dictionary) -> void:
	if _saved:
		ui.label(parent, "已载入", 18, GREEN)
	else:
		var text = "停用" if row.enabled else "启用"
		ui.btn(parent, text, _toggle.bind(a, row.id), "", "plain" if row.enabled else "green", 95, 48)

func _catalog(a, body: VBoxContainer, rows: Array) -> void:
	var ui = a.ui
	var bar = ui.h(body, 8)
	var n = a.packs.active().size()
	ui.fill(ui.btn(bar, "新农场  %d / 8" % n, _show_list.bind(a, false), "leaf", "plain" if _saved else "green", 0, 48))
	if a.playing:
		ui.fill(ui.btn(bar, "当前存档  %d" % a.farm.s.mods.size(), _show_list.bind(a, true), "book", "green" if _saved else "plain", 0, 48))
	ui.fill(ui.btn(bar, "导入与编辑", _begin_edit.bind(a, _draft), "hammer", "gold", 0, 48))
	if _saved:
		var text = "这个农场没有使用扩展包。" if rows.is_empty() else "这里是开局时保存的副本，可查看和导出。"
		ui.label(body, text + " 更改本机选择只影响新农场。", 18, QUIET, true)
	else:
		ui.label(body, "启用后在新建农场时生效。已有存档保留开局时的扩展包。", 18, QUIET, true)
	if a.packs.last_error != "":
		ui.label(body, a.packs.last_error, 18, RED, true)
	for row in rows:
		var doc = _definition(a, row)
		var tile = ui.card(body)
		var top = ui.h(tile, 10)
		ui.sprite(top, _icon(doc), 46)
		var enabled = _saved or row.get("enabled", false)
		var info = ui.fill(ui.v(top, 3))
		var name = row.name + ("   ·   已启用" if enabled and not _saved else "")
		ui.label(info, name, 22, GREEN if enabled else INK, true)
		var tag = "存档" if _saved else ("内置" if row.builtin else "本地")
		ui.label(info, tag + "   ·   " + _counts(doc), 16, QUIET, true)
		ui.btn(top, "详情", _details_for.bind(a, row.id), "", "cream", 90, 48)
		_switch(ui, top, a, row)
		if row.get("desc", "") != "":
			ui.label(tile, row.desc, 18, QUIET, true)
	if not _saved:
		var tip = ui.h(body, 8)
		ui.sprite(tip, "flask", 30)
		ui.label(tip, "想做自己的扩展包？从「晚霞葡萄园」开始，改一改作物和委托。", 17, QUIET, true)
		ui.btn(tip, "打开示例", _begin_edit.bind(a, a.packs.example()), "", "plain", 126, 48)

func _item_name(a, doc: Dictionary, id: String) -> String:
	var raw = id.trim_prefix("rare_").trim_prefix("seed_")
	var crop = doc.get("crops", {}).get(raw, {})
	if crop.has("name"):
		return ("精品" if id.begins_with("rare_") else "") + crop.name + ("种子" if id.begins_with("seed_") else "")
	return a.farm.items.get(id, {}).get("name", id)

func _details(a, body: VBoxContainer, row: Dictionary, doc: Dictionary) -> void:
	var ui = a.ui
	var tools = ui.h(body, 8)
	ui.btn(tools, "返回列表", _show_list.bind(a, _saved), "", "plain", 118, 48)
	ui.space(tools)
	if not _saved and not row.builtin:
		ui.btn(tools, "移除", _remove.bind(a, row.id, row.name), "", "red", 90, 48)
	ui.btn(tools, "导出与编辑", _begin_edit.bind(a, JSON.stringify(doc, "  ", false)), "book", "gold", 164, 48)
	_switch(ui, tools, a, row)
	var tile = ui.card(body)
	var head = ui.h(tile)
	ui.sprite(head, _icon(doc), 44)
	var info = ui.fill(ui.v(head, 2))
	ui.label(info, row.name, 22, INK, true)
	ui.label(info, "%s   ·   %s   ·   ID %s" % [row.get("author","本地作者"), row.get("version","1.0"), row.id], 17, QUIET, true)
	if row.get("desc", "") != "":
		ui.label(tile, row.desc, 18, QUIET, true)
	for pair in [["depends","依赖"], ["conflicts","冲突"]]:
		if not doc.get(pair[0], []).is_empty():
			ui.label(tile, pair[1] + "   " + "、".join(doc[pair[0]]), 17, QUIET, true)
	if not _saved and a.packs.last_error != "":
		ui.label(tile, a.packs.last_error, 17, RED, true)
	if doc.get("colors", {}).size():
		var palette = ui.h(ui.card(body), 8)
		for id in doc.colors:
			var chip = ColorRect.new()
			chip.color = Color(doc.colors[id])
			chip.custom_minimum_size = Vector2(28, 28)
			chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			palette.add_child(chip)
			ui.label(palette, "%s  %s" % [COLOR_NAMES[id], doc.colors[id]], 17, QUIET, true)
	if doc.get("crops", {}).size():
		var changes = ui.card(body)
		ui.label(changes, "作物", 20, GREEN)
		for id in doc.crops:
			var c = doc.crops[id]
			var parts = []
			if c.has("season"):
				parts.append(a.farm.seasons[int(c.season)] + "季")
			if c.has("price"):
				parts.append("基价 %d 星币" % c.price)
			if c.has("seconds"):
				parts.append("%d 秒" % c.seconds)
			if c.has("yield"):
				parts.append("产量 %d" % c["yield"])
			var line = ui.h(changes, 8)
			ui.sprite(line, id, 34)
			ui.label(line, _item_name(a, doc, id) + "    " + "   ·   ".join(parts), 18, INK, true)
	if doc.get("crafts", {}).size():
		var changes = ui.card(body)
		ui.label(changes, "工坊配方", 20, GREEN)
		for id in doc.crafts:
			var recipe = doc.crafts[id]
			var parts = []
			for entry in recipe.cost:
				parts.append("%s ×%d" % [_item_name(a, doc, entry), recipe.cost[entry]])
			var line = ui.h(changes, 8)
			ui.sprite(line, id, 34)
			var output = "%s ×%d" % [_item_name(a, doc, id), recipe.count]
			var text = "%s   ·   %s   ·   %s" % [output, "、".join(parts), a.farm.tech_names[int(recipe.tech)]]
			ui.label(line, text, 18, INK, true)
	for q in doc.get("quests", []):
		var card = ui.card(body)
		var head_row = ui.h(card, 8)
		ui.sprite(head_row, q.item, 36)
		ui.label(head_row, "委托 · " + q.title, 20, GREEN, true)
		ui.label(head_row, "+%d 星币" % q.coins, 18, QUIET)
		ui.label(card, "%s  交付%s ×%d。" % [q.desc, _item_name(a, doc, q.item), q.count], 18, INK, true)

func _render_editor(a, body: VBoxContainer) -> void:
	var ui = a.ui
	var bar = ui.h(body, 8)
	ui.btn(bar, "返回", _end_edit.bind(a), "", "plain", 88, 48)
	ui.space(bar)
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE) or OS.has_feature("pc"):
		ui.btn(bar, "读取文件", _pick.bind(a, false), "", "plain", 114, 48)
		ui.btn(bar, "保存文件", _pick.bind(a, true), "", "plain", 114, 48)
	ui.btn(bar, "导入到本机", _install.bind(a), "check", "green", 164, 48)
	var box = ui.card(body)
	var transfer = ui.h(box, 6)
	var sample = preload("res://src/rivet.gd").EXAMPLES[1]
	var pack = {"id":"dew_catcher","name":sample[0],"desc":sample[1],"script":sample[2],"buttons":sample[3]}
	ui.btn(transfer, "脚本示例", _replace.bind(a, JSON.stringify(pack,"  ",false)), "", "green", 108, 46)
	ui.btn(transfer, "填入示例", _replace.bind(a, a.packs.example()), "", "plain", 108, 46)
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		ui.btn(transfer, "粘贴全文", _paste.bind(a), "", "plain", 108, 46)
		ui.btn(transfer, "复制全文", _copy.bind(a), "", "gold", 108, 46)
	_editor = TextEdit.new()
	ui.btn(transfer, "撤销", _editor.undo, "", "plain", 86, 46)
	ui.btn(transfer, "清空", _replace.bind(a, ""), "", "plain", 86, 46)
	ui.space(transfer)
	_bytes = ui.label(transfer, "", 16, QUIET)
	_editor.custom_minimum_size.y = clampf(body.get_viewport_rect().size.y * 0.36, 165, 330)
	_editor.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_editor.placeholder_text = "在这里粘贴扩展包 JSON，或点「填入示例」。"
	_editor.add_theme_stylebox_override("normal", ui.frame("fff9de", "b88045", 8, 2, 0, 12))
	_editor.add_theme_stylebox_override("focus", ui.frame("fff9de", "298975", 8, 3, 0, 12))
	_editor.add_theme_font_override("font", ui.FONT)
	_editor.add_theme_font_size_override("font_size", 18)
	_editor.add_theme_color_override("font_color", Color(INK))
	_editor.add_theme_color_override("font_placeholder_color", Color(QUIET))
	_editor.add_theme_color_override("caret_color", Color(GREEN))
	_editor.add_theme_color_override("selection_color", Color("8ec7af"))
	_editor.add_theme_color_override("font_selected_color", Color("192e33"))
	_editor.text = _draft
	_editor.text_changed.connect(_track_text)
	box.add_child(_editor)
	_status = ui.label(box, "支持 UTF-8 编码的 .pcmod 和 .json 文件，限 64 KiB。导入后可在新农场列表启用。", 17, QUIET, true)
	_track_text()
	var help = ui.card(body)
	ui.label(help, "制作扩展包", 20, GREEN)
	ui.label(help, "先改示例的 id 和名称。ID 以小写字母开头，只用小写字母、数字和下划线，最多 24 位。已安装的包不会被覆盖。", 17, QUIET, true)
	ui.label(help, "crops 可改作物名称、售价、生长秒数、产量和适种季节。季节从春到冬依次填 0、1、2、3。", 17, QUIET, true)
	ui.label(help, "crafts 和 quests 使用现有物品 ID。依赖包写入 depends，互斥包写入 conflicts。脚本用 script 写发条谱，按钮用 buttons 命名。", 17, QUIET, true)
	ui.label(help, "作物 ID   " + "、".join(a.farm.crops.keys()), 17, QUIET, true)

func _track_text() -> void:
	if not is_instance_valid(_editor):
		return
	_draft = _editor.text
	var size = _draft.to_utf8_buffer().size()
	_bytes.text = "%.1f KiB" % (size / 1024.0)
	_bytes.add_theme_color_override("font_color", Color(RED if size > 65536 else QUIET))

func _message(a, text: String, ok: bool = false) -> void:
	if is_instance_valid(_status):
		_status.text = text
		_status.add_theme_color_override("font_color", Color(GREEN if ok else RED))
	a.toast(text)

func _replace(a, value: String) -> void:
	if not is_instance_valid(_editor):
		return
	if value.length() > a.packs.MAX_BYTES or value.to_utf8_buffer().size() > a.packs.MAX_BYTES:
		_message(a, "扩展包超过 64 KiB，原文已保留")
		return
	_editor.begin_complex_operation()
	_editor.select_all()
	if _editor.has_selection():
		_editor.delete_selection()
	if not value.is_empty():
		_editor.insert_text_at_caret(value)
	_editor.end_complex_operation()
	_editor.set_caret_line(0)
	_editor.set_caret_column(0)
	_editor.scroll_vertical = 0
	_track_text()
	_status.text = "编辑完成后点「导入到本机」。如需另存为新包，请更换 id。"
	_status.add_theme_color_override("font_color", Color(QUIET))

func _paste(a) -> void:
	var text = DisplayServer.clipboard_get()
	if text.strip_edges().is_empty():
		_message(a, "剪贴板里没有文本")
		return
	_replace(a, text)

func _copy(a) -> void:
	if _editor.text.strip_edges().is_empty():
		_message(a, "请先输入扩展包内容")
		return
	DisplayServer.clipboard_set(_editor.text)
	_message(a, "已复制扩展包全文", true)

func _install(a) -> void:
	var message = a.packs.install(_editor.text)
	if a.packs.last_error != "":
		_message(a, message)
		return
	_draft = ""
	_show_list(a, false)
	a.toast(message)

func _pick(a, save: bool) -> void:
	if is_instance_valid(_dialog):
		_dialog.queue_free()
	var file_name = "farm.pcmod"
	if save:
		if _editor.text.to_utf8_buffer().size() > a.packs.MAX_BYTES:
			_message(a, "单个扩展包不能超过 64 KiB")
			return
		var parser = JSON.new()
		if parser.parse(_editor.text) != OK:
			_message(a, "请先修正第 %d 行附近的 JSON 格式" % parser.get_error_line())
			return
		var message = a.packs.check_pack(parser.data)
		if message != "":
			_message(a, message)
			return
		file_name = parser.data.id + ".pcmod"
	_dialog = FileDialog.new()
	_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if save else FileDialog.FILE_MODE_OPEN_FILE
	_dialog.use_native_dialog = DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE)
	_dialog.title = "导出扩展包" if save else "读取扩展包"
	_dialog.filters = PackedStringArray(["*.pcmod,*.json ; 农庄扩展包"])
	_dialog.add_theme_font_override("title_font", a.ui.FONT)
	_editor.add_child(_dialog)
	if save:
		_dialog.current_file = file_name
	_dialog.file_selected.connect(_file_selected.bind(a, save))
	_dialog.canceled.connect(_dialog.queue_free)
	_dialog.popup_centered_ratio(0.82)

func _file_selected(path: String, a, save: bool) -> void:
	if is_instance_valid(_dialog):
		_dialog.queue_free()
	if not is_instance_valid(_editor):
		return
	if path.get_extension().to_lower() not in ["pcmod", "json"]:
		_message(a, "请选择 .pcmod 或 .json 文件")
		return
	if save:
		var target = FileAccess.open(path, FileAccess.WRITE)
		if not target:
			_message(a, "文件无法写入，请换个位置或复制全文")
			return
		var bytes = _editor.text.to_utf8_buffer()
		target.store_buffer(bytes)
		target.flush()
		var ok = target.get_error() == OK and target.get_length() == bytes.size()
		target.close()
		_message(a, "已导出 " + path.get_file() if ok else "文件没有完整写入，请重试", ok)
		return
	var source = FileAccess.open(path, FileAccess.READ)
	if not source:
		_message(a, "无法打开文件，请检查读取权限或粘贴全文")
		return
	var size = source.get_length()
	if size <= 0 or size > a.packs.MAX_BYTES:
		source.close()
		_message(a, "文件为空或超过 64 KiB")
		return
	var raw = source.get_buffer(size)
	source.close()
	var text = raw.get_string_from_utf8()
	if raw.size() != size or text.to_utf8_buffer() != raw:
		_message(a, "无法读取，请使用 UTF-8 文本文件")
		return
	_replace(a, text.trim_prefix("\ufeff"))
