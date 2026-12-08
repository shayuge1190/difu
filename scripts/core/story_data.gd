class_name StoryData
extends RefCounted
## 读取 data/ 下的剧情数据：章节索引、章节脚本、CG 目录、角色表。

const CHAPTER_INDEX := "res://data/chapters/index.json"
const CHAPTER_DIR := "res://data/chapters/"
const CG_DIR := "res://data/cg/"
const CHARACTERS := "res://data/characters.json"

static var _cg_cache: Dictionary = {}
static var _char_cache: Dictionary = {}


static func load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("找不到数据文件：%s" % path)
		return null
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed == null:
		push_error("JSON 解析失败：%s" % path)
	return parsed


static func chapter_index() -> Array:
	var data = load_json(CHAPTER_INDEX)
	return data.get("chapters", []) if data is Dictionary else []


static func chapter_entry(chapter_id: String) -> Dictionary:
	for c in chapter_index():
		if c.get("id") == chapter_id:
			return c
	return {}


static func chapter(chapter_id: String) -> Dictionary:
	var data = load_json(CHAPTER_DIR + chapter_id + ".json")
	return data if data is Dictionary else {}


static func first_playable_chapter() -> String:
	for c in chapter_index():
		if c.get("status") == "playable":
			return c.get("id")
	return ""


static func next_chapter(chapter_id: String) -> Dictionary:
	var list := chapter_index()
	for i in list.size():
		if list[i].get("id") == chapter_id and i + 1 < list.size():
			return list[i + 1]
	return {}


static func all_cg() -> Dictionary:
	if not _cg_cache.is_empty():
		return _cg_cache
	var dir := DirAccess.open(CG_DIR)
	if dir == null:
		return _cg_cache
	for file in dir.get_files():
		if file.ends_with(".json"):
			var data = load_json(CG_DIR + file)
			if data is Dictionary:
				for key in data:
					_cg_cache[key] = data[key]
	return _cg_cache


static func cg(cg_id: String) -> Dictionary:
	return all_cg().get(cg_id, {})


static func characters() -> Dictionary:
	if _char_cache.is_empty():
		var data = load_json(CHARACTERS)
		if data is Dictionary:
			_char_cache = data
	return _char_cache


## 说话人显示名 -> 角色数据（含 3D 占位用的 id）。
static func character_by_name(display_name: String) -> Dictionary:
	return characters().get("by_name", {}).get(display_name, {})


static func character_by_id(actor_id: String) -> Dictionary:
	for name in characters().get("by_name", {}):
		var c: Dictionary = characters()["by_name"][name]
		if c.get("id") == actor_id:
			var copy := c.duplicate()
			copy["name"] = name
			return copy
	return {}
