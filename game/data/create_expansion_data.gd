@tool
extends EditorScript

## 확장 데이터 생성 스크립트 (적 다양화 / 요리 / 호감도).
## 스크립트 에디터에서 File > Run (Ctrl+Shift+X) 으로 실행한다.
## 기존 데이터베이스를 불러와 다음을 수행한다 (기존 데이터 유지):
##  1. enemy 카테고리에 ai_type 등 추가 + 신규 적 5종
##  2. 생고기/요리 음식 + campfire(모닥불) 건물 + 요리 레시피
##  3. npc 카테고리에 liked_items 추가 (호감도 선물 선호)
## 사전 조건: create_item/base/world_data 실행 완료.

const DataIO := preload("res://addons/data_system/editor/data_io.gd")
const ICON_DIR := "res://game/assets/icons/"

const NEW_ENEMY_IDS: Array[StringName] = [
	&"archer_goblin", &"boar", &"bomber_slime", &"giant_slime", &"stone_golem",
]
const NEW_FOOD_IDS: Array[StringName] = [&"grilled_meat", &"vegetable_soup", &"hearty_stew"]
const NEW_RECIPE_IDS: Array[StringName] = [
	&"recipe_grilled_meat", &"recipe_vegetable_soup", &"recipe_hearty_stew",
]


func _run() -> void:
	var db: DataDatabase = DataIO.load_or_create()
	_remove_existing(db)
	_patch_enemy_category(db)
	_add_enemies(db)
	_add_cooking(db)
	_patch_npc_affinity(db)
	DataIO.save_all(db)
	print("확장 데이터 생성 완료 (적/요리/호감도) → res://data/")


# ---------------------------------------------------------------- 1. 적 다양화

func _patch_enemy_category(db: DataDatabase) -> void:
	var enemy := db.get_category("enemy")
	if enemy == null:
		push_warning("enemy 카테고리가 없습니다. create_world_data.gd 를 먼저 실행하세요.")
		return
	if not enemy.has_property("ai_type"):
		var type_def := DataPropertyDef.new()
		type_def.property_name = "ai_type"
		type_def.type = DataPropertyDef.PropertyType.ENUM
		type_def.enum_options = PackedStringArray(
				["chaser", "shooter", "dasher", "exploder", "splitter", "tank"])
		type_def.default_value = "chaser"
		enemy.properties.append(type_def)
	_ensure_def(enemy, "shot_speed", DataPropertyDef.PropertyType.FLOAT, 420.0)
	_ensure_def(enemy, "shoot_range", DataPropertyDef.PropertyType.FLOAT, 260.0)
	_ensure_def(enemy, "split_id", DataPropertyDef.PropertyType.STRING, "")
	_ensure_def(enemy, "split_count", DataPropertyDef.PropertyType.INT, 2)


func _add_enemies(db: DataDatabase) -> void:
	var enemy_group := db.get_group("Enemy")
	if enemy_group == null:
		return
	enemy_group.entities.append(_make_entity(&"archer_goblin", "고블린 궁수", {
		"max_health": 28.0, "move_speed": 110.0, "damage": 6.0, "attack_cooldown": 1.4,
		"aggro_range": 320.0, "color": Color(0.55, 0.6, 0.3),
		"ai_type": "shooter", "shot_speed": 460.0, "shoot_range": 280.0,
		"loot_table": "wood:1:0.6, health_potion:1:0.2", "gold_min": 6, "gold_max": 14,
	}))
	enemy_group.entities.append(_make_entity(&"boar", "멧돼지", {
		"max_health": 55.0, "move_speed": 95.0, "damage": 14.0, "attack_cooldown": 1.5,
		"aggro_range": 280.0, "color": Color(0.5, 0.38, 0.3),
		"ai_type": "dasher",
		"loot_table": "raw_meat:1:0.9, raw_meat:1:0.35", "gold_min": 4, "gold_max": 10,
	}))
	enemy_group.entities.append(_make_entity(&"bomber_slime", "폭탄 슬라임", {
		"max_health": 15.0, "move_speed": 150.0, "damage": 20.0, "attack_cooldown": 1.0,
		"aggro_range": 300.0, "color": Color(0.85, 0.5, 0.25),
		"ai_type": "exploder",
		"loot_table": "slime_gel:2:0.8", "gold_min": 5, "gold_max": 12,
	}))
	enemy_group.entities.append(_make_entity(&"giant_slime", "왕슬라임", {
		"max_health": 60.0, "move_speed": 55.0, "damage": 8.0, "attack_cooldown": 1.3,
		"aggro_range": 240.0, "color": Color(0.3, 0.65, 0.45),
		"ai_type": "splitter", "split_id": "slime", "split_count": 2,
		"loot_table": "slime_gel:2:1.0, health_potion:1:0.3", "gold_min": 10, "gold_max": 20,
	}))
	enemy_group.entities.append(_make_entity(&"stone_golem", "돌 골렘", {
		"max_health": 150.0, "move_speed": 40.0, "damage": 18.0, "attack_cooldown": 1.6,
		"aggro_range": 220.0, "color": Color(0.55, 0.58, 0.62),
		"ai_type": "tank",
		"loot_table": "stone:2:1.0, iron_ore:1:0.6", "gold_min": 15, "gold_max": 30,
	}))


# ---------------------------------------------------------------- 2. 요리

func _add_cooking(db: DataDatabase) -> void:
	var item_group := db.get_group("Item")
	if item_group == null:
		return
	var material_group := item_group.find_child_group("Material")
	if material_group != null:
		material_group.entities.append(_make_entity(&"raw_meat", "생고기", {
			"description": "멧돼지가 남긴 고기. 익혀 먹어야 한다.",
			"price": 15, "max_stack": 20, "icon": _icon("raw_meat"),
		}))
	var consumable_group := item_group.find_child_group("Consumable")
	if consumable_group != null:
		consumable_group.entities.append(_make_entity(&"grilled_meat", "구운 고기", {
			"description": "모닥불에 구운 고기. 체력 35 회복, 60초간 힘 +3.",
			"price": 60, "max_stack": 10, "icon": _icon("grilled_meat"),
			"heal_amount": 35, "buff_stat": "strength", "buff_amount": 3, "buff_duration": 60.0,
		}))
		consumable_group.entities.append(_make_entity(&"vegetable_soup", "야채 수프", {
			"description": "당근과 밀로 끓인 수프. 체력 25 회복, 60초간 민첩 +3.",
			"price": 55, "max_stack": 10, "icon": _icon("vegetable_soup"),
			"heal_amount": 25, "buff_stat": "agility", "buff_amount": 3, "buff_duration": 60.0,
		}))
		consumable_group.entities.append(_make_entity(&"hearty_stew", "든든한 스튜", {
			"description": "고기와 야채가 듬뿍. 체력 60 회복, 90초간 활력 +4.",
			"price": 120, "max_stack": 5, "rarity": "rare", "icon": _icon("hearty_stew"),
			"heal_amount": 60, "buff_stat": "vitality", "buff_amount": 4, "buff_duration": 90.0,
		}))

	# 레시피 station 선택지에 campfire 추가
	var recipe := db.get_category("recipe")
	if recipe != null:
		var station_def := recipe.get_property_def("station")
		if station_def != null and not station_def.enum_options.has("campfire"):
			station_def.enum_options.append("campfire")
	var recipe_group := db.get_group("Recipe")
	if recipe_group != null:
		recipe_group.entities.append(_make_entity(&"recipe_grilled_meat", "구운 고기", {
			"ingredients": "raw_meat:1", "result_item": "grilled_meat", "station": "campfire",
		}))
		recipe_group.entities.append(_make_entity(&"recipe_vegetable_soup", "야채 수프", {
			"ingredients": "carrot:2, wheat:1", "result_item": "vegetable_soup", "station": "campfire",
		}))
		recipe_group.entities.append(_make_entity(&"recipe_hearty_stew", "든든한 스튜", {
			"ingredients": "raw_meat:1, carrot:1, wheat:1", "result_item": "hearty_stew", "station": "campfire",
		}))

	# 모닥불 건물
	var buildable := db.get_category("buildable")
	if buildable != null:
		var piece_def := buildable.get_property_def("piece_type")
		if piece_def != null and not piece_def.enum_options.has("campfire"):
			piece_def.enum_options.append("campfire")
	var building_group := db.get_group("Building")
	if building_group != null:
		building_group.entities.append(_make_entity(&"campfire", "모닥불", {
			"build_cost": "wood:3, stone:1",
			"max_health": 50.0,
			"piece_type": "campfire",
			"color": Color(0.95, 0.55, 0.2),
			"icon": _icon("campfire"),
		}))


# ---------------------------------------------------------------- 3. 호감도

func _patch_npc_affinity(db: DataDatabase) -> void:
	var npc := db.get_category("npc")
	if npc == null:
		return
	_ensure_def(npc, "liked_items", DataPropertyDef.PropertyType.STRING, "")
	var merchant := db.get_entity(&"shop_keeper")
	if merchant != null:
		merchant.values["liked_items"] = "iron_ore, power_ring, kings_crown"
	var elder := db.get_entity(&"elder")
	if elder != null:
		elder.values["liked_items"] = "bread, vegetable_soup, hearty_stew"


# ---------------------------------------------------------------- 유틸리티

func _remove_existing(db: DataDatabase) -> void:
	var enemy_group := db.get_group("Enemy")
	if enemy_group != null:
		_remove_entities(enemy_group, NEW_ENEMY_IDS)
	var removed_items: Array[StringName] = []
	removed_items.append_array(NEW_FOOD_IDS)
	removed_items.append(&"raw_meat")
	var item_group := db.get_group("Item")
	if item_group != null:
		for child: DataGroup in item_group.groups:
			if child != null:
				_remove_entities(child, removed_items)
	var recipe_group := db.get_group("Recipe")
	if recipe_group != null:
		_remove_entities(recipe_group, NEW_RECIPE_IDS)
	var building_group := db.get_group("Building")
	if building_group != null:
		_remove_entities(building_group, [&"campfire"])


func _remove_entities(group: DataGroup, ids: Array[StringName]) -> void:
	for i in range(group.entities.size() - 1, -1, -1):
		var entity := group.entities[i]
		if entity != null and ids.has(entity.id):
			group.entities.remove_at(i)


func _ensure_def(cat: DataCategory, prop: String, type: DataPropertyDef.PropertyType, default_value: Variant) -> void:
	if cat.has_property(prop):
		return
	var def := DataPropertyDef.new()
	def.property_name = prop
	def.type = type
	def.default_value = default_value
	cat.properties.append(def)


func _icon(icon_name: String) -> Texture2D:
	var path := ICON_DIR + icon_name + ".svg"
	if not ResourceLoader.exists(path):
		push_warning("아이콘 없음: " + path)
		return null
	return load(path)


func _make_entity(id: StringName, display_name: String, values: Dictionary) -> DataEntity:
	var entity := DataEntity.new()
	entity.id = id
	entity.display_name = display_name
	for key: String in values:
		entity.values[key] = values[key]
	return entity
