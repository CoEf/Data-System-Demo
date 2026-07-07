class_name ItemRequirement
extends RefCounted

## "아이템id:개수, 아이템id:개수" DSL 공용 파서.
## 퀘스트 보상 / 제작 재료 / 건설 비용이 모두 이 형식을 쓴다.

var entity_id: StringName = &""
var count := 1


static func parse_list(text: String) -> Array[ItemRequirement]:
	var result: Array[ItemRequirement] = []
	for part: String in text.split(",", false):
		var fields := part.strip_edges().split(":", false)
		if fields.is_empty() or fields[0].is_empty():
			continue
		var req := ItemRequirement.new()
		req.entity_id = StringName(fields[0])
		req.count = maxi(1, fields[1].to_int()) if fields.size() > 1 else 1
		result.append(req)
	return result


## 플레이어(핫바+인벤토리)가 전부 보유 중인지.
static func has_all(reqs: Array[ItemRequirement]) -> bool:
	for req: ItemRequirement in reqs:
		if Items.count_item(req.entity_id) < req.count:
			return false
	return true


static func consume_all(reqs: Array[ItemRequirement]) -> void:
	for req: ItemRequirement in reqs:
		Items.remove_item(req.entity_id, req.count)


static func give_all(reqs: Array[ItemRequirement]) -> void:
	for req: ItemRequirement in reqs:
		Items.give_item(req.entity_id, req.count)


static func describe(reqs: Array[ItemRequirement]) -> String:
	var parts: PackedStringArray = []
	for req: ItemRequirement in reqs:
		parts.append("%s x%d" % [req.display_name(), req.count])
	return ", ".join(parts)


func display_name() -> String:
	var entity := GameDB.get_entity(entity_id)
	if entity != null and not entity.display_name.is_empty():
		return entity.display_name
	return String(entity_id)
