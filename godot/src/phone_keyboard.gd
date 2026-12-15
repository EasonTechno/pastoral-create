extends Control
## A trailing spacer for touch forms. ScrollContainer.follow_focus only sees
## its own bounds, not the part that Android's IME covers.

var _field: LineEdit
var _inset := 0
var _window_height := 0
var _settle := 0


static func attach(body: VBoxContainer) -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		return
	if not body.get_parent() is ScrollContainer:
		return
	if body.find_children("*", "LineEdit", true, false).is_empty():
		return
	var margin = new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.visible = false
	body.add_child(margin)


func _process(_delta: float) -> void:
	var keyboard := DisplayServer.virtual_keyboard_get_height()
	var height := DisplayServer.window_get_size().y
	if keyboard <= 0:
		_window_height = height
		_adjust(height, null)
		return
	# A window resized by the system may already have part of the inset.
	var top := maxi(height, _window_height) - maxi(0, keyboard)
	_adjust(top, get_viewport().gui_get_focus_owner() as LineEdit)


func _adjust(top: int, field: LineEdit) -> void:
	var body := get_parent()
	var scroll := body.get_parent() as ScrollContainer
	if not is_instance_valid(scroll):
		return
	var transform := scroll.get_screen_transform()
	var scale_y := maxf(.01, transform.y.y)
	var bottom := transform.origin.y + scroll.size.y * scale_y
	var inset := 0
	if field and body.is_ancestor_of(field):
		inset = ceili(maxf(0, bottom - top) / scale_y)
	else:
		field = null
	if field != _field or inset != _inset:
		_field = field
		_inset = inset
		visible = inset > 0
		custom_minimum_size.y = inset + 12 if visible else 0
		# The new scroll range becomes available after container layout.
		_settle = 3 if visible else 0
		scroll.queue_sort.call_deferred()
		scroll.queue_redraw.call_deferred()
	if _settle <= 0 or not field:
		return
	_settle -= 1
	# Once the keyboard and focused field settle, let players scroll freely.
	var row_top := (field.get_screen_transform().origin.y - transform.origin.y) / scale_y
	var hidden := row_top + field.size.y + 10 - (scroll.size.y - inset)
	if hidden > 0:
		scroll.scroll_vertical += ceili(minf(hidden, maxf(0, row_top)))
	elif row_top < 0:
		scroll.scroll_vertical += floori(row_top)
