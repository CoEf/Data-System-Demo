extends Node

## NPC 호감도 (오토로드 "Affinity").
## 선물(커서에 아이템을 들고 NPC 에게 F) / 대화 / 퀘스트 완료로 오르고,
## 등급에 따라 상점 할인 등의 혜택이 생긴다.

signal affinity_changed(npc_id: StringName, points: int)

## [필요 점수, 등급 이름] — 인덱스가 등급 레벨.
const LEVELS: Array[Array] = [[0, "낯섦"], [20, "지인"], [50, "친구"], [100, "절친"]]
const DISCOUNTS: Array[float] = [0.0, 0.05, 0.1, 0.2]
const TALK_POINT_INTERVAL_MSEC := 60_000
const QUEST_POINTS := 10

var _points: Dictionary[StringName, int] = {}
var _last_talk_msec: Dictionary[StringName, int] = {}


func points_of(npc_id: StringName) -> int:
	return _points.get(npc_id, 0)


func level_index(points: int) -> int:
	var level := 0
	for i in LEVELS.size():
		if points >= int(LEVELS[i][0]):
			level = i
	return level


func level_name(points: int) -> String:
	return LEVELS[level_index(points)][1]


## NPC 이름 옆에 붙일 하트 표시.
func hearts(points: int) -> String:
	return "♥".repeat(level_index(points))


func discount_of(npc_id: StringName) -> float:
	return DISCOUNTS[level_index(points_of(npc_id))]


func add(npc_id: StringName, amount: int) -> void:
	if npc_id == &"" or amount == 0:
		return
	_points[npc_id] = maxi(0, points_of(npc_id) + amount)
	affinity_changed.emit(npc_id, _points[npc_id])


## 대화 보너스. NPC 마다 일정 시간에 한 번만 오른다.
func add_talk(npc_id: StringName) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_talk_msec.get(npc_id, -TALK_POINT_INTERVAL_MSEC) < TALK_POINT_INTERVAL_MSEC:
		return
	_last_talk_msec[npc_id] = now
	add(npc_id, 1)


## 선물 점수: 가격/10 (최소 1), 선호 아이템이면 3배.
func gift_points(npc: DataEntity, item: DataEntity) -> int:
	if item == null:
		return 1
	var price: Variant = item.get_value("price")
	var base := maxi(1, int(price) / 10) if price is int else 1
	return base * 3 if is_liked(npc, item) else base


func is_liked(npc: DataEntity, item: DataEntity) -> bool:
	if npc == null or item == null:
		return false
	var liked: Variant = npc.get_value("liked_items")
	if not liked is String:
		return false
	for part: String in str(liked).split(",", false):
		if StringName(part.strip_edges()) == item.id:
			return true
	return false


# ---------------------------------------------------------------- 세이브

func to_save_data() -> Dictionary:
	var out: Dictionary = {}
	for npc_id: StringName in _points:
		out[String(npc_id)] = _points[npc_id]
	return out


func load_save_data(data: Dictionary) -> void:
	_points.clear()
	for key: Variant in data:
		_points[StringName(str(key))] = int(data[key])
	affinity_changed.emit(&"", 0)
