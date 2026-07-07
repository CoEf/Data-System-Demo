@tool
extends EditorScript

## 던전 데이터 생성 스크립트.
## 스크립트 에디터에서 File > Run (Ctrl+Shift+X) 으로 실행한다.
## 기존 데이터베이스를 불러와 다음을 수행한다 (기존 데이터 유지):
##  1. dungeon 카테고리 + Dungeon 그룹 (슬라임 소굴 / 고블린 주둔지)
##  2. 사이드 퀘스트 "소굴 청소" (clear 목표)
## 사전 조건: create_world_data (적) / create_boss_data (슬라임 킹) 실행 완료.

const DataIO := preload("res://addons/data_system/editor/data_io.gd")


func _run() -> void:
	var db: DataDatabase = DataIO.load_or_create()
	_remove_existing(db)

	# --- dungeon 카테고리 ---
	var dungeon := DataCategory.new()
	dungeon.category_name = "dungeon"
	dungeon.description = """웨이브 전투 던전 정의.
enemies 형식: 적id:수, ... (웨이브마다 wave_growth 비율로 증가)
reward_loot 형식: 아이템id:개수:확률, ..."""
	dungeon.color = Color(0.55, 0.35, 0.8)
	dungeon.properties.append(_make_def("description", DataPropertyDef.PropertyType.TEXT, ""))
	dungeon.properties.append(_make_def("waves", DataPropertyDef.PropertyType.INT, 3))
	dungeon.properties.append(_make_def("enemies", DataPropertyDef.PropertyType.STRING, "slime:3"))
	dungeon.properties.append(_make_def("wave_growth", DataPropertyDef.PropertyType.FLOAT, 0.4))
	dungeon.properties.append(_make_def("boss_id", DataPropertyDef.PropertyType.STRING, ""))
	dungeon.properties.append(_make_def("reward_loot", DataPropertyDef.PropertyType.STRING, ""))
	dungeon.properties.append(_make_def("reward_gold_min", DataPropertyDef.PropertyType.INT, 50))
	dungeon.properties.append(_make_def("reward_gold_max", DataPropertyDef.PropertyType.INT, 100))
	db.categories.append(dungeon)

	# --- Dungeon 그룹/엔티티 ---
	var group := DataGroup.new()
	group.group_name = "Dungeon"
	group.categories.append(dungeon)
	db.root.groups.append(group)

	group.entities.append(_make_entity(&"slime_den", "슬라임 소굴", {
		"description": "슬라임이 들끓는 초급 던전. 3웨이브.",
		"waves": 3,
		"enemies": "slime:4",
		"wave_growth": 0.4,
		"reward_loot": "slime_gel:4:1.0, health_potion:2:0.8, wheat_seed:2:0.5",
		"reward_gold_min": 60,
		"reward_gold_max": 120,
	}))
	group.entities.append(_make_entity(&"goblin_camp", "고블린 주둔지", {
		"description": "고블린 무리와 그 우두머리가 지키는 상급 던전. 3웨이브 + 보스.",
		"waves": 3,
		"enemies": "goblin:2, archer_goblin:1, slime:2",
		"wave_growth": 0.5,
		"boss_id": "slime_king",
		"reward_loot": "iron_ore:4:1.0, mega_potion:2:0.8, rifle:1:0.15",
		"reward_gold_min": 150,
		"reward_gold_max": 260,
	}))

	# --- 사이드 퀘스트 ---
	var side_group := db.get_group("Quest/Side")
	if side_group != null:
		side_group.entities.append(_make_entity(&"quest_den_cleanup", "소굴 청소", {
			"description": "마을 북쪽에 슬라임 소굴이 생겼다. 안으로 들어가 끝까지 정리하자.",
			"objectives": "clear slime_den",
			"reward_gold": 200,
			"reward_items": "health_potion:2",
		}))

	DataIO.save_all(db)
	print("던전 데이터 생성 완료 → res://data/  (에디터 상단 'Data' 탭에서 확인)")


## 재실행해도 중복되지 않도록 이 스크립트가 만드는 데이터를 먼저 제거한다.
func _remove_existing(db: DataDatabase) -> void:
	for i in range(db.root.groups.size() - 1, -1, -1):
		var group := db.root.groups[i]
		if group != null and group.group_name == "Dungeon":
			db.root.groups.remove_at(i)
	var side_group := db.get_group("Quest/Side")
	if side_group != null:
		for i in range(side_group.entities.size() - 1, -1, -1):
			var entity := side_group.entities[i]
			if entity != null and entity.id == &"quest_den_cleanup":
				side_group.entities.remove_at(i)
	for i in range(db.categories.size() - 1, -1, -1):
		var cat := db.categories[i]
		if cat != null and cat.category_name == "dungeon":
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
