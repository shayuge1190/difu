class_name DialogueBox
extends PanelContainer
## 3D 场景中的对话框（底部）。逐字显示：第一次按键显示整句，第二次按键继续。

signal line_done

var is_open := false
var chars_per_second := 40.0
var instant := false

var _name: Label
var _text: Label
var _typing := false
var _shown := 0.0


func _ready() -> void:
	# 底部偏左：x 120～1260（1920×1080 基准），右侧留给立绘（从 x = 1280 开始）
	anchor_left = 0.0
	anchor_right = 0.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = 120
	offset_right = 1260
	offset_top = -260
	offset_bottom = -30
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.06, 0.1, 0.88)
	style.border_color = Color(0.75, 0.55, 0.3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	add_child(box)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 28)
	_name.add_theme_color_override("font_color", Color(1.0, 0.8, 0.45))
	box.add_child(_name)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.add_theme_font_size_override("font_size", 30)
	box.add_child(_text)
	var tip := Label.new()
	tip.text = "空格 / 回车 / 左键 继续"
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tip.add_theme_font_size_override("font_size", 16)
	tip.add_theme_color_override("font_color", Color(0.6, 0.6, 0.65))
	box.add_child(tip)
	visible = false


## style：say 对白 / think 内心独白 / narr 旁白
## has_portrait：有立绘时姓名显示在立绘的姓名牌上，对话框内不再重复显示。
func show_line(who: String, text: String, style: String = "say", has_portrait := false) -> void:
	_name.visible = not has_portrait
	match style:
		"think":
			_name.text = "%s（内心）" % who
			_text.add_theme_color_override("font_color", Color(0.7, 0.75, 0.9))
			_text.text = "（%s）" % text
		"narr":
			_name.text = ""
			_text.add_theme_color_override("font_color", Color(0.85, 0.85, 0.8))
			_text.text = text
		_:
			_name.text = who
			_text.add_theme_color_override("font_color", Color(1, 1, 1))
			_text.text = text
	_shown = 0.0
	_typing = not instant
	_text.visible_characters = -1 if instant else 0
	is_open = true
	visible = true
	await line_done


func advance() -> void:
	if not is_open:
		return
	if _typing:
		_typing = false
		_text.visible_characters = -1
		return
	is_open = false
	visible = false
	line_done.emit()


func _process(delta: float) -> void:
	if _typing:
		_shown += delta * chars_per_second
		_text.visible_characters = int(_shown)
		if _shown >= _text.text.length():
			_typing = false
			_text.visible_characters = -1


func _unhandled_input(event: InputEvent) -> void:
	if is_open and event.is_action_pressed("advance"):
		get_viewport().set_input_as_handled()
		advance()
