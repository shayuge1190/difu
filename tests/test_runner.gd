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

	main.ui.portraits.time_scale = 200.0
	test_data_integrity()
	test_loop_rules()
	await test_portrait_unit()
	await test_title_screen()
	await test_character_model()
	var fallback_font: Font = ThemeDB.fallback_font
	_cjk_metrics_ok = absf(fallback_font.get_string_size("幽灵占位", HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x - 400.0) < 60.0

	check(StoryData.first_playable_chapter() == "ch01", "新游戏从第一章开始")
	check(StoryData.next_chapter("ch01").get("id") == "ch02", "第一章之后进入第二章")

	await run_loop_suite("ch01", "ch01_ox_past", "退下离开", ["询问青牛的往事"],
		["CH01_CG_01_HALL", "CH01_CG_02_DOG", "CH01_CG_03_OX", "CH01_CG_04_HUMAN"], "CH01_CG_05_HIDDEN_OX_PAST")
	check(_overlay_seen, "ch01：第三幕 CG 中由 Godot 叠加显示「阳寿已尽」")
	var dog := _line_by_speaker("dog")
	check(not dog.is_empty() and dog.shown == "dog", "ch01：狗说话时显示狗的立绘")
	var ox := _line_by_speaker("ox")
	check(not ox.is_empty() and ox.shown == "ox", "ch01：牛说话时显示牛的立绘")
	var m2 := _line_by_speaker("man2")
	check(not m2.is_empty() and m2.shown == "man2", "ch01：第二世的男人说话时显示立绘")
	check(not _line_by_speaker("man2").is_empty(), "ch01：第二世的男人以中年男性亡魂（man2）回到阎罗殿")
	# UI 样板（第一章）：阎罗殿报到对白中主角与判官交替说话，立绘同步切换
	var sample: Array = []
	for e in _lines:
		if e.shown in ["player", "judge"]:
			sample.append(e.shown)
		if String(e.text).begins_with("第一天上班就迟到"):
			break
	check(sample.size() >= 7 and sample.has("player") and sample.has("judge"), "UI 样板：第一章报到对白由主角、判官的立绘交替显示（%s）" % [sample])
	var swaps := 0
	for i in range(1, sample.size()):
		if sample[i] != sample[i - 1]:
			swaps += 1
	check(swaps >= 5, "UI 样板：主角与判官之间立绘切换 %d 次" % swaps)
	check(_cam_bad.is_empty(), "对话镜头：对话双方距离正常且都在镜头前方（违反 %d 句，例如 %s）" % [_cam_bad.size(), _cam_bad.slice(0, 3)])
	check(_cam_checked > 20, "对话镜头检查过 %d 句" % _cam_checked)
	check(not String(_line("这…… 这是刚才那个投胎成狗的老板？").get("quest", "任务：")).begins_with("任务："), "ch01：到达奈何桥后「前往奈何桥」不再作为当前任务显示（回阎罗殿看 CG 时）")
	check(not String(_line("老大…… 那个…… 孟婆大人让我跟您说……").get("quest", "任务：")).begins_with("任务："), "ch01：回阎罗殿复命后「返回阎罗殿复命」不再作为当前任务显示")
	check(_line("镜头落向判官").get("quest", "x") == "", "ch01：结尾（隐藏分支选项之前）不再显示任务")
	var ql: Array = main.ui.quest_log
	check(ql.has("任务完成：前往奈何桥") and ql.has("任务完成：返回阎罗殿复命"), "ch01：任务完成时短暂显示「任务完成：……」")
	var named: Array = ([main.player.visual] + main.ghosts).filter(func(a): return a._label.is_visible_in_tree())
	check(named.is_empty(), "主角和两只幽灵头顶不显示名字（作者 2026-12-12；实际显示 %d 个）" % named.size())

	await run_loop_suite("ch02", "ch02_future", "直接回家", ["老大，那能不能不扣我工资？", "返回轮回殿", "映未来"],
		["CH02_CG_01_MEMORY", "CH02_CG_02_PRESENT"], "CH02_CG_03_HIDDEN_FUTURE")

	check(_bubble_checked >= 4, "幽灵气泡布局检查过 %d 句（第二章结尾两句 × 2 条回家路线）" % _bubble_checked)
	print("")
	if not _cjk_metrics_ok:
		print("WARN 未找到中文字体，头顶文字尺寸按缺字方框估算，气泡布局检查不准确")
	print("已知问题④（作者决定暂缓）：对话镜头构图，%d 句有问题，例如：" % _cam_deferred.size())
	for d in _cam_deferred.slice(0, 5):
		print("  - " + d)
	print("==== 测试结果：通过 %d 项，失败 %d 项 ====" % [passes, failures.size()])
	for f in failures:
		print("  FAIL: " + f)
	get_tree().quit(0 if failures.is_empty() else 1)


## 每章通用：一周目普通结局 / 二周目不消耗的选项 / 二周目隐藏结局扣 1 点 / 读档后不重复扣点。
func run_loop_suite(ch: String, unlock_id: String, skip_text: String, hidden_path: Array, normal_cgs: Array, hidden_cg: String) -> void:
	GameState.reset_new_game()
	var r1 := await play_chapter(ch, [])
	check(r1 == "normal", "%s 一周目应为普通结局，实际 %s" % [ch, r1])
	check(GameState.loop_points == 0, "%s 一周目轮回点保持 0" % ch)
	for c in normal_cgs:
		check(GameState.seen_cg.has(c), "%s 一周目播放过 %s" % [ch, c])
	check(not GameState.seen_cg.has(hidden_cg), "%s 一周目不应看到隐藏 CG" % ch)
	check(not _log_has("picked:" + skip_text), "%s 一周目不应出现隐藏分支选项" % ch)
	check_cg_rule("%s 一周目" % ch)
	check_portrait_flow("%s 一周目" % ch)
	check(_hidden_text_shown == 0, "%s：待确认内容没有作为对白显示" % ch)
	var first_lines := _lines.duplicate()

	_set_loop(2, 3)
	var r2 := await play_chapter(ch, [skip_text])
	check(r2 == "normal" and GameState.loop_points == 3, "%s 二周目选【%s】为普通结局且不扣点（剩 %d）" % [ch, skip_text, GameState.loop_points])

	_set_loop(2, 3)
	GameState.save_game()
	var r3 := await play_chapter(ch, hidden_path)
	check(r3 == "hidden", "%s 二周目隐藏分支应为隐藏结局，实际 %s" % [ch, r3])
	check(GameState.loop_points == 2, "%s 隐藏分支扣 1 点，剩余 2，实际 %d" % [ch, GameState.loop_points])
	check(GameState.seen_cg.has(hidden_cg), "%s 看过隐藏 CG" % ch)
	check_cg_rule("%s 隐藏分支" % ch)
	check_portrait_flow("%s 隐藏分支" % ch)

	check(GameState.load_game(), "%s 读档成功" % ch)
	check(GameState.loop_points == 2 and GameState.is_unlocked(unlock_id), "%s 存档中已记录扣点与解锁" % ch)
	var cp: Dictionary = GameState.checkpoint
	var r4 := await play_chapter(ch, hidden_path, int(cp.get("pc", 0)), cp)
	check(r4 == "hidden", "%s 读档后隐藏分支仍可进入" % ch)
	check(GameState.loop_points == 2, "%s 读档后再次进入隐藏内容不重复扣点，实际 %d" % [ch, GameState.loop_points])
	_lines = first_lines


func _line_by_speaker(sid: String) -> Dictionary:
	for e in _lines:
		if e.speaker == sid:
			return e
	return {}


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

const KNOWN_OPS := ["say", "think", "narr", "quest", "hint", "scene", "guests", "despawn", "follow", "unfollow",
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
			check(not String(s.get("text", "")).contains("%￥"), "%s 待确认内容不得写进显示文本" % where)
			match op:
				"say", "think":
					var who := String(s.get("who", ""))
					check(by_name.has(who), "%s 说话人未登记：%s" % [where, who])
					if by_name.get(who, {}).get("ghost", false):
						check(ghost_re.search(String(s.get("text", ""))) != null, "%s 幽灵只能发出叫声：%s" % [where, s.get("text")])
					if s.has("expr"):
						var pid := String(s.get("portrait", GameUI.speaker_id_for(s)))
						check(PortraitData.expressions(pid).has(s["expr"]), "%s 表情 %s 未在立绘表 %s 中登记" % [where, s["expr"], pid])
				"goto":
					check(labels.has(s.get("label")), "%s 标签不存在 %s" % [where, s.get("label")])
				"branch":
					check(labels.has(s.get("then")) and labels.has(s.get("else")), "%s 分支标签不存在" % where)
				"choice":
					var opts: Array = s.get("options", [])
					check(opts.size() > 0, "%s 选项为空" % where)
					if s.has("speaker"):
						check(PortraitData.has_portrait(String(s["speaker"])), "%s 选项说话人 %s 没有立绘登记" % [where, s["speaker"]])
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
				"guests", "despawn":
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
	_lines = []
	_portrait_errors = []
	_hidden_text_shown = 0
	_last_serial = -1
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
			if main.cg._overlay.text == "阳寿已尽":
				_overlay_seen = true
			if main.ui.portraits.is_showing() or (main.ui.portraits.visible and main.ui.portraits.modulate.a > 0.01):
				_cg_violations += 1
				_portrait_errors.append("CG 期间立绘可见")
			continue
		if main.player.input_enabled and main.ui.portraits.is_showing():
			_portrait_errors.append("自由探索时立绘仍显示")
		if main.player.input_enabled:
			for g in main.ghosts:
				if g.bubble_text() != "" or g._label.is_visible_in_tree():
					_portrait_errors.append("自由探索时 %s 的气泡未收起或头顶显示了名字" % g.actor_id)
		if main.ui.dialogue.is_open:
			_record_line()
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


# ---- 对话立绘 ----

var _lines: Array = []
var _portrait_errors: Array = []
var _last_serial := -1
var _overlay_seen := false
var _cjk_metrics_ok := true
var _cam_bad: Array = []
var _cam_checked := 0
var _cam_deferred: Array = []
var _bubble_checked := 0
var _hidden_text_shown := 0


## 每句对白显示时记录：说话人、立绘层实际显示的立绘与表情，并检查与规则一致。
func _record_line() -> void:
	var ui = main.ui
	if ui.line_serial == _last_serial:
		return
	_last_serial = ui.line_serial
	var r: Dictionary = ui.last_line
	var p: PortraitLayer = ui.portraits
	var entry := {"speaker": r.speaker, "text": r.text, "op": r.op, "shown": p.shown_portrait, "expr": p.shown_expr, "plate": p.shown_name, "quest": ui.quest_label.text}
	_lines.append(entry)
	if String(r.text).contains("%￥"):
		_hidden_text_shown += 1
	if r.get("no_portrait", false):
		if p.is_showing():
			_portrait_errors.append("无立绘角色 %s 不应显示立绘" % r.speaker)
		if not ui.dialogue._name.visible or ui.dialogue._name.text != r.name:
			_portrait_errors.append("无立绘角色说话时，对话框应显示姓名 %s" % r.name)
		if not main.actors.has(r.speaker) or not main.actors[r.speaker]._marker.visible:
			_portrait_errors.append("说话的 3D 动物 %s 头顶没有说话标记" % r.speaker)
		return
	if r.op == "narr":
		if p.is_showing():
			_portrait_errors.append("旁白不应显示立绘：%s" % r.text)
		return
	if r.ghost:
		for g in main.ghosts:
			var on: bool = r.speaker == "ghosts" or r.speaker == g.actor_id
			if (g.bubble_text() == "（%s）" % r.text) != on:
				_portrait_errors.append("幽灵叫声「%s」：%s 的气泡%s" % [r.text, g.actor_id, "未显示" if on else "不应显示"])
			if g._marker.is_visible_in_tree():
				_portrait_errors.append("幽灵出声时由气泡代替 ▼，%s 不应显示 ▼" % g.actor_id)
			if g._label.is_visible_in_tree():
				_portrait_errors.append("%s 头顶不应显示名字" % g.actor_id)
		_check_bubble_layout(r)
	if p.shown_portrait != r.speaker:
		_portrait_errors.append("立绘未同步切换到说话人 %s（显示 %s）：%s" % [r.speaker, p.shown_portrait, r.text])
	if p.shown_expr != r.expr:
		_portrait_errors.append("表情不一致：%s" % r.text)
	if not p.is_placeholder:
		_portrait_errors.append("开发版不应出现未登记的正式立绘：%s" % r.speaker)
	if ui.dialogue._name.visible:
		_portrait_errors.append("有立绘时对话框内不应重复显示姓名")
	_check_talk_camera(r)
	var marker_ok := false
	if r.ghost:
		marker_ok = true   # 幽灵由气泡表明说话人，见上方检查
	elif r.speaker == "player":
		marker_ok = main.player.visual._marker.visible
	elif main.actors.has(r.speaker):
		marker_ok = main.actors[r.speaker]._marker.visible
	if not marker_ok:
		_portrait_errors.append("说话的 3D 角色 %s 头顶没有说话标记" % r.speaker)


## 对话镜头检查。
## 硬性检查：对话双方距离不超过镜头可容纳的范围、两人都在镜头前方。
## 构图（两人位于立绘左侧、互不重叠）是已知问题④，作者 2026-12-08 决定暂缓到正式美术到位后再调，
## 这里只记录在 _cam_deferred 中并在测试结尾打印，不计为失败。
func _check_talk_camera(r: Dictionary) -> void:
	var other: String = main.talk_partner
	if other == "" or not main.actors.has(other) or (main.current_location != "yanluo_hall" and main.current_location != "naihe_bridge"):
		return
	var dist: float = main.player.global_position.distance_to(main.actors[other].global_position)
	if dist > main.TALK_MAX_PAIR_DISTANCE:
		_cam_bad.append("%s：与 %s 相距 %.1f m，过远 @%s" % [r.text.substr(0, 8), other, dist, main.current_location])
		return
	main.snap_camera(true)
	var pts := []
	for pos in [main.player.global_position, main.actors[other].global_position]:
		var sp := screen_pos(pos + Vector3(0, 0.8, 0))
		if sp.z <= 0.0:
			_cam_bad.append("%s：%s 在镜头后方 @%s" % [r.text.substr(0, 8), other, main.current_location])
			return
		pts.append(Vector2(sp.x, sp.y))
	_cam_checked += 1
	var issues: Array = []
	for sp in pts:
		if sp.x < 0 or sp.x > 1280 or sp.y < 0 or sp.y > 1080:
			issues.append("人物在立绘左侧区域之外 %s" % sp.round())
	if pts[0].distance_to(pts[1]) < 60:
		issues.append("两人头部仅相隔 %.0f px" % pts[0].distance_to(pts[1]))
	var pl: Label3D = main.player.visual._label
	var ol: Label3D = main.actors[other]._label
	if pl.is_visible_in_tree() and ol.is_visible_in_tree() and text_rect(pl).intersects(text_rect(ol)):
		issues.append("两人名字标签重叠")
	if not issues.is_empty():
		_cam_deferred.append("%s（主角与%s）：%s" % [r.text.substr(0, 10), other, "；".join(issues)])


# ---- 画面坐标（1920×1080） ----

const SCREEN := Vector2(1920, 1080)


## 按 1920×1080（16:9）计算世界坐标在画面上的位置，z 为到镜头的深度。
## 不用 Camera3D.unproject_position：无界面测试窗口不是 16:9，横向位置会被放大约 1.8 倍
## （第 1、2 轮对话镜头检查因此误判通过）。
func screen_pos(p: Vector3) -> Vector3:
	var cam: Camera3D = main.camera
	var v: Vector3 = cam.global_transform.affine_inverse() * p
	var pr := Projection.create_perspective(cam.fov, SCREEN.x / SCREEN.y, cam.near, cam.far)
	var c: Vector4 = pr * Vector4(v.x, v.y, v.z, 1.0)
	return Vector3((c.x / c.w * 0.5 + 0.5) * SCREEN.x, (1.0 - (c.y / c.w * 0.5 + 0.5)) * SCREEN.y, -v.z)


## 广告牌文字在画面上的矩形，按字体排版尺寸计算（Label3D.get_aabb() 对广告牌会扩成立方体，不能用）。
## 留余量：不同系统的中文字体尺寸不同（第 2 轮作者 Windows 实机比沙箱略大），文字按 ×1.25 计算，描边按两侧计算。
const TEXT_SAFETY := 1.25


func text_rect(l: Label3D) -> Rect2:
	var sp := screen_pos(l.global_position)
	var ppm: float = SCREEN.y / (2.0 * sp.z * tan(deg_to_rad(main.camera.fov) / 2.0))
	var f: Font = l.font if l.font else ThemeDB.fallback_font
	var sz: Vector2 = f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_CENTER, -1, l.font_size) * TEXT_SAFETY + Vector2(l.outline_size, l.outline_size) * 2.0
	var px: Vector2 = sz * l.pixel_size * ppm
	var off := Vector2(l.offset.x, -l.offset.y) * l.pixel_size * ppm
	return Rect2(Vector2(sp.x, sp.y) + off - px / 2.0, px)


## 主角、两只幽灵和场上角色的头顶文字层都可见（里面的 ▼、气泡、名字各自按规则显示）。
func overlays_shown() -> bool:
	var owners: Array = [main.player.visual] + main.ghosts + main.actors.values()
	return not owners.is_empty() and owners.all(func(o): return o.overlay.is_visible_in_tree())


## 当前可见的 3D 头顶文字：[[角色 id, Label3D], ...]
func overlay_texts() -> Array:
	var res: Array = []
	var owners: Array = [main.player.visual] + main.ghosts + main.actors.values()
	for o in owners:
		for l in o.overlay.get_children():
			if l is Label3D and l.is_visible_in_tree() and l.text != "":
				res.append([o.actor_id, l])
	return res


## 镜头放在自由视角(t=0)与对话视角(t=1)之间的位置（对话开始时镜头会平滑过渡）。
func place_camera(t: float) -> void:
	var a: Array = main.camera_goal(false)
	var b: Array = main.camera_goal(true)
	main.camera.global_position = (a[0] as Vector3).lerp(b[0], t)
	main.camera.look_at((a[1] as Vector3).lerp(b[1], t))


## 幽灵气泡布局：气泡不压住任何其他头顶文字；对话镜头下气泡不被右侧立绘或底部对话框挡住。
func _check_bubble_layout(r: Dictionary) -> void:
	_bubble_checked += 1
	for t in [0.0, 0.25, 0.5, 0.75, 1.0]:
		place_camera(t)
		var texts := overlay_texts()
		for e in texts:
			var g = e[1]
			if not main.ghosts.any(func(x): return x._bubble == g):
				continue
			var br: Rect2 = text_rect(g).grow(6)
			for o in texts:
				if o[1] != g and br.intersects(text_rect(o[1])):
					_portrait_errors.append("幽灵气泡「%s」压住 %s 的「%s」（镜头 t=%.1f）" % [g.text, o[0], String(o[1].text).replace("\n", ""), t])
			if t == 1.0 and not Rect2(0, 0, 1280, 820).encloses(text_rect(g)):
				_portrait_errors.append("对话镜头下气泡「%s」被立绘或对话框挡住：%s" % [g.text, text_rect(g)])
	main.snap_camera(true)


func _line(text_prefix: String) -> Dictionary:
	for e in _lines:
		if String(e.text).begins_with(text_prefix):
			return e
	return {}


func check_portrait_flow(label: String) -> void:
	check(_portrait_errors.is_empty(), "%s：立绘规则 %d 处违反，例如 %s" % [label, _portrait_errors.size(), _portrait_errors.slice(0, 3)])
	var switches := 0
	var prev := ""
	for e in _lines:
		if e.shown != "" and e.shown != prev:
			switches += 1
		if e.shown != "":
			prev = e.shown
	check(switches >= 5, "%s：说话人切换时立绘切换（%d 次）" % [label, switches])
	if label.begins_with("ch02 一周目"):
		check(_line("地府还招童工").get("expr") == "surprised", "表情持续：小丽上一句设为 surprised，下一句未指定时保持")
		check(_line("等等！我攒了一大堆").get("expr") == "normal", "表情重置：中间恢复自由操作后，小丽表情回到 normal")
		check(_line("我听见了！").get("expr") == "angry", "判官生气表情")
		check(_line("唉，你说这叫什么离谱事").get("plate") == "主角", "姓名牌显示主角")
		check(_line("要是她肯投胎").get("plate") == "主角（内心）", "内心独白姓名牌显示“主角（内心）”")
		var ghost := _line("啾啾")
		check(not ghost.is_empty() and ghost.shown == "ghosts" and ghost.plate == "幽灵", "幽灵叫声显示幽灵立绘与姓名牌")



func test_portrait_unit() -> void:
	var ui = main.ui
	var p: PortraitLayer = ui.portraits
	check(PortraitData.resolve_expr("judge", "sad") == "normal", "未登记的表情退回 normal")
	check(PortraitData.resolve_expr("xiaoli", "sad") == "sad", "已登记的表情可用")
	# 布局：立绘 600×900 贴屏幕右下，右边距 40；对话框在底部偏左，二者不重叠
	ui.present_line("say", {"speaker": "judge", "text": "布局测试"})
	await get_tree().process_frame
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var fr: Rect2 = p.frame.get_global_rect()
	var dr: Rect2 = ui.dialogue.get_global_rect()
	check(fr.size.is_equal_approx(Vector2(600, 900)), "立绘显示尺寸 600×900（实际 %s）" % fr.size)
	check(is_equal_approx(fr.end.x, vp.x - 40) and is_equal_approx(fr.end.y, vp.y), "立绘贴右下角，右边距 40（实际 %s，屏幕 %s）" % [fr, vp])
	check(not fr.intersects(dr), "对话框与立绘不重叠（对话框 %s，立绘 %s）" % [dr, fr])
	check(dr.position.x < vp.x / 2, "对话框位于底部偏左")
	ui.dialogue.advance()
	# 正式立绘贴图：1200×1800 画布按统一规则缩放到 600×900
	var img := Image.create(1200, 1800, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.2, 0.6, 0.9, 1.0))
	var path := GameState.save_path.get_base_dir().path_join("portrait_test.png")
	img.save_png(path)
	PortraitData.overrides["player"] = {"normal": path}
	ui.present_line("say", {"speaker": "player", "text": "贴图测试"})
	check(not p.is_placeholder and p._image.texture != null, "有立绘文件时显示贴图而不是占位卡")
	check(p._image.texture.get_size() == Vector2(1200, 1800), "贴图画布 1200×1800")
	ui.dialogue.advance()
	ui.present_line("say", {"speaker": "player", "expr": "sad", "text": "缺少 sad 文件时用 normal 文件"})
	check(not p.is_placeholder and p.shown_expr == "sad", "表情文件缺失时退回 normal 文件")
	ui.dialogue.advance()
	PortraitData.overrides.clear()
	# 占位卡说明文字不压住姓名牌
	check(not p._card_info.get_global_rect().intersects(p._plate.get_global_rect()), "占位卡文字与姓名牌不重叠（文字 %s，姓名牌 %s）" % [p._card_info.get_global_rect(), p._plate.get_global_rect()])
	ui.dialogue.advance()
	# 选项菜单：在屏幕中央，所有按钮完整显示在屏幕内（实机截图曾发现菜单在屏幕外）
	ui.choice.ask(["选项一", "选项二", "选项三", "选项四", "选项五"], [], "标题")
	await get_tree().process_frame
	await get_tree().process_frame
	var screen := Rect2(Vector2.ZERO, vp)
	var menu: Rect2 = ui.choice.get_global_rect()
	check(screen.encloses(menu), "选项菜单完整显示在屏幕内（菜单 %s，屏幕 %s）" % [menu, vp])
	check(absf(menu.get_center().x - vp.x / 2) < 2 and absf(menu.get_center().y - vp.y / 2) < 2, "选项菜单居中（中心 %s）" % menu.get_center())
	for b in ui.choice.get_children():
		if b is Button:
			check(screen.encloses(b.get_global_rect()), "选项按钮在屏幕内：%s %s" % [b.text, b.get_global_rect()])
			var sb := b.get_theme_stylebox("normal") as StyleBoxFlat
			check(sb != null and sb.bg_color.a >= 0.9, "选项按钮背景接近不透明，3D 文字不会透出（alpha %.2f）" % (sb.bg_color.a if sb else 0.0))
	check(overlay_texts().is_empty(), "菜单打开时隐藏 3D 头顶文字（实际 %d 个）" % overlay_texts().size())
	ui.choice.pick(0)
	await get_tree().process_frame
	await get_tree().process_frame
	check(overlays_shown(), "菜单关闭后 3D 头顶文字层恢复（▼、气泡要用）")
	ui.present_line("say", {"speaker": "judge", "text": "占位"})
	# 旁白隐藏立绘
	ui.present_line("narr", {"text": "旁白测试"})
	check(not p.is_showing(), "旁白隐藏立绘")
	ui.dialogue.advance()
	ui.end_conversation()
	check(ui.expr_memory.is_empty() and not p.is_showing(), "对话结束：立绘退场、表情重置")


## 3D 模型接入：用 Godot 现场生成一个带"Idle""Walk"动画的 GLB（测试用，不是美术资源），
## 走一遍"登记 → 载入 → 缩放到登记身高 → 脚底着地 → 朝向修正 → 动画切换"的完整流程。
func test_character_model() -> void:
	var path := GameState.save_path.get_base_dir().path_join("model_fixture.glb")
	var err := _write_model_fixture(path)
	check(err == OK, "测试模型 GLB 已生成（%s）" % error_string(err))
	ModelData.overrides = {
		"player": {"path": path, "height": 1.1, "yaw_offset": 180},
		"judge": {"path": path, "height": 1.55, "yaw_offset": 180},
		"mengpo": {"path": path + ".missing", "height": 1.2},
	}
	var p := ActorPlaceholder.create("player")
	add_child(p)
	await get_tree().process_frame
	check(p.is_model, "登记了模型的角色使用模型而不是占位胶囊体")
	var box := ModelData.visual_aabb(p.body)
	check(absf(box.size.y - 1.1) < 0.01, "模型缩放到登记身高 1.1 m（实际 %.3f）" % box.size.y)
	check(absf(box.position.y) < 0.01, "模型脚底在地面上（最低点 %.3f）" % box.position.y)
	var c := box.get_center()
	check(absf(c.x) < 0.02 and absf(c.z) < 0.02, "模型水平居中（%.3f, %.3f）" % [c.x, c.z])
	var nose: Node3D = p.find_child("Nose", true, false)
	check(nose != null and p.to_local(nose.global_position).z < -0.05, "glTF 模型面朝 +Z，修正后面朝 Godot 前方 -Z（鼻子 z=%.2f）" % (p.to_local(nose.global_position).z if nose else 0.0))
	check(p.anim != null and p.anim_idle.to_lower().contains("idle") and p.anim_walk.to_lower().contains("walk"), "识别出待机与走路动画（%s / %s）" % [p.anim_idle, p.anim_walk])
	if p.anim:
		check(p.anim.current_animation == p.anim_idle, "静止时播放待机动画（%s）" % p.anim.current_animation)
		p.set_moving(true)
		check(p.anim.current_animation == p.anim_walk, "移动时切换到走路动画（%s）" % p.anim.current_animation)
		p.set_moving(false)
		check(p.anim.current_animation == p.anim_idle, "停下后回到待机动画")
		check(p.anim.get_animation(p.anim_walk).loop_mode == Animation.LOOP_LINEAR, "走路动画循环播放")
	check(absf(p._marker.position.y - (1.1 + ActorPlaceholder.MARKER_HEIGHT_NO_NAME)) < 0.001, "头顶 ▼ 按模型身高放置")
	check(not p._label.text.contains("占位"), "正式模型不再标注〔占位〕")
	p.queue_free()
	var j := ActorPlaceholder.create("judge")
	add_child(j)
	await get_tree().process_frame
	var jn: Node3D = j.find_child("Nose", true, false)
	check(j.is_model and jn != null and (jn.global_position - j.global_position).z > 0.05, "NPC 模型默认面向镜头（世界坐标 +Z）")
	check(absf(ModelData.visual_aabb(j.body).size.y - 1.55) < 0.01, "判官模型缩放到登记身高 1.55 m")
	j.queue_free()
	var bad := ActorPlaceholder.create("mengpo")
	check(not bad.is_model and bad.body is MeshInstance3D, "模型文件不存在时退回占位胶囊体，不报错中断")
	bad.free()
	# 主角控制器：按方向键移动时播放走路动画
	var old: ActorPlaceholder = main.player.visual
	main.player.remove_child(old)
	old.queue_free()
	main.player.visual = ActorPlaceholder.create("player")
	main.player.add_child(main.player.visual)
	await get_tree().process_frame
	main.player.input_enabled = true
	Input.action_press("move_forward")
	main.player._physics_process(1.0 / 60.0)
	var walking: String = main.player.visual.anim.current_animation if main.player.visual.anim else ""
	Input.action_release("move_forward")
	main.player.input_enabled = true
	main.player._physics_process(1.0 / 60.0)
	main.player.velocity = Vector3.ZERO
	main.player._physics_process(1.0 / 60.0)
	var idle: String = main.player.visual.anim.current_animation if main.player.visual.anim else ""
	check(walking == main.player.visual.anim_walk and idle == main.player.visual.anim_idle, "主角按键移动时走路、松开后待机（%s → %s）" % [walking, idle])
	# 恢复占位主角，后续流程测试不受影响
	ModelData.overrides = {}
	main.player.remove_child(main.player.visual)
	main.player.visual.queue_free()
	main.player.visual = ActorPlaceholder.create("player")
	main.player.add_child(main.player.visual)
	main.player.input_enabled = false
	await get_tree().process_frame


## 测试用 GLB：2 m 高的盒子身体，+Z 方向有"鼻子"（glTF 规定模型正面朝 +Z），两段动画。
func _write_model_fixture(path: String) -> Error:
	var root := Node3D.new()
	root.name = "Fixture"
	var body := MeshInstance3D.new()
	body.name = "Torso"
	var bm := BoxMesh.new()
	bm.size = Vector3(0.6, 2.0, 0.4)
	body.mesh = bm
	body.position = Vector3(0.3, 1.0, -0.2)   # 故意偏离原点，检查自动居中
	root.add_child(body)
	body.owner = root
	var nose := MeshInstance3D.new()
	nose.name = "Nose"
	var nm := BoxMesh.new()
	nm.size = Vector3(0.1, 0.1, 0.1)
	nose.mesh = nm
	nose.position = Vector3(0.3, 1.6, 0.05)
	root.add_child(nose)
	nose.owner = root
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	root.add_child(ap)
	ap.owner = root
	var lib := AnimationLibrary.new()
	for spec in [["Idle", Vector3(0.3, 1.0, -0.2), Vector3(0.3, 1.02, -0.2)], ["Walk", Vector3(0.3, 1.0, -0.2), Vector3(0.3, 1.0, -0.1)]]:
		var a := Animation.new()
		a.length = 1.0
		var t := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(t, NodePath("Torso"))
		a.position_track_insert_key(t, 0.0, spec[1])
		a.position_track_insert_key(t, 0.5, spec[2])
		a.position_track_insert_key(t, 1.0, spec[1])
		lib.add_animation(spec[0], a)
	ap.add_animation_library("", lib)
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	var err := doc.append_from_scene(root, st)
	if err == OK:
		err = doc.write_to_filesystem(st, path)
	root.free()
	return err


## 标题画面：遮罩显示、3D 头顶文字全部隐藏；离开标题后恢复。
func test_title_screen() -> void:
	main.show_title()   # 不 await：标题菜单会一直等待选择
	await get_tree().process_frame
	await get_tree().process_frame
	check(main.in_title and main.ui.choice.is_open, "标题菜单已打开")
	check(main.ui.title_backdrop.visible, "标题画面显示暗色遮罩")
	check(overlay_texts().is_empty(), "标题画面不显示 3D 头顶文字（实际 %d 个）" % overlay_texts().size())
	check(main.teleport_marker != null and not main.teleport_marker.visible, "标题画面不显示传送点")
	var screen := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	check(screen.encloses(main.ui.choice.get_global_rect()), "标题菜单完整显示在屏幕内")
	var idx := -1
	var n := 0
	for b in main.ui.choice.get_children():
		if b is Button:
			if String(b.text).contains("新游戏"):
				idx = n
			n += 1
	main.ui.choice.pick(idx)
	await get_tree().process_frame
	check(not main.in_title and not main.ui.title_backdrop.visible, "选择新游戏后离开标题，遮罩隐藏")
	check(overlays_shown(), "离开标题后主角与两只幽灵的头顶文字层恢复（▼、气泡要用）")
	check(main.teleport_marker != null and main.teleport_marker.visible, "离开标题后传送点恢复显示")
	main.runner.stop()
	for i in 120:
		if main.ui.dialogue.is_open:
			main.ui.dialogue.advance()
		await get_tree().process_frame
		if not main.transitioning and not main.ui.dialogue.is_open and i > 30:
			break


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
