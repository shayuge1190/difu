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


## 返回 {spawn, teleport, spots{角色id或guest_n: 位置}, bg}；传送点是房门时另有 teleport_door = true
static func build(id: String, root: Node3D) -> Dictionary:
	var info := {"spawn": Vector3.ZERO, "teleport": null, "spots": {}, "bg": Color(0.08, 0.08, 0.12)}
	match id:
		"home":
			# 原稿：屋里没啥家具，空空荡荡。只放作者要的床、桌子、衣柜；房门就是传送点（原稿"冲出门，传送进阎罗殿"）。
			# 房门、衣柜这类高的东西都靠后墙：镜头从前上方往后看，靠前墙会挡住主角；对话镜头在右前方，右前方只放矮的桌子。
			info.bg = Color(0.1, 0.09, 0.12)
			_floor(root, Vector3(8, 0.2, 8), Color(0.35, 0.27, 0.2))
			_walls(root, 8, 8, 3.0, Color(0.42, 0.36, 0.3), true)
			_door(root, 0.0, -3.85)                         # 后墙正中的房门
			_bed(root, Vector3(-3.2, 0, -2.85))             # 左后角，床头靠后墙
			_wardrobe(root, Vector3(3.1, 0, -3.55))         # 右后角，背靠后墙
			_table(root, Vector3(2.6, 0, 0.2))              # 右侧中间
			_light(root, Vector3(0, 2.6, 0), Color(1.0, 0.8, 0.55), 10.0)
			info.spawn = Vector3(-1.2, 0, -1.2)
			info.teleport = Vector3(0, 0, -3.2)
			info["teleport_door"] = true                    # 传送点画成门前地上的一道微光，不画青色圆盘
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


# ---- 主角居所的家具：基础几何体拼的占位，正式美术到位后换成 GLB，摆放位置和碰撞范围不变 ----

const WOOD_DARK := Color(0.3, 0.19, 0.12)
const WOOD := Color(0.47, 0.31, 0.19)
const WOOD_LIGHT := Color(0.58, 0.41, 0.26)
const LACQUER := Color(0.5, 0.2, 0.13)      # 房门的红褐色漆
const LACQUER_DARK := Color(0.4, 0.15, 0.1)
const BRASS := Color(0.8, 0.64, 0.32)


## 只做外观、不挡人的零件；每件家具另加一个整体碰撞盒。
static func _part(root: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	_box(root, size, pos, color, false)


## 古风双开木门，贴在后墙内侧。x：门中心；wall_z：后墙内表面的 z。门洞宽 1.2 米、高 2.1 米（判官 1.55 米也进得来）。
static func _door(root: Node3D, x: float, wall_z: float) -> void:
	var z := wall_z
	_part(root, Vector3(0.12, 2.24, 0.14), Vector3(x - 0.66, 1.12, z + 0.07), WOOD_DARK)   # 门框左右立柱
	_part(root, Vector3(0.12, 2.24, 0.14), Vector3(x + 0.66, 1.12, z + 0.07), WOOD_DARK)
	_part(root, Vector3(1.48, 0.14, 0.16), Vector3(x, 2.17, z + 0.08), WOOD_DARK)          # 门楣
	_part(root, Vector3(1.32, 0.06, 0.16), Vector3(x, 0.03, z + 0.08), WOOD_DARK)          # 门槛
	for s in [-1.0, 1.0]:
		var lx: float = x + s * 0.3
		_part(root, Vector3(0.59, 2.04, 0.05), Vector3(lx, 1.08, z + 0.025), LACQUER)       # 门扇
		_part(root, Vector3(0.42, 0.78, 0.012), Vector3(lx, 1.5, z + 0.056), LACQUER_DARK)  # 上、下两块门板
		_part(root, Vector3(0.42, 0.6, 0.012), Vector3(lx, 0.5, z + 0.056), LACQUER_DARK)
		var ring := MeshInstance3D.new()                                                    # 铜门环
		var tm := TorusMesh.new()
		tm.inner_radius = 0.035
		tm.outer_radius = 0.055
		tm.material = _mat(BRASS)
		ring.mesh = tm
		ring.rotation.x = PI / 2
		ring.position = Vector3(x + s * 0.08, 1.05, z + 0.075)
		root.add_child(ring)
	_part(root, Vector3(0.015, 2.04, 0.055), Vector3(x, 1.08, z + 0.028), WOOD_DARK)       # 两扇门中间的缝
	_collider(root, Vector3(1.48, 2.24, 0.16), Vector3(x, 1.12, z + 0.08))


## 传送点在门前的标记：地上一道淡淡的青色微光（main.gd 创建，标题画面隐藏）。
static func door_marker(root: Node3D, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.1, 0.02, 0.6)
	mesh.material = _mat(Color(0.4, 0.9, 1.0, 0.45), true)
	mi.mesh = mesh
	mi.position = pos + Vector3(0, 0.012, -0.05)
	root.add_child(mi)
	return mi


## 木床：床头朝 -Z（靠墙）。base：床的地面中心。宽 1.2 米、长 2.0 米，床面高约 0.46 米。
static func _bed(root: Node3D, base: Vector3) -> void:
	var w := 1.2
	var l := 2.0
	var z0 := base.z - l / 2                                                                # 床头一端
	for sx in [-1.0, 1.0]:
		for sz in [0.06, l - 0.06]:
			_part(root, Vector3(0.1, 0.14, 0.1), Vector3(base.x + sx * (w / 2 - 0.06), 0.07, z0 + sz), WOOD_DARK)  # 床脚
	# 床架夹在床头板和床尾板之间（长度 l-0.18）：不和床尾板外表面共面，否则近处会闪条纹
	_part(root, Vector3(w, 0.18, l - 0.18), Vector3(base.x, 0.23, base.z + 0.01), WOOD)     # 床架
	_part(root, Vector3(w - 0.08, 0.14, l - 0.1), Vector3(base.x, 0.39, base.z), Color(0.86, 0.83, 0.75))  # 褥子
	_part(root, Vector3(w - 0.02, 0.1, 1.33), Vector3(base.x, 0.51, z0 + 1.285), Color(0.24, 0.36, 0.42))  # 被子
	_part(root, Vector3(w * 0.62, 0.12, 0.34), Vector3(base.x, 0.52, z0 + 0.3), Color(0.92, 0.9, 0.82))    # 枕头
	_part(root, Vector3(w + 0.04, 0.9, 0.1), Vector3(base.x, 0.45, z0 + 0.05), WOOD_DARK)  # 床头板
	_part(root, Vector3(w + 0.04, 0.06, 0.14), Vector3(base.x, 0.93, z0 + 0.05), WOOD)     # 床头板顶边
	_part(root, Vector3(w + 0.04, 0.6, 0.08), Vector3(base.x, 0.3, z0 + l - 0.04), WOOD_DARK)  # 床尾板
	_collider(root, Vector3(w + 0.04, 0.6, l), Vector3(base.x, 0.3, base.z))


## 古风立柜（衣柜）：正面朝 +Z，背靠墙。base：柜子的地面中心。宽 1.3 米、深 0.6 米、高 1.9 米。
static func _wardrobe(root: Node3D, base: Vector3) -> void:
	var w := 1.3
	var d := 0.6
	var h := 1.9
	var front := base.z + d / 2
	_part(root, Vector3(w, 0.1, d), Vector3(base.x, 0.05, base.z), WOOD_DARK)              # 底座
	_part(root, Vector3(w - 0.04, h - 0.18, d - 0.04), Vector3(base.x, 0.1 + (h - 0.18) / 2, base.z), WOOD)  # 柜身
	_part(root, Vector3(w + 0.08, 0.08, d + 0.06), Vector3(base.x, h - 0.04, base.z), WOOD_DARK)  # 顶檐
	for s in [-1.0, 1.0]:
		var dx: float = base.x + s * (w / 4 - 0.005)
		_part(root, Vector3(w / 2 - 0.07, h - 0.36, 0.03), Vector3(dx, 0.98, front - 0.005), WOOD_LIGHT)   # 两扇柜门
		_part(root, Vector3(w / 2 - 0.2, 0.62, 0.012), Vector3(dx, 1.36, front + 0.014), WOOD)             # 柜门上、下两块门板
		_part(root, Vector3(w / 2 - 0.2, 0.5, 0.012), Vector3(dx, 0.62, front + 0.014), WOOD)
		_part(root, Vector3(0.03, 0.16, 0.03), Vector3(base.x + s * 0.06, 1.0, front + 0.025), BRASS)   # 拉手
	_collider(root, Vector3(w + 0.08, h, d + 0.06), Vector3(base.x, h / 2, base.z))


## 方桌：桌面 1.0 × 0.75 米，高 0.69 米。base：桌子的地面中心。
static func _table(root: Node3D, base: Vector3) -> void:
	_part(root, Vector3(1.0, 0.06, 0.75), Vector3(base.x, 0.66, base.z), WOOD)               # 桌面
	_part(root, Vector3(0.9, 0.07, 0.66), Vector3(base.x, 0.595, base.z), WOOD_DARK)         # 桌面下的横档
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_part(root, Vector3(0.08, 0.63, 0.08), Vector3(base.x + sx * 0.42, 0.315, base.z + sz * 0.3), WOOD_DARK)  # 桌腿
	_collider(root, Vector3(1.0, 0.69, 0.75), Vector3(base.x, 0.345, base.z))


static func _ghost_soul(root: Node3D, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.25
	mesh.height = 1.3
	mesh.material = _mat(Color(0.75, 0.85, 1.0, 0.35), true)
	mi.mesh = mesh
	mi.position = pos + Vector3(0, 0.65, 0)
	root.add_child(mi)
