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
			# 照作者定稿概念图（art/chapter_01/environments/home/approved/CH01_ENV_HOME_CONCEPT_v01.jpg，2026-12-12）：
			# 木地板、米灰泥墙配木柱屋梁，后墙正中木格棂窗，前矮墙中间留门缺口（原稿"冲出门，传送进阎罗殿"）。
			# 家具都贴墙放，中间大片留白，右墙前不放东西。尺寸、模型登记见 data/props.json。
			info.bg = Color(0.035, 0.045, 0.065)
			_home_shell(root)
			_home_furniture(root)
			info.spawn = Vector3(-1.2, 0, -1.2)
			info.teleport = Vector3(0, 0, 3.2)
			info["teleport_door"] = true                    # 传送点画成门缺口里的古风迎宾门垫，不画青色方块
			info["fixed_cam"] = [Vector3(0, 6.6, 7.8), Vector3(0, 0.55, 0.40)]  # 室内固定俯视机位，整屋居中满屏，走动时不露大片房外虚空
			info.spots = {"guest_0": Vector3(0.6, 0, 2.0), "guest_1": Vector3(-0.8, 0, 2.2)}
		"yanluo_hall":
			# 照作者定稿概念图（art/chapter_01/environments/yanluo_hall/approved/CH01_ENV_YANLUO_HALL_CONCEPT_v01.jpg，2026-12-12）
			# 做整体风格和主景，按作者的减法：两侧墙边不放书架、卷轴条案、卷轴架，只留贴墙红木大柱和对称宫灯。
			# 红柱都贴着两侧墙，大厅中间不放柱子（已知问题④：前景红柱挡对话镜头）。规范见 docs/production/YANLUO_HALL_SPEC.md。
			info.bg = Color(0.05, 0.05, 0.06)
			_hall_shell(root)
			var yanluo_seat := _hall_furniture(root)
			info.spawn = Vector3(0, 0, 13.0)                # 入口红毯上；离传送点 2.15 米，刚到时不弹传送提示
			info.teleport = Vector3(0, 0, 15.15)            # 前矮墙门缺口里（和主角居所一样，门就是传送点）
			info["teleport_door"] = true
			info["door_marker"] = HALL_DOOR_MAT
			info["cam_clamp"] = [Vector3(0.0, 0.0, -10.8), Vector3(0.0, 0.0, 11.2)]  # 左右居中锁死，门口与高台台阶下止步，不露殿外黑灰虚空
			info.spots = {
				"judge": Vector3(1.50, 0, -10.35),
				"yanluo": yanluo_seat,                       # 坐在宝座上（data/models.json 里 yanluo 播坐姿动画）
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


static func _light(root: Node3D, pos: Vector3, color: Color, rng: float, energy := 1.4) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.omni_range = rng
	l.light_energy = energy
	root.add_child(l)
	return l


static func _ghost_soul(root: Node3D, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.25
	mesh.height = 1.3
	mesh.material = _mat(Color(0.75, 0.85, 1.0, 0.35), true)
	mi.mesh = mesh
	mi.position = pos + Vector3(0, 0.65, 0)
	root.add_child(mi)


# ---- 主角居所：建筑壳体（木地板、泥墙木梁、格棂窗、前矮墙门缺口、地毯）+ 家具落位 ----
# 照作者定稿概念图搭。家具先用基础几何体占位；作者的 GLB 登记进 data/props.json 后自动换上，位置、尺寸、碰撞盒不变。

const HOME_IN := 3.85        # 墙内表面到房间中心（房间 8 × 8 米，墙厚 0.3）
const HOME_WALL_H := 2.8     # 泥墙高，上面再压 0.25 米顶梁
const HOME_FRONT_H := 0.55   # 前矮墙高
const HOME_DOOR_HALF := 0.7  # 门缺口半宽（缺口 1.4 米）
const HOME_WIN_HALF := 0.8   # 窗洞半宽（窗 1.6 米）
const HOME_WIN_Y := Vector2(0.95, 2.08)   # 窗台、窗顶高度（窗顶就是腰梁底）
const PLASTER := Color(0.85, 0.81, 0.73)        # 米灰泥墙
const PLASTER_LOW := Color(0.84, 0.83, 0.8)     # 前矮墙偏灰白
const BEAM := Color(0.45, 0.28, 0.16)           # 木柱、屋梁
const FLOOR_WOOD := Color(0.55, 0.36, 0.22)
const WOOD_DARK := Color(0.36, 0.22, 0.13)
const WOOD := Color(0.5, 0.32, 0.19)
const WOOD_LIGHT := Color(0.6, 0.41, 0.26)
const BRASS := Color(0.8, 0.64, 0.32)
const TEAL := Color(0.36, 0.53, 0.55)           # 被子、地毯边、衣服的青色（和主角衣服一个色系）
const CREAM := Color(0.88, 0.84, 0.74)
const LANTERN_PAPER := Color(1.0, 0.84, 0.6)

## 木地板：地板缝、木纹、每块深浅都用世界坐标算，不用贴图。地板顺着前后方向（Z）铺，接缝错开。
const FLOOR_SHADER := """
shader_type spatial;
uniform vec3 base : source_color = vec3(0.55, 0.36, 0.22);
uniform float plank_w = 0.22;
uniform float plank_l = 1.7;
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float u = wp.x / plank_w;
	float col = floor(u);
	float v = (wp.z + hash(vec2(col, 0.37)) * plank_l) / plank_l;
	float h = hash(vec2(col, floor(v)));
	vec3 c = base * (0.84 + 0.28 * h);
	c *= 0.9 + 0.2 * vnoise(vec2(wp.x * 40.0 + h * 17.0, wp.z * 1.6 + h * 5.0));
	float du = min(fract(u), 1.0 - fract(u));
	float dv = min(fract(v), 1.0 - fract(v));
	float seam = smoothstep(0.0, max(0.025, fwidth(u) * 1.5), du) * smoothstep(0.0, max(0.006, fwidth(v) * 1.5), dv);
	ALBEDO = c * mix(0.42, 1.0, seam);
	ROUGHNESS = 0.5;
	SPECULAR = 0.45;
}
"""

## 泥墙：底色上叠几层很淡的斑驳，看起来是抹的灰泥，不是纯色板。
const PLASTER_SHADER := """
shader_type spatial;
uniform vec3 base : source_color = vec3(0.85, 0.81, 0.73);
varying vec3 wp;
float hash3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vnoise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash3(i), hash3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(hash3(i + vec3(0.0, 1.0, 0.0)), hash3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float b = mix(mix(hash3(i + vec3(0.0, 0.0, 1.0)), hash3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(hash3(i + vec3(0.0, 1.0, 1.0)), hash3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(a, b, f.z);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = vnoise3(wp * 1.4) * 0.6 + vnoise3(wp * 4.3) * 0.3 + vnoise3(wp * 13.0) * 0.1;
	ALBEDO = base * (0.9 + 0.14 * n);
	ROUGHNESS = 0.95;
}
"""

## 窗外：淡青蓝的夜雾，雾慢慢飘，远处几点暖色灯火微微闪。不受屋里灯光影响（unshaded）。
const WINDOW_VIEW_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform vec3 top : source_color = vec3(0.09, 0.17, 0.26);
uniform vec3 low : source_color = vec3(0.42, 0.62, 0.7);
uniform vec3 fire : source_color = vec3(1.0, 0.74, 0.42);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) { s += a * vnoise(p); p *= 2.03; a *= 0.5; }
	return s;
}
void fragment() {
	float h = 1.0 - UV.y;
	vec3 c = mix(low, top, smoothstep(0.05, 1.0, h));
	float ridge = 0.32 + 0.1 * fbm(vec2(UV.x * 2.5, 3.7));
	c = mix(c, top * 0.85, (1.0 - smoothstep(ridge - 0.02, ridge + 0.02, h)) * 0.4);
	float f = fbm(vec2(UV.x * 2.4 + TIME * 0.015, UV.y * 3.2 + TIME * 0.004));
	c = mix(c, vec3(0.74, 0.86, 0.9), smoothstep(0.45, 0.85, f) * 0.5);
	for (int i = 0; i < 7; i++) {
		float fi = float(i);
		vec2 p = vec2(0.08 + 0.84 * hash(vec2(fi, 3.1)), 0.3 + 0.45 * hash(vec2(fi, 7.7)));
		float r = 0.012 + 0.014 * hash(vec2(fi, 9.3));
		float fl = 0.8 + 0.2 * sin(TIME * (1.1 + fi * 0.7) + fi * 2.0);
		vec2 d = (UV - p) * vec2(1.42, 1.0);
		c += fire * fl * exp(-dot(d, d) / (r * r));
	}
	ALBEDO = c;
}
"""

static var _shaders: Dictionary = {}
static var _soft_tex: GradientTexture2D


static func _shader_mat(code: String, base = null) -> ShaderMaterial:
	if not _shaders.has(code):
		var sh := Shader.new()
		sh.code = code
		_shaders[code] = sh
	var m := ShaderMaterial.new()
	m.shader = _shaders[code]
	if base is Color:
		m.set_shader_parameter("base", base)
	return m


## 中间不透明、往外渐隐的圆形贴图（家具假阴影、灯笼光晕共用）。
static func _soft_texture() -> GradientTexture2D:
	if _soft_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_soft_tex = GradientTexture2D.new()
		_soft_tex.gradient = g
		_soft_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_tex.fill_from = Vector2(0.5, 0.5)
		_soft_tex.fill_to = Vector2(1.0, 0.5)
		_soft_tex.width = 128
		_soft_tex.height = 128
	return _soft_tex


## 只做外观、不挡人的零件；碰撞盒另外按整件加。
static func _part(root: Node3D, size: Vector3, pos: Vector3, color: Color, emissive := false) -> void:
	_box(root, size, pos, color, false, emissive)


## 泥墙面（不挡人；墙的碰撞盒另外整面加）。
static func _plaster(root: Node3D, size: Vector3, pos: Vector3, color := PLASTER) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = _shader_mat(PLASTER_SHADER, color)
	mi.mesh = bm
	mi.position = pos
	root.add_child(mi)


## 贴在墙内表面的木构件（柱、梁、踢脚、护墙板）。side：back / left / right；
## a0..a1：沿墙的范围（后墙是 x，侧墙是 z）；y0..y1：高度；p：凸出墙面多少米。
static func _wall_wood(root: Node3D, side: String, a0: float, a1: float, y0: float, y1: float, p: float, color := BEAM) -> void:
	var depth := 0.04 + p
	var off := HOME_IN + 0.04 - depth / 2
	var mid := (a0 + a1) / 2
	var y := (y0 + y1) / 2
	match side:
		"back":
			_part(root, Vector3(a1 - a0, y1 - y0, depth), Vector3(mid, y, -off), color)
		"left":
			_part(root, Vector3(depth, y1 - y0, a1 - a0), Vector3(-off, y, mid), color)
		"right":
			_part(root, Vector3(depth, y1 - y0, a1 - a0), Vector3(off, y, mid), color)


## 家具底下一块淡淡的假阴影（场景没开实时阴影，没有它家具像浮在地上）。
static func _blob_shadow(root: Node3D, w: float, d: float, strength := 0.45) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, d)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.08, 0.05, 0.03, strength)
	m.albedo_texture = _soft_texture()
	pm.material = m
	mi.mesh = pm
	mi.position.y = 0.004
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## 灯笼的光晕：始终面向镜头的一片柔光（相当于假的泛光）。
static func _glow(root: Node3D, pos: Vector3, radius: float, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(radius * 2, radius * 2)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = color
	m.albedo_texture = _soft_texture()
	qm.material = m
	mi.mesh = qm
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _home_shell(root: Node3D) -> void:
	var fl := MeshInstance3D.new()                                         # 木地板
	var fm := BoxMesh.new()
	fm.size = Vector3(8, 0.2, 8)
	fm.material = _shader_mat(FLOOR_SHADER, FLOOR_WOOD)
	fl.mesh = fm
	fl.position.y = -0.1
	root.add_child(fl)
	_collider(root, Vector3(8, 0.2, 8), Vector3(0, -0.1, 0))
	# 墙的碰撞：三面高墙整面挡；前面一整条也挡（门缺口不能走出去，出门靠传送）
	_collider(root, Vector3(8.3, 3.05, 0.3), Vector3(0, 1.525, -4))
	_collider(root, Vector3(0.3, 3.05, 8.3), Vector3(-4, 1.525, 0))
	_collider(root, Vector3(0.3, 3.05, 8.3), Vector3(4, 1.525, 0))
	_collider(root, Vector3(8.3, 1.5, 0.3), Vector3(0, 0.75, 4))
	_home_back_wall(root)
	_home_side_wall(root, "left")
	_home_side_wall(root, "right")
	_home_front_wall(root)
	for sx in [-1.0, 1.0]:                                                 # 四角的大木柱（前两角也是通高，和概念图一样）
		for sz in [-1.0, 1.0]:
			_part(root, Vector3(0.37, 3.05, 0.37), Vector3(sx * 3.965, 1.525, sz * 3.965), BEAM)


## 后墙：两侧泥墙、正中木格棂窗（窗外是雾景），窗下木护墙板。
static func _home_back_wall(root: Node3D) -> void:
	var wx := HOME_WIN_HALF
	var y0 := HOME_WIN_Y.x
	var y1 := HOME_WIN_Y.y
	var hw := HOME_WALL_H
	_plaster(root, Vector3(3.85 - wx, hw, 0.3), Vector3(-(3.85 + wx) / 2, hw / 2, -4))
	_plaster(root, Vector3(3.85 - wx, hw, 0.3), Vector3((3.85 + wx) / 2, hw / 2, -4))
	_plaster(root, Vector3(wx * 2, hw - y1, 0.3), Vector3(0, (hw + y1) / 2, -4))
	_part(root, Vector3(wx * 2, y0, 0.3), Vector3(0, y0 / 2, -4), WOOD_DARK)          # 窗下墙芯
	_wall_wood(root, "back", -3.85, 3.85, 0, 0.14, 0.03)                               # 踢脚
	_wall_wood(root, "back", -3.85, 3.85, y1, y1 + 0.14, 0.04)                         # 腰梁
	_wall_wood(root, "back", -wx - 0.16, -wx, 0, hw, 0.05)                             # 窗两侧立柱
	_wall_wood(root, "back", wx, wx + 0.16, 0, hw, 0.05)
	for x in [-2.45, 2.45]:                                                            # 上段短柱
		_wall_wood(root, "back", x - 0.04, x + 0.04, y1 + 0.14, hw, 0.03)
	_part(root, Vector3(8.3, 0.25, 0.37), Vector3(0, hw + 0.125, -3.965), BEAM)        # 顶梁
	var tones := [WOOD, WOOD.darkened(0.08), WOOD.lightened(0.06)]
	for i in 10:                                                                       # 窗下护墙板，一块块竖板
		var a := -wx + i * wx / 5.0
		_wall_wood(root, "back", a + 0.004, a + wx / 5.0 - 0.004, 0.14, y0 - 0.06, 0.015, tones[i % 3])
	_wall_wood(root, "back", -wx - 0.16, wx + 0.16, y0 - 0.06, y0, 0.07)               # 窗台
	var ym := (y0 + y1) / 2
	_part(root, Vector3(0.06, y1 - y0, 0.32), Vector3(-wx + 0.03, ym, -4), WOOD_DARK)  # 窗框（包住窗洞四边）
	_part(root, Vector3(0.06, y1 - y0, 0.32), Vector3(wx - 0.03, ym, -4), WOOD_DARK)
	_part(root, Vector3(wx * 2, 0.06, 0.32), Vector3(0, y1 - 0.03, -4), WOOD_DARK)
	_part(root, Vector3(wx * 2, 0.06, 0.32), Vector3(0, y0 + 0.03, -4), WOOD_DARK)
	_part(root, Vector3(0.05, y1 - y0, 0.05), Vector3(0, ym, -3.88), WOOD_DARK)        # 中间分隔
	_lattice(root, -wx + 0.06, -0.025, y0 + 0.06, y1 - 0.06, -3.9)
	_lattice(root, 0.025, wx - 0.06, y0 + 0.06, y1 - 0.06, -3.9)
	var view := MeshInstance3D.new()                                                   # 窗外雾景
	var qm := QuadMesh.new()
	qm.size = Vector2(wx * 2, y1 - y0)
	qm.material = _shader_mat(WINDOW_VIEW_SHADER)
	view.mesh = qm
	view.position = Vector3(0, ym, -4.12)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(view)


## 一扇窗的木格棂：内框、四边连到外框的短档、四角小方格（概念图格棂的简化）。
static func _lattice(root: Node3D, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	var c := Vector2((x0 + x1) / 2, (y0 + y1) / 2)
	var o := Vector2((x1 - x0) / 2, (y1 - y0) / 2)     # 外框半宽、半高
	var i := o * Vector2(0.52, 0.58)                   # 内框
	for s in [-1.0, 1.0]:
		_lbar(root, c + Vector2(-i.x, s * i.y), c + Vector2(i.x, s * i.y), z)      # 内框上下边
		_lbar(root, c + Vector2(s * i.x, -i.y), c + Vector2(s * i.x, i.y), z)      # 内框左右边
		_lbar(root, c + Vector2(s * i.x, 0), c + Vector2(s * o.x, 0), z)           # 连到外框的短档
		_lbar(root, c + Vector2(0, s * i.y), c + Vector2(0, s * o.y), z)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var q := c + Vector2(sx * (i.x + o.x) / 2, sy * (i.y + o.y) / 2)
			var r := Vector2(minf(o.x - i.x, o.y - i.y) * 0.32, minf(o.x - i.x, o.y - i.y) * 0.32)
			for t in [-1.0, 1.0]:
				_lbar(root, q + Vector2(-r.x, t * r.y), q + Vector2(r.x, t * r.y), z)
				_lbar(root, q + Vector2(t * r.x, -r.y), q + Vector2(t * r.x, r.y), z)


static func _lbar(root: Node3D, a: Vector2, b: Vector2, z: float) -> void:
	var size := Vector3(absf(b.x - a.x) + 0.024, absf(b.y - a.y) + 0.024, 0.03)
	_part(root, size, Vector3((a.x + b.x) / 2, (a.y + b.y) / 2, z), WOOD_DARK)


## 侧墙（通高到前角）：泥墙 + 踢脚、腰梁、中间立柱、上段短柱、顶梁。side：left / right。
static func _home_side_wall(root: Node3D, side: String) -> void:
	var sx := -1.0 if side == "left" else 1.0
	var hw := HOME_WALL_H
	var y1 := HOME_WIN_Y.y
	_plaster(root, Vector3(0.3, hw, 7.7), Vector3(sx * 4, hw / 2, 0))
	_wall_wood(root, side, -3.85, 3.85, 0, 0.14, 0.03)
	_wall_wood(root, side, -3.85, 3.85, y1, y1 + 0.14, 0.04)
	_wall_wood(root, side, -0.48, -0.32, 0, hw, 0.05)
	for z in [-2.2, 1.7]:
		_wall_wood(root, side, z - 0.04, z + 0.04, y1 + 0.14, hw, 0.03)
	_part(root, Vector3(0.37, 0.25, 8.3), Vector3(sx * 3.965, hw + 0.125, 0), BEAM)


## 前矮墙：两段灰白泥墙，中间是门缺口（地上一道门槛，两边木柱收口）。
static func _home_front_wall(root: Node3D) -> void:
	var fh := HOME_FRONT_H
	var g := HOME_DOOR_HALF
	var a := g + 0.16
	var b := 3.78
	var span := b - a
	for s in [-1.0, 1.0]:
		var mid: float = s * (a + b) / 2
		_plaster(root, Vector3(span, fh - 0.12, 0.3), Vector3(mid, 0.12 + (fh - 0.12) / 2, 4), PLASTER_LOW)
		_part(root, Vector3(span, 0.12, 0.34), Vector3(mid, 0.06, 4), BEAM)                      # 墙脚木条
		_part(root, Vector3(span, 0.03, 0.32), Vector3(mid, fh + 0.015, 4), PLASTER_LOW.lightened(0.04))  # 墙顶
		_part(root, Vector3(0.16, fh + 0.1, 0.36), Vector3(s * (g + 0.08), (fh + 0.1) / 2, 4), BEAM)        # 门边木柱
	_part(root, Vector3(g * 2, 0.035, 0.32), Vector3(0, 0.0175, 4), WOOD)                         # 门槛


## 床前地毯：米色地心、青色宽边、细边线和四角小花纹，前后两头有流苏。center：地毯中心（地面）。
static func _rug(root: Node3D, center: Vector3) -> void:
	var w := 1.15
	var d := 1.5
	var c := center
	_part(root, Vector3(w, 0.01, d), c + Vector3(0, 0.005, 0), TEAL)                           # 青色宽边
	_part(root, Vector3(w - 0.22, 0.013, d - 0.22), c + Vector3(0, 0.0065, 0), CREAM)          # 米色地心
	var lw := 0.018
	var ix := (w - 0.22) / 2 - 0.06
	var iz := (d - 0.22) / 2 - 0.06
	for s in [-1.0, 1.0]:                                                                       # 地心里的细边线
		_part(root, Vector3(ix * 2 + lw, 0.015, lw), c + Vector3(0, 0.0075, s * iz), TEAL)
		_part(root, Vector3(lw, 0.015, iz * 2 + lw), c + Vector3(s * ix, 0.0075, 0), TEAL)
	for sx in [-1.0, 1.0]:                                                                      # 四角小花纹
		for sz in [-1.0, 1.0]:
			var k: Vector3 = c + Vector3(sx * (ix - 0.07), 0.0078, sz * (iz - 0.07))
			_part(root, Vector3(0.07, 0.0156, lw), k, TEAL)
			_part(root, Vector3(lw, 0.0156, 0.07), k, TEAL)
	for sz in [-1.0, 1.0]:                                                                      # 流苏
		for j in 15:
			var x := -w / 2 + 0.05 + j * (w - 0.1) / 14.0
			_part(root, Vector3(0.03, 0.006, 0.07), c + Vector3(x, 0.003, sz * (d / 2 + 0.03)), CREAM.darkened(0.08))


## 家具落位：地面中心坐标、朝向（度）。尺寸、面高、灯罩高度和 GLB 登记在 data/props.json，
## 规范见 docs/production/HOME_SCENE_SPEC.md。靠墙的家具离墙内表面 0.06 米（让开踢脚），在墙角的离两面墙 0.08 米（墙角柱凸出 0.07）。
static func _home_furniture(root: Node3D) -> void:
	_prop(root, "home_bed", Vector3(-3.216, 0, -2.92), 0)                   # 左后角，床头靠后墙、左侧贴左墙
	_prop(root, "home_nightstand", Vector3(-2.339, 0, -3.543), 0)           # 床右边，靠后墙
	_prop(root, "home_alarm_clock", Vector3(-2.339, PropData.top("home_nightstand"), -3.58), 15, false)
	_prop(root, "home_floor_lantern", Vector3(1.3, 0, -3.55), 0)            # 窗右边
	_prop(root, "home_desk", Vector3(2.85, 0, -3.44), 0)                    # 后墙右段
	# 台灯放在桌面右前方：书桌模型自带的卷轴、砚台、毛笔占了桌面左边和右后方
	var lamp_pos := Vector3(3.35, PropData.top("home_desk"), -3.34)
	_prop(root, "home_desk_lamp", lamp_pos, 0, false)
	_prop(root, "home_stool", Vector3(2.6, 0, -2.78), 0)                    # 书桌前
	_prop(root, "home_clothes_rack", Vector3(-3.565, 0, -1.2), 90)          # 左墙，床尾旁，横杆顺着墙
	_prop(root, "home_cabinet", Vector3(-3.572, 0, 3.402), 90)                # 左前角，柜门朝屋里
	_prop(root, "home_tea_table", Vector3(2.45, 0, 1.15), 0)                # 右中偏前，避开前矮墙遮挡
	# 灯：两盏灯笼的暖光（光源在灯罩中心）、窗口一点冷光，再加一盏很弱的顶光，中间留白处不至于太黑
	var ls := PropData.shade("home_floor_lantern")
	var lantern := Vector3(1.3, (ls.x + ls.y) / 2, -3.55)
	var ds := PropData.shade("home_desk_lamp")
	var lamp := lamp_pos + Vector3(0, (ds.x + ds.y) / 2, 0)
	_light(root, lantern, Color(1.0, 0.72, 0.42), 5.0, 1.5)
	_glow(root, lantern, (ls.y - ls.x) * 0.75, Color(1.0, 0.7, 0.4, 0.35))
	_light(root, lamp, Color(1.0, 0.75, 0.45), 3.0, 0.9)
	_glow(root, lamp, (ds.y - ds.x) * 1.0, Color(1.0, 0.72, 0.42, 0.3))
	_light(root, Vector3(0, 1.6, -3.3), Color(0.55, 0.75, 0.95), 3.5, 0.6)
	_light(root, Vector3(0, 2.7, 0.5), Color(1.0, 0.86, 0.68), 9.0, 0.6)


## 一件家具：在 pos 放一个以 id 命名的节点（朝向 yaw 度），里面是登记的 GLB 或占位几何体。
## on_floor：放在地上的家具挡人、有假阴影；放在别的家具上的小东西（闹钟、台灯）都不需要。
## node_name：同一件 GLB 摆好几处时（宫灯、香炉）给每处起名，例如 yanluo_lantern_1；不给就用 id。
static func _prop(root: Node3D, id: String, pos: Vector3, yaw: float, on_floor := true, node_name := "") -> Node3D:
	var holder := Node3D.new()
	holder.name = node_name if node_name != "" else id
	holder.position = pos
	holder.rotation_degrees.y = yaw
	root.add_child(holder)
	var size := PropData.size(id)
	var model := PropData.instantiate(id)
	if model:
		holder.add_child(model)
		var sh := PropData.shade(id)
		if sh != Vector2.ZERO:
			_shade_glow(model, pos.y + sh.x, pos.y + sh.y)
	else:
		_prop_placeholder(holder, id, size)
	if on_floor:
		_collider(holder, size, Vector3(0, size.y / 2, 0))
		_blob_shadow(holder, size.x + 0.3, size.z + 0.3)
	return holder


## 灯罩发光：GLB 灯笼只有一张贴图，灯在灯罩里面照不亮灯罩外表面。在模型上叠一层加亮，
## 只加在灯罩高度范围（世界坐标 y0～y1）里、贴图颜色浅的地方（纸），木框、木杆基本不亮。
## xz_rect：再限定一块世界坐标水平范围（x0, z0, x1, z1），给案桌上自带的小案灯用，桌上的文书、卷轴不跟着亮。
const SHADE_GLOW_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0, 0.76, 0.48);
uniform float energy = 0.85;
uniform float y0 = 0.0;
uniform float y1 = 1.0;
uniform vec4 xz_rect = vec4(-100000.0, -100000.0, 100000.0, 100000.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	float band = smoothstep(y0, y0 + 0.02, wp.y) * (1.0 - smoothstep(y1 - 0.02, y1, wp.y));
	band *= step(xz_rect.x, wp.x) * step(wp.x, xz_rect.z) * step(xz_rect.y, wp.z) * step(wp.z, xz_rect.w);
	float paper = smoothstep(0.35, 0.75, dot(c, vec3(0.3, 0.59, 0.11)));
	ALBEDO = c * tint * energy * band * paper;
}
"""


static func _shade_glow(model: Node3D, y0: float, y1: float, xz := Rect2()) -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var src := (mi as MeshInstance3D).get_active_material(0) as BaseMaterial3D
		if src == null or src.albedo_texture == null:
			continue
		var m := _shader_mat(SHADE_GLOW_SHADER)
		m.set_shader_parameter("albedo_tex", src.albedo_texture)
		m.set_shader_parameter("y0", y0)
		m.set_shader_parameter("y1", y1)
		if xz.has_area():
			m.set_shader_parameter("xz_rect", Vector4(xz.position.x, xz.position.y, xz.end.x, xz.end.y))
		(mi as MeshInstance3D).material_overlay = m


static func _prop_placeholder(r: Node3D, id: String, s: Vector3) -> void:
	match id:
		"home_bed": _ph_bed(r, s)
		"home_nightstand": _ph_nightstand(r, s)
		"home_alarm_clock": _ph_clock(r, s)
		"home_desk": _ph_desk(r, s)
		"home_desk_lamp": _ph_desk_lamp(r, s)
		"home_stool": _ph_stool(r, s)
		"home_floor_lantern": _ph_floor_lantern(r, s)
		"home_cabinet": _ph_cabinet(r, s)
		"home_clothes_rack": _ph_clothes_rack(r, s)
		"home_tea_table": _ph_tea_table(r, s)
		"yanluo_throne": _ph_throne(r, s)
		"yanluo_screen": _ph_screen(r, s)
		"yanluo_judge_desk": _ph_judge_desk(r, s)
		"yanluo_lantern": _ph_palace_lantern(r, s)
		"yanluo_incense": _ph_censer(r, s)
		_: _part(r, s, Vector3(0, s.y / 2, 0), WOOD)


## 传送点的标记：门缺口里铺一块同款古风门垫（横版地毯），替代突兀的亮蓝方块（main.gd 创建，标题画面隐藏）。
## style（可选）：{w, d, border, center, fringe}，不给就是主角居所的青边米色门垫；阎罗殿传 HALL_DOOR_MAT。
static func door_marker(root: Node3D, pos: Vector3, style := {}) -> MeshInstance3D:
	var w: float = style.get("w", 1.26)
	var d: float = style.get("d", 0.82)
	var border: Color = style.get("border", TEAL)
	var center: Color = style.get("center", CREAM)
	var fringe: Color = style.get("fringe", CREAM.darkened(0.08))
	var mi := MeshInstance3D.new()
	var base := BoxMesh.new()
	base.size = Vector3(w, 0.01, d)
	base.material = _mat(border)
	mi.mesh = base
	mi.position = pos + Vector3(0, 0.006, 0.16)
	root.add_child(mi)
	_part(mi, Vector3(w - 0.18, 0.013, d - 0.18), Vector3(0, 0.0015, 0), center)                # 地心
	var lw := 0.016
	var ix := (w - 0.18) / 2 - 0.05
	var iz := (d - 0.18) / 2 - 0.05
	for s in [-1.0, 1.0]:                                                                       # 细边线
		_part(mi, Vector3(ix * 2 + lw, 0.015, lw), Vector3(0, 0.0025, s * iz), border)
		_part(mi, Vector3(lw, 0.015, iz * 2 + lw), Vector3(s * ix, 0.0025, 0), border)
	for sx in [-1.0, 1.0]:                                                                      # 四角小花纹
		for sz in [-1.0, 1.0]:
			var k := Vector3(sx * (ix - 0.055), 0.0028, sz * (iz - 0.055))
			_part(mi, Vector3(0.06, 0.0156, lw), k, border)
			_part(mi, Vector3(lw, 0.0156, 0.06), k, border)
	for sx in [-1.0, 1.0]:                                                                      # 左右两头流苏
		var nf := maxi(5, int(round(d / 0.09)))
		for j in nf:
			var z := -d / 2 + 0.05 + j * (d - 0.1) / float(nf - 1)
			_part(mi, Vector3(0.06, 0.006, 0.026), Vector3(sx * (w / 2 + 0.025), -0.002, z), fringe)
	return mi


# ---- 家具占位几何体：原点在底面中心，正面朝 +Z，按登记尺寸 s = (宽, 高, 深) 搭 ----

## 床：四角立柱，床头、床尾两块带竖档的围板（床头高），木床架，米色褥子、青色被子（上端翻出一截被里）、枕头。
static func _ph_bed(r: Node3D, s: Vector3) -> void:
	var w := s.x
	var d := s.z
	var hh := s.y
	var fh := s.y * 0.7
	var zh := -d / 2 + 0.045
	var zf := d / 2 - 0.045
	for sx in [-1.0, 1.0]:
		var x: float = sx * (w / 2 - 0.045)
		_part(r, Vector3(0.09, hh, 0.09), Vector3(x, hh / 2, zh), WOOD_DARK)
		_part(r, Vector3(0.09, fh, 0.09), Vector3(x, fh / 2, zf), WOOD_DARK)
		_part(r, Vector3(0.06, 0.13, d - 0.18), Vector3(sx * (w / 2 - 0.04), 0.25, 0), WOOD)        # 两侧床框
	_part(r, Vector3(w - 0.12, 0.06, d - 0.12), Vector3(0, 0.28, 0), WOOD_DARK)                   # 床板
	_part(r, Vector3(w - 0.14, 0.12, d - 0.2), Vector3(0, 0.37, 0), CREAM)                        # 褥子
	var bl := d * 0.6
	_part(r, Vector3(w - 0.1, 0.05, bl), Vector3(0, 0.45, d / 2 - 0.1 - bl / 2), TEAL)            # 被子
	_part(r, Vector3(w - 0.09, 0.06, 0.16), Vector3(0, 0.455, d / 2 - 0.16 - bl), CREAM.lightened(0.04))  # 翻出的被里
	_part(r, Vector3(w * 0.56, 0.1, 0.3), Vector3(0, 0.48, -d / 2 + 0.3), TEAL.lightened(0.15))   # 枕头
	_part(r, Vector3(w * 0.2, 0.104, 0.304), Vector3(0, 0.48, -d / 2 + 0.3), CREAM)
	_bed_board(r, w, zh, 0.3, hh)
	_bed_board(r, w, zf, 0.3, fh)


## 床头 / 床尾围板：上横梁（两头略出头）、上下横档、中间一块木板、两边各两根竖档。
static func _bed_board(r: Node3D, w: float, z: float, y0: float, y1: float) -> void:
	var iw := w - 0.09
	_part(r, Vector3(w + 0.06, 0.06, 0.08), Vector3(0, y1 - 0.03, z), WOOD)
	_part(r, Vector3(iw, 0.05, 0.05), Vector3(0, y0, z), WOOD)
	_part(r, Vector3(iw, 0.04, 0.04), Vector3(0, y1 - 0.12, z), WOOD)
	var mh := y1 - 0.12 - y0
	_part(r, Vector3(w * 0.28, mh, 0.03), Vector3(0, y0 + mh / 2, z), WOOD_LIGHT)
	for sx in [-1.0, 1.0]:
		for k in 2:
			var x: float = sx * (w * 0.14 + (iw / 2 - w * 0.14) * (k + 1) / 3.0)
			_part(r, Vector3(0.03, mh, 0.03), Vector3(x, y0 + mh / 2, z), WOOD)


## 床头柜：柜面、四条腿、一个抽屉（铜钮）、下面一层隔板。
static func _ph_nightstand(r: Node3D, s: Vector3) -> void:
	var w := s.x
	var d := s.z
	var h := s.y
	_part(r, Vector3(w, 0.04, d), Vector3(0, h - 0.02, 0), WOOD)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_part(r, Vector3(0.045, h - 0.04, 0.045), Vector3(sx * (w / 2 - 0.045), (h - 0.04) / 2, sz * (d / 2 - 0.045)), WOOD_DARK)
	_part(r, Vector3(w - 0.1, 0.12, d - 0.1), Vector3(0, h - 0.1, 0), WOOD)
	_part(r, Vector3(w - 0.16, 0.085, 0.012), Vector3(0, h - 0.1, d / 2 - 0.044), WOOD_LIGHT)
	_part(r, Vector3(0.03, 0.03, 0.03), Vector3(0, h - 0.1, d / 2 - 0.03), BRASS)
	_part(r, Vector3(w - 0.1, 0.025, d - 0.1), Vector3(0, 0.12, 0), WOOD)


## 旧式双铃闹钟：圆钟身（钟面朝 +Z）、白钟面和指针、顶上两个铃、提手、小脚。
static func _ph_clock(r: Node3D, s: Vector3) -> void:
	var k := s.y / 0.2
	var ink := Color(0.15, 0.12, 0.1)
	var body := _cyl(r, 0.065 * k, 0.05 * k, Vector3(0, 0.09 * k, 0), BRASS, false)
	body.rotation.x = PI / 2
	var face := _cyl(r, 0.055 * k, 0.004, Vector3(0, 0.09 * k, 0.026 * k), Color(0.95, 0.92, 0.84), false)
	face.rotation.x = PI / 2
	_part(r, Vector3(0.006, 0.04, 0.003) * k, Vector3(0, 0.105 * k, 0.03 * k), ink)               # 指针
	_part(r, Vector3(0.03, 0.005, 0.003) * k, Vector3(0.012 * k, 0.09 * k, 0.03 * k), ink)
	_part(r, Vector3(0.05, 0.012, 0.012) * k, Vector3(0, 0.19 * k, -0.005 * k), BRASS)            # 提手
	for sx in [-1.0, 1.0]:
		var bell := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.028 * k
		sm.height = 0.056 * k
		sm.material = _mat(BRASS.lightened(0.1))
		bell.mesh = sm
		bell.position = Vector3(sx * 0.045 * k, 0.155 * k, -0.005 * k)
		r.add_child(bell)
		_part(r, Vector3(0.012, 0.03, 0.012) * k, Vector3(sx * 0.04 * k, 0.012 * k, 0.012 * k), BRASS)  # 脚


## 书桌（含卷宗）：桌面、两个抽屉、四条腿和侧面横档；桌上两卷卷轴、一份摊开的卷宗、笔架上一支毛笔、砚台。
static func _ph_desk(r: Node3D, s: Vector3) -> void:
	var w := s.x
	var d := s.z
	var t := PropData.top("home_desk")
	_part(r, Vector3(w, 0.05, d), Vector3(0, t - 0.025, 0), WOOD)
	_part(r, Vector3(w - 0.12, 0.09, d - 0.1), Vector3(0, t - 0.095, 0), WOOD_DARK)
	for sx in [-1.0, 1.0]:
		_part(r, Vector3(0.38, 0.065, 0.012), Vector3(sx * 0.36, t - 0.095, d / 2 - 0.044), WOOD_LIGHT)   # 抽屉面
		_part(r, Vector3(0.05, 0.022, 0.02), Vector3(sx * 0.36, t - 0.095, d / 2 - 0.032), BRASS)
		for sz in [-1.0, 1.0]:
			_part(r, Vector3(0.06, t - 0.05, 0.06), Vector3(sx * (w / 2 - 0.07), (t - 0.05) / 2, sz * (d / 2 - 0.06)), WOOD_DARK)
		_part(r, Vector3(0.04, 0.04, d - 0.18), Vector3(sx * (w / 2 - 0.07), 0.12, 0), WOOD_DARK)        # 侧面横档
	var red := Color(0.62, 0.2, 0.15)
	for k in 2:                                                                                       # 两卷卷轴（红绳）
		var p := Vector3(-0.5 + k * 0.04, t + 0.035, -0.12 + k * 0.075)
		for part in [_cyl(r, 0.035, 0.3, p, CREAM, false), _cyl(r, 0.037, 0.016, p, red, false)]:
			part.rotation = Vector3(0, 0.35, PI / 2)
	_part(r, Vector3(0.34, 0.004, 0.22), Vector3(-0.05, t + 0.002, 0.04), CREAM.lightened(0.06))      # 摊开的卷宗
	for sx in [-1.0, 1.0]:
		var roller := _cyl(r, 0.014, 0.24, Vector3(-0.05 + sx * 0.18, t + 0.014, 0.04), WOOD_DARK, false)
		roller.rotation.x = PI / 2
	for j in 6:                                                                                        # 竖排字行
		_part(r, Vector3(0.008, 0.002, 0.16), Vector3(-0.17 + j * 0.045, t + 0.005, 0.04), Color(0.25, 0.22, 0.2))
	_cyl(r, 0.035, 0.03, Vector3(0.28, t + 0.015, -0.14), Color(0.2, 0.2, 0.22), false)                # 笔架
	_cyl(r, 0.007, 0.2, Vector3(0.28, t + 0.13, -0.14), WOOD_DARK, false)                             # 毛笔
	var tip := _cyl(r, 0.012, 0.045, Vector3(0.28, t + 0.2525, -0.14), Color(0.08, 0.08, 0.08), false)
	(tip.mesh as CylinderMesh).top_radius = 0.0
	_part(r, Vector3(0.11, 0.02, 0.07), Vector3(0.38, t + 0.01, -0.16), Color(0.2, 0.2, 0.22))         # 砚台（让开右前方的台灯）


## 台灯：小木座、短柱、圆筒纸灯罩（自发光）、上下木圈。
static func _ph_desk_lamp(r: Node3D, s: Vector3) -> void:
	var k := s.y / 0.36
	_cyl(r, 0.07 * k, 0.03 * k, Vector3(0, 0.015 * k, 0), WOOD_DARK, false)
	_cyl(r, 0.014 * k, 0.1 * k, Vector3(0, 0.08 * k, 0), WOOD_DARK, false)
	var sh := PropData.shade("home_desk_lamp")
	if sh == Vector2.ZERO:
		sh = Vector2(0.135, 0.325) * k
	_cyl(r, 0.075 * k, sh.y - sh.x, Vector3(0, (sh.x + sh.y) / 2, 0), LANTERN_PAPER, false, true)
	for y in [sh.x, sh.y]:
		_cyl(r, 0.08 * k, 0.014 * k, Vector3(0, y, 0), WOOD_DARK, false)
	_cyl(r, 0.02 * k, 0.025 * k, Vector3(0, 0.345 * k, 0), WOOD_DARK, false)


## 圆凳：圆凳面、凳面下一圈、四条腿、四道横档。
static func _ph_stool(r: Node3D, s: Vector3) -> void:
	var rad := s.x / 2
	var h := s.y
	_cyl(r, rad, 0.05, Vector3(0, h - 0.025, 0), WOOD, false)
	_cyl(r, rad * 0.9, 0.04, Vector3(0, h - 0.07, 0), WOOD_DARK, false)
	var q := rad * 0.45
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_part(r, Vector3(0.04, h - 0.05, 0.04), Vector3(sx * q, (h - 0.05) / 2, sz * q), WOOD_DARK)
		_part(r, Vector3(q * 2, 0.025, 0.025), Vector3(0, 0.14, sx * q), WOOD_DARK)
		_part(r, Vector3(0.025, 0.025, q * 2), Vector3(sx * q, 0.17, 0), WOOD_DARK)


## 落地灯笼：十字木脚座、立柱、八角纸灯笼（自发光）带上下木圈和竖骨。
static func _ph_floor_lantern(r: Node3D, s: Vector3) -> void:
	var k := s.y / 1.45
	_part(r, Vector3(s.x, 0.05, 0.07), Vector3(0, 0.025, 0), WOOD_DARK)
	_part(r, Vector3(0.07, 0.05, s.z), Vector3(0, 0.025, 0), WOOD_DARK)
	_part(r, Vector3(0.11, 0.12, 0.11), Vector3(0, 0.11, 0), WOOD_DARK)
	var sh := PropData.shade("home_floor_lantern")                 # 灯罩高度和登记一致，灯光才对得上
	if sh == Vector2.ZERO:
		sh = Vector2(1.05, 1.41) * k
	var cy := (sh.x + sh.y) / 2
	var hh := (sh.y - sh.x) / 2
	_part(r, Vector3(0.045, sh.x - 0.17, 0.045), Vector3(0, (0.17 + sh.x) / 2, 0), WOOD)
	var shade := _cyl(r, 0.15, hh * 2, Vector3(0, cy, 0), LANTERN_PAPER, false, true)
	(shade.mesh as CylinderMesh).radial_segments = 8
	for y in [sh.x, sh.y - 0.02]:
		var ring := _cyl(r, 0.165, 0.035, Vector3(0, y, 0), WOOD_DARK, false)
		(ring.mesh as CylinderMesh).radial_segments = 8
	for i in 8:
		var a := TAU * i / 8.0
		_part(r, Vector3(0.016, hh * 2, 0.016), Vector3(cos(a) * 0.152, cy, sin(a) * 0.152), WOOD_DARK)


## 矮柜：底座、柜身、柜面、两扇柜门（门芯板、铜钮）。
static func _ph_cabinet(r: Node3D, s: Vector3) -> void:
	var w := s.x
	var d := s.z
	var h := s.y
	var cy := 0.06 + (h - 0.1) / 2
	_part(r, Vector3(w - 0.04, 0.06, d - 0.04), Vector3(0, 0.03, 0), WOOD_DARK)
	_part(r, Vector3(w - 0.04, h - 0.1, d - 0.04), Vector3(0, cy, 0), WOOD)
	_part(r, Vector3(w, 0.04, d), Vector3(0, h - 0.02, 0), WOOD_DARK)
	var front := d / 2 - 0.02
	for sx in [-1.0, 1.0]:
		var x: float = sx * (w / 4 - 0.01)
		_part(r, Vector3(w / 2 - 0.06, h - 0.2, 0.015), Vector3(x, cy, front + 0.007), WOOD_LIGHT)
		_part(r, Vector3(w / 2 - 0.16, h - 0.32, 0.008), Vector3(x, cy, front + 0.018), WOOD)
		_part(r, Vector3(0.022, 0.05, 0.022), Vector3(sx * 0.035, cy, front + 0.022), BRASS)


## 衣架（含衣服）：两根立柱立在木墩上，顶杆两头上翘，中间、下面各一道横档；顶杆上搭一件青色外衣（红边）。
static func _ph_clothes_rack(r: Node3D, s: Vector3) -> void:
	var w := s.x
	var h := s.y
	var px := w / 2 - 0.14
	for sx in [-1.0, 1.0]:
		_part(r, Vector3(0.08, 0.07, s.z), Vector3(sx * px, 0.035, 0), WOOD_DARK)               # 木墩
		_part(r, Vector3(0.05, h - 0.1, 0.05), Vector3(sx * px, 0.03 + (h - 0.1) / 2, 0), WOOD)
		_part(r, Vector3(0.05, 0.07, 0.05), Vector3(sx * (w / 2 - 0.025), h - 0.035, 0), WOOD)   # 顶杆两头上翘
	_part(r, Vector3(w, 0.05, 0.05), Vector3(0, h - 0.085, 0), WOOD)
	_part(r, Vector3(px * 2, 0.035, 0.035), Vector3(0, 0.62, 0), WOOD)
	_part(r, Vector3(px * 2, 0.035, 0.035), Vector3(0, 0.2, 0), WOOD)
	var trim := Color(0.7, 0.3, 0.24)
	var top := h - 0.055
	_part(r, Vector3(0.36, 0.66, 0.11), Vector3(0.1, top - 0.33, 0), TEAL.darkened(0.08))         # 搭着的外衣
	_part(r, Vector3(0.362, 0.05, 0.114), Vector3(0.1, top - 0.635, 0), trim)                     # 下摆红边
	_part(r, Vector3(0.04, 0.66, 0.114), Vector3(0.26, top - 0.33, 0), trim)                      # 衣襟红边


## 矮茶几（含茶具、两个蒲团）：中间一张矮茶几，桌上一把粗陶茶壶和三只茶杯，左右各一个青布圆蒲团。长边是宽（X）。
static func _ph_tea_table(r: Node3D, s: Vector3) -> void:
	var t := PropData.top("home_tea_table")
	var tw := s.x * 0.47
	var td := s.z * 0.85
	var clay := Color(0.45, 0.3, 0.22)
	_part(r, Vector3(tw, 0.04, td), Vector3(0, t - 0.02, 0), WOOD)
	_part(r, Vector3(tw - 0.08, 0.05, td - 0.08), Vector3(0, t - 0.065, 0), WOOD_DARK)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_part(r, Vector3(0.05, t - 0.04, 0.05), Vector3(sx * (tw / 2 - 0.05), (t - 0.04) / 2, sz * (td / 2 - 0.05)), WOOD_DARK)
		var cushion := _cyl(r, minf(s.z * 0.3, (s.x - tw) / 4 - 0.01), t * 0.6, Vector3(sx * (tw / 2 + (s.x - tw) / 4), t * 0.3, 0), TEAL, false)
		(cushion.mesh as CylinderMesh).radial_segments = 12
	var pot := MeshInstance3D.new()                                                             # 茶壶
	var sm := SphereMesh.new()
	sm.radius = 0.07
	sm.height = 0.12
	sm.material = _mat(clay)
	pot.mesh = sm
	pot.position = Vector3(0.03, t + 0.06, 0)
	r.add_child(pot)
	_cyl(r, 0.02, 0.03, Vector3(0.03, t + 0.13, 0), clay.darkened(0.1), false)                # 壶盖钮
	var spout := _cyl(r, 0.012, 0.08, Vector3(0.11, t + 0.07, 0), clay, false)
	spout.rotation.z = -0.9
	for i in 3:                                                                                  # 茶杯
		_cyl(r, 0.025, 0.035, Vector3(-0.12 + i * 0.06, t + 0.0175, 0.1 - (i % 2) * 0.04), clay.lightened(0.15), false)


# ---- 阎罗殿：建筑壳体（青石地砖、青灰石砖墙、贴墙红木柱梁、前矮墙门缺口、高台石阶护栏、牌匾、红毯）+ 陈设落位 ----
# 坐标：殿宽 14 米（墙内表面 x = ±6.85）、殿深 32 米（墙内表面 z = ±15.85），后墙在 -Z，前矮墙（入口）在 +Z。
# 陈设先用占位几何体；作者的 GLB 登记进 data/props.json 后自动换上，位置、尺寸、碰撞盒不变。

const HALL_IN_X := 6.85
const HALL_IN_Z := 15.85
const HALL_WALL_H := 6.0
const HALL_FRONT_H := 0.6        # 前矮墙高
const HALL_DOOR_HALF := 1.5      # 门缺口半宽（3 米，比 2.4 米宽的红毯宽一些）
const HALL_CARPET_HALF := 1.2
const HALL_CARPET_Z := Vector2(-9.75, 14.75)   # 红毯从判官案桌前沿铺到门口
const HALL_DAIS_HALF := 5.0      # 高台半宽
const HALL_DAIS_FRONT := -12.6   # 高台前沿（后沿贴后墙）
const HALL_DAIS_H := 0.9         # 高台面高；三级石阶，每级高 0.3、踏面深 0.4
const HALL_STEP_HALF := 1.6
const HALL_PILLAR_X := 6.5       # 红柱中心离中线 6.5 米：半径 0.35，正好贴着侧墙内表面
const HALL_PILLAR_Z := [15.5, 9.3, 3.1, -3.1, -9.3, -15.5]
const HALL_BEAMS_Y := [Vector2(3.75, 4.05), Vector2(5.55, 5.95)]   # 两道贴墙横梁的上下沿
const HALL_STONE := Color(0.22, 0.26, 0.28)       # 青灰石砖墙
const HALL_FLOOR := Color(0.27, 0.31, 0.33)       # 青石板地砖
const HALL_STONE_LIGHT := Color(0.36, 0.4, 0.42)  # 石阶、墙帽、柱础
const HALL_RED := Color(0.4, 0.08, 0.06)          # 深暗红大木柱、横梁、护栏
const VERMILION := Color(0.55, 0.11, 0.07)        # 朱漆（宫灯）
const CARPET_RED := Color(0.38, 0.06, 0.05)       # 暗朱红地毯
const DARK_GOLD := Color(0.6, 0.46, 0.2)          # 暗金（地毯边、牌匾字、宝座屏风描金）
const BLACK_LACQUER := Color(0.06, 0.055, 0.065)  # 玄黑漆（宝座、屏风、牌匾底）
const BRONZE := Color(0.32, 0.3, 0.2)             # 青铜（香炉）
const INCENSE_SMOKE_WHITE := Color(0.92, 0.93, 0.96) # 香炉袅袅白烟
const HALL_DOOR_MAT := {"w": 2.0, "d": 0.9, "border": DARK_GOLD, "center": Color(0.09, 0.15, 0.16), "fringe": Color(0.48, 0.37, 0.16)}
const HALL_PLAQUE_TEX := "res://art/chapter_01/environments/yanluo_hall/textures/CH01_ENV_YANLUO_HALL_PLAQUE_v01.png"

## 青石板地砖：约 1 米见方的石板，隔行错开半块；每块深浅、冷暖略有不同，带石面斑驳和细砂纹，砖缝发暗，缝边一点点磨亮。
const STONE_FLOOR_SHADER := """
shader_type spatial;
uniform vec3 base : source_color = vec3(0.27, 0.31, 0.33);
uniform float tile = 1.0;
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float row = floor(wp.z / tile);
	float u = wp.x / tile + mod(row, 2.0) * 0.5;
	float v = wp.z / tile;
	vec2 cell = vec2(floor(u), row);
	float h = hash(cell);
	vec3 c = base * (0.8 + 0.32 * h);
	c = mix(c, c * vec3(0.93, 1.02, 1.08), hash(cell + 7.31));
	c *= 0.86 + 0.2 * vnoise(wp.xz * 1.1 + h * 13.0) + 0.07 * vnoise(wp.xz * 11.0);
	float du = min(fract(u), 1.0 - fract(u));
	float dv = min(fract(v), 1.0 - fract(v));
	float au = max(0.018, fwidth(u) * 1.5);
	float av = max(0.018, fwidth(v) * 1.5);
	float seam = smoothstep(0.0, au, du) * smoothstep(0.0, av, dv);
	float wear = 1.0 - smoothstep(au, au * 3.5, du) * smoothstep(av, av * 3.5, dv);
	ALBEDO = c * mix(0.32, 1.0, seam) * (1.0 + 0.1 * wear * seam);
	ROUGHNESS = 0.72;
	SPECULAR = 0.4;
}
"""

## 青灰石砖墙：0.9 × 0.45 米的大块条石，上下错缝；按墙面朝向取世界坐标，墙顶面也能用。
const STONE_WALL_SHADER := """
shader_type spatial;
uniform vec3 base : source_color = vec3(0.22, 0.26, 0.28);
varying vec3 wp;
varying vec3 wn;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 p = abs(wn.x) > 0.5 ? wp.zy : (abs(wn.z) > 0.5 ? wp.xy : wp.xz);
	float row = floor(p.y / 0.45);
	float u = p.x / 0.9 + mod(row, 2.0) * 0.5;
	float v = p.y / 0.45;
	vec2 cell = vec2(floor(u), row);
	float h = hash(cell);
	vec3 c = base * (0.78 + 0.34 * h);
	c = mix(c, c * vec3(0.95, 1.02, 1.07), hash(cell + 3.7));
	c *= 0.85 + 0.2 * vnoise(p * 2.3 + h * 9.0) + 0.06 * vnoise(p * 14.0);
	float du = min(fract(u), 1.0 - fract(u));
	float dv = min(fract(v), 1.0 - fract(v));
	float seam = smoothstep(0.0, max(0.02, fwidth(u) * 1.5), du) * smoothstep(0.0, max(0.04, fwidth(v) * 1.5), dv);
	ALBEDO = c * mix(0.4, 1.0, seam);
	ROUGHNESS = 0.9;
}
"""

## 香炉上方的袅袅白烟：一片绕竖轴面向镜头的竖片，烟丝往上飘、越往上越散越淡；叠加混合，很淡。
const SMOKE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 tint : source_color = vec3(0.92, 0.93, 0.96);
uniform float strength = 0.26;
uniform float seed = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) { s += a * vnoise(p); p *= 2.07; a *= 0.5; }
	return s;
}
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}
void fragment() {
	float h = 1.0 - UV.y;
	float x = UV.x - 0.5;
	float sway = (fbm(vec2(h * 1.6 - TIME * 0.18, seed)) - 0.5) * 0.5 * h;
	float width = mix(0.04, 0.3, h);
	float column = exp(-pow((x - sway) / width, 2.0) * 1.6);
	float wisps = smoothstep(0.32, 0.78, fbm(vec2(x * 4.0 + seed, h * 3.0 - TIME * 0.32)));
	float fade = smoothstep(0.0, 0.1, h) * (1.0 - smoothstep(0.55, 1.0, h));
	ALBEDO = tint * column * wisps * fade * strength;
}
"""


## 青灰石砖面（不挡人；碰撞盒另外按整面加）。
static func _stone(root: Node3D, size: Vector3, pos: Vector3, color := HALL_STONE) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = _shader_mat(STONE_WALL_SHADER, color)
	mi.mesh = bm
	mi.position = pos
	root.add_child(mi)


static func _hall_shell(root: Node3D) -> void:
	var fl := MeshInstance3D.new()                                            # 青石板地面（门外多铺一截门槛石）
	var fm := BoxMesh.new()
	fm.size = Vector3(14.0, 0.2, 32.0)
	fm.material = _shader_mat(STONE_FLOOR_SHADER, HALL_FLOOR)
	fl.mesh = fm
	fl.position.y = -0.1
	root.add_child(fl)
	_collider(root, Vector3(14.0, 0.2, 33.8), Vector3(0, -0.1, 0.9))
	var h := HALL_WALL_H
	_stone(root, Vector3(14.3, h, 0.3), Vector3(0, h / 2, -16))               # 后墙
	_stone(root, Vector3(0.3, h, 32.3), Vector3(-7, h / 2, 0))                # 左右墙
	_stone(root, Vector3(0.3, h, 32.3), Vector3(7, h / 2, 0))
	for c in [[Vector3(14.6, 0.14, 0.5), Vector3(0, h + 0.07, -16)], [Vector3(0.5, 0.14, 32.6), Vector3(-7, h + 0.07, 0)], [Vector3(0.5, 0.14, 32.6), Vector3(7, h + 0.07, 0)]]:
		_stone(root, c[0], c[1], HALL_STONE_LIGHT)                            # 墙帽
	_collider(root, Vector3(14.3, h, 0.3), Vector3(0, h / 2, -16))
	_collider(root, Vector3(0.3, h, 32.3), Vector3(-7, h / 2, 0))
	_collider(root, Vector3(0.3, h, 32.3), Vector3(7, h / 2, 0))
	_collider(root, Vector3(14.3, 1.5, 0.3), Vector3(0, 0.75, 16))           # 前面整条都挡（门缺口出不去，出门靠传送）
	var fh := HALL_FRONT_H
	var a := HALL_DOOR_HALF + 0.25
	for s in [-1.0, 1.0]:                                                     # 前矮墙两段、门缺口两边的石墩
		_stone(root, Vector3(7.0 - a, fh, 0.3), Vector3(s * (a + 7.0) / 2, fh / 2, 16))
		_stone(root, Vector3(7.2 - a, 0.1, 0.42), Vector3(s * (a + 7.1) / 2, fh + 0.05, 16), HALL_STONE_LIGHT)
		_stone(root, Vector3(0.5, fh + 0.3, 0.5), Vector3(s * (HALL_DOOR_HALF + 0.25), (fh + 0.3) / 2, 16), HALL_STONE_LIGHT)
	_stone(root, Vector3(HALL_DOOR_HALF * 2, 0.04, 1.1), Vector3(0, -0.015, 16.4), HALL_STONE_LIGHT)   # 门槛石，和地面平
	_hall_pillars_beams(root)
	_hall_dais(root)
	_hall_carpet(root)
	_hall_plaque(root)


## 红木大柱都贴墙：两侧墙每边 6 根（含四角），后墙在屏风两边再各 1 根；两道贴墙横梁连起来，梁上每根柱子处一块描金板。
static func _hall_pillars_beams(root: Node3D) -> void:
	var spots: Array = []
	for z in HALL_PILLAR_Z:
		spots.append(Vector2(-HALL_PILLAR_X, z))
		spots.append(Vector2(HALL_PILLAR_X, z))
	spots.append(Vector2(-2.8, -15.5))
	spots.append(Vector2(2.8, -15.5))
	for p in spots:
		var base := _cyl(root, 0.46, 0.28, Vector3(p.x, 0.14, p.y), HALL_STONE_LIGHT, false)      # 石柱础
		(base.mesh as CylinderMesh).top_radius = 0.4
		_cyl(root, 0.35, HALL_WALL_H - 0.28, Vector3(p.x, 0.28 + (HALL_WALL_H - 0.28) / 2, p.y), HALL_RED, false)
		for y in [0.42, 3.55]:
			_cyl(root, 0.365, 0.07, Vector3(p.x, y, p.y), DARK_GOLD, false)                       # 描金箍
	for p in spots:                                                                               # 每根柱子一个碰撞盒
		_collider(root, Vector3(0.8, HALL_WALL_H, 0.8), Vector3(p.x, HALL_WALL_H / 2, p.y))
	for by in HALL_BEAMS_Y:
		var bh: float = by.y - by.x
		var cy: float = (by.x + by.y) / 2
		for s in [-1.0, 1.0]:
			_part(root, Vector3(0.34, bh, HALL_IN_Z * 2), Vector3(s * (HALL_IN_X - 0.17), cy, 0), HALL_RED)
		_part(root, Vector3(HALL_IN_X * 2, bh, 0.34), Vector3(0, cy, -(HALL_IN_Z - 0.17)), HALL_RED)
		for p in spots:                                                                           # 梁上描金板
			if absf(p.x) > 6.0:
				_part(root, Vector3(0.02, bh * 0.6, 0.5), Vector3(signf(p.x) * (HALL_IN_X - 0.352), cy, p.y), DARK_GOLD)
			else:
				_part(root, Vector3(0.5, bh * 0.6, 0.02), Vector3(p.x, cy, -(HALL_IN_Z - 0.352)), DARK_GOLD)


## 深处的青石高台：台面高 0.9，三级石阶（每级高 0.3、踏面深 0.4）居中朝入口；石阶两边沿台口各一段低矮木护栏，转角再往里折一段。
static func _hall_dais(root: Node3D) -> void:
	var hd := HALL_DAIS_H
	var depth := HALL_DAIS_FRONT + HALL_IN_Z
	var cz := HALL_DAIS_FRONT - depth / 2
	var dais_col := Color(0.29, 0.33, 0.35)
	_stone(root, Vector3(HALL_DAIS_HALF * 2, hd, depth), Vector3(0, hd / 2, cz), dais_col)
	_stone(root, Vector3(HALL_DAIS_HALF * 2 + 0.1, 0.08, 0.34), Vector3(0, hd + 0.01, HALL_DAIS_FRONT - 0.12), HALL_STONE_LIGHT)   # 台口压边石
	_collider(root, Vector3(HALL_DAIS_HALF * 2, hd, depth), Vector3(0, hd / 2, cz))
	for i in 2:                                                                               # 两级踏步视觉（第三级就是台面）
		var top := hd - 0.3 * (i + 1)
		var z0 := HALL_DAIS_FRONT + 0.4 * i
		_stone(root, Vector3(HALL_STEP_HALF * 2, top, 0.4), Vector3(0, top / 2, z0 + 0.2), HALL_STONE_LIGHT)
		_stone(root, Vector3(HALL_STEP_HALF * 2 + 0.02, 0.03, 0.06), Vector3(0, top - 0.005, z0 + 0.37), HALL_STONE_LIGHT.lightened(0.12))   # 踏步前沿
	# 石阶物理碰撞改为 40.6° 平滑隐形斜坡（< CharacterBody3D 默认 45° 上限），玩家可直接沿台阶走上高台
	var ramp_run := 1.05
	var ramp_len := sqrt(ramp_run * ramp_run + hd * hd)
	var ramp_angle := atan2(hd, ramp_run)
	var ramp_body := StaticBody3D.new()
	var ramp_col := CollisionShape3D.new()
	var ramp_box := BoxShape3D.new()
	ramp_box.size = Vector3(HALL_STEP_HALF * 2, 0.16, ramp_len)
	ramp_col.shape = ramp_box
	ramp_body.add_child(ramp_col)
	var normal := Vector3(0, cos(ramp_angle), sin(ramp_angle))
	ramp_body.position = Vector3(0, hd / 2.0, HALL_DAIS_FRONT + ramp_run / 2.0) - normal * 0.08
	ramp_body.rotation.x = ramp_angle
	root.add_child(ramp_body)
	for s in [-1.0, 1.0]:
		var z := HALL_DAIS_FRONT - 0.1
		var side_len := z - (-HALL_IN_Z)
		_railing(root, Vector3(s * (HALL_STEP_HALF + 0.1), hd, z), Vector3(s * (HALL_DAIS_HALF - 0.12), hd, z))
		_railing(root, Vector3(s * (HALL_DAIS_HALF - 0.12), hd, z), Vector3(s * (HALL_DAIS_HALF - 0.12), hd, -HALL_IN_Z))
		var rw := (HALL_DAIS_HALF - 0.12) - (HALL_STEP_HALF + 0.1)
		_collider(root, Vector3(rw, 0.6, 0.16), Vector3(s * (HALL_STEP_HALF + 0.1 + rw / 2.0), hd + 0.3, z))
		_collider(root, Vector3(0.16, 0.6, side_len), Vector3(s * (HALL_DAIS_HALF - 0.12), hd + 0.3, z - side_len / 2.0))


## 一段低矮木护栏（高 0.5）：两头和中间立柱、上下两道扶手、柱头描金。a、b：护栏两端在地面（台面）上的点。
static func _railing(root: Node3D, a: Vector3, b: Vector3) -> void:
	var length := a.distance_to(b)
	var n := maxi(2, int(ceil(length / 0.75)) + 1)
	var along_x := absf(b.x - a.x) > absf(b.z - a.z)
	for i in n:
		var p := a.lerp(b, i / float(n - 1))
		_part(root, Vector3(0.09, 0.52, 0.09), p + Vector3(0, 0.26, 0), HALL_RED)
		_part(root, Vector3(0.11, 0.05, 0.11), p + Vector3(0, 0.545, 0), DARK_GOLD)
	var mid := (a + b) / 2
	for y in [0.46, 0.2]:
		var size := Vector3(length, 0.05, 0.05) if along_x else Vector3(0.05, 0.05, length)
		_part(root, size, mid + Vector3(0, y, 0), HALL_RED.lightened(0.06))


## 中央红毯：暗朱红，两侧各一道暗金宽边和一道细金线，两头也收金边；从判官案桌前沿笔直铺到门口。
static func _hall_carpet(root: Node3D) -> void:
	var z0 := HALL_CARPET_Z.x
	var z1 := HALL_CARPET_Z.y
	var cz := (z0 + z1) / 2
	var length := z1 - z0
	var w := HALL_CARPET_HALF * 2
	_part(root, Vector3(w, 0.012, length), Vector3(0, 0.006, cz), CARPET_RED)
	for s in [-1.0, 1.0]:
		_part(root, Vector3(0.07, 0.014, length - 0.2), Vector3(s * (HALL_CARPET_HALF - 0.12), 0.007, cz), DARK_GOLD)
		_part(root, Vector3(0.025, 0.014, length - 0.5), Vector3(s * (HALL_CARPET_HALF - 0.27), 0.007, cz), DARK_GOLD.darkened(0.15))
		_part(root, Vector3(w - 0.2, 0.014, 0.07), Vector3(0, 0.007, cz + s * (length / 2 - 0.12)), DARK_GOLD)


## 后墙正上方的牌匾：黑底金框，正楷金字「阎罗殿」，斜挂在额枋横梁正前，俯视机位下完整可见不切字。
static func _hall_plaque(root: Node3D) -> void:
	var holder := Node3D.new()
	holder.position = Vector3(0, 3.92, -HALL_IN_Z + 0.38)
	holder.rotation_degrees.x = 12.0
	root.add_child(holder)
	var size := Vector2(2.85, 0.88)
	_part(holder, Vector3(size.x, size.y, 0.12), Vector3.ZERO, BLACK_LACQUER)
	var fw := 0.08
	for s in [-1.0, 1.0]:                                                                       # 金框
		_part(holder, Vector3(size.x + 0.02, fw, 0.15), Vector3(0, s * (size.y / 2 - fw / 2 + 0.01), 0), DARK_GOLD)
		_part(holder, Vector3(fw, size.y + 0.02, 0.15), Vector3(s * (size.x / 2 - fw / 2 + 0.01), 0, 0), DARK_GOLD)
	var face := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(size.x - fw * 2, size.y - fw * 2)
	var m := StandardMaterial3D.new()
	m.roughness = 0.45
	if ResourceLoader.exists(HALL_PLAQUE_TEX):
		m.albedo_texture = load(HALL_PLAQUE_TEX)
		m.emission_enabled = true                                                               # 金字在暗处也看得清
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = 0.32
	else:
		m.albedo_color = BLACK_LACQUER
	qm.material = m
	face.mesh = qm
	face.position = Vector3(0, 0, 0.065)
	holder.add_child(face)
	if not ResourceLoader.exists(HALL_PLAQUE_TEX):                                              # 贴图缺失时退回普通字体
		var l := Label3D.new()
		l.text = "阎罗殿"
		l.font_size = 160
		l.pixel_size = 0.004
		l.modulate = DARK_GOLD.lightened(0.2)
		l.position = face.position + Vector3(0, 0, 0.01)
		holder.add_child(l)


## 陈设落位；返回阎罗王坐在宝座上时的站位（宝座位置 + 登记的 sit 偏移）。尺寸和 GLB 登记在 data/props.json。
static func _hall_furniture(root: Node3D) -> Vector3:
	var throne := Vector3(0, HALL_DAIS_H, -14.4)
	_prop(root, "yanluo_throne", throne, 0)                                    # 高台正中；靠背离屏风约 0.25 米
	_hall_footstool(root, throne + Vector3(0, 0, 0.56))                        # 宝座前玄黑鎏金御用脚踏，承托阎罗王双靴稳稳着实
	_prop(root, "yanluo_screen", Vector3(0, HALL_DAIS_H, -15.4), 0)           # 宝座背后；屏风脚离后墙约 3 厘米
	var desk := Vector3(0, 0, -10.2)
	var desk_yaw := 180.0
	var desk_node := _prop(root, "yanluo_judge_desk", desk, desk_yaw)          # 红毯尽头正中，调头面向判官办公方向
	# 案桌自带的小案灯：暖光放在登记的 lamp_box 中心，灯罩发光只加在这个范围里
	var lb := PropData.box("yanluo_judge_desk", "lamp_box", AABB(Vector3(0.58, 0.99, -0.31), Vector3(0.24, 0.18, 0.23)))
	var lamp := desk + Basis(Vector3.UP, deg_to_rad(desk_yaw)) * lb.get_center()
	var desk_model := desk_node.get_node_or_null("Model") as Node3D
	if desk_model:
		_shade_glow(desk_model, desk.y + lb.position.y, desk.y + lb.end.y, _world_rect(desk, desk_yaw, lb))
	var n := 0
	for z in [12.4, 0.0, -12.4]:                                              # 宫灯：两侧墙边各 3 盏，在两根红柱中间
		for s in [-1.0, 1.0]:
			n += 1
			var lp := Vector3(s * 5.95, 0, z)
			_prop(root, "yanluo_lantern", lp, -90.0 * s, true, "yanluo_lantern_%d" % n)
			var sh := PropData.shade("yanluo_lantern")
			var lc := lp + Vector3(0, (sh.x + sh.y) / 2, 0)
			_light(root, lc, Color(1.0, 0.62, 0.32), 7.5, 1.6)
			_glow(root, lc, (sh.y - sh.x) * 0.8, Color(1.0, 0.55, 0.3, 0.32))
	_light(root, lamp, Color(1.0, 0.7, 0.4), 4.5, 1.3)                        # 案桌右端的暖光
	_glow(root, lamp, 0.22, Color(1.0, 0.7, 0.4, 0.3))
	for i in 2:                                                                # 香炉：高台前左右各一，上方袅袅白烟
		var s := -1.0 if i == 0 else 1.0
		var cp := Vector3(s * 3.0, 0, -11.55)
		_prop(root, "yanluo_incense", cp, 0, true, "yanluo_incense_%d" % (i + 1))
		var top := cp + PropData.point("yanluo_incense", "smoke", Vector3(0, PropData.size("yanluo_incense").y, 0))
		_smoke(root, top, float(i) * 5.3)
		_glow(root, top + Vector3(0, 0.15, 0), 0.30, Color(0.95, 0.94, 0.92, 0.08))
		_light(root, top + Vector3(0, 0.3, 0), Color(0.96, 0.93, 0.88), 2.2, 0.22)
	var sn := 0
	for z in [14.2, 9.6, 5.0, 0.4, -4.2, -8.8]:                               # 青石小鬼雕像：6 对共 12 尊等距对称列队，面朝中央红毯
		for s in [-1.0, 1.0]:
			sn += 1
			_prop(root, "yanluo_imp_statue", Vector3(s * 3.3, 0, z), -90.0 * s, true, "yanluo_imp_statue_%d" % sn)
	_light(root, Vector3(0, 3.2, -12.8), Color(1.0, 0.78, 0.55), 7.0, 0.55)  # 宝座一带很弱的补光，阎罗王不至于黑成一团
	return throne + PropData.point("yanluo_throne", "sit", Vector3(0, 0.28, 0.16))


## 宝座前的玄黑鎏金御用脚踏（两阶式低凳，总高 0.425 米与阎罗王坐姿鞋底精准对齐，黑漆描金配暗红锦面）。
static func _hall_footstool(root: Node3D, pos: Vector3) -> void:
	var r := Node3D.new()
	r.name = "yanluo_footstool"
	r.position = pos
	root.add_child(r)
	var w := 1.04
	var d := 0.42
	var h := 0.425
	# 底层宽台基 + 四短足
	_part(r, Vector3(w + 0.10, 0.08, d + 0.08), Vector3(0, 0.04, 0), BLACK_LACQUER)
	_part(r, Vector3(w + 0.12, 0.025, d + 0.10), Vector3(0, 0.085, 0), DARK_GOLD)
	# 中段黑漆方座 + 四周描金边线
	_part(r, Vector3(w - 0.04, h - 0.14, d - 0.04), Vector3(0, 0.08 + (h - 0.14) / 2.0, 0), BLACK_LACQUER)
	_part(r, Vector3(w + 0.02, 0.03, d + 0.02), Vector3(0, h - 0.055, 0), DARK_GOLD)
	# 顶面黑漆沿 + 暗红锦垫（与宝座坐垫同色呼应，顶面正好落在 y = 0.425）
	_part(r, Vector3(w, 0.04, d), Vector3(0, h - 0.02, 0), BLACK_LACQUER)
	_part(r, Vector3(w - 0.14, 0.02, d - 0.10), Vector3(0, h - 0.005, 0), Color(0.36, 0.08, 0.07))
	_collider(root, Vector3(w + 0.06, h, d + 0.06), pos + Vector3(0, h / 2.0, 0))


## 家具自身坐标里的一块范围（box），按落位点 pos、朝向 yaw（度）换成世界坐标的水平矩形（x, z）。
static func _world_rect(pos: Vector3, yaw: float, box: AABB) -> Rect2:
	var basis := Basis(Vector3.UP, deg_to_rad(yaw))
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for cx in [box.position.x, box.end.x]:
		for cz in [box.position.z, box.end.z]:
			var p: Vector3 = pos + basis * Vector3(cx, 0, cz)
			lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
			hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
	return Rect2(lo, hi - lo)


## 一缕飘烟：底部在 base，往上约 2 米。seed 让两缕烟不同步。
static func _smoke(root: Node3D, base: Vector3, seed: float) -> void:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.9, 2.1)
	var m := _shader_mat(SMOKE_SHADER)
	m.set_shader_parameter("seed", seed)
	m.set_shader_parameter("tint", INCENSE_SMOKE_WHITE)
	qm.material = m
	mi.mesh = qm
	mi.position = base + Vector3(0, 1.02, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## 阎罗王宝座（GLB 缺失时的占位）：玄黑漆描金，按 PROP_YANLUO_THRONE_v01.glb 的实测比例搭（YANLUO_HALL_SPEC.md 第 4 节）：
## 座面高 = 登记的 seat（约 0.36 × 高），座面从靠背前面（-0.36 × 深）一直到前沿（+0.43 × 深），扶手内侧 ±0.274 × 宽、顶高 0.48 × 高。
## 阎罗王坐在座面上、背靠靠背，脚踩在坐垫前半（他的坐姿膝盖抬得高，腿很短）。
static func _ph_throne(r: Node3D, s: Vector3) -> void:
	var seat := float(PropData.spec("yanluo_throne").get("seat", 0.36 * s.y))
	var zb := -0.36 * s.z
	var zf := 0.43 * s.z
	var inner := 0.274 * s.x
	var arm_top := 0.48 * s.y
	var cz := (zb + zf) / 2
	var depth := zf - zb
	for sx in [-1.0, 1.0]:                                                                          # 四条腿
		for z in [zb + 0.08, zf - 0.08]:
			_part(r, Vector3(0.14, 0.14, 0.14), Vector3(sx * (inner + 0.1), 0.07, z), BLACK_LACQUER)
	_part(r, Vector3(inner * 2 + 0.36, seat - 0.2, depth), Vector3(0, 0.14 + (seat - 0.2) / 2, cz), BLACK_LACQUER)   # 座身
	_part(r, Vector3(inner * 2 + 0.38, 0.03, 0.03), Vector3(0, seat - 0.075, zf + 0.005), DARK_GOLD)                 # 座沿描金
	_part(r, Vector3(inner * 2, 0.06, depth - 0.02), Vector3(0, seat - 0.03, cz), Color(0.32, 0.07, 0.06))          # 坐垫（暗红）
	for sx in [-1.0, 1.0]:
		_part(r, Vector3(0.16, arm_top - seat + 0.06, depth), Vector3(sx * (inner + 0.08), (arm_top + seat - 0.06) / 2, cz), BLACK_LACQUER)  # 扶手
		_part(r, Vector3(0.18, 0.03, depth + 0.02), Vector3(sx * (inner + 0.08), arm_top, cz), DARK_GOLD)
	var back_h := s.y * 0.95 - seat
	_part(r, Vector3(inner * 2 + 0.36, back_h, 0.14), Vector3(0, seat + back_h / 2, zb - 0.07), BLACK_LACQUER)   # 靠背板
	_part(r, Vector3(0.5, 0.5, 0.02), Vector3(0, seat + back_h * 0.55, zb + 0.005), DARK_GOLD.darkened(0.25))   # 靠背中间的描金团纹（简化）
	var medal := _cyl(r, 0.16, 0.025, Vector3(0, seat + back_h * 0.55, zb + 0.02), DARK_GOLD, false)
	medal.rotation.x = PI / 2
	_part(r, Vector3(s.x, 0.12, 0.2), Vector3(0, s.y - 0.06, zb - 0.07), BLACK_LACQUER)                       # 搭脑（两头出挑）
	_part(r, Vector3(s.x + 0.02, 0.03, 0.22), Vector3(0, s.y - 0.11, zb - 0.07), DARK_GOLD)


## 玄黑鎏金大屏风：五扇，中间一扇最高，两边依次矮一些；每扇黑漆板配金框，板心一朵简化的描金云纹；底下一道底座。
static func _ph_screen(r: Node3D, s: Vector3) -> void:
	var ws := s.x / 4.2
	var widths := [0.8 * ws, 0.8 * ws, 1.0 * ws, 0.8 * ws, 0.8 * ws]
	var heights := [s.y * 0.8, s.y * 0.9, s.y, s.y * 0.9, s.y * 0.8]
	var total := 0.0
	for w in widths:
		total += w
	var x := -total / 2
	_part(r, Vector3(total, 0.12, s.z), Vector3(0, 0.06, 0), BLACK_LACQUER)                         # 底座
	for i in 5:
		var w: float = widths[i]
		var h: float = heights[i] - 0.12
		var cx: float = x + w / 2
		var cy: float = 0.12 + h / 2
		_part(r, Vector3(w - 0.03, h, 0.08), Vector3(cx, cy, 0), BLACK_LACQUER)
		for sy in [-1.0, 1.0]:                                                                          # 金框
			_part(r, Vector3(w - 0.03, 0.05, 0.1), Vector3(cx, cy + sy * (h / 2 - 0.025), 0), DARK_GOLD)
		for sx in [-1.0, 1.0]:
			_part(r, Vector3(0.05, h, 0.1), Vector3(cx + sx * (w / 2 - 0.04), cy, 0), DARK_GOLD)
		for k in 3:                                                                                     # 云纹：三团叠在一起的扁圆
			var cloud := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.11 + 0.03 * (k % 2)
			sm.height = sm.radius * 1.2
			sm.material = _mat(DARK_GOLD.darkened(0.1))
			cloud.mesh = sm
			cloud.scale = Vector3(1.0, 0.7, 0.18)
			cloud.position = Vector3(cx - 0.12 + k * 0.12, cy + h * 0.18 - (k % 2) * 0.05, 0.045)
			r.add_child(cloud)
		x += w


## 判官大案桌（GLB 缺失时的占位）：长条翘头案，深红木，桌面高 = 登记的 top；桌上左边一摞卷宗、一个笔筒，中间摊开一卷文书、一方印，
## 右端一盏小案灯，灯罩在登记的 lamp_box 里（暖光由 _hall_furniture 放在 lamp_box 中心）。
static func _ph_judge_desk(r: Node3D, s: Vector3) -> void:
	var w := s.x
	var d := s.z
	var t := PropData.top("yanluo_judge_desk")
	_part(r, Vector3(w, 0.07, d), Vector3(0, t - 0.035, 0), HALL_RED.darkened(0.1))
	for sx in [-1.0, 1.0]:
		_part(r, Vector3(0.1, 0.09, d - 0.02), Vector3(sx * (w / 2 - 0.05), t + 0.03, 0), HALL_RED.darkened(0.1))   # 翘头
		_part(r, Vector3(0.1, t - 0.07, 0.1), Vector3(sx * (w / 2 - 0.2), (t - 0.07) / 2, d / 2 - 0.1), HALL_RED.darkened(0.25))
		_part(r, Vector3(0.1, t - 0.07, 0.1), Vector3(sx * (w / 2 - 0.2), (t - 0.07) / 2, -d / 2 + 0.1), HALL_RED.darkened(0.25))
		_part(r, Vector3(0.08, 0.06, d - 0.25), Vector3(sx * (w / 2 - 0.2), 0.12, 0), HALL_RED.darkened(0.25))
	_part(r, Vector3(w - 0.5, 0.14, 0.04), Vector3(0, t - 0.14, d / 2 - 0.08), HALL_RED.darkened(0.2))         # 牙板
	_part(r, Vector3(w - 0.9, 0.03, 0.045), Vector3(0, t - 0.14, d / 2 - 0.075), DARK_GOLD.darkened(0.2))
	var paper := Color(0.86, 0.82, 0.7)
	for k in 3:                                                                                   # 一摞卷宗
		_part(r, Vector3(0.34, 0.06, 0.26), Vector3(-0.85 + k * 0.01, t + 0.03 + k * 0.06, -0.1), Color(0.2, 0.22, 0.3).lightened(k * 0.08))
	_cyl(r, 0.06, 0.16, Vector3(-0.42, t + 0.08, -0.22), HALL_RED.darkened(0.3), false)          # 笔筒
	for k in 3:
		_cyl(r, 0.008, 0.2, Vector3(-0.44 + k * 0.02, t + 0.2, -0.22), Color(0.15, 0.12, 0.1), false)
	_part(r, Vector3(0.5, 0.004, 0.3), Vector3(0.05, t + 0.002, 0.05), paper)                   # 摊开的文书
	for sx in [-1.0, 1.0]:
		var roller := _cyl(r, 0.018, 0.34, Vector3(0.05 + sx * 0.26, t + 0.018, 0.05), HALL_RED.darkened(0.2), false)
		roller.rotation.x = PI / 2
	_part(r, Vector3(0.09, 0.08, 0.09), Vector3(0.48, t + 0.04, -0.12), DARK_GOLD)               # 官印
	var lamp := PropData.box("yanluo_judge_desk", "lamp_box", AABB(Vector3(w / 2 - 0.37, t + 0.1, -0.27), Vector3(0.24, 0.18, 0.23))).get_center()
	_cyl(r, 0.07, 0.03, Vector3(lamp.x, t + 0.015, lamp.z), DARK_GOLD.darkened(0.3), false)      # 小案灯
	_cyl(r, 0.015, 0.12, Vector3(lamp.x, t + 0.09, lamp.z), DARK_GOLD.darkened(0.3), false)
	_cyl(r, 0.07, 0.16, Vector3(lamp.x, lamp.y, lamp.z), Color(1.0, 0.8, 0.55), false, true)
	_cyl(r, 0.075, 0.02, Vector3(lamp.x, lamp.y + 0.09, lamp.z), HALL_RED.darkened(0.2), false)


## 朱漆落地宫灯：十字底座、朱漆立杆，六角灯笼（灯罩高度和登记的 shade 一致，发光），上面一顶小宝盖，下面一束红穗。
static func _ph_palace_lantern(r: Node3D, s: Vector3) -> void:
	var sh := PropData.shade("yanluo_lantern")
	if sh == Vector2.ZERO:
		sh = Vector2(1.45, 2.0)
	_part(r, Vector3(s.x, 0.06, 0.1), Vector3(0, 0.03, 0), VERMILION.darkened(0.2))
	_part(r, Vector3(0.1, 0.06, s.z), Vector3(0, 0.03, 0), VERMILION.darkened(0.2))
	_cyl(r, 0.08, 0.16, Vector3(0, 0.14, 0), VERMILION.darkened(0.1), false)
	_cyl(r, 0.035, sh.x - 0.22, Vector3(0, 0.22 + (sh.x - 0.22) / 2, 0), VERMILION, false)        # 立杆
	var cy := (sh.x + sh.y) / 2
	var hh := sh.y - sh.x
	var paper := _cyl(r, 0.2, hh, Vector3(0, cy, 0), Color(1.0, 0.72, 0.42), false, true)          # 灯罩（纸）
	(paper.mesh as CylinderMesh).radial_segments = 6
	for y in [sh.x + 0.025, sh.y - 0.025]:                                                       # 上下朱漆框
		var ring := _cyl(r, 0.235, 0.05, Vector3(0, y, 0), VERMILION, false)
		(ring.mesh as CylinderMesh).radial_segments = 6
	for i in 6:                                                                                  # 六根竖骨
		var a := TAU * (i + 0.5) / 6.0
		_part(r, Vector3(0.03, hh, 0.03), Vector3(cos(a) * 0.205, cy, sin(a) * 0.205), VERMILION)
	var cap := _cyl(r, 0.27, 0.16, Vector3(0, sh.y + 0.08, 0), VERMILION.darkened(0.15), false)  # 宝盖
	(cap.mesh as CylinderMesh).top_radius = 0.06
	(cap.mesh as CylinderMesh).radial_segments = 6
	_cyl(r, 0.03, 0.12, Vector3(0, sh.y + 0.22, 0), DARK_GOLD, false)
	_cyl(r, 0.035, 0.22, Vector3(0, sh.x - 0.13, 0), Color(0.6, 0.08, 0.06), false)              # 红穗


## 青铜三足大香炉：三条兽足、圆鼓炉身、口沿一圈、两只立耳、带钮的炉盖；香烟从登记的 smoke 点（炉口）飘起。
static func _ph_censer(r: Node3D, s: Vector3) -> void:
	var rad := s.x / 2 - 0.08
	for i in 3:
		var a := TAU * i / 3.0 + PI / 2
		var leg := _cyl(r, 0.05, 0.36, Vector3(cos(a) * rad * 0.62, 0.18, sin(a) * rad * 0.62), BRONZE.darkened(0.15), false)
		(leg.mesh as CylinderMesh).bottom_radius = 0.075
	var belly := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 1.4
	sm.material = _mat(BRONZE)
	belly.mesh = sm
	belly.position = Vector3(0, 0.33 + rad * 0.7, 0)
	r.add_child(belly)
	var rim_y := 0.33 + rad * 1.3
	_cyl(r, rad * 0.92, 0.06, Vector3(0, rim_y, 0), BRONZE.lightened(0.1), false)                 # 口沿
	for sx in [-1.0, 1.0]:                                                                       # 立耳
		_part(r, Vector3(0.05, 0.2, 0.16), Vector3(sx * rad * 0.8, rim_y + 0.12, 0), BRONZE.darkened(0.05))
	var lid := _cyl(r, rad * 0.8, 0.16, Vector3(0, rim_y + 0.1, 0), BRONZE.darkened(0.1), false) # 炉盖
	(lid.mesh as CylinderMesh).top_radius = rad * 0.35
	var knob := MeshInstance3D.new()
	var km := SphereMesh.new()
	km.radius = 0.05
	km.height = 0.1
	km.material = _mat(DARK_GOLD.darkened(0.2))
	knob.mesh = km
	knob.position = Vector3(0, rim_y + 0.21, 0)
	r.add_child(knob)
