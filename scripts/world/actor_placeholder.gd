class_name ActorPlaceholder
extends Node3D
## 场景中的角色：正式模型（data/models.json 登记的 GLB）或占位胶囊体，
## 加头顶文字（名字标签、说话标记 ▼、幽灵叫声气泡）。

## 幽灵叫声气泡：身体顶部以上的高度（米）、向外侧偏移的距离（米）、字号。
## 数值按 1920×1080 画面实测：气泡不压住其他头顶文字（见 tests/test_runner.gd 气泡检查）。
const BUBBLE_HEIGHT := 0.5
const BUBBLE_SIDE_OFFSET := 0.9
const BUBBLE_FONT := 28
## 名字标签字号（单行）。2026-12-11 实机验收：两行 48 号的主角标签过大，改为单行。
const NAME_FONT := 28
const GHOST_NAME_FONT := 24
## 说话标记 ▼ 在身体顶部以上的高度（米）：有名字标签时在名字上方；不显示名字的角色（主角、两只幽灵）放在名字原来的位置，贴着头顶。
const MARKER_HEIGHT := 0.95
const MARKER_HEIGHT_NO_NAME := 0.5
## 动画名关键字（不区分大小写）。AI 建模工具导出的名字不统一，按关键字自动识别。
const ANIM_IDLE_KEYS := ["idle", "stand", "breath", "wait", "待机"]
const ANIM_WALK_KEYS := ["walk", "走", "jog", "move"]
const ANIM_RUN_KEYS := ["run", "sprint", "dash", "跑"]
## 待机 ↔ 走切换的过渡时间（秒）。
const BLEND_TIME := 0.15
## 涉及跑步的切换（走 ↔ 跑、待机 ↔ 跑）的过渡时间（秒）。主角的右手在走、待机时垂在挎包后面，
## 跑步时在挎包前面，两套姿势混合得越久，手穿过挎包的帧越多（作者 2026-12-11 拍板，方案 B）。
const RUN_BLEND_TIME := 0.06
enum Motion { IDLE, WALK, RUN }

var actor_id := ""
var display_name := ""
## 头顶是否显示名字（data/characters.json 的 name_label；主角和两只幽灵为 false）。
var show_name := true
## 头顶文字都挂在 overlay 下，标题画面等场合整体隐藏。
var overlay: Node3D
## 气泡偏移方向：-1 向画面左侧，1 向右侧，0 正上方。两只幽灵由 main.gd 按跟随位置设置。
var bubble_side := 0.0
var floating := false
## 身体：正式模型的外层节点，或占位胶囊体。头顶文字按 body_height 放置。
var body: Node3D
var body_height := 1.4
## 头顶文字（名字、▼、气泡）以这个高度为准；一般等于身高，坐着的角色（阎罗王）登记 overlay_height 换成坐姿头顶的高度。
var overlay_height := 0.0
var is_model := false
var anim: AnimationPlayer
var anim_idle := ""
var anim_walk := ""
var anim_run := ""

var _label: Label3D
var _marker: Label3D
var _bubble: Label3D
var _collider: CollisionShape3D
var _speaking := false
var _bubble_on := false
var _motion := Motion.IDLE
var _bob_t := 0.0
var _bob_speed := 2.0
var _bob_phase := 0.0
var _float_move := 0.0
var _chirp_pop := 0.0
var _body_base_y := 0.0
var _body_base_yaw := 0.0


static func create(id: String) -> ActorPlaceholder:
	var a := ActorPlaceholder.new()
	a.actor_id = id
	var c := StoryData.character_by_id(id)
	a.display_name = String(c.get("name", id))
	a.show_name = bool(c.get("name_label", true))
	a.floating = bool(c.get("floating", false))
	a.body_height = float(c.get("height", 1.4))
	var spec := ModelData.spec(id)
	if not spec.is_empty():
		a._build_model(spec)
	if a.body == null:
		a._build_capsule(c)
	a.add_child(a.body)   # 第 0 个子节点是身体
	a._body_base_y = a.body.position.y + (0.25 if a.floating else 0.0)
	a._body_base_yaw = a.body.rotation.y
	if a.overlay_height <= 0.0:
		a.overlay_height = a.body_height
	if a.floating:
		# 大小幽灵错开节奏与相位，避免两只像同步机器人
		a._bob_speed = 2.8 if id == "ghost_small" else 2.0
		a._bob_phase = 2.1 if id == "ghost_small" else 0.0

	a.overlay = Node3D.new()
	a.overlay.name = "Overlay"
	a.add_child(a.overlay)

	var ghost := bool(c.get("ghost", false))
	var tag := "" if a.is_model else "〔占位〕"
	a._label = Label3D.new()
	a._label.text = a.display_name + tag
	a._label.position.y = a.overlay_height + 0.45
	a._label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	a._label.font_size = GHOST_NAME_FONT if ghost else NAME_FONT
	a._label.pixel_size = 0.006
	a._label.outline_size = 8
	a._label.visible = a.show_name
	a.overlay.add_child(a._label)

	a._marker = Label3D.new()
	a._marker.text = "▼"
	a._marker.position.y = a.overlay_height + (MARKER_HEIGHT if a.show_name else MARKER_HEIGHT_NO_NAME)
	a._marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	a._marker.modulate = Color(1, 0.8, 0.3)
	a._marker.font_size = 64
	a._marker.pixel_size = 0.006
	a._marker.visible = false
	a.overlay.add_child(a._marker)

	# 主角与随行漂浮幽灵的朝向由主角决定；其他静态 NPC 正式模型默认面向镜头（+Z）
	if a.is_model and id != "player" and not a.floating:
		a.rotation.y = PI
	# 落地 NPC 挂实体碰撞体，防止玩家穿模穿过角色身体
	if id != "player" and not a.floating:
		var sb := StaticBody3D.new()
		sb.name = "Collider"
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = clampf(float(c.get("radius", 0.28)), 0.22, 0.36)
		cap.height = maxf(a.body_height, cap.radius * 2.2)
		cs.shape = cap
		cs.position.y = cap.height / 2.0
		sb.add_child(cs)
		a.add_child(sb)
		a._collider = cs
	# 物理插值只给主角用（它在物理帧里移动，挂在 PlayerController 下继承插值）。
	# 其他角色是摆放的，或在 _process 里跟随、浮动，开着插值反而会抖。
	if id != "player":
		a.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return a


func _build_capsule(c: Dictionary) -> void:
	var color := Color.from_string(String(c.get("color", "#888888")), Color.GRAY)
	var mi := MeshInstance3D.new()
	mi.name = "Body"
	var mesh := CapsuleMesh.new()
	mesh.radius = float(c.get("radius", minf(0.35, body_height * 0.28)))
	mesh.height = body_height
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = m
	mi.mesh = mesh
	mi.position.y = body_height / 2.0
	if bool(c.get("quadruped", false)):
		mi.rotation_degrees.x = 90
		mi.position.y = mesh.radius
	body = mi


## 载入登记的模型：缩放到登记身高、脚底对齐地面、水平居中、旋转到面朝 -Z，并识别待机/走路动画。
func _build_model(spec: Dictionary) -> void:
	var model := ModelData.instantiate(String(spec.get("path", "")))
	if model == null:
		return
	var box := ModelData.visual_aabb(model)
	if box.size.y <= 0.001:
		push_warning("模型没有可见网格，改用占位胶囊体：%s" % spec.get("path"))
		model.free()
		return
	var h := float(spec.get("height", body_height))
	var s := h / box.size.y
	var center := box.get_center()
	var fit := Node3D.new()
	fit.name = "Fit"
	fit.scale = Vector3.ONE * s
	fit.position = -Vector3(center.x, box.position.y, center.z) * s
	fit.add_child(model)
	var pivot := Node3D.new()
	pivot.name = "Body"
	pivot.rotation_degrees.y = float(spec.get("yaw_offset", 180.0))
	pivot.add_child(fit)
	body = pivot
	body_height = h
	overlay_height = float(spec.get("overlay_height", h))
	is_model = true
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		if not floating:
			push_warning("模型没有动画：%s" % spec.get("path"))
		return
	anim = players[0]
	# 登记了 idle_anim（例如阎罗王的 "sit"）就用它当待机动画，找不到再按通用关键字找
	var idle_key := String(spec.get("idle_anim", ""))
	anim_idle = ModelData.pick_animation(anim, [idle_key]) if idle_key != "" else ""
	if anim_idle == "":
		anim_idle = ModelData.pick_animation(anim, ANIM_IDLE_KEYS)
	anim_walk = ModelData.pick_animation(anim, ANIM_WALK_KEYS)
	anim_run = ModelData.pick_animation(anim, ANIM_RUN_KEYS)
	if anim_walk == "":
		anim_walk = anim_run      # 只有跑步动画时，走路也用它
	for n in [anim_idle, anim_walk, anim_run]:
		if n != "":
			anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR


func _ready() -> void:
	_apply_anim()


## 移动中播放走路动画，静止时播放待机动画（只有正式模型有动画）。
func set_moving(v: bool) -> void:
	set_motion(Motion.WALK if v else Motion.IDLE)


## 主角的移动状态：待机 / 走 / 跑。待机 ↔ 走 BLEND_TIME 秒过渡，涉及跑步的切换 RUN_BLEND_TIME 秒。
## speed_ratio = 实际速度 ÷ 动画对应的速度，用来调走路、跑步动画的播放速度，让脚步和位移对上。
func set_motion(state: Motion, speed_ratio := 1.0) -> void:
	if anim:
		anim.speed_scale = 1.0 if state == Motion.IDLE else clampf(speed_ratio, 0.3, 2.5)
	if state == _motion:
		return
	var blend := RUN_BLEND_TIME if (state == Motion.RUN or _motion == Motion.RUN) else BLEND_TIME
	_motion = state
	_apply_anim(blend)


func motion() -> Motion:
	return _motion


func _apply_anim(blend := BLEND_TIME) -> void:
	if anim == null or not is_inside_tree():
		return
	var target := anim_idle
	if _motion == Motion.RUN and anim_run != "":
		target = anim_run
	elif _motion != Motion.IDLE and anim_walk != "":
		target = anim_walk
	if target != "" and anim.current_animation != target:
		anim.play(target, blend)


## 头顶气泡（两只幽灵的叫声）。text 为空时隐藏。
## 气泡显示期间，它代替这只幽灵的 ▼ 标记（气泡本身就表明是谁在出声）；显示名字的角色也同时收起名字。
func show_bubble(text: String) -> void:
	if _bubble == null:
		_bubble = Label3D.new()
		_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_bubble.font_size = BUBBLE_FONT
		_bubble.pixel_size = 0.006
		_bubble.outline_size = 10
		_bubble.modulate = Color(0.15, 0.15, 0.2)
		_bubble.outline_modulate = Color(1, 1, 1)
		_bubble.no_depth_test = true
		_bubble.position.y = overlay_height + BUBBLE_HEIGHT
		overlay.add_child(_bubble)
	_bubble.offset = Vector2(bubble_side * BUBBLE_SIDE_OFFSET / _bubble.pixel_size, 0)
	var was_on := _bubble_on
	_bubble.text = ("（%s）" % text) if text != "" else ""
	_bubble_on = text != ""
	if _bubble_on and not was_on and floating:
		_chirp_pop = 1.0
	_refresh()


func bubble_text() -> String:
	return "" if _bubble == null or not _bubble.is_visible_in_tree() else _bubble.text


func set_speaking(v: bool) -> void:
	_speaking = v
	_refresh()


## 开关 NPC 实体碰撞（作为随行者跟着主角走时暂时关闭，避免卡住主角路线）。
func set_solid(v: bool) -> void:
	if _collider:
		_collider.disabled = not v


func _refresh() -> void:
	_label.visible = show_name and not _bubble_on
	_marker.visible = _speaking and not _bubble_on
	if _bubble:
		_bubble.visible = _bubble_on


## 漂浮角色（幽灵）当前的跟随移动速度，用于驱动前倾飞扑与欢快起伏动作。
func set_float_speed(speed: float) -> void:
	_float_move = clampf(speed / 4.5, 0.0, 1.0)


func _process(delta: float) -> void:
	if floating:
		var freq := _bob_speed * (1.0 + _float_move * 0.65)
		_bob_t += delta * freq
		_chirp_pop = maxf(0.0, _chirp_pop - delta * 2.8)
		var ph := _bob_t + _bob_phase
		var wave := sin(ph)
		var bounce := sin(_chirp_pop * PI) * 0.14
		# 上下漂浮 + 叫声小蹦一下
		body.position.y = _body_base_y + wave * (0.075 + _float_move * 0.03) + bounce
		# 灵动摇摆：左右歪身、俏皮微摇头、跟随飞行时顺势前倾
		var pitch := _float_move * 0.28 + sin(ph * 0.5) * 0.045 - bounce * 0.6
		var roll := sin(ph * 0.72 + 0.6) * (0.12 + _float_move * 0.06)
		var sway_yaw := sin(ph * 0.45 + 1.1) * (0.14 * (1.0 - _float_move * 0.5))
		# 体积守恒 Q 弹果冻挤压拉伸（起落与叫声时更有弹性）
		var sy := 1.0 + cos(ph) * 0.045 + bounce * 0.65
		var sxz := 1.0 / sqrt(maxf(sy, 0.7))
		body.basis = Basis.from_euler(Vector3(-pitch, sway_yaw, roll)) * Basis(Vector3.UP, _body_base_yaw) * Basis.from_scale(Vector3(sxz, sy, sxz))
