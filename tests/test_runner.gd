extends Node
## 无界面自动测试。运行方式：
##   godot --headless --path . -- --run-tests --time-scale=200 --save-path=<可写路径>
##
## 测试内容：
## 1. 数据完整性：章节脚本指令、标签、CG 编号、说话人、地点、幽灵台词只含叫声。
## 2. 轮回点规则：扣点、不重复扣点、周目奖励、存档读写。
## 3. 章节完整流程：用真实的交互、传送、对话、选项、CG 代码从头玩到结局，
##    并在每一帧检查 CG 铁律（CG 播放时没有对话框、选项，玩家不能移动）。
## 4. 读档后重新走到隐藏选项不重复扣点。

var main: Node
var passes := 0
var failures: Array = []
var _done := false
var _ending := ""
var _cg_violations := 0
var _cg_frames := 0


func _ready() -> void:
	_run.call_deferred()


func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
	else:
		failures.append(msg)
		printerr("FAIL: " + msg)


func _run() -> void:
	await get_tree().process_frame
	main.runner.chapter_finished.disconnect(main._on_chapter_finished)
	main.runner.chapter_finished.connect(_on_finished)
	main.ui.dialogue.instant = true

	test_data_integrity()
	test_loop_rules()

	# 一周目：没有轮回点 → 普通结局，不出现隐藏选项
	GameState.reset_new_game()
	var r1 := await play_chapter("ch02", [])
	check(r1 == "normal", "ch02 一周目应为普通结局，实际 %s" % r1)
	check(GameState.loop_points == 0, "ch02 一周目轮回点应保持 0")
	check(GameState.seen_cg.has("CH02_CG_01_MEMORY") and GameState.seen_cg.has("CH02_CG_02_PRESENT"), "ch02 一周目应看过两段主线 CG")
	check(not GameState.seen_cg.has("CH02_CG_03_HIDDEN_FUTURE"), "ch02 一周目不应看到隐藏 CG")
	check(not _log_has("picked:返回轮回殿") and not _log_has("picked:直接回家"), "ch02 一周目不应出现【直接回家】/【返回轮回殿】选项")
	check_cg_rule("ch02 一周目")

	# 二周目：持有 3 点，选择【直接回家】→ 普通结局且不扣点
	_set_loop(2, 3)
	var r2 := await play_chapter("ch02", ["直接回家"])
	check(r2 == "normal", "ch02 二周目选【直接回家】应为普通结局")
	check(GameState.loop_points == 3, "选【直接回家】不应扣点，实际 %d" % GameState.loop_points)

	# 二周目：持有 3 点，选择【返回轮回殿】→【映未来】→ 隐藏结局，扣 1 点
	_set_loop(2, 3)
	GameState.save_game()
	var r3 := await play_chapter("ch02", ["老大，那能不能不扣我工资？", "返回轮回殿", "映未来"])
	check(r3 == "hidden", "ch02 二周目隐藏分支应为隐藏结局，实际 %s" % r3)
	check(GameState.loop_points == 2, "隐藏分支应扣 1 点，剩余 2，实际 %d" % GameState.loop_points)
	check(GameState.seen_cg.has("CH02_CG_03_HIDDEN_FUTURE"), "应看过隐藏 CG")
	check_cg_rule("ch02 隐藏分支")

	# 读档：从花点之后保存的检查点继续，再次选择隐藏内容不重复扣点
	check(GameState.load_game(), "读档成功")
	check(GameState.loop_points == 2 and GameState.is_unlocked("ch02_future"), "存档中应已记录扣点与解锁")
	var cp: Dictionary = GameState.checkpoint
	var r4 := await play_chapter("ch02", ["返回轮回殿", "映未来"], int(cp.get("pc", 0)), cp)
	check(r4 == "hidden", "读档后隐藏分支仍可进入")
	check(GameState.loop_points == 2, "读档后再次进入隐藏内容不应重复扣点，实际 %d" % GameState.loop_points)

	print("")
	print("==== 测试结果：通过 %d 项，失败 %d 项 ====" % [passes, failures.size()])
	for f in failures:
		print("  FAIL: " + f)
	get_tree().quit(0 if failures.is_empty() else 1)


func _set_loop(n: int, points: int) -> void:
	GameState.reset_new_game()
	GameState.playthrough = n
	GameState.loop_points = points


func _on_finished(_id: String, ending: String) -> void:
	_ending = ending
	_done = true


func _log_has(prefix: String) -> bool:
	for e in main.runner.event_log:
		if String(e).begins_with(prefix):
			return true
	return false


# ---- 1. 数据完整性 ----

const KNOWN_OPS := ["say", "think", "narr", "quest", "hint", "scene", "guests", "follow", "unfollow",
	"wait_interact", "wait_arrive", "choice", "branch", "goto", "label", "cg", "unlock_location", "wait", "end"]


func test_data_integrity() -> void:
	var by_name: Dictionary = StoryData.characters().get("by_name", {})
	var ghost_re := RegEx.new()
	ghost_re.compile(String(StoryData.characters().get("ghost_sound_pattern")))
	var ids := {}
	for n in by_name:
		ids[by_name[n]["id"]] = true
	var cgs := StoryData.all_cg()

	for c in StoryData.chapter_index():
		if c.get("status") != "playable":
			continue
		var cid := String(c["id"])
		var data := StoryData.chapter(cid)
		check(not data.is_empty(), "%s 脚本存在" % cid)
		var steps: Array = data.get("steps", [])
		var labels := {}
		var ends := 0
		for s in steps:
			if s.get("op") == "label":
				labels[s["name"]] = true
		for i in steps.size():
			var s: Dictionary = steps[i]
			var op := String(s.get("op", ""))
			var where := "%s 第 %d 步" % [cid, i]
			if not KNOWN_OPS.has(op):
				check(false, "%s 未知指令 %s" % [where, op])
				continue
			match op:
				"say", "think":
					var who := String(s.get("who", ""))
					check(by_name.has(who), "%s 说话人未登记：%s" % [where, who])
					if by_name.get(who, {}).get("ghost", false):
						check(ghost_re.search(String(s.get("text", ""))) != null, "%s 幽灵只能发出叫声：%s" % [where, s.get("text")])
				"goto":
					check(labels.has(s.get("label")), "%s 标签不存在 %s" % [where, s.get("label")])
				"branch":
					check(labels.has(s.get("then")) and labels.has(s.get("else")), "%s 分支标签不存在" % where)
				"choice":
					var opts: Array = s.get("options", [])
					check(opts.size() > 0, "%s 选项为空" % where)
					for o in opts:
						if o.has("goto"):
							check(labels.has(o["goto"]), "%s 选项标签不存在 %s" % [where, o["goto"]])
						if o.has("unlock"):
							check(o.has("cost"), "%s 隐藏选项缺少 cost" % where)
				"cg":
					check(cgs.has(s.get("id")), "%s CG 未登记 %s" % [where, s.get("id")])
				"scene", "unlock_location":
					check(LocationBuilder.LOCATIONS.has(s.get("id")), "%s 地点不存在 %s" % [where, s.get("id")])
				"wait_arrive":
					check(LocationBuilder.has_teleport(String(s.get("scene"))), "%s 不能传送到 %s" % [where, s.get("scene")])
				"wait_interact", "follow", "unfollow":
					var aid := String(s.get("target", s.get("id", "")))
					check(ids.has(aid), "%s 角色不存在 %s" % [where, aid])
				"guests":
					for g in s.get("list", []):
						check(ids.has(g), "%s 角色不存在 %s" % [where, g])
				"end":
					ends += 1
		check(ends >= 1, "%s 至少有一个结局" % cid)

	for key in cgs:
		var cgd: Dictionary = cgs[key]
		check(Array(cgd.get("shots", [])).size() > 0, "CG %s 至少一个镜头" % key)
		for shot in cgd.get("shots", []):
			for line in shot.get("lines", []):
				if by_name.get(String(line.get("who", "")), {}).get("ghost", false):
					check(ghost_re.search(String(line.get("text", ""))) != null, "CG %s 幽灵只能发出叫声" % key)


# ---- 2. 轮回点规则 ----

func test_loop_rules() -> void:
	GameState.reset_new_game()
	check(not GameState.can_unlock("t", 1), "0 点时不能解锁")
	check(not GameState.spend_for_unlock("t", 1), "0 点时扣点失败")
	GameState.complete_playthrough("ch02")
	check(GameState.playthrough == 2 and GameState.loop_points == LoopRules.POINTS_PER_PLAYTHROUGH, "通关一周目获得 3 点并进入第 2 周目")
	check(GameState.spend_for_unlock("t", 1) and GameState.loop_points == 2, "扣 1 点")
	check(GameState.spend_for_unlock("t", 1) and GameState.loop_points == 2, "同一解锁项不重复扣点")
	check(GameState.save_game(), "存档可写入：%s" % GameState.save_path)
	GameState.loop_points = 99
	check(GameState.load_game() and GameState.loop_points == 2 and GameState.is_unlocked("t"), "读档恢复轮回点与解锁")


# ---- 3. 完整流程 ----

func play_chapter(chapter_id: String, prefer: Array, pc := 0, restore := {}) -> String:
	_done = false
	_ending = ""
	_cg_violations = 0
	_cg_frames = 0
	main.runner.event_log = []
	main.start_chapter(chapter_id, pc, restore)
	var frames := 0
	while not _done and frames < 40000:
		await get_tree().process_frame
		frames += 1
		if main.cg.playing:
			_cg_frames += 1
			if main.ui.dialogue.is_open or main.ui.choice.is_open or main.player.input_enabled:
				_cg_violations += 1
			continue
		if main.ui.dialogue.is_open:
			main.ui.dialogue.advance()
		elif main.ui.choice.is_open:
			_pick(prefer)
		elif main.runner.waiting_kind == "interact" and main.player.input_enabled:
			await _walk_and_interact(main.runner.waiting_arg)
		elif main.runner.waiting_kind == "arrive" and main.player.input_enabled:
			await _walk_and_interact("teleport")
	check(_done, "%s 在帧数上限内结束（实际 %d 帧）" % [chapter_id, frames])
	await _check_ghosts()
	return _ending


func _walk_and_interact(target: String) -> void:
	var pos: Vector3
	if target == "teleport":
		pos = main.teleport_pos
	else:
		check(main.actors.has(target), "交互目标 %s 在场景 %s 中" % [target, main.current_location])
		if not main.actors.has(target):
			return
		pos = main.actors[target].global_position
	main.player.global_position = pos + Vector3(0, 0.05, 1.0)
	await get_tree().physics_frame
	await get_tree().process_frame
	await get_tree().process_frame
	check(main._nearest == target, "靠近后应出现交互提示：%s（实际 %s）" % [target, main._nearest])
	main.interact(target)
	await get_tree().process_frame
	if target == "teleport":
		while main.ui.choice.is_open or main.transitioning:
			if main.ui.choice.is_open:
				_pick([])
			await get_tree().process_frame
		await _check_ghosts()


func _pick(prefer: Array) -> void:
	var texts: Array = []
	for c in main.ui.choice.get_children():
		if c is Button:
			texts.append(c.text)
	if main.runner.waiting_kind == "arrive":
		var want := LocationBuilder.display_name(main.runner.waiting_arg)
		for i in texts.size():
			if String(texts[i]).ends_with(want):
				main.ui.choice.pick(i)
				return
	for p in prefer:
		for i in texts.size():
			if String(texts[i]).contains(p) and not main.ui.choice.is_option_disabled(i):
				main.ui.choice.pick(i)
				return
	for i in texts.size():
		if not main.ui.choice.is_option_disabled(i):
			main.ui.choice.pick(i)
			return


## 等幽灵跟上（它们平滑跟随主角）后检查距离。
func _check_ghosts() -> void:
	for i in 60:
		await get_tree().process_frame
	for g in main.ghosts:
		check(g.global_position.distance_to(main.player.global_position) < 3.0, "两只幽灵始终在主角身边（%s）" % main.current_location)


func check_cg_rule(label: String) -> void:
	check(_cg_frames > 0, "%s：CG 实际播放过" % label)
	check(_cg_violations == 0, "%s：CG 播放中出现对话/选项/可操作 %d 帧" % [label, _cg_violations])
	var inside := false
	var bad := 0
	for e in main.runner.event_log:
		var s := String(e)
		if s.begins_with("cg_start:"):
			inside = true
		elif s.begins_with("cg_end:"):
			inside = false
		elif inside:
			bad += 1
	check(bad == 0 and not inside, "%s：每段 CG 开始到结束之间没有其他剧情事件" % label)
