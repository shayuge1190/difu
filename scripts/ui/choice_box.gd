class_name ChoiceBox
extends VBoxContainer
## 选项菜单（剧情选项、传送菜单、标题菜单共用）。鼠标点击或数字键 1-9 选择。

signal picked(index: int)

var is_open := false
var _title: Label
## 按钮背景接近不透明，避免 3D 场景里的文字透过按钮显示（实机验收：结尾选项透出占位文字）
var _sb_normal: StyleBoxFlat
var _sb_hover: StyleBoxFlat
var _sb_disabled: StyleBoxFlat
var _sb_focus: StyleBoxFlat


func _ready() -> void:
	# 屏幕居中：锚点在中心，用 offset 定位，高度随选项数量向上下两侧扩展
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -380
	offset_right = 380
	offset_top = -40
	offset_bottom = 40
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	add_theme_constant_override("separation", 12)
	_sb_normal = _make_sb(Color(0.09, 0.08, 0.11, 0.95), Color(0.45, 0.36, 0.25, 0.7), 1)
	_sb_hover = _make_sb(Color(0.18, 0.13, 0.14, 0.97), Color(0.95, 0.75, 0.4), 2)
	_sb_disabled = _make_sb(Color(0.07, 0.07, 0.08, 0.95), Color(0.3, 0.3, 0.32, 0.6), 1)
	_sb_focus = _make_sb(Color(0, 0, 0, 0), Color(0.95, 0.75, 0.4), 2)
	_sb_focus.draw_center = false
	visible = false


func _make_sb(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(6)
	return sb


func ask(texts: Array, disabled: Array = [], title: String = "") -> int:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	if title != "":
		_title = Label.new()
		_title.text = title
		_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_title.add_theme_font_size_override("font_size", 32)
		add_child(_title)
	for i in texts.size():
		var b := Button.new()
		b.text = "%d. %s" % [i + 1, texts[i]]
		b.add_theme_font_size_override("font_size", 28)
		b.custom_minimum_size = Vector2(760, 64)
		b.disabled = i < disabled.size() and bool(disabled[i])
		b.add_theme_stylebox_override("normal", _sb_normal)
		b.add_theme_stylebox_override("hover", _sb_hover)
		b.add_theme_stylebox_override("pressed", _sb_hover)
		b.add_theme_stylebox_override("disabled", _sb_disabled)
		b.add_theme_stylebox_override("focus", _sb_focus)
		b.add_theme_color_override("font_disabled_color", Color(0.5, 0.5, 0.55))
		b.pressed.connect(_on_pressed.bind(i))
		add_child(b)
	is_open = true
	visible = true
	for c in get_children():
		if c is Button and not c.disabled:
			c.grab_focus.call_deferred()
			break
	var idx: int = await picked
	is_open = false
	visible = false
	return idx


func option_count() -> int:
	var n := 0
	for c in get_children():
		if c is Button:
			n += 1
	return n


func is_option_disabled(i: int) -> bool:
	var n := 0
	for c in get_children():
		if c is Button:
			if n == i:
				return c.disabled
			n += 1
	return true


## 供测试与键盘使用。禁用的选项不会被选中。
func pick(i: int) -> void:
	if is_open and i >= 0 and i < option_count() and not is_option_disabled(i):
		picked.emit(i)


func _on_pressed(i: int) -> void:
	pick(i)


func _unhandled_input(event: InputEvent) -> void:
	if not is_open or not (event is InputEventKey) or not event.pressed:
		return
	var k: int = event.keycode
	if k >= KEY_1 and k <= KEY_9:
		get_viewport().set_input_as_handled()
		pick(k - KEY_1)
