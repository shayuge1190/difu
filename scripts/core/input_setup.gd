class_name InputSetup
extends RefCounted
## 在运行时注册输入动作，避免手写 project.godot 中冗长的输入映射。


static func ensure_actions() -> void:
	_add("move_forward", [KEY_W, KEY_UP])
	_add("move_back", [KEY_S, KEY_DOWN])
	_add("move_left", [KEY_A, KEY_LEFT])
	_add("move_right", [KEY_D, KEY_RIGHT])
	_add("run", [KEY_SHIFT])          # 按住奔跑（左右 Shift 都可以）
	_add("interact", [KEY_E])
	_add("advance", [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER])
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("advance", click)


static func _add(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
