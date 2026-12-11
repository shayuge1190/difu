class_name PlayerController
extends CharacterBody3D
## 主角（Q 版 3D 可操作角色）。data/models.json 登记了正式模型时使用模型并播放待机/走路动画，
## 否则使用占位胶囊体。WASD / 方向键移动，E 交互。

const SPEED := 4.5
const GRAVITY := 20.0

var input_enabled := false
var visual: ActorPlaceholder


func _ready() -> void:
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
	if input_enabled:
		dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	velocity.x = dir.x * SPEED
	velocity.z = dir.y * SPEED
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	if dir.length() > 0.1:
		rotation.y = atan2(-dir.x, -dir.y)
	visual.set_moving(Vector2(velocity.x, velocity.z).length() > 0.2)
