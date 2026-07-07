class_name QuestObjective
extends RefCounted

## 퀘스트 목표 하나. "quest" 카테고리의 objectives TEXT 를 한 줄씩 파싱한다.
##
## 형식 (한 줄에 하나):
##   kill <대상id> <수>       예) kill dummy 5
##   collect <아이템id> <수>  예) collect health_potion 3  (완료 시 회수됨)
##   talk <npc_id>            예) talk shop_keeper
##   clear <던전id> <수>      예) clear slime_den

enum Type { KILL, COLLECT, TALK, CLEAR }

const TYPE_NAMES: Dictionary[String, Type] = {
	"kill": Type.KILL,
	"collect": Type.COLLECT,
	"talk": Type.TALK,
	"clear": Type.CLEAR,
}
## 엔티티가 아닌 월드 대상(NPC/몬스터)의 표시 이름.
const TARGET_NAMES: Dictionary[StringName, String] = {
	&"dummy": "허수아비",
	&"shop_keeper": "상인",
	&"elder": "촌장",
}

var type: Type
var target: StringName
var required: int = 1


static func parse_list(text: String) -> Array[QuestObjective]:
	var result: Array[QuestObjective] = []
	for line: String in text.split("\n", false):
		var cleaned := line.strip_edges()
		if cleaned.is_empty() or cleaned.begins_with("#"):
			continue
		var parts := cleaned.split(" ", false)
		if parts.size() < 2 or not TYPE_NAMES.has(parts[0]):
			push_warning("QuestObjective: 잘못된 목표 줄: " + cleaned)
			continue
		var objective := QuestObjective.new()
		objective.type = TYPE_NAMES[parts[0]]
		objective.target = StringName(parts[1])
		objective.required = maxi(1, parts[2].to_int()) if parts.size() > 2 else 1
		result.append(objective)
	return result


func describe() -> String:
	match type:
		Type.KILL:
			return "%s 처치" % target_name()
		Type.COLLECT:
			return "%s 수집" % target_name()
		Type.TALK:
			return "%s 와 대화" % target_name()
		Type.CLEAR:
			return "%s 클리어" % target_name()
	return String(target)


func target_name() -> String:
	var entity := GameDB.get_entity(target)
	if entity != null and not entity.display_name.is_empty():
		return entity.display_name
	return TARGET_NAMES.get(target, String(target))
