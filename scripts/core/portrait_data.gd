class_name PortraitData
extends RefCounted
## 立绘表 data/portraits.json 的读取与退回规则。
##
## 每个立绘 ID 登记可用表情；表情对应的文件路径为空时显示占位卡。
## 只登记作者验收过的 approved/ 文件。

const PATH := "res://data/portraits.json"
const EXPR_NAMES := {"normal": "普通", "smile": "微笑", "sad": "难过", "angry": "生气", "surprised": "惊讶"}

static var _data: Dictionary = {}
## 测试用：临时覆盖某个立绘的表情文件 {portrait_id: {expr: path}}
static var overrides: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var d = StoryData.load_json(PATH)
		if d is Dictionary:
			_data = d
	return _data


static func canvas() -> Vector2:
	var c: Array = data().get("canvas", [1200, 1800])
	return Vector2(c[0], c[1])


static func display_height() -> float:
	return float(data().get("display_height", 900))


static func has_portrait(pid: String) -> bool:
	return data().get("portraits", {}).has(pid)


static func expressions(pid: String) -> Array:
	return data().get("portraits", {}).get(pid, {}).get("expressions", {}).keys()


## 表情未登记时退回 normal。
static func resolve_expr(pid: String, expr: String) -> String:
	return expr if expressions(pid).has(expr) else "normal"


static func file_for(pid: String, expr: String) -> String:
	if overrides.has(pid) and overrides[pid].has(expr):
		return overrides[pid][expr]
	return String(data().get("portraits", {}).get(pid, {}).get("expressions", {}).get(expr, ""))


## 返回贴图；没有正式文件时返回 null（显示占位卡）。
static func texture(pid: String, expr: String) -> Texture2D:
	var path := file_for(pid, expr)
	if path == "" and expr != "normal":
		path = file_for(pid, "normal")
	if path == "":
		return null
	if ResourceLoader.exists(path):
		return load(path)
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null:
			return ImageTexture.create_from_image(img)
	push_warning("立绘文件不存在：%s" % path)
	return null


static func expr_label(expr: String) -> String:
	return "%s（%s）" % [EXPR_NAMES.get(expr, expr), expr]
