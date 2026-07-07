@tool
extends EditorScript

## 퀘스트 데이터 생성 스크립트.
## 스크립트 에디터에서 File > Run (Ctrl+Shift+X) 으로 실행한다.
## 기존 데이터베이스를 불러와 퀘스트 부분만 새로 만들므로 아이템 데이터는 유지된다.
## (create_item_data.gd 를 먼저 실행해 두어야 보상 아이템 id 가 유효하다)

const DataIO := preload("res://addons/data_system/editor/data_io.gd")

const OBJECTIVE_HELP := """목표 정의. 한 줄에 하나:
kill <대상id> <수> / collect <아이템id> <수> / talk <npc_id>"""


func _run() -> void:
	var db: DataDatabase = DataIO.load_or_create()
	_remove_existing_quest_data(db)

	# --- 카테고리 ---
	var quest := DataCategory.new()
	quest.category_name = "quest"
	quest.description = "퀘스트 정의. " + OBJECTIVE_HELP
	quest.color = Color(0.9, 0.7, 0.3)
	quest.properties.append(_make_def("description", DataPropertyDef.PropertyType.TEXT, ""))
	quest.properties.append(_make_def("objectives", DataPropertyDef.PropertyType.TEXT, ""))
	quest.properties.append(_make_def("giver", DataPropertyDef.PropertyType.STRING, "elder"))
	quest.properties.append(_make_def("prerequisite", DataPropertyDef.PropertyType.STRING, ""))
	quest.logic_script = load("res://game/data/logic/quest_logic.gd")

	var quest_reward := DataCategory.new()
	quest_reward.category_name = "quest_reward"
	quest_reward.description = "퀘스트 보상. reward_items 형식: id:수, id:수"
	quest_reward.color = Color(0.95, 0.85, 0.4)
	quest_reward.properties.append(_make_def("reward_gold", DataPropertyDef.PropertyType.INT, 0))
	quest_reward.properties.append(_make_def("reward_items", DataPropertyDef.PropertyType.STRING, ""))

	db.categories.append(quest)
	db.categories.append(quest_reward)

	# --- 그룹 ---
	var quest_group := DataGroup.new()
	quest_group.group_name = "Quest"
	quest_group.categories.assign([quest, quest_reward])
	var main := DataGroup.new()
	main.group_name = "Main"
	var side := DataGroup.new()
	side.group_name = "Side"
	quest_group.groups.assign([main, side])
	db.root.groups.append(quest_group)

	# --- 엔티티 (메인 퀘스트 체인) ---
	main.entities.append(_make_entity(&"quest_greet_merchant", "상인과 인사", {
		"description": "촌장이 마을 상인을 소개해 주려 한다. 상인을 찾아가 말을 걸어 보자.",
		"objectives": "talk shop_keeper",
		"reward_gold": 50,
	}))
	main.entities.append(_make_entity(&"quest_dummy_hunt", "허수아비 소탕", {
		"description": "훈련장의 허수아비들이 이상하게 늘어났다. 다섯 번 쓰러뜨려 실력을 증명하자.",
		"objectives": "kill dummy 5",
		"prerequisite": "quest_greet_merchant",
		"reward_gold": 150,
		"reward_items": "health_potion:2",
	}))
	main.entities.append(_make_entity(&"quest_supply_run", "보급품 조달", {
		"description": "마을 창고가 비었다. 빨간 포션 3개를 모아 촌장에게 가져다주자. (납품 시 회수됨)",
		"objectives": "collect health_potion 3",
		"prerequisite": "quest_dummy_hunt",
		"reward_gold": 300,
		"reward_items": "flame_sword:1",
	}))

	# --- 엔티티 (사이드) ---
	side.entities.append(_make_entity(&"quest_gun_collector", "총기 수집가", {
		"description": "촌장은 은근히 총기를 모은다. 권총 한 정을 구해다 주면 사례하겠다고 한다.",
		"objectives": "collect pistol 1",
		"reward_gold": 100,
	}))
	side.entities.append(_make_entity(&"quest_slime_cull", "슬라임 청소", {
		"description": "마을 동쪽에 슬라임이 들끓는다. 세 마리만 정리해 주게.",
		"objectives": "kill slime 3",
		"reward_gold": 120,
		"reward_items": "health_potion:1",
	}))

	DataIO.save_all(db)
	print("퀘스트 데이터 생성 완료 → res://data/  (에디터 상단 'Data' 탭에서 확인)")


## 재실행해도 중복되지 않도록 기존 퀘스트 그룹/카테고리를 먼저 제거한다.
func _remove_existing_quest_data(db: DataDatabase) -> void:
	for i in range(db.root.groups.size() - 1, -1, -1):
		var group := db.root.groups[i]
		if group != null and group.group_name == "Quest":
			db.root.groups.remove_at(i)
	for i in range(db.categories.size() - 1, -1, -1):
		var cat := db.categories[i]
		if cat != null and (cat.category_name == "quest" or cat.category_name == "quest_reward"):
			db.categories.remove_at(i)


func _make_def(prop_name: String, type: DataPropertyDef.PropertyType, default_value: Variant) -> DataPropertyDef:
	var def := DataPropertyDef.new()
	def.property_name = prop_name
	def.type = type
	def.default_value = default_value
	return def


func _make_entity(id: StringName, display_name: String, values: Dictionary) -> DataEntity:
	var entity := DataEntity.new()
	entity.id = id
	entity.display_name = display_name
	for key: String in values:
		entity.values[key] = values[key]
	return entity
