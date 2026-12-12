class_name PropData
extends RefCounted
## 场景家具 3D 模型登记表 data/props.json 的读取，以及模型载入、等比缩放、落地对齐。
## 规范见 docs/production/HOME_SCENE_SPEC.md。载入与包围盒测量沿用 ModelData。

const PATH := "res://data/props.json"

static var _data: Dictionary = {}
## 测试用：临时覆盖某件家具的登记 {prop_id: {path, w, d, h, yaw_offset}}
static var overrides: Dictionary = {}


## 家具的登记（没有登记时返回 {}）。
static func spec(prop_id: String) -> Dictionary:
	if overrides.has(prop_id):
		return overrides[prop_id]
	if _data.is_empty():
		var d = StoryData.load_json(PATH)
		if d is Dictionary:
			_data = d
	return _data.get("props", {}).get(prop_id, {})


## 登记的外形尺寸 Vector3(宽 X, 高 Y, 深 Z)。占位几何体、碰撞盒、模型缩放都按它。
static func size(prop_id: String) -> Vector3:
	var s := spec(prop_id)
	return Vector3(float(s.get("w", 0.5)), float(s.get("h", 0.5)), float(s.get("d", 0.5)))


## 上面放东西的面高（登记的 top；没登记时用外形高）。
static func top(prop_id: String) -> float:
	return float(spec(prop_id).get("top", size(prop_id).y))


## 登记里的三维点（家具自身坐标，正面朝 +Z、原点在底面中心），例如宝座的 sit（阎罗王坐下时的站位）、
## 案桌的 lamp（暖光位置）、香炉的 smoke（香烟起点）。没登记时返回 fallback。
static func point(prop_id: String, key: String, fallback := Vector3.ZERO) -> Vector3:
	var v = spec(prop_id).get(key, [])
	if v is Array and v.size() == 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	return fallback


## 登记里的长方体范围 [x0, y0, z0, x1, y1, z1]（家具自身坐标，同 point），例如案桌自带小案灯的 lamp_box：
## 暖光放在它的中心，灯罩发光只加在它里面。没登记时返回 fallback。
static func box(prop_id: String, key: String, fallback := AABB()) -> AABB:
	var v = spec(prop_id).get(key, [])
	if v is Array and v.size() == 6:
		var a := Vector3(float(v[0]), float(v[1]), float(v[2]))
		var b := Vector3(float(v[3]), float(v[4]), float(v[5]))
		return AABB(a.min(b), (b - a).abs())
	return fallback


## 灯罩的高度范围 Vector2(下, 上)，从家具底面算；没有灯罩返回 Vector2.ZERO。
static func shade(prop_id: String) -> Vector2:
	var s = spec(prop_id).get("shade", [])
	return Vector2(float(s[0]), float(s[1])) if s is Array and s.size() == 2 else Vector2.ZERO


## 载入登记的模型并处理好：转到正面朝 +Z、等比缩放到正好放进登记尺寸、底面中心在原点。
## 路径为空、文件缺失或没有可见网格时返回 null（调用方改用占位几何体）。
static func instantiate(prop_id: String) -> Node3D:
	var path := String(spec(prop_id).get("path", ""))
	if path == "":
		return null
	var model := ModelData.instantiate(path)
	if model == null:
		return null
	var turn := Node3D.new()
	turn.rotation_degrees.y = float(spec(prop_id).get("yaw_offset", 0.0))
	turn.add_child(model)
	var box := ModelData.visual_aabb(turn)
	var target := size(prop_id)
	var s := INF
	for i in 3:
		if box.size[i] > 0.001:
			s = minf(s, target[i] / box.size[i])
	if s == INF:
		push_warning("家具模型没有可见网格，改用占位几何体：%s" % path)
		turn.free()
		return null
	var c := box.get_center()
	var fit := Node3D.new()
	fit.name = "Model"
	fit.scale = Vector3.ONE * s
	fit.position = -Vector3(c.x, box.position.y, c.z) * s
	fit.add_child(turn)
	return fit
