extends Node
## 游戏主控：3D 场景、主角与两只幽灵、交互、传送、CG、章节流程、标题菜单。
##
## 运行参数（写在 `--` 之后）：
##   --run-tests          运行 tests/test_runner.gd 的自动流程测试后退出
##   --save-path=PATH     存档路径（测试用）
##   --time-scale=N       加速 CG、等待和淡入淡出（测试用）

const INTERACT_RANGE := 1.8

var world: Node3D
var env: WorldEnvironment
var camera: Camera3D
var player: PlayerController
var ui: GameUI
var cg: CGPlayer
var runner: StoryRunner

var current_location := ""
var actors := {}        # actor_id -> ActorPlaceholder（当前场景中）
var guest_ids: Array = []
var followers: Array = []
var ghosts: Array = []
var teleport_pos = null
var teleport_marker: MeshInstance3D
var time_scale := 1.0
var in_title := false
var _nearest := ""


func _ready() -> void:
	InputSetup.ensure_actions()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--time-scale="):
			time_scale = float(arg.substr("--time-scale=".length()))

	env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.55, 0.65)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.light_energy = 0.5
	add_child(sun)

	world = Node3D.new()
	world.name = "World"
	add_child(world)

	player = PlayerController.new()
	player.name = "Player"
	add_child(player)
	for spec in [["ghost_big", Vector3(-0.6, 1.3, 0.3)], ["ghost_small", Vector3(0.6, 1.1, 0.4)]]:
		var g := ActorPlaceholder.create(spec[0])
		g.set_meta("offset", spec[1])
		g.bubble_side = signf(spec[1].x)   # 气泡向外侧偏移，两只一起叫时互不遮挡，也不压住主角头顶的 ▼
		add_child(g)
		ghosts.append(g)

	camera = Camera3D.new()
	camera.fov = 50
	# 镜头在 _process 里跟随主角插值后的位置，自己不参与物理插值
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)

	ui = GameUI.new()
	add_child(ui)
	cg = CGPlayer.new()
	cg.time_scale = time_scale
	add_child(cg)

	runner = StoryRunner.new()
	runner.main = self
	runner.chapter_finished.connect(_on_chapter_finished)
	add_child(runner)

	if "--run-tests" in OS.get_cmdline_user_args():
		var script: GDScript = load("res://tests/test_runner.gd")
		if script == null or not script.can_instantiate():
			printerr("测试脚本无法加载（语法错误？），退出")
			get_tree().quit(2)
			return
		var t: Node = script.new()
		t.set("main", self)
		add_child(t)
	else:
		show_title.call_deferred()


# ---- 每帧：输入开关、交互提示、镜头、跟随 ----

## 3D 头顶文字当前是否显示。标题画面和任何菜单打开时隐藏，避免文字从菜单缝隙或背后透出。
var _overlays_shown := true


func _process(delta: float) -> void:
	var want_overlays := not in_title and not ui.choice.is_open
	if want_overlays != _overlays_shown:
		_overlays_shown = want_overlays
		set_world_overlays_visible(want_overlays)
	var free := runner.is_free_roam() and not ui.is_modal_open() and not cg.playing and not in_title and not transitioning
	if free and not player.input_enabled:
		ui.end_conversation()
		set_speaker_marker("")
		set_ghost_bubbles("", "")
		talk_partner = ""
	player.input_enabled = free
	_update_followers(delta)
	_update_camera(delta)
	_nearest = _find_nearest_interactable() if free else ""
	if _nearest == "":
		ui.set_prompt("")
	elif _nearest == "teleport":
		ui.set_prompt("[E] 传送")
	else:
		ui.set_prompt("[E] 交谈：%s" % actors[_nearest].display_name)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _nearest != "":
		get_viewport().set_input_as_handled()
		interact(_nearest)




## 对话镜头：从右前方斜看主角与说话人，注视点放在两人中点右侧，
## 让两个 3D 角色分开、落在画面左侧，不被右侧立绘挡住。
const TALK_CAM_OFFSET := Vector3(4.5, 5.0, 6.5)
const TALK_LOOK_SHIFT := Vector3(2.2, 0.8, 0)
var talk_partner := ""
var _look := Vector3.ZERO


## 对话双方相距超过这个距离时，镜头只跟随主角。
const TALK_MAX_PAIR_DISTANCE := 9.0


## 主角在画面上的位置（物理插值后的）。镜头和跟随者跟着它走，物理帧之间也是平滑的。
func player_view_pos() -> Vector3:
	return player.get_global_transform_interpolated().origin


func _partner_pos():
	if talk_partner != "" and actors.has(talk_partner):
		var q: Vector3 = actors[talk_partner].global_position
		if q.distance_to(player_view_pos()) <= TALK_MAX_PAIR_DISTANCE:
			return q
	return null


func talk_focus() -> Vector3:
	var q = _partner_pos()
	var p := player_view_pos()
	return p if q == null else (p + q) * 0.5


func camera_goal(talking: bool) -> Array:
	var p := player_view_pos()
	if talking:
		var mid := talk_focus()
		var q = _partner_pos()
		var d: float = 0.0 if q == null else p.distance_to(q)
		var k := clampf(d / 2.5, 1.0, 2.2)   # 两人相距越远，镜头拉得越远
		return [mid + TALK_CAM_OFFSET * k, mid + TALK_LOOK_SHIFT * k]
	if _fixed_cam.size() == 2:
		return _fixed_cam
	if _cam_clamp.size() == 2:
		p = p.clamp(_cam_clamp[0], _cam_clamp[1])
	return [p + Vector3(0, 7.5, 8.5), p + Vector3(0, 0.8, 0)]


func _update_camera(delta: float) -> void:
	var talking := ui.portraits.is_showing() or ui.dialogue.is_open
	var goal := camera_goal(talking)
	var t := clampf(delta * 4.0, 0, 1)
	camera.global_position = camera.global_position.lerp(goal[0], t)
	_look = _look.lerp(goal[1], t)
	camera.look_at(_look)


## 立即把镜头放到目标位置（场景切换、测试用）。镜头跳变时主角的插值也一并重置。
func snap_camera(talking := false) -> void:
	player.reset_physics_interpolation()
	var goal := camera_goal(talking)
	camera.global_position = goal[0]
	_look = goal[1]
	camera.look_at(_look)


# ---- 对白（通用对话系统入口）----

func present_line(op: String, step: Dictionary) -> void:
	var sid := "" if op == "narr" else GameUI.speaker_id_for(step)
	if sid != "" and sid != "player" and actors.has(sid):
		talk_partner = sid
	set_speaker_marker(sid)
	var is_ghost := bool(StoryData.character_by_id(sid).get("ghost", false))
	set_ghost_bubbles(sid if is_ghost else "", String(step.get("text", "")) if is_ghost else "")
	await ui.present_line(op, step)


## 说话的 3D 角色头顶显示 ▼ 标记。
func set_speaker_marker(id: String) -> void:
	for a in actors.values():
		a.set_speaking(a.actor_id == id)
	player.visual.set_speaking(id == "player")
	for g in ghosts:
		g.set_speaking(id == "ghosts" or id == g.actor_id)


## 幽灵叫声：在发声的幽灵头顶显示气泡（speaker = ghosts 时两只都显示）。
func set_ghost_bubbles(id: String, text: String) -> void:
	for g in ghosts:
		g.show_bubble(text if (id == "ghosts" or id == g.actor_id) else "")


func _update_followers(delta: float) -> void:
	var t := clampf(delta * 5.0, 0, 1)
	var rt := clampf(delta * 8.0, 0, 1)
	var p := player_view_pos()
	var p_speed := Vector2(player.velocity.x, player.velocity.z).length()
	var w3d := world.get_world_3d()
	var space := w3d.direct_space_state if w3d else null
	for g in ghosts:
		var goal: Vector3 = p + (g.get_meta("offset") as Vector3) - Vector3(0, 1.0, 0)
		if space:
			var rad := 0.28 if g.actor_id == "ghost_big" else 0.22
			var check_y := goal.y + 0.35
			var from := Vector3(p.x, check_y, p.z)
			var flat := Vector3(goal.x - p.x, 0.0, goal.z - p.z)
			var dist := flat.length()
			if dist > 0.05:
				var dir := flat / dist
				var q := PhysicsRayQueryParameters3D.create(from, from + dir * (dist + rad))
				q.exclude = [player.get_rid()]
				var hit := space.intersect_ray(q)
				if not hit.is_empty():
					var hit_d := Vector2(hit.position.x - p.x, hit.position.z - p.z).length()
					var safe_d := maxf(0.16, hit_d - rad)
					goal.x = p.x + dir.x * safe_d
					goal.z = p.z + dir.z * safe_d
					if safe_d < 0.42:
						goal.y += (0.42 - safe_d) * 1.15
		var prev: Vector3 = g.global_position
		g.global_position = prev.lerp(goal, t)
		g.rotation.y = lerp_angle(g.rotation.y, player.rotation.y, rt)
		var g_speed := prev.distance_to(g.global_position) / maxf(delta, 0.001)
		g.set_float_speed(maxf(p_speed, g_speed))
	for i in followers.size():
		var id: String = followers[i]
		if actors.has(id):
			var goal := p + Vector3(-1.0 - i * 0.8, 0, 1.0 + i * 0.4)
			var a: Node3D = actors[id]
			if a.global_position.distance_to(goal) > 0.4:
				a.global_position = a.global_position.lerp(goal, t)


func _find_nearest_interactable() -> String:
	var best := ""
	var best_d := INTERACT_RANGE
	if teleport_pos != null:
		var d: float = player.global_position.distance_to(teleport_pos)
		if d < best_d:
			best = "teleport"
			best_d = d
	for id in actors:
		if not _is_interactable(id):
			continue
		var d2: float = player.global_position.distance_to(actors[id].global_position)
		if d2 < best_d:
			best = id
			best_d = d2
	return best


func _is_interactable(id: String) -> bool:
	if runner.waiting_kind == "interact" and runner.waiting_arg == id:
		return true
	return StoryData.character_by_id(id).has("idle")


## 交互入口（玩家按 E；测试也走这里）。
func interact(id: String) -> void:
	if id == "teleport":
		open_teleport_menu()
		return
	if runner.notify_interact(id):
		return
	var idle := String(StoryData.character_by_id(id).get("idle", ""))
	if idle != "":
		await present_line("say", {"speaker": id, "text": idle})


# ---- 地点与角色 ----

func open_teleport_menu() -> void:
	if transitioning:
		return
	var ids: Array = []
	var texts: Array = []
	for id in LocationBuilder.LOCATIONS:
		if id != current_location and LocationBuilder.has_teleport(id) and GameState.is_location_unlocked(id):
			ids.append(id)
			texts.append(LocationBuilder.display_name(id))
	texts.append("取消")
	var idx: int = await ui.choice.ask(texts, [], "前往")
	if idx < ids.size():
		await travel_to(ids[idx])


## 玩家通过传送点前往某地。
func travel_to(id: String) -> void:
	await change_location_faded(id)
	runner.log_event("arrive:" + id)
	runner.notify_arrive(id)


## 切换过程中（黑幕淡入淡出）玩家不能操作，防止重复触发传送或交互。
var transitioning := false


## at：可选站位点名，剧情切换场景后主角直接站在该处（例如判官面前）。
func change_location_faded(id: String, at: String = "") -> void:
	transitioning = true
	await ui.fade_to(1.0, 0.25, time_scale)
	change_location(id)
	if at != "" and _spots.has(at):
		place_player(_spots[at])
		for g in ghosts:
			g.global_position = _spots[at] + (g.get_meta("offset") as Vector3) - Vector3(0, 1.0, 0)
		snap_camera()
	await ui.fade_to(0.0, 0.25, time_scale)
	transitioning = false


func change_location(id: String) -> void:
	for c in world.get_children():
		world.remove_child(c)
		c.queue_free()
	actors.clear()
	guest_ids = []
	var info := LocationBuilder.build(id, world)
	current_location = id
	_fixed_cam = info.get("fixed_cam", [])
	_cam_clamp = info.get("cam_clamp", [])
	env.environment.background_color = info.bg
	teleport_pos = info.teleport
	teleport_marker = null
	if teleport_pos != null:
		if info.get("teleport_door", false):     # 传送点是房门：门前地上一道微光
			teleport_marker = LocationBuilder.door_marker(world, teleport_pos, info.get("door_marker", {}))
		else:
			teleport_marker = LocationBuilder._cyl(world, 0.7, 0.05, teleport_pos, Color(0.4, 0.9, 1.0, 0.6), false, true)
		teleport_marker.visible = not in_title
	_spots = info.spots
	place_player(info.spawn)
	for g in ghosts:
		g.global_position = info.spawn + (g.get_meta("offset") as Vector3) - Vector3(0, 1.0, 0)
		g.rotation.y = player.rotation.y
	for rid in LocationBuilder.RESIDENTS.get(id, []):
		_spawn_actor(rid, info.spots.get(rid, Vector3.ZERO))
	for i in followers.size():
		var fid: String = followers[i]
		_spawn_actor(fid, info.spawn + Vector3(-1.0 - i * 0.8, 0, 1.0 + i * 0.4))
		if actors.has(fid):
			actors[fid].set_solid(false)
	talk_partner = ""
	snap_camera()


var _spots: Dictionary = {}
var _fixed_cam: Array = []
var _cam_clamp: Array = []


## 把主角瞬移到某处。开启物理插值后，瞬移要重置插值，否则画面会从旧位置滑过来一帧。
func place_player(pos: Vector3) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()


func _spawn_actor(id: String, pos: Vector3) -> void:
	if actors.has(id):
		return
	var a := ActorPlaceholder.create(id)
	world.add_child(a)
	a.global_position = pos
	actors[id] = a
	a.overlay.visible = not in_title


## 设置当前场景中的剧情角色（常驻角色与跟随者不受影响）。
## at：可选，与 list 一一对应的站位点名（见 LocationBuilder 的 spots）。
func set_guests(list: Array, at: Array = []) -> void:
	for id in guest_ids:
		if actors.has(id) and not followers.has(id):
			actors[id].queue_free()
			actors.erase(id)
	guest_ids = []
	var slot := 0
	for i in list.size():
		var id: String = list[i]
		var pos: Vector3
		if i < at.size() and _spots.has(at[i]):
			pos = _spots[at[i]]
		elif _spots.has(id):
			pos = _spots[id]
		elif _spots.has("spot_" + id):
			pos = _spots["spot_" + id]
		else:
			pos = _spots.get("guest_%d" % slot, player.global_position + Vector3(slot, 0, -1.5))
			slot += 1
		if not actors.has(id):
			_spawn_actor(id, pos)
		guest_ids.append(id)


## 剧情中角色离开当前场景（例如走上奈何桥）。
func despawn_actor(id: String) -> void:
	followers.erase(id)
	guest_ids.erase(id)
	if actors.has(id):
		actors[id].queue_free()
		actors.erase(id)


func add_follower(id: String) -> void:
	if not followers.has(id):
		followers.append(id)
	if not actors.has(id):
		_spawn_actor(id, player.global_position + Vector3(-1.0, 0, 1.0))
	if actors.has(id):
		actors[id].set_solid(false)
	guest_ids.erase(id)


func remove_follower(id: String) -> void:
	followers.erase(id)
	if actors.has(id):
		actors[id].set_solid(true)
	if actors.has(id) and not guest_ids.has(id):
		guest_ids.append(id)


# ---- CG ----

func play_cg(cg_id: String, return_scene: String = "") -> void:
	var data := StoryData.cg(cg_id)
	if data.is_empty():
		push_error("CG 目录中没有：%s" % cg_id)
		return
	runner.log_event("cg_start:" + cg_id)
	# CG 期间不显示任何对话 UI 与立绘
	ui.portraits.hide_portrait(true)
	set_speaker_marker("")
	set_ghost_bubbles("", "")
	ui.set_hud_visible(false)
	var before := Callable()
	if return_scene != "":
		before = func(): change_location(return_scene)
	await cg.play(data, cg_id, before)
	GameState.mark_cg_seen(cg_id)
	ui.set_hud_visible(true)
	runner.log_event("cg_end:" + cg_id)


# ---- 存档快照 ----

func snapshot(chapter_id: String, pc: int, quest: String) -> Dictionary:
	return {
		"chapter": chapter_id,
		"pc": pc,
		"location": current_location,
		"guests": guest_ids.duplicate(),
		"followers": followers.duplicate(),
		"quest": quest,
		# 主角位置：检查点可能在对话进行中（例如走到判官面前之后），读档时要回到原地
		"player_pos": [player.global_position.x, player.global_position.y, player.global_position.z],
	}


func restore_snapshot(cp: Dictionary) -> void:
	followers = Array(cp.get("followers", [])).duplicate()
	change_location(String(cp.get("location", "home")) if String(cp.get("location", "")) != "" else "home")
	set_guests(cp.get("guests", []))
	ui.set_quest(String(cp.get("quest", "")))
	var pp: Array = cp.get("player_pos", [])
	if pp.size() == 3:
		var pos := Vector3(pp[0], pp[1], pp[2])
		place_player(pos)
		for g in ghosts:
			g.global_position = pos + (g.get_meta("offset") as Vector3) - Vector3(0, 1.0, 0)
		snap_camera()


# ---- 章节流程 ----

func start_chapter(chapter_id: String, pc := 0, restore := {}) -> void:
	in_title = false
	set_title_mode(false)
	ui.set_hud_visible(true)
	if restore.is_empty():
		followers = []
		ui.set_quest("")
		if current_location == "":
			change_location("home")
	else:
		restore_snapshot(restore)
	runner.start(chapter_id, pc)


func _on_chapter_finished(chapter_id: String, ending: String) -> void:
	GameState.record_chapter_result(chapter_id, ending)
	ui.set_quest("")
	followers = []
	var next := StoryData.next_chapter(chapter_id)
	if chapter_id == LoopRules.FINAL_CHAPTER_ID or next.is_empty():
		GameState.complete_playthrough(StoryData.first_playable_chapter())
		await ui.dialogue.show_line("", "本周目结束。获得 %d 点轮回点。" % LoopRules.POINTS_PER_PLAYTHROUGH, "narr")
		show_title()
	elif next.get("status") == "playable":
		GameState.set_checkpoint({"chapter": next["id"], "pc": 0})
		start_chapter(next["id"])
	else:
		GameState.set_checkpoint({"chapter": next["id"], "pc": 0})
		await ui.dialogue.show_line("", "%s《%s》尚未制作，开发版到此为止。" % [next.get("label", ""), next.get("title", "")], "narr")
		show_title()


# ---- 标题菜单 ----

## 标题画面：隐藏所有 3D 头顶文字，菜单后方加暗色遮罩，避免 3D 名字标签透过菜单按钮显示。
func set_title_mode(on: bool) -> void:
	ui.set_title_backdrop(on)
	_overlays_shown = not on
	set_world_overlays_visible(not on)
	if teleport_marker:
		teleport_marker.visible = not on   # 标题画面不显示传送点（实机验收：抢视线）


func set_world_overlays_visible(v: bool) -> void:
	for a in actors.values():
		a.overlay.visible = v
	player.visual.overlay.visible = v
	for g in ghosts:
		g.overlay.visible = v

func show_title() -> void:
	in_title = true
	runner.stop()
	ui.end_conversation()
	ui.set_hud_visible(false)
	set_title_mode(true)
	if current_location == "":
		change_location("home")
	var items := [
		["新游戏", _new_game, false],
		["继续", _continue_game, not GameState.has_save()],
		["章节选择（开发用）", _chapter_select, false],
		["开发：增加 3 点轮回点", _dev_points, false],
		["退出", func(): get_tree().quit(), false],
	]
	var texts: Array = []
	var disabled: Array = []
	for it in items:
		texts.append(it[0])
		disabled.append(it[2])
	var idx: int = await ui.choice.ask(texts, disabled, "地府引渡人（开发版）")
	items[idx][1].call()


func _new_game() -> void:
	GameState.reset_new_game()
	var first := StoryData.first_playable_chapter()
	GameState.set_checkpoint({"chapter": first, "pc": 0})
	start_chapter(first)


func _continue_game() -> void:
	if not GameState.load_game():
		show_title()
		return
	var cp := GameState.checkpoint
	var id := String(cp.get("chapter", StoryData.first_playable_chapter()))
	if StoryData.chapter_entry(id).get("status") != "playable":
		await ui.dialogue.show_line("", "存档所在章节尚未制作。", "narr")
		show_title()
		return
	start_chapter(id, int(cp.get("pc", 0)), cp if cp.has("location") else {})


func _chapter_select() -> void:
	var list := StoryData.chapter_index()
	var texts: Array = []
	var disabled: Array = []
	for c in list:
		var status := String(c.get("status"))
		var suffix := "" if status == "playable" else ("（原稿待补充）" if status == "missing" else "（未制作）")
		texts.append("%s《%s》%s" % [c.get("label"), c.get("title"), suffix])
		disabled.append(status != "playable")
	texts.append("返回")
	disabled.append(false)
	var idx: int = await ui.choice.ask(texts, disabled, "章节选择（开发用）")
	if idx >= list.size():
		show_title()
		return
	start_chapter(list[idx]["id"])


func _dev_points() -> void:
	GameState.dev_add_points(3)
	show_title()
