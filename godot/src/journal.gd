extends RefCounted
## Presentation only. Even in a local game, mutations go through the same host commands.

const INK = "503320"
const QUIET = "78553b"
const GREEN = "266853"
const AMBER = "9e5214"
const ROSE = "aa433b"
const TABS = ["当前", "可领", "主线", "委托", "伙伴", "节庆", "成就", "回忆"]
const ICON = {"主线": "clock", "委托": "book", "伙伴": "heart", "节庆": "star", "成就": "trophy"}
const EMBLEM = {"qiao": "gear", "su": "leaf", "lu": "stew", "yu": "rocket"}
const STAMPS = ["芽", "萤", "穗", "雪"]
const PAGE_SIZE = 6

var tab := "当前"
var sheet := 0
var selected := ""
var offer := ""
var all_gifts := false
var last_action := ""

func reset() -> void:
	tab = "当前"
	sheet = 0
	selected = ""
	offer = ""
	all_gifts = false
	last_action = ""

func render(a, page: String, body: VBoxContainer) -> void:
	match page:
		"book":
			_book(a, body)
		"friends":
			if a.npc in a.story.npc_ids:
				selected = a.npc
			a.npc = ""
			if selected not in a.story.npc_ids:
				selected = a.story.npc_ids[0]
			_friends(a, body)

func _send(a, op: String, args: Array) -> void:
	last_action = op
	if op == "gift":
		offer = ""
		all_gifts = false
	a.do(op, args)

func _switch(a, category: String, page_number: int = 0) -> void:
	tab = category
	sheet = page_number
	last_action = ""
	a.refresh(false)

func _visit(a, who: String) -> void:
	a.npc = who
	a.open("friends")

func _choose(a, who: String) -> void:
	selected = who
	a.npc = ""
	offer = ""
	all_gifts = false
	last_action = ""
	a.refresh(false)

func _feedback(a, parent) -> void:
	if last_action == "" or a.feedback == "":
		return
	var ui = a.ui
	var row = ui.h(ui.card(parent), 10)
	var icon := "heart" if last_action in ["gift", "talk"] else "book"
	ui.sprite(row, icon, 32)
	ui.label(row, a.feedback, 20, GREEN, true)

func _book(a, body) -> void:
	var ui = a.ui
	var s: Dictionary = a.farm.s
	var cards: Array = a.story.cards(s)
	var focus: Dictionary = a.story.focus(s)
	var target: String = focus.get("id", "")
	var claimable := 0
	var visible := []
	var others := []
	for c in cards:
		if c.ready:
			claimable += 1
		if tab == "回忆":
			if c.done:
				visible.append(c)
		elif tab == "可领":
			if c.ready:
				visible.append(c)
		elif tab == "当前" or tab == c.category:
			if c.done:
				if tab != "当前":
					others.append(c)
			elif c.id == target:
				visible.push_front(c)
			elif c.ready:
				visible.append(c)
			else:
				others.append(c)
	visible.append_array(others)

	var row = ui.h(body, 6)
	for title in TABS:
		var text: String = title if title != "可领" else "可领 %d" % claimable
		var kind := "green" if title == tab else ("gold" if title == "可领" and claimable > 0 else "plain")
		ui.fill(ui.btn(row, text, _switch.bind(a, title), "", kind, 0, 48))

	var summary = ui.h(body, 8)
	ui.sprite(summary, "clock", 29)
	var chapter := int(s.story.chapter)
	ui.label(summary, "钟楼已修复" if chapter == 8 else "钟楼 %d / 8" % chapter, 19, GREEN)
	ui.space(summary)
	for i in STAMPS.size():
		var earned: bool = s.story.stamps[i] > 0
		var stamp = ui.sprite(summary, ["leaf", "sun", "wheat", "moon"][i], 26)
		if not earned:
			stamp.modulate = Color(0.45, 0.39, 0.29, 0.43)
		ui.label(summary, STAMPS[i] + ("印" if earned else " ·"), 17, AMBER if earned else QUIET)
	ui.space(summary)
	ui.btn(summary, "拜访伙伴", a.open.bind("friends"), "heart", "gold", 155, 44)
	_feedback(a, body)
	if tab == "节庆":
		var day := int(s.day)
		var season: String = a.farm.seasons[a.farm.season()]
		var date := "第 %d 年 · %s季第 %d 天" % [1 + floori((day - 1) / 28.0), season, 1 + (day - 1) % 7]
		ui.label(body, date + "　每季第 5–7 天开放，集齐四枚印章可领取成就。", 19, QUIET, true)
	if visible.is_empty():
		var empty := "这里暂时没有任务。"
		if tab == "回忆":
			empty = "完成第一项任务后，可以在这里重读往事。"
		elif tab == "可领":
			empty = "眼下没有可领取的奖励。看看手记里的当前目标吧。"
		ui.label(ui.card(body), empty, 20, QUIET, true)
		return
	var count := ceili(visible.size() / float(PAGE_SIZE))
	sheet = mini(sheet, count - 1)
	if count > 1:
		_pager(a, body, count, visible.size())
	for i in range(sheet * PAGE_SIZE, mini(visible.size(), (sheet + 1) * PAGE_SIZE)):
		var c: Dictionary = visible[i]
		_task(a, body, c, c.id == target, false)
	if count > 1:
		_pager(a, body, count, visible.size())

func _pager(a, body, count: int, total: int) -> void:
	var ui = a.ui
	var row = ui.h(body)
	ui.label(row, "共 %d 项　·　交付时会扣除所列物品" % total, 17, QUIET, true)
	ui.btn(row, "上一页", _switch.bind(a, tab, sheet - 1), "", "plain", 96, 43).disabled = sheet == 0
	ui.label(row, "%d / %d" % [sheet + 1, count], 18, INK)
	ui.btn(row, "下一页", _switch.bind(a, tab, sheet + 1), "", "plain", 96, 43).disabled = sheet + 1 == count

func _task(a, body, c: Dictionary, current: bool, in_profile: bool) -> void:
	var ui = a.ui
	var frame = ui.card(body)
	var row = ui.h(frame, 12)
	var left = ui.fill(ui.v(row, 4))
	var head = ui.h(left, 7)
	ui.sprite(head, "check" if c.done else ICON[c.category], 31)
	var credit: String = c.category
	if c.npc != "" and not in_profile and not c.id.begins_with("daily."):
		credit += " · " + a.story.profile(a.farm.s, c.npc).name
	ui.label(head, credit, 17, QUIET)
	ui.label(head, c.title, 22, INK, true)
	if current:
		ui.label(head, "追踪中", 17, GREEN)
	elif c.done:
		ui.label(head, "已完成", 17, GREEN)
	ui.label(left, c.desc, 18, QUIET, true)
	if c.done:
		return
	ui.label(left, c.progress, 19, GREEN if c.ready else INK, true)
	ui.label(left, "奖励　" + c.reward, 17, AMBER, true)
	var commands = ui.v(row, 5)
	commands.alignment = BoxContainer.ALIGNMENT_CENTER
	if c.ready:
		var action := "交付" if c.delivery else "领取"
		ui.btn(commands, action, _send.bind(a, "claim", [c.id]), "check", "green", 140, 48)
	else:
		if not in_profile and c.npc != "" and c.category in ["主线", "伙伴", "节庆"]:
			var name_text: String = a.story.profile(a.farm.s, c.npc).name
			ui.btn(commands, "找" + name_text, _visit.bind(a, c.npc), "heart", "plain", 140, 46)
	var pinned: bool = a.farm.s.story.track == c.id
	var next_id: String = "" if pinned else c.id
	var label := "取消追踪" if pinned else ("固定目标" if current else "追踪")
	ui.btn(commands, label, _send.bind(a, "track", [next_id]), "" if pinned else "star", "plain" if pinned else "gold", 140, 46)

func _friends(a, body) -> void:
	var ui = a.ui
	var s: Dictionary = a.farm.s
	var row = ui.h(body, 8)
	for who in a.story.npc_ids:
		var card: Dictionary = a.story.profile(s, who)
		var style := "green" if selected == who else "plain"
		var caption := "%s · %d 心" % [card.name, card.hearts]
		ui.fill(ui.btn(row, caption, _choose.bind(a, who), EMBLEM[who], style, 0, 54))
	var p: Dictionary = a.story.profile(s, selected)
	var box = ui.card(body)
	var head = ui.h(box, 7)
	ui.sprite(head, EMBLEM[selected], 41)
	ui.label(head, p.name, 26, INK)
	ui.label(head, p.role, 19, QUIET)
	ui.space(head)
	for i in 5:
		var heart = ui.sprite(head, "heart", 29)
		if p.hearts <= i:
			heart.modulate = Color(0.58, 0.5, 0.35, 0.35)
	ui.space(head)
	var talk_text := "再聊聊" if p.talked else ("聊聊" if p.hearts == 5 else "聊聊 +1")
	ui.btn(head, talk_text, _send.bind(a, "talk", [selected]), "book", "plain" if p.talked else "green", 158, 50)
	ui.label(box, p.desc, 18, QUIET, true)
	if s.planet == 0 and a.has_method("survey_to"):
		var routine = a.district.schedule(s, selected, a.farm.weather())
		var line = ui.h(box)
		ui.label(line, "%s  ·  %s" % [a.district.PLACES[routine[0]], routine[1]], 18, GREEN)
		ui.space(line)
		var pos = a.world.people[selected].position
		ui.btn(line, "去看看", a.survey_to.bind(pos.x,pos.z), "map", "green", 138, 46)
	_feedback(a, body)
	_gifts(a, body, p)
	var bar = ui.h(body)
	ui.sprite(bar, "book", 30)
	ui.label(bar, "%s的故事　%d / 3" % [p.name, p.stage], 21, INK)
	ui.space(bar)
	ui.btn(bar, "查看手记", a.open.bind("book"), "", "plain", 126, 44)
	for c in a.story.cards(s):
		if c.category == "伙伴" and c.npc == selected and not c.done:
			_task(a, body, c, a.story.focus(s).get("id", "") == c.id, true)
			return
	ui.label(ui.card(body), "你们的三段往事都记进了手记。明天也来聊聊吧。", 19, GREEN, true)

func _toggle_gifts(a) -> void:
	all_gifts = not all_gifts
	offer = ""
	a.refresh()

func _pick(a, item_id: String) -> void:
	offer = "" if offer == item_id else item_id
	a.refresh()

func _gifts(a, body, p: Dictionary) -> void:
	var ui = a.ui
	var f = a.farm
	var inv: Dictionary = f.s.inv
	var box = ui.card(body)
	var head = ui.h(box)
	var names := []
	for id in p.likes:
		names.append(f.items[id].name)
	ui.label(head, "喜爱　" + "、".join(names), 19, ROSE, true)
	if p.given:
		ui.sprite(head, "check", 27)
		ui.label(head, "今日已送礼", 18, GREEN)
		return
	ui.btn(head, "只看喜爱" if all_gifts else "更多礼物", _toggle_gifts.bind(a), "bag", "plain", 148, 44)
	if offer != "" and inv.get(offer, 0) <= 0:
		offer = ""
	var choices: Array = p.likes.duplicate()
	for id in p.likes:
		if inv.get("rare_" + id, 0) > 0:
			choices.append("rare_" + id)
	if all_gifts:
		for item_id in inv:
			if inv[item_id] > 0 and item_id not in choices and a.story.can_gift(item_id):
				choices.append(item_id)
	var preview = ui.h(box, 8)
	if offer == "":
		var tip := "每日一份　·　喜爱 +3，其他 +2，精品额外 +1。先选择物品，再送出。"
		if p.hearts == 5:
			tip = "好感已满。仍可送礼表达心意，送出后会消耗一件物品。"
		ui.label(preview, tip, 17, QUIET, true)
	else:
		ui.sprite(preview, offer, 34)
		var caption := "送给%s　%s ×1" % [p.name, f.items[offer].name]
		var gain: int = a.story.gift_points(f.s, selected, offer)
		caption += "　好感 +%d" % gain if gain > 0 else "　好感已满"
		ui.label(preview, caption, 19, INK, true)
		ui.btn(preview, "送出 ×1", _send.bind(a, "gift", [selected, offer]), "heart", "green", 148, 48)
	var tiles = ui.grid(box, 3 if choices.size() == 3 else 4)
	for key in choices:
		var stock := int(inv.get(key, 0))
		var amount := str(stock) if stock < 10000 else "%d万" % floori(stock / 10000.0)
		var caption := "%s ×%s" % [f.items[key].name, amount]
		var style := "green" if offer == key else ("gold" if key.trim_prefix("rare_") in p.likes else "plain")
		var b = ui.fill(ui.btn(tiles, caption, _pick.bind(a, key), key, style, 0, 48))
		b.disabled = stock <= 0
		b.clip_text = true
		b.set_meta("tip", caption)
