class_name LocationBuilder
extends RefCounted
## 用基础几何体搭建占位（灰盒）场景。全部是平房、无二层楼。
## 正式美术完成后，用导入的 GLB 场景替换 build() 中对应地点的几何体，站位点保持不变。
##
## 只使用三种渲染器都支持的功能（普通材质、半透明、自发光、点光源），不依赖 Forward+ 独有效果。

const LOCATIONS := {
	"home": {"name": "主角居所", "teleport": true},
	"yanluo_hall": {"name": "阎罗殿", "teleport": true},
	"naihe_bridge": {"name": "奈何桥", "teleport": true},
	"lunhui_hall": {"name": "轮回殿", "teleport": true},
	"mirror_void": {"name": "轮回镜空间", "teleport": false},
	"heaven_gate": {"name": "云间·天国大门", "teleport": false},
}

## 地点常驻角色（剧情不额外指定时也在场）。
const RESIDENTS := {
	"yanluo_hall": ["judge", "yanluo"],
	"naihe_bridge": ["mengpo"],
	"lunhui_hall": ["dizang"],
}


static func display_name(id: String) -> String:
	return LOCATIONS.get(id, {}).get("name", id)


static func has_teleport(id: String) -> bool:
	return LOCATIONS.get(id, {}).get("teleport", false)


## 返回 {spawn, teleport, spots{角色id或guest_n: 位置}, bg}
static func build(id: String, root: Node3D) -> Dictionary:
	var info := {"spawn": Vector3.ZERO, "teleport": null, "spots": {}, "bg": Color(0.08, 0.08, 0.12)}
	match id:
		"home":
			info.bg = Color(0.1, 0.09, 0.12)
			_floor(root, Vector3(8, 0.2, 8), Color(0.35, 0.27, 0.2))
			_walls(root, 8, 8, 3.0, Color(0.42, 0.36, 0.3), true)
			_box(root, Vector3(1.4, 0.5, 2.2), Vector3(-2.6, 0.25, -2.4), Color(0.55, 0.45, 0.35))  # 床
			_box(root, Vector3(1.1, 0.7, 0.8), Vector3(2.4, 0.35, -2.8), Color(0.5, 0.35, 0.25))   # 小桌
			_light(root, Vector3(0, 2.6, 0), Color(1.0, 0.8, 0.55), 10.0)
			info.spawn = Vector3(-1.2, 0, -1.2)
			info.teleport = Vector3(0, 0, 3.2)
			info.spots = {"guest_0": Vector3(0.6, 0, 2.0), "guest_1": Vector3(-0.8, 0, 2.2)}
		"yanluo_hall":
			info.bg = Color(0.07, 0.05, 0.06)
			_floor(root, Vector3(14, 0.2, 32), Color(0.18, 0.22, 0.24))
			_walls(root, 14, 32, 6.0, Color(0.3, 0.12, 0.1), false)
			_box(root, Vector3(2.4, 0.02, 22), Vector3(0, 0.11, 2), Color(0.7, 0.08, 0.08), false)  # 红地毯
			_box(root, Vector3(3.2, 1.0, 1.2), Vector3(0, 0.5, -10.2), Color(0.35, 0.15, 0.08))     # 判官案桌
			_box(root, Vector3(6, 1.2, 3), Vector3(0, 0.6, -13.5), Color(0.28, 0.1, 0.08))          # 阎罗王高台
			for z in [8.0, 2.0, -4.0]:
				_cyl(root, 0.35, 6.0, Vector3(-4.5, 3, z), Color(0.45, 0.1, 0.08))
				_cyl(root, 0.35, 6.0, Vector3(4.5, 3, z), Color(0.45, 0.1, 0.08))
				_light(root, Vector3(-4.0, 2.5, z), Color(1.0, 0.6, 0.35), 7.0)
				_light(root, Vector3(4.0, 2.5, z), Color(1.0, 0.6, 0.35), 7.0)
			_light(root, Vector3(0, 4, -11), Color(1.0, 0.7, 0.45), 12.0)
			info.spawn = Vector3(0, 0, 13.5)
			info.teleport = Vector3(3.2, 0, 14.0)
			info.spots = {
				"judge": Vector3(1.2, 0, -9.0),
				"yanluo": Vector3(0, 1.2, -13.8),
				"guest_0": Vector3(-1.6, 0, -7.2), "guest_1": Vector3(1.8, 0, -7.0),
				"guest_2": Vector3(-2.8, 0, -6.0), "guest_3": Vector3(2.8, 0, -6.0),
				"entrance_guest": Vector3(-1.4, 0, 12.0),
				"before_judge": Vector3(0, 0, -7.4),
			}
		"naihe_bridge":
			info.bg = Color(0.06, 0.08, 0.12)
			_floor(root, Vector3(14, 0.2, 10), Color(0.25, 0.27, 0.3))                               # 桥头平台
			_box(root, Vector3(3, 0.3, 40), Vector3(0, 0, -25), Color(0.4, 0.4, 0.42))               # 桥面（不可走）
			_box(root, Vector3(0.2, 0.9, 40), Vector3(-1.6, 0.6, -25), Color(0.5, 0.5, 0.5))
			_box(root, Vector3(0.2, 0.9, 40), Vector3(1.6, 0.6, -25), Color(0.5, 0.5, 0.5))
			_box(root, Vector3(200, 0.2, 200), Vector3(0, -40, -20), Color(0.03, 0.04, 0.07), false)  # 峡谷底
			_invisible_wall(root, Vector3(14, 3, 0.3), Vector3(0, 1.5, -5.2))   # 只做桥头，不能上桥自由探索
			_invisible_wall(root, Vector3(0.3, 3, 10), Vector3(-7.1, 1.5, 0))
			_invisible_wall(root, Vector3(0.3, 3, 10), Vector3(7.1, 1.5, 0))
			_invisible_wall(root, Vector3(14, 3, 0.3), Vector3(0, 1.5, 5.2))
			_cyl(root, 0.8, 0.9, Vector3(-3.6, 0.45, -2.6), Color(0.2, 0.2, 0.22))                   # 孟婆的大锅
			_light(root, Vector3(-3.6, 2.0, -2.6), Color(1.0, 0.75, 0.4), 6.0)
			for i in 7:
				_ghost_soul(root, Vector3(3.0, 0, 3.6 - i * 1.1))                                     # 排队的半透明亡魂
			info.spawn = Vector3(0, 0, 3.6)
			info.teleport = Vector3(-2.0, 0, 4.2)
			info.spots = {
				"mengpo": Vector3(-2.4, 0, -2.4),
				"guest_0": Vector3(-1.0, 0, -1.0), "guest_1": Vector3(0.6, 0, -1.4),
				"guest_2": Vector3(-0.2, 0, 0.6), "guest_3": Vector3(1.4, 0, 0.2),
				"bridge_far": Vector3(0, 0.2, -14.0),
			}
		"lunhui_hall":
			info.bg = Color(0.05, 0.05, 0.14)
			_floor(root, Vector3(7, 0.2, 7), Color(0.22, 0.2, 0.35))
			_walls(root, 7, 7, 3.0, Color(0.25, 0.22, 0.4), true)
			_cyl(root, 0.9, 0.3, Vector3(0, 0.15, -2.4), Color(0.8, 0.65, 0.3))                      # 莲座
			for i in 6:                                                                              # 背景虚幻高塔
				_cyl(root, 3.0 - i * 0.35, 3.2, Vector3(0, 2 + i * 3.4, -22), Color(0.6, 0.65, 1.0, 0.25), false, true)
			_light(root, Vector3(0, 2.6, -1.0), Color(0.8, 0.8, 1.0), 8.0)
			info.spawn = Vector3(0, 0, 2.4)
			info.teleport = Vector3(2.4, 0, 2.6)
			info.spots = {"dizang": Vector3(0, 0.3, -2.4), "guest_0": Vector3(-1.2, 0, -0.6), "guest_1": Vector3(1.2, 0, -0.6), "guest_2": Vector3(-1.6, 0, 0.6)}
		"mirror_void":
			info.bg = Color(0, 0, 0)
			_box(root, Vector3(12, 0.2, 12), Vector3(0, -0.1, 0), Color(0.02, 0.02, 0.02))
			_invisible_ring(root, 5.5)
			_light(root, Vector3(0, 3, 1), Color(0.7, 0.7, 0.8), 6.0)
			info.spawn = Vector3(0, 0, 1.0)
			info.spots = {"guest_0": Vector3(-1.0, 0, 0.2), "guest_1": Vector3(1.0, 0, 0.2), "guest_2": Vector3(0, 0, -0.8)}
		"heaven_gate":
			info.bg = Color(0.55, 0.65, 0.85)
			_cyl(root, 7.0, 0.3, Vector3(0, -0.15, 0), Color(0.95, 0.95, 1.0))                       # 云层
			_invisible_ring(root, 6.5)
			_box(root, Vector3(0.6, 5, 0.6), Vector3(-1.8, 2.5, -5), Color(1.0, 0.92, 0.6), true, true)
			_box(root, Vector3(0.6, 5, 0.6), Vector3(1.8, 2.5, -5), Color(1.0, 0.92, 0.6), true, true)
			_box(root, Vector3(4.2, 0.6, 0.6), Vector3(0, 5.2, -5), Color(1.0, 0.92, 0.6), true, true)
			_light(root, Vector3(0, 3, -4), Color(1.0, 0.95, 0.8), 10.0)
			info.spawn = Vector3(1.6, 0, 2.6)
			info.spots = {"guest_0": Vector3(-0.8, 0, 0.0), "guest_1": Vector3(0.2, 0, -0.2), "guest_2": Vector3(-2.2, 0, 1.0)}
		_:
			push_error("未知地点：%s" % id)
	return info


static func _mat(color: Color, emissive := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emissive:
		m.emission_enabled = true
		m.emission = Color(color.r, color.g, color.b)
		m.emission_energy_multiplier = 1.5
	return m


static func _box(root: Node3D, size: Vector3, pos: Vector3, color: Color, collide := true, emissive := false) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _mat(color, emissive)
	mi.mesh = mesh
	mi.position = pos
	root.add_child(mi)
	if collide:
		_collider(root, size, pos)


static func _cyl(root: Node3D, radius: float, height: float, pos: Vector3, color: Color, collide := true, emissive := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.material = _mat(color, emissive)
	mi.mesh = mesh
	mi.position = pos
	root.add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = radius
		cs.height = height
		shape.shape = cs
		body.add_child(shape)
		body.position = pos
		root.add_child(body)
	return mi

static func _collider(root: Node3D, size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	body.add_child(shape)
	body.position = pos
	root.add_child(body)


static func _invisible_wall(root: Node3D, size: Vector3, pos: Vector3) -> void:
	_collider(root, size, pos)


static func _invisible_ring(root: Node3D, radius: float) -> void:
	for i in 16:
		var a := TAU * i / 16.0
		var wall_pos := Vector3(cos(a) * radius, 1.5, sin(a) * radius)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(radius * 0.45, 3, 0.3)
		shape.shape = bs
		body.add_child(shape)
		body.position = wall_pos
		body.rotation.y = -a + PI / 2
		root.add_child(body)


static func _floor(root: Node3D, size: Vector3, color: Color) -> void:
	_box(root, size, Vector3(0, -0.1, 0), color)


## 四面墙，front_open=false 时入口一侧也封闭。墙高不超过一层（平房）。
static func _walls(root: Node3D, w: float, d: float, h: float, color: Color, low_front: bool) -> void:
	_box(root, Vector3(w, h, 0.3), Vector3(0, h / 2, -d / 2), color)
	_box(root, Vector3(0.3, h, d), Vector3(-w / 2, h / 2, 0), color)
	_box(root, Vector3(0.3, h, d), Vector3(w / 2, h / 2, 0), color)
	# 靠镜头一侧只放矮墙，避免挡住俯视镜头
	var fh := 0.4 if low_front else 0.6
	_box(root, Vector3(w, fh, 0.3), Vector3(0, fh / 2, d / 2), color)


static func _light(root: Node3D, pos: Vector3, color: Color, rng: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.omni_range = rng
	l.light_energy = 1.4
	root.add_child(l)


static func _ghost_soul(root: Node3D, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.25
	mesh.height = 1.3
	mesh.material = _mat(Color(0.75, 0.85, 1.0, 0.35), true)
	mi.mesh = mesh
	mi.position = pos + Vector3(0, 0.65, 0)
	root.add_child(mi)
