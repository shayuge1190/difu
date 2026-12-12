class_name PlayerController
extends CharacterBody3D
## 主角（Q 版 3D 可操作角色）。data/models.json 登记了正式模型时使用模型并播放待机/走路/跑步动画，
## 否则使用占位胶囊体。WASD / 方向键移动，按住 Shift 奔跑，E 交互。

## 平时走，按住 Shift 跑（作者 2026-12-11 拍板，OPEN_QUESTIONS I1）。
## 这两个速度要和 tools/rig_character.py 生成动画用的 WALK_SPEED / RUN_SPEED 一致，脚步才不打滑。
const WALK_SPEED := 2.6
const RUN_SPEED := 4.5
const GRAVITY := 20.0

var input_enabled := false
var running := false
var visual: ActorPlaceholder


func _ready() -> void:
	floor_snap_length = 0.25
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.1
	shape.shape = cap
	shape.position.y = 0.55
	add_child(shape)
	visual = ActorPlaceholder.create("player")
	add_child(visual)


func _physics_process(delta: float) -> void:
	var dir := Vector2.ZERO
	running = false
	if input_enabled:
		dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		running = Input.is_action_pressed("run")
	var speed := RUN_SPEED if running else WALK_SPEED
	velocity.x = dir.x * speed
	velocity.z = dir.y * speed
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	if dir.length() > 0.1:
		rotation.y = atan2(-dir.x, -dir.y)
	# move_and_slide 撞墙后会把速度改小；动画播放速度按实际速度调整，贴墙走时脚步也不打滑
	var moved := Vector2(velocity.x, velocity.z).length()
	if moved <= 0.2:
		visual.set_motion(ActorPlaceholder.Motion.IDLE)
	elif running and visual.anim_run != "":
		visual.set_motion(ActorPlaceholder.Motion.RUN, moved / RUN_SPEED)
	else:
		# 模型没有跑步动画时用走路动画加快播放
		visual.set_motion(ActorPlaceholder.Motion.WALK, moved / WALK_SPEED)
