class_name ModelData
extends RefCounted
## 3D 角色模型登记表 data/models.json 的读取，以及模型载入、尺寸测量、动画识别。
## 规范见 docs/production/CHARACTER_MODEL_SPEC.md。

const PATH := "res://data/models.json"

static var _data: Dictionary = {}
## 测试用：临时覆盖某个角色的模型登记 {actor_id: {path, height, yaw_offset}}
static var overrides: Dictionary = {}


## 角色的模型登记；没有登记或路径为空时返回 {}（使用占位胶囊体）。
static func spec(actor_id: String) -> Dictionary:
	if overrides.has(actor_id):
		return overrides[actor_id]
	if _data.is_empty():
		var d = StoryData.load_json(PATH)
		if d is Dictionary:
			_data = d
	var s: Dictionary = _data.get("models", {}).get(actor_id, {})
	return s if String(s.get("path", "")) != "" else {}


## 载入模型场景。已被 Godot 导入的 GLB 按 PackedScene 载入；
## 未导入的文件（例如刚放进项目、还没打开过编辑器）在运行时直接读取 glTF。
static func instantiate(path: String) -> Node3D:
	if path == "":
		return null
	var node: Node = null
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is PackedScene:
			node = res.instantiate()
	# 未导入；或仓库里已有 .import 文件、但本机还没生成导入缓存（拉取新模型后没打开过编辑器就运行），
	# 这时 load 会失败，同样改为运行时直接读取 glTF。
	if node == null and FileAccess.file_exists(path):
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(path, st) == OK:
			node = doc.generate_scene(st)
	if node is Node3D:
		return node
	if node:
		node.free()
	push_warning("无法载入模型，改用占位胶囊体：%s" % path)
	return null


## 模型所有网格在 root 父节点坐标系中的包围盒（含 root 自身的变换）。
static func visual_aabb(root: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for gi in root.find_children("*", "GeometryInstance3D", true, false):
		var xf: Transform3D = (gi as Node3D).transform
		var n: Node = gi.get_parent()
		while n != null and n != root:
			if n is Node3D:
				xf = (n as Node3D).transform * xf
			n = n.get_parent()
		xf = root.transform * xf
		var box: AABB = xf * (gi as GeometryInstance3D).get_aabb()
		if first:
			result = box
			first = false
		else:
			result = result.merge(box)
	return result


## 按关键字找动画名（不区分大小写），找不到返回 ""。
static func pick_animation(ap: AnimationPlayer, keys: Array) -> String:
	var names := ap.get_animation_list()
	for k in keys:
		for n in names:
			var s := String(n)
			if s != "RESET" and s.to_lower().contains(k):
				return s
	return ""
