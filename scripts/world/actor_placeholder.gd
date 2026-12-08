class_name ActorPlaceholder
extends Node3D
## 角色占位模型：胶囊体 + 名字标签 + "占位"标记。正式模型到位后在这里替换为导入的 GLB。

var actor_id := ""
var display_name := ""
var _marker: Label3D
var _bob_t := 0.0
var floating := false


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
	a.add_child(mi)
	var label := Label3D.new()
	var ghost := bool(c.get("ghost", false))
	label.text = ("%s〔占位〕" % a.display_name) if ghost else ("%s\n〔占位〕" % a.display_name)
	label.position.y = height + 0.45
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 24 if ghost else 48
	label.pixel_size = 0.006
	label.outline_size = 8
	a.add_child(label)
	a._marker = Label3D.new()
	a._marker.text = "▼"
	a._marker.position.y = height + 0.95
	a._marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	a._marker.modulate = Color(1, 0.8, 0.3)
	a._marker.font_size = 64
	a._marker.pixel_size = 0.006
	a._marker.visible = false
	a.add_child(a._marker)
	return a


var _bubble: Label3D


## 头顶气泡（两只幽灵的叫声）。text 为空时隐藏。
func show_bubble(text: String) -> void:
	if _bubble == null:
		_bubble = Label3D.new()
		_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_bubble.font_size = 40
		_bubble.pixel_size = 0.006
		_bubble.outline_size = 10
		_bubble.modulate = Color(0.15, 0.15, 0.2)
		_bubble.outline_modulate = Color(1, 1, 1)
		_bubble.no_depth_test = true
		var h := (get_child(0).mesh as CapsuleMesh).height
		_bubble.position.y = h + 0.75
		add_child(_bubble)
	_bubble.text = ("（%s）" % text) if text != "" else ""
	_bubble.visible = text != ""


func bubble_text() -> String:
	return "" if _bubble == null or not _bubble.visible else _bubble.text


func set_speaking(v: bool) -> void:
	_marker.visible = v


func _process(delta: float) -> void:
	if floating:
		_bob_t += delta
		get_child(0).position.y = 0.25 + sin(_bob_t * 2.0) * 0.08 + (get_child(0).mesh as CapsuleMesh).height / 2.0
