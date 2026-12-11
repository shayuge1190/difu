class_name GameUI
extends CanvasLayer
## 游戏内 HUD：任务、周目/轮回点、交互提示、操作提示、对话框、选项菜单、黑幕。

var dialogue: DialogueBox
var choice: ChoiceBox
var portraits: PortraitLayer
var title_backdrop: ColorRect
## 每个立绘当前的表情（表情对角色持续有效，一段对话结束时清空）
var expr_memory := {}
## 最近一句对白的解析结果（供测试检查）
var last_line := {}
var line_serial := 0
var quest_label: Label
var status_label: Label
var prompt_label: Label
var hint_label: Label
var notice_label: Label
var fade: ColorRect


func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	quest_label = _label(root, Vector2(32, 24), 28, Color(1, 0.85, 0.5))
	status_label = _label(root, Vector2(32, 64), 20, Color(0.75, 0.8, 0.95))
	hint_label = _label(root, Vector2(32, 96), 20, Color(0.7, 0.9, 0.7))

	prompt_label = Label.new()
	prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.position = Vector2(-300, -320)
	prompt_label.custom_minimum_size = Vector2(600, 40)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 28)
	root.add_child(prompt_label)

	notice_label = Label.new()
	notice_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	notice_label.position = Vector2(-620, 24)
	notice_label.custom_minimum_size = Vector2(590, 0)
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	notice_label.add_theme_font_size_override("font_size", 18)
	notice_label.add_theme_color_override("font_color", Color(1, 0.6, 0.3))
	notice_label.text = "原型版本：角色、场景均为占位资源，非正式美术"
	root.add_child(notice_label)

	# 标题画面遮罩：放在所有 UI 之下、3D 场景之上
	title_backdrop = ColorRect.new()
	title_backdrop.color = Color(0.03, 0.02, 0.05, 0.72)
	title_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_backdrop.visible = false
	root.add_child(title_backdrop)
	root.move_child(title_backdrop, 0)   # 在"原型版本"提示之下，提示保持清晰

	portraits = PortraitLayer.new()
	root.add_child(portraits)
	dialogue = DialogueBox.new()
	root.add_child(dialogue)
	choice = ChoiceBox.new()
	root.add_child(choice)

	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.modulate.a = 0.0
	root.add_child(fade)

	GameState.state_changed.connect(refresh_status)
	refresh_status()


func _label(parent: Control, pos: Vector2, size: int, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l


func refresh_status() -> void:
	status_label.text = "第 %d 周目 · 轮回点 %d" % [GameState.playthrough, GameState.loop_points]


var _quest_serial := 0
## 显示过的任务文字记录（调试与测试用）
var quest_log: Array = []


func set_quest(text: String) -> void:
	_quest_serial += 1
	quest_label.text = ("任务：" + text) if text != "" else ""
	if text != "":
		quest_log.append(quest_label.text)


## 任务完成时显示"任务完成：……"约 2.5 秒，然后清空（期间有新任务则直接显示新任务）。
func show_quest_done(prev: String, time_scale: float = 1.0) -> void:
	_quest_serial += 1
	var serial := _quest_serial
	quest_label.text = "任务完成：" + prev
	quest_log.append(quest_label.text)
	await get_tree().create_timer(maxf(2.5 / maxf(time_scale, 0.01), 0.05)).timeout
	if serial == _quest_serial:
		quest_label.text = ""


func set_hint(text: String) -> void:
	hint_label.text = ("提示：" + text) if text != "" else ""


func set_prompt(text: String) -> void:
	prompt_label.text = text


func set_title_backdrop(on: bool) -> void:
	title_backdrop.visible = on


func set_hud_visible(v: bool) -> void:
	quest_label.visible = v
	status_label.visible = v
	hint_label.visible = v
	prompt_label.visible = v


# ---- 通用对白与立绘（UI_SPEC.md 第 3 节）----

static func speaker_id_for(step: Dictionary) -> String:
	if step.has("speaker"):
		return String(step["speaker"])
	return String(StoryData.character_by_name(String(step.get("who", ""))).get("id", ""))


## 解析一句对白应显示的立绘与表情。旁白、幽灵、portrait = "none" 不显示立绘。
func resolve_line(op: String, step: Dictionary) -> Dictionary:
	var sid := speaker_id_for(step)
	var c := StoryData.character_by_id(sid)
	var ghost := bool(c.get("ghost", false))
	var no_portrait := bool(c.get("no_portrait", false))
	var name := String(step.get("name", step.get("who", c.get("name", ""))))
	var pid := ""
	if op != "narr" and not no_portrait and sid != "":
		pid = String(step.get("portrait", sid))
		if pid == "none":
			pid = ""
	var expr := ""
	if pid != "":
		if step.has("expr"):
			expr_memory[pid] = String(step["expr"])
		expr = PortraitData.resolve_expr(pid, String(expr_memory.get(pid, "normal")))
	return {"speaker": sid, "portrait": pid, "expr": expr, "name": name, "ghost": ghost, "no_portrait": no_portrait, "op": op}


func _show_resolved(r: Dictionary) -> void:
	if r.portrait == "":
		portraits.hide_portrait()
		return
	var plate: String = r.name + ("（内心）" if r.op == "think" else "")
	var color := Color.from_string(String(StoryData.character_by_id(r.speaker).get("color", "#666666")), Color.GRAY)
	portraits.show_portrait(r.portrait, r.expr, plate, PortraitData.texture(r.portrait, r.expr), color)


func present_line(op: String, step: Dictionary) -> void:
	var r := resolve_line(op, step)
	r["text"] = String(step.get("text", ""))
	last_line = r
	line_serial += 1
	_show_resolved(r)
	await dialogue.show_line(r.name, r.text, op, r.portrait != "")


## 选项显示时的立绘：choice 写了 speaker 才显示（如主角自己的台词选项），否则隐藏。
func present_choice_speaker(step: Dictionary) -> void:
	if step.has("speaker"):
		_show_resolved(resolve_line("say", step))
	else:
		portraits.hide_portrait()


## 一段对话结束（玩家恢复自由操作）：立绘退场、表情重置。
func end_conversation() -> void:
	portraits.hide_portrait()
	expr_memory.clear()


func is_modal_open() -> bool:
	return dialogue.is_open or choice.is_open


func fade_to(alpha: float, seconds: float, time_scale: float = 1.0) -> void:
	var t := create_tween()
	t.tween_property(fade, "modulate:a", alpha, seconds / max(time_scale, 0.01))
	await t.finished
