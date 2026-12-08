class_name CGPlayer
extends CanvasLayer
## 统一的全屏 CG 播放器（第四节 CG 铁律）。
##
## - 一段 CG = 多个镜头（shots），作为一个连续流程从头播到尾。
## - 播放期间全屏遮挡 3D 场景，吞掉所有输入，玩家不能操作、不能跳过。
## - 镜头之间不返回游戏；CG 内的人物台词作为字幕显示在 CG 画面上，不使用游戏对话框。
## - play() 在整段播放完成后才返回；调用方（StoryRunner）只有在返回后才执行下一条剧情。
##
## 镜头字段：
##   desc   画面说明。没有正式素材时作为占位画面显示。
##   image  res:// 路径的静态图（可选）。
##   frames 序列帧路径数组（可选），配合 fps。
##   video  res:// 路径的 .ogv 视频（可选）。
##   lines  [{who, text}] CG 内字幕。
##   overlay 由 Godot 叠加在画面上的文字（例如「阳寿已尽」），不画进 CG 图片。
##   art_note 美术制作说明（只给美术看，游戏不显示）。

signal finished(cg_id: String)

var playing := false
var current_id := ""
var time_scale := 1.0

var _root: Control
var _bg: ColorRect
var _image: TextureRect
var _video: VideoStreamPlayer
var _desc: Label
var _subtitle: Label
var _badge: Label
var _overlay: Label
var _fade: ColorRect


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	_bg = ColorRect.new()
	_bg.color = Color(0.05, 0.05, 0.08)
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_bg)

	_image = TextureRect.new()
	_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_root.add_child(_image)

	_video = VideoStreamPlayer.new()
	_video.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_video.expand = true
	_video.visible = false
	_root.add_child(_video)

	_desc = Label.new()
	_desc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_desc.offset_left = 240
	_desc.offset_right = -240
	_desc.offset_top = 160
	_desc.offset_bottom = -320
	_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.add_theme_font_size_override("font_size", 34)
	_desc.add_theme_color_override("font_color", Color(0.85, 0.82, 0.75))
	_root.add_child(_desc)

	_subtitle = Label.new()
	_subtitle.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_subtitle.offset_top = -230
	_subtitle.offset_bottom = -80
	_subtitle.offset_left = 200
	_subtitle.offset_right = -200
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.add_theme_font_size_override("font_size", 36)
	_subtitle.add_theme_color_override("font_outline_color", Color.BLACK)
	_subtitle.add_theme_constant_override("outline_size", 8)
	_root.add_child(_subtitle)

	_overlay = Label.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_overlay.add_theme_font_size_override("font_size", 64)
	_overlay.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8))
	_overlay.add_theme_color_override("font_outline_color", Color.BLACK)
	_overlay.add_theme_constant_override("outline_size", 10)
	_root.add_child(_overlay)

	_badge = Label.new()
	_badge.position = Vector2(32, 24)
	_badge.add_theme_font_size_override("font_size", 22)
	_badge.add_theme_color_override("font_color", Color(1, 0.6, 0.3))
	_root.add_child(_badge)

	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)

	visible = false


func _input(event: InputEvent) -> void:
	if playing:
		get_viewport().set_input_as_handled()


## before_reveal：CG 结束、遮罩淡出之前调用（用于在 CG 覆盖下切换到 CG 结束后返回的场景）。
func play(data: Dictionary, cg_id: String, before_reveal: Callable = Callable()) -> void:
	playing = true
	current_id = cg_id
	visible = true
	_fade.modulate.a = 1.0
	var shots: Array = data.get("shots", [])
	var placeholder := not _has_real_media(shots)
	for i in shots.size():
		var shot: Dictionary = shots[i]
		_show_shot(shot, data, i, shots.size(), placeholder)
		await _tween_fade(0.0, 0.4)
		if shot.has("video") and ResourceLoader.exists(shot["video"]):
			_video.stream = load(shot["video"])
			_video.visible = true
			_video.play()
			await _video.finished
			_video.visible = false
		elif shot.has("frames"):
			await _play_frames(shot["frames"], float(shot.get("fps", 12)))
		else:
			await _wait(clampf(String(shot.get("desc", "")).length() * 0.08, 2.0, 6.0))
		for line in shot.get("lines", []):
			var who := String(line.get("who", ""))
			var text := String(line.get("text", ""))
			_subtitle.text = ("%s：%s" % [who, text]) if who != "" else text
			await _wait(clampf(1.5 + text.length() * 0.12, 2.0, 9.0))
		_subtitle.text = ""
		if i < shots.size() - 1:
			await _tween_fade(1.0, 0.3)
	await _tween_fade(1.0, 0.5)
	_overlay.text = ""
	if before_reveal.is_valid():
		await before_reveal.call()
	visible = false
	playing = false
	finished.emit(cg_id)


func _has_real_media(shots: Array) -> bool:
	for s in shots:
		if s.has("image") and ResourceLoader.exists(s["image"]):
			return true
		if s.has("video") and ResourceLoader.exists(s["video"]):
			return true
	return false


func _show_shot(shot: Dictionary, data: Dictionary, i: int, total: int, placeholder: bool) -> void:
	_image.texture = null
	if shot.has("image") and ResourceLoader.exists(shot["image"]):
		_image.texture = load(shot["image"])
	var tint: Color = Color.from_string(String(data.get("tint", "#202430")), Color(0.12, 0.13, 0.18))
	_bg.color = tint.darkened(0.2 + 0.05 * (i % 3))
	_desc.text = String(shot.get("desc", "")) if _image.texture == null else ""
	_subtitle.text = ""
	_overlay.text = String(shot.get("overlay", ""))
	if _overlay.text != "":
		_desc.text = ""
	if placeholder:
		_badge.text = "〔占位 CG，非正式美术〕 %s · %s · 镜头 %d / %d" % [current_id, data.get("title", ""), i + 1, total]
	else:
		_badge.text = ""


func _play_frames(paths: Array, fps: float) -> void:
	for p in paths:
		if ResourceLoader.exists(p):
			_image.texture = load(p)
		await _wait(1.0 / max(fps, 1.0))


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds / max(time_scale, 0.01), true).timeout


func _tween_fade(alpha: float, seconds: float) -> void:
	var t := create_tween()
	t.tween_property(_fade, "modulate:a", alpha, seconds / max(time_scale, 0.01))
	await t.finished
