class_name StoryRunner
extends Node
## 通用章节流程执行器。七章共用同一套逻辑，章节差异只在 data/chapters/*.json。
##
## 指令按顺序执行，每条执行完才进入下一条。CG 指令会等待整段 CG 播放完毕
## （CGPlayer.play 返回）才继续，因此 CG 播放中不可能出现对白、选项或场景切换。
##
## 指令一览（字段见 docs/production/STORY_SCRIPT_FORMAT.md）：
##   say / think / narr          对白、内心独白、旁白
##   quest                       更新任务，并写入检查点
##   hint                        操作提示（不是剧情）
##   scene                       剧情强制切换场景
##   guests / follow / unfollow  场景中的剧情角色、跟随主角的角色
##   wait_interact / wait_arrive 等玩家走过去交互 / 用传送点前往地点
##   choice / branch / goto / label
##   cg                          播放一整段 CG
##   unlock_location / wait / end

signal chapter_finished(chapter_id: String, ending: String)
signal _resume

var main: Node
var chapter_id := ""
var steps: Array = []
var labels := {}
var pc := 0
var running := false
var waiting_kind := ""   # "" / "interact" / "arrive"
var waiting_arg := ""
var current_quest := ""
var event_log: Array = []
var _generation := 0


func load_chapter(id: String) -> bool:
	var data := StoryData.chapter(id)
	if data.is_empty():
		return false
	chapter_id = id
	steps = data.get("steps", [])
	labels = {}
	for i in steps.size():
		if steps[i].get("op") == "label":
			labels[steps[i].get("name")] = i
	return true


func start(id: String, start_pc := 0) -> void:
	if not load_chapter(id):
		push_error("无法载入章节：%s" % id)
		return
	_generation += 1
	var gen := _generation
	pc = start_pc
	running = true
	log_event("chapter_start:%s:%d" % [id, start_pc])
	while running and gen == _generation and pc < steps.size():
		var step: Dictionary = steps[pc]
		var this_pc := pc
		pc += 1
		await _exec(step, this_pc)
	if gen == _generation:
		running = false


func stop() -> void:
	_generation += 1
	running = false
	waiting_kind = ""
	_resume.emit()


func log_event(text: String) -> void:
	event_log.append(text)


func is_free_roam() -> bool:
	return running and waiting_kind != ""


func notify_interact(target: String) -> bool:
	if waiting_kind == "interact" and waiting_arg == target:
		waiting_kind = ""
		_resume.emit()
		return true
	return false


func notify_arrive(location_id: String) -> void:
	if waiting_kind == "arrive" and waiting_arg == location_id:
		waiting_kind = ""
		_resume.emit()


# ---- 条件 ----

## 支持：can_unlock:ID:COST / unlocked:ID / has_points:N / playthrough>=N
static func eval_condition(cond: String) -> bool:
	if cond == "":
		return true
	var parts := cond.split(":")
	match parts[0]:
		"can_unlock":
			return GameState.can_unlock(parts[1], int(parts[2]))
		"unlocked":
			return GameState.is_unlocked(parts[1])
		"has_points":
			return GameState.loop_points >= int(parts[1])
	if cond.begins_with("playthrough>="):
		return GameState.playthrough >= int(cond.substr("playthrough>=".length()))
	push_error("未知条件：%s" % cond)
	return false


## 选项列表中真正显示给玩家的项。
static func visible_options(options: Array) -> Array:
	var out: Array = []
	for o in options:
		if o.has("unlock") and not GameState.can_unlock(o["unlock"], int(o.get("cost", 1))):
			continue
		if not eval_condition(String(o.get("show_if", ""))):
			continue
		out.append(o)
	return out


static func option_label(o: Dictionary) -> String:
	var text := String(o.get("text", ""))
	if o.has("unlock"):
		if GameState.is_unlocked(o["unlock"]):
			text += "（已解锁）"
		else:
			text += "（消耗 %d 点轮回点）" % int(o.get("cost", 1))
	if o.get("disabled", false):
		text += String(o.get("note", ""))
	return text


# ---- 执行 ----

func _jump(label: String) -> void:
	if not labels.has(label):
		push_error("%s：找不到标签 %s" % [chapter_id, label])
		running = false
		return
	pc = labels[label]


func _exec(s: Dictionary, this_pc: int) -> void:
	var op := String(s.get("op", ""))
	match op:
		"say", "think", "narr":
			log_event("%s:%s" % [op, String(s.get("who", s.get("speaker", "")))])
			await main.present_line(op, s)
		"quest":
			var prev := current_quest
			current_quest = String(s.get("text", ""))
			if current_quest == "" and prev != "":
				main.ui.show_quest_done(prev, main.time_scale)   # 任务完成：短暂提示后清空
			else:
				main.ui.set_quest(current_quest)
			log_event("quest:" + current_quest)
			GameState.set_checkpoint(main.snapshot(chapter_id, this_pc, current_quest))
		"hint":
			main.ui.set_hint(String(s.get("text", "")))
		"scene":
			log_event("scene:" + String(s.get("id")))
			await main.change_location_faded(String(s.get("id")), String(s.get("at", "")))
		"guests":
			main.set_guests(s.get("list", []), s.get("at", []))
		"despawn":
			for id in s.get("list", []):
				main.despawn_actor(String(id))
		"follow":
			main.add_follower(String(s.get("id")))
		"unfollow":
			main.remove_follower(String(s.get("id")))
		"wait_interact":
			var target := String(s.get("target"))
			if s.has("hint"):
				main.ui.set_hint(String(s["hint"]))
			waiting_kind = "interact"
			waiting_arg = target
			log_event("wait_interact:" + target)
			await _resume
			main.ui.set_hint("")
		"wait_arrive":
			var loc := String(s.get("scene"))
			if main.current_location != loc:
				main.ui.set_hint(String(s.get("hint", "走到传送点，前往「%s」" % LocationBuilder.display_name(loc))))
				waiting_kind = "arrive"
				waiting_arg = loc
				log_event("wait_arrive:" + loc)
				await _resume
				main.ui.set_hint("")
		"choice":
			var opts := visible_options(s.get("options", []))
			if opts.is_empty():
				push_error("%s 第 %d 步：没有可显示的选项" % [chapter_id, this_pc])
				return
			var texts: Array = []
			var disabled: Array = []
			for o in opts:
				texts.append(option_label(o))
				disabled.append(bool(o.get("disabled", false)))
			log_event("choice:%d" % opts.size())
			main.ui.present_choice_speaker(s)
			var idx: int = await main.ui.choice.ask(texts, disabled)
			var picked: Dictionary = opts[idx]
			log_event("picked:" + String(picked.get("text", "")))
			if picked.has("unlock"):
				var ok := GameState.spend_for_unlock(picked["unlock"], int(picked.get("cost", 1)))
				log_event("unlock:%s:%s" % [picked["unlock"], ok])
			if picked.has("goto"):
				_jump(String(picked["goto"]))
		"branch":
			var target_label := String(s.get("then")) if eval_condition(String(s.get("if", ""))) else String(s.get("else"))
			_jump(target_label)
		"goto":
			_jump(String(s.get("label")))
		"label":
			pass
		"cg":
			await main.play_cg(String(s.get("id")), String(s.get("return_scene", "")))
		"unlock_location":
			GameState.unlock_location(String(s.get("id")))
		"wait":
			await get_tree().create_timer(float(s.get("seconds", 1.0)) / main.time_scale).timeout
		"end":
			var ending := String(s.get("ending", "normal"))
			log_event("end:" + ending)
			running = false
			chapter_finished.emit(chapter_id, ending)
		_:
			push_error("%s 第 %d 步：未知指令 %s" % [chapter_id, this_pc, op])
