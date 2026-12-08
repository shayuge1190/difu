extends Node
## 全局进度与存档（autoload 名称：GameState）。
##
## 保存：周目编号、轮回点余额、已解锁的隐藏内容、已看 CG、章节结局记录、已开放的地点、检查点。
## 花费轮回点时立即写盘，并且同一解锁项不会重复扣点，读档后重新走到同一选项也不会再扣。

signal state_changed

const SAVE_VERSION := 1
const DEFAULT_LOCATIONS := ["home", "yanluo_hall", "naihe_bridge"]

var save_path := "user://save_slot_0.json"
var playthrough := 1
var loop_points := 0
var unlocks := {}          # unlock_id -> 解锁时的周目编号
var seen_cg := {}          # cg_id -> true
var chapter_results := {}  # "周目:章节" -> "normal" / "hidden"
var unlocked_locations := {}
var checkpoint := {}       # {chapter, pc, location, guests, followers, quest}


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--save-path="):
			save_path = arg.substr("--save-path=".length())
	reset_new_game()


func reset_new_game() -> void:
	playthrough = 1
	loop_points = 0
	unlocks = {}
	seen_cg = {}
	chapter_results = {}
	checkpoint = {}
	_reset_locations()
	state_changed.emit()


func _reset_locations() -> void:
	unlocked_locations = {}
	for id in DEFAULT_LOCATIONS:
		unlocked_locations[id] = true


# ---- 地点 ----

func is_location_unlocked(id: String) -> bool:
	return bool(unlocked_locations.get(id, false))


func unlock_location(id: String) -> void:
	unlocked_locations[id] = true
	state_changed.emit()


# ---- 轮回点与隐藏内容 ----

func is_unlocked(unlock_id: String) -> bool:
	if not unlocks.has(unlock_id):
		return false
	if LoopRules.UNLOCK_IS_PERMANENT:
		return true
	return int(unlocks[unlock_id]) == playthrough


func can_unlock(unlock_id: String, cost: int) -> bool:
	return is_unlocked(unlock_id) or loop_points >= cost


## 返回 true 表示可以进入隐藏内容。已解锁的内容不再扣点。
func spend_for_unlock(unlock_id: String, cost: int) -> bool:
	if is_unlocked(unlock_id):
		return true
	if loop_points < cost:
		return false
	loop_points -= cost
	unlocks[unlock_id] = playthrough
	save_game()
	state_changed.emit()
	return true


func complete_playthrough(first_chapter_id: String) -> void:
	playthrough += 1
	if not LoopRules.CARRY_OVER_UNUSED_POINTS:
		loop_points = 0
	loop_points += LoopRules.POINTS_PER_PLAYTHROUGH
	_reset_locations()
	checkpoint = {"chapter": first_chapter_id, "pc": 0}
	save_game()
	state_changed.emit()


## 仅供开发测试使用（标题菜单中的"开发"按钮）。
func dev_add_points(n: int) -> void:
	loop_points += n
	save_game()
	state_changed.emit()


func mark_cg_seen(cg_id: String) -> void:
	seen_cg[cg_id] = true


func record_chapter_result(chapter_id: String, ending: String) -> void:
	chapter_results["%d:%s" % [playthrough, chapter_id]] = ending


func set_checkpoint(data: Dictionary) -> void:
	checkpoint = data.duplicate(true)
	save_game()


# ---- 存档 ----

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"playthrough": playthrough,
		"loop_points": loop_points,
		"unlocks": unlocks,
		"seen_cg": seen_cg,
		"chapter_results": chapter_results,
		"unlocked_locations": unlocked_locations,
		"checkpoint": checkpoint,
	}


func from_dict(d: Dictionary) -> void:
	playthrough = int(d.get("playthrough", 1))
	loop_points = int(d.get("loop_points", 0))
	unlocks = d.get("unlocks", {})
	seen_cg = d.get("seen_cg", {})
	chapter_results = d.get("chapter_results", {})
	unlocked_locations = d.get("unlocked_locations", {})
	if unlocked_locations.is_empty():
		_reset_locations()
	checkpoint = d.get("checkpoint", {})
	state_changed.emit()


func save_game() -> bool:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		push_warning("存档写入失败：%s（%s）" % [save_path, error_string(FileAccess.get_open_error())])
		return false
	f.store_string(JSON.stringify(to_dict(), "\t"))
	return true


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func load_game() -> bool:
	if not has_save():
		return false
	var text := FileAccess.get_file_as_string(save_path)
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("存档损坏：%s" % save_path)
		return false
	from_dict(data)
	return true
