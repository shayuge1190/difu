class_name ActorPlaceholder
extends Node3D
## 角色占位模型：胶囊体 + 头顶文字（名字标签、说话标记 ▼、幽灵叫声气泡）。
## 正式模型到位后在这里替换为导入的 GLB。

## 幽灵叫声气泡：身体顶部以上的高度（米）、向外侧偏移的距离（米）、字号。
## 数值按 1920×1080 画面实测：气泡不压住主角与另一只幽灵的名字标签（见 tests/test_runner.gd 气泡检查）。
const BUBBLE_HEIGHT := 0.5
const BUBBLE_SIDE_OFFSET := 0.65
const BUBBLE_FONT := 28

var actor_id := ""
var display_name := ""
## 头顶文字都挂在 overlay 下，标题画面等场合整体隐藏。
var overlay: Node3D
## 气泡偏移方向：-1 向画面左侧，1 向右侧，0 正上方。两只幽灵由 main.gd 按跟随位置设置。
var bubble_side := 0.0
var floating := false

var _label: Label3D
var _marker: Label3D
var _bubble: Label3D
var _speaking := false
var _bubble_on := false
var _bob_t := 0.0


static func create(id: String) -> ActorPlaceholder:
	var a := ActorPlaceholder.new()
	a.actor_id = id
	var c := StoryData.character_by_id(id)
	a.display_name = String(c.get("name", id))
	var height := float(c.get("height", 1.4))
	var color := Color.from_string(String(c.get("color", "#888888")), Color.GRAY)
	a.floating = bool(c.get("floating", false))
	var mi := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = float(c.get("radius", minf(0.35, height * 0.28)))
	mesh.height = height
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = m
	mi.mesh = mesh
	mi.position.y = height / 2.0
	if bool(c.get("quadruped", false)):
		mi.rotation_degrees.x = 90
		mi.position.y = mesh.radius
	a.add_child(mi)   # 第 0 个子节点必须是模型（漂浮动画与气泡高度都按它计算）

	a.overlay = Node3D.new()
	a.overlay.name = "Overlay"
	a.add_child(a.overlay)

	a._label = Label3D.new()
	var ghost := bool(c.get("ghost", false))
	a._label.text = ("%s〔占位〕" % a.display_name) if ghost else ("%s\n〔占位〕" % a.display_name)
	a._label.position.y = height + 0.45
	a._label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	a._label.font_size = 24 if ghost else 48
	a._label.pixel_size = 0.006
	a._label.outline_size = 8
	a.overlay.add_child(a._label)

	a._marker = Label3D.new()
	a._marker.text = "▼"
	a._marker.position.y = height + 0.95
	a._marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	a._marker.modulate = Color(1, 0.8, 0.3)
	a._marker.font_size = 64
	a._marker.pixel_size = 0.006
	a._marker.visible = false
	a.overlay.add_child(a._marker)
	return a


## 头顶气泡（两只幽灵的叫声）。text 为空时隐藏。
## 气泡显示期间，它代替这只幽灵的名字标签和 ▼ 标记（气泡本身就表明是谁在出声）。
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
		_bubble.position.y = (get_child(0).mesh as CapsuleMesh).height + BUBBLE_HEIGHT
		overlay.add_child(_bubble)
	_bubble.offset = Vector2(bubble_side * BUBBLE_SIDE_OFFSET / _bubble.pixel_size, 0)
	_bubble.text = ("（%s）" % text) if text != "" else ""
	_bubble_on = text != ""
	_refresh()


func bubble_text() -> String:
	return "" if _bubble == null or not _bubble.is_visible_in_tree() else _bubble.text


func set_speaking(v: bool) -> void:
	_speaking = v
	_refresh()


func _refresh() -> void:
	_label.visible = not _bubble_on
	_marker.visible = _speaking and not _bubble_on
	if _bubble:
		_bubble.visible = _bubble_on


func _process(delta: float) -> void:
	if floating:
		_bob_t += delta
		get_child(0).position.y = 0.25 + sin(_bob_t * 2.0) * 0.08 + (get_child(0).mesh as CapsuleMesh).height / 2.0
