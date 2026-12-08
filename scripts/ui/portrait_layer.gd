class_name PortraitLayer
extends Control
## 对话立绘层（屏幕右侧，同一时刻一张）。由通用对话系统调用，章节脚本不直接操作。
## 规则见 docs/production/UI_SPEC.md 第 3 节。
##
## 没有正式立绘时显示占位卡：纯色剪影 + 角色名 + 表情名 + "立绘占位"字样。

var time_scale := 1.0
var shown_portrait := ""   # 当前显示的立绘 ID，"" 表示隐藏
var shown_expr := ""
var shown_name := ""
var is_placeholder := false

var frame: Control         # 立绘显示区域（600×900，贴屏幕右下）
var _holder: Control       # 滑入动画用
var _image: TextureRect
var _card: Panel
var _card_head: Panel
var _card_body: Panel
var _card_title: Label
var _card_info: Label
var _plate: PanelContainer
var _plate_label: Label
var _tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder = Control.new()
	_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)

	var h := PortraitData.display_height()
	var c := PortraitData.canvas()
	var w := h * c.x / c.y
	var margin := float(PortraitData.data().get("right_margin", 40))
	frame = Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.anchor_left = 1.0
	frame.anchor_right = 1.0
	frame.anchor_top = 1.0
	frame.anchor_bottom = 1.0
	frame.offset_left = -margin - w
	frame.offset_right = -margin
	frame.offset_top = -h
	frame.offset_bottom = 0
	_holder.add_child(frame)

	_image = TextureRect.new()
	_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(_image)

	_card = Panel.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.offset_top = 60
	frame.add_child(_card)
	_card_head = Panel.new()
	_card_head.position = Vector2(w / 2 - 110, 150)
	_card_head.size = Vector2(220, 220)
	_card.add_child(_card_head)
	_card_body = Panel.new()
	_card_body.position = Vector2(w / 2 - 210, 400)
	_card_body.size = Vector2(420, h)
	_card.add_child(_card_body)
	_card_title = Label.new()
	_card_title.position = Vector2(0, 24)
	_card_title.size = Vector2(w, 40)
	_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_title.text = "〔立绘占位 · 非正式美术〕"
	_card_title.add_theme_font_size_override("font_size", 24)
	_card_title.add_theme_color_override("font_color", Color(1, 0.75, 0.4))
	_card.add_child(_card_title)
	_card_info = Label.new()
	_card_info.position = Vector2(0, 500)
	_card_info.size = Vector2(w, 120)
	_card_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_info.add_theme_font_size_override("font_size", 30)
	_card_info.add_theme_color_override("font_outline_color", Color.BLACK)
	_card_info.add_theme_constant_override("outline_size", 6)
	_card.add_child(_card_info)

	# 姓名牌：立绘左下角，压在对话框上沿（对话框上沿 y = 820）
	_plate = PanelContainer.new()
	_plate.anchor_left = 1.0
	_plate.anchor_right = 1.0
	_plate.anchor_top = 1.0
	_plate.anchor_bottom = 1.0
	_plate.offset_left = -margin - w - 40
	_plate.offset_right = -margin - w + 280
	_plate.offset_top = -296
	_plate.offset_bottom = -232
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.12, 0.05, 0.05, 0.95)
	ps.border_color = Color(0.85, 0.6, 0.3)
	ps.set_border_width_all(2)
	ps.set_corner_radius_all(6)
	ps.content_margin_left = 20
	ps.content_margin_right = 20
	_plate.add_theme_stylebox_override("panel", ps)
	_plate_label = Label.new()
	_plate_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_plate_label.add_theme_font_size_override("font_size", 30)
	_plate_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.55))
	_plate.add_child(_plate_label)
	_holder.add_child(_plate)

	visible = false
	modulate.a = 0.0


func is_showing() -> bool:
	return shown_portrait != ""


func show_portrait(pid: String, expr: String, plate_text: String, tex: Texture2D, color: Color) -> void:
	var was_hidden := shown_portrait == ""
	var same_char := pid == shown_portrait
	_plate_label.text = plate_text
	shown_name = plate_text
	if same_char and expr == shown_expr and not was_hidden:
		return
	shown_portrait = pid
	shown_expr = expr
	_apply_content(pid, expr, plate_text, tex, color)
	visible = true
	_kill_tween()
	_tween = create_tween()
	if was_hidden:
		# 出现：右侧滑入 40 px + 淡入，0.2 秒
		modulate.a = 0.0
		_holder.position.x = 40
		_tween.set_parallel(true)
		_tween.tween_property(self, "modulate:a", 1.0, _t(0.2))
		_tween.tween_property(_holder, "position:x", 0.0, _t(0.2))
	elif not same_char:
		# 换说话人：淡入新立绘，0.15 秒，不滑动
		_holder.position.x = 0
		modulate.a = 0.35
		_tween.tween_property(self, "modulate:a", 1.0, _t(0.15))
	else:
		# 同一角色换表情：原位快速淡化，0.1 秒
		_holder.position.x = 0
		modulate.a = 0.7
		_tween.tween_property(self, "modulate:a", 1.0, _t(0.1))


func hide_portrait(instant := false) -> void:
	if shown_portrait == "" and not visible:
		return
	shown_portrait = ""
	shown_expr = ""
	_kill_tween()
	if instant:
		modulate.a = 0.0
		visible = false
		return
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, _t(0.2))
	_tween.tween_callback(func(): if shown_portrait == "": visible = false)


func _apply_content(pid: String, expr: String, plate_text: String, tex: Texture2D, color: Color) -> void:
	is_placeholder = tex == null
	_image.texture = tex
	_image.visible = not is_placeholder
	_card.visible = is_placeholder
	if is_placeholder:
		var cs := StyleBoxFlat.new()
		cs.bg_color = Color(color.r, color.g, color.b, 0.35)
		cs.border_color = Color(1, 0.75, 0.4, 0.8)
		cs.set_border_width_all(3)
		cs.set_corner_radius_all(16)
		_card.add_theme_stylebox_override("panel", cs)
		var sil := StyleBoxFlat.new()
		sil.bg_color = Color(color.r, color.g, color.b, 0.95).lightened(0.1)
		sil.set_corner_radius_all(110)
		_card_head.add_theme_stylebox_override("panel", sil)
		var body := sil.duplicate()
		body.set_corner_radius_all(120)
		_card_body.add_theme_stylebox_override("panel", body)
		_card_info.text = "%s\n表情：%s" % [plate_text.replace("（内心）", ""), PortraitData.expr_label(expr)]


func _kill_tween() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()


func _t(s: float) -> float:
	return s / max(time_scale, 0.01)
