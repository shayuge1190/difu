class_name ChoiceBox
extends VBoxContainer
## 选项菜单（剧情选项、传送菜单、标题菜单共用）。鼠标点击或数字键 1-9 选择。

signal picked(index: int)

var is_open := false
var _title: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(760, 0)
	position = Vector2(-380, -200)
	add_theme_constant_override("separation", 12)
	visible = false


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
