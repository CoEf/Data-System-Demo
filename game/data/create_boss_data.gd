@tool
extends EditorScript

## 보스 데이터 생성 스크립트.
## 스크립트 에디터에서 File > Run (Ctrl+Shift+X) 으로 실행한다.
## 기존 데이터베이스를 불러와 다음을 수행한다 (기존 데이터 유지):
##  1. boss 카테고리 (페이즈/패턴 수치)
##  2. Enemy/Boss 그룹 + 슬라임 킹
##  3. 고유 드롭 "왕의 왕관" (장신구, legendary)
##  4. 메인 퀘스트 "슬라임 킹 토벌"
## 사전 조건: create_world_data / create_quest_data 실행 완료.

const DataIO := preload("res://addons/data_system/editor/data_io.gd")
const ICON_DIR := "res://game/assets/icons/"


func _run() -> void:
	var db: DataDatabase = DataIO.load_or_create()
	var enemy_group := db.get_group("Enemy")
	if enemy_group == null:
		push_warning("Enemy 그룹이 없습니다. create_world_data.gd 를 먼저 실행하세요.")
		return
	_remove_existing(db, enemy_group)

	# --- boss 카테고리 ---
	var boss := DataCategory.new()
	boss.category_name = "boss"
	boss.description = "보스 패턴 수치. enemy/loot 카테고리와 함께 쓴다."
	boss.color = Color(0.7, 0.2, 0.25)
	boss.properties.append(_make_def("phase_threshold", DataPropertyDef.PropertyType.FLOAT, 0.5))
	boss.properties.append(_make_def("pattern_cooldown", DataPropertyDef.PropertyType.FLOAT, 3.5))
	boss.properties.append(_make_def("charge_speed", DataPropertyDef.PropertyType.FLOAT, 520.0))
	boss.properties.append(_make_def("burst_count", DataPropertyDef.PropertyType.INT, 12))
	boss.properties.append(_make_def("burst_damage", DataPropertyDef.PropertyType.FLOAT, 8.0))
	boss.properties.append(_make_def("burst_speed", DataPropertyDef.PropertyType.FLOAT, 380.0))
	boss.properties.append(_make_def("summon_id", DataPropertyDef.PropertyType.STRING, "slime"))
	boss.properties.append(_make_def("summon_count", DataPropertyDef.PropertyType.INT, 2))
	boss.properties.append(_make_def("slam_radius", DataPropertyDef.PropertyType.FLOAT, 140.0))
	boss.properties.append(_make_def("slam_damage", DataPropertyDef.PropertyType.FLOAT, 18.0))
	db.categories.append(boss)

	# --- Boss 그룹 + 슬라임 킹 ---
	var boss_group := DataGroup.new()
	boss_group.group_name = "Boss"
	boss_group.categories.append(boss)
	enemy_group.groups.append(boss_group)

	boss_group.entities.append(_make_entity(&"slime_king", "슬라임 킹", {
		"max_health": 400.0,
		"move_speed": 70.0,
		"damage": 12.0,
		"attack_cooldown": 1.1,
		"aggro_range": 420.0,
		"color": Color(0.3, 0.62, 0.42),
		"loot_table": "kings_crown:1:1.0, mega_potion:2:0.8, slime_gel:3:1.0",
		"gold_min": 150,
		"gold_max": 250,
		"phase_threshold": 0.5,
		"pattern_cooldown": 3.2,
		"charge_speed": 540.0,
		"burst_count": 12,
		"burst_damage": 8.0,
		"burst_speed": 380.0,
		"summon_id": "slime",
		"summon_count": 2,
		"slam_radius": 140.0,
		"slam_damage": 18.0,
	}))

	# --- 고유 드롭: 왕의 왕관 ---
	var accessory_group := db.get_group("Item/Equip/Accessory")
	if accessory_group != null:
		accessory_group.entities.append(_make_entity(&"kings_crown", "왕의 왕관", {
			"description": "슬라임 킹이 쓰던 왕관. 모든 능력이 샘솟는다.",
			"price": 800,
			"rarity": "legendary",
			"icon": _icon("kings_crown"),
			"slot": "accessory",
			"stat_bonus": "strength:2, vitality:2, agility:2",
		}))

	# --- 토벌 퀘스트 ---
	var main_group := db.get_group("Quest/Main")
	if main_group != null:
		main_group.entities.append(_make_entity(&"quest_slime_king", "슬라임 킹 토벌", {
			"description": "마을 동쪽 끝 위험 지대에 거대한 슬라임이 자리를 잡았다. 처치하면 다시 나타나지 않을 것이다.",
			"objectives": "kill slime_king",
			"prerequisite": "quest_supply_run",
			"reward_gold": 500,
			"reward_items": "strength_potion:2",
		}))

	DataIO.save_all(db)
	print("보스 데이터 생성 완료 → res://data/  (에디터 상단 'Data' 탭에서 확인)")


## 재실행해도 중복되지 않도록 이 스크립트가 만드는 데이터를 먼저 제거한다.
func _remove_existing(db: DataDatabase, enemy_group: DataGroup) -> void:
	for i in range(enemy_group.groups.size() - 1, -1, -1):
		var group := enemy_group.groups[i]
		if group != null and group.group_name == "Boss":
			enemy_group.groups.remove_at(i)
	var accessory_group := db.get_group("Item/Equip/Accessory")
	if accessory_group != null:
		_remove_entities(accessory_group, [&"kings_crown"])
	var main_group := db.get_group("Quest/Main")
	if main_group != null:
		_remove_entities(main_group, [&"quest_slime_king"])
	for i in range(db.categories.size() - 1, -1, -1):
		var cat := db.categories[i]
		if cat != null and cat.category_name == "boss":
			db.categories.remove_at(i)


func _remove_entities(group: DataGroup, ids: Array[StringName]) -> void:
	for i in range(group.entities.size() - 1, -1, -1):
		var entity := group.entities[i]
		if entity != null and ids.has(entity.id):
			group.entities.remove_at(i)


func _icon(icon_name: String) -> Texture2D:
	var path := ICON_DIR + icon_name + ".svg"
	if not ResourceLoader.exists(path):
		push_warning("아이콘 없음: " + path)
		return null
	return load(path)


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
