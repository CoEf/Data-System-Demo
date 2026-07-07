@tool
extends EditorScript

## 스탯/제작/건설 데이터 생성 스크립트.
## 스크립트 에디터에서 File > Run (Ctrl+Shift+X) 으로 실행한다.
## 기존 데이터베이스를 불러와 다음을 수행한다 (아이템/퀘스트/NPC 데이터 유지):
##  1. stats 카테고리 + Character/hero 엔티티
##  2. 재료 아이템 (Item/Material 그룹) + 힘의 포션
##  3. recipe 카테고리 + 레시피 (Recipe 그룹)
##  4. buildable 카테고리 + 건물 (Building 그룹)
##  5. 패치: 장비 stat_bonus / 소비 아이템 버프 속성 / 적 전리품 / 상인 재고

const DataIO := preload("res://addons/data_system/editor/data_io.gd")
const ICON_DIR := "res://game/assets/icons/"


func _run() -> void:
	var db: DataDatabase = DataIO.load_or_create()
	_remove_existing(db)

	var stats := _make_stats_category(db)
	var recipe := _make_recipe_category(db)
	var buildable := _make_buildable_category(db)
	db.categories.append_array([stats, recipe, buildable])

	_build_character(db, stats)
	_build_materials(db)
	_build_recipes(db, recipe)
	_build_buildings(db, buildable)
	_patch_equipment(db)
	_patch_consumables(db)
	_patch_loot_and_stock(db)

	DataIO.save_all(db)
	print("스탯/제작/건설 데이터 생성 완료 → res://data/  (에디터 상단 'Data' 탭에서 확인)")


# ---------------------------------------------------------------- 카테고리

func _make_stats_category(_db: DataDatabase) -> DataCategory:
	var stats := DataCategory.new()
	stats.category_name = "stats"
	stats.description = "캐릭터 기본 스탯. 파생 공식은 stat_logic.gd 가 정의한다."
	stats.color = Color(0.9, 0.5, 0.5)
	stats.properties.append(_make_def("strength", DataPropertyDef.PropertyType.FLOAT, 5.0))
	stats.properties.append(_make_def("vitality", DataPropertyDef.PropertyType.FLOAT, 5.0))
	stats.properties.append(_make_def("agility", DataPropertyDef.PropertyType.FLOAT, 5.0))
	stats.logic_script = load("res://game/data/logic/stat_logic.gd")
	return stats


func _make_recipe_category(_db: DataDatabase) -> DataCategory:
	var recipe := DataCategory.new()
	recipe.category_name = "recipe"
	recipe.description = "제작 레시피. ingredients 형식: 아이템id:개수, ..."
	recipe.color = Color(0.35, 0.75, 0.65)
	recipe.properties.append(_make_def("ingredients", DataPropertyDef.PropertyType.STRING, ""))
	recipe.properties.append(_make_def("result_item", DataPropertyDef.PropertyType.STRING, ""))
	recipe.properties.append(_make_def("result_count", DataPropertyDef.PropertyType.INT, 1))
	var station := DataPropertyDef.new()
	station.property_name = "station"
	station.type = DataPropertyDef.PropertyType.ENUM
	station.enum_options = PackedStringArray(["hand", "workbench"])
	station.default_value = "hand"
	recipe.properties.append(station)
	return recipe


func _make_buildable_category(_db: DataDatabase) -> DataCategory:
	var buildable := DataCategory.new()
	buildable.category_name = "buildable"
	buildable.description = "건설 가능한 구조물. build_cost 형식: 아이템id:개수, ..."
	buildable.color = Color(0.8, 0.6, 0.35)
	buildable.properties.append(_make_def("build_cost", DataPropertyDef.PropertyType.STRING, ""))
	buildable.properties.append(_make_def("max_health", DataPropertyDef.PropertyType.FLOAT, 100.0))
	var piece_type := DataPropertyDef.new()
	piece_type.property_name = "piece_type"
	piece_type.type = DataPropertyDef.PropertyType.ENUM
	piece_type.enum_options = PackedStringArray(["wall", "chest", "workbench"])
	piece_type.default_value = "wall"
	buildable.properties.append(piece_type)
	var color_def := DataPropertyDef.new()
	color_def.property_name = "color"
	color_def.type = DataPropertyDef.PropertyType.COLOR
	color_def.default_value = Color(0.6, 0.45, 0.3)
	buildable.properties.append(color_def)
	return buildable


# ---------------------------------------------------------------- 그룹/엔티티

func _build_character(db: DataDatabase, stats: DataCategory) -> void:
	var character := DataGroup.new()
	character.group_name = "Character"
	character.categories.append(stats)
	db.root.groups.append(character)
	character.entities.append(_make_entity(&"hero", "주인공", {
		"strength": 5.0,
		"vitality": 5.0,
		"agility": 5.0,
	}))


func _build_materials(db: DataDatabase) -> void:
	var item_group := db.get_group("Item")
	if item_group == null:
		push_warning("Item 그룹이 없습니다. create_item_data.gd 를 먼저 실행하세요.")
		return
	var material := DataGroup.new()
	material.group_name = "Material"
	item_group.groups.append(material)
	material.entities.append(_make_entity(&"wood", "나무", {
		"description": "기본 건축 재료.", "price": 5, "max_stack": 30, "icon": _icon("wood"),
	}))
	material.entities.append(_make_entity(&"stone", "돌", {
		"description": "단단한 건축 재료.", "price": 5, "max_stack": 30, "icon": _icon("stone"),
	}))
	material.entities.append(_make_entity(&"iron_ore", "철광석", {
		"description": "무기 제작에 쓰이는 광석.", "price": 12, "max_stack": 30, "icon": _icon("iron_ore"),
	}))
	material.entities.append(_make_entity(&"slime_gel", "슬라임 젤", {
		"description": "슬라임이 남기는 끈적한 젤. 포션 재료.", "price": 8, "max_stack": 30, "icon": _icon("slime_gel"),
	}))
	# 제작 전용 신규 소비 아이템
	var consumable_group := item_group.find_child_group("Consumable")
	if consumable_group != null:
		consumable_group.entities.append(_make_entity(&"strength_potion", "힘의 포션", {
			"description": "30초 동안 힘이 5 오른다.",
			"price": 80,
			"max_stack": 5,
			"rarity": "rare",
			"icon": _icon("strength_potion"),
			"heal_amount": 0,
			"buff_stat": "strength",
			"buff_amount": 5,
			"buff_duration": 30.0,
		}))


func _build_recipes(db: DataDatabase, recipe: DataCategory) -> void:
	var group := DataGroup.new()
	group.group_name = "Recipe"
	group.categories.append(recipe)
	db.root.groups.append(group)
	group.entities.append(_make_entity(&"recipe_strength_potion", "힘의 포션", {
		"ingredients": "slime_gel:2, health_potion:1",
		"result_item": "strength_potion",
	}))
	group.entities.append(_make_entity(&"recipe_mega_potion", "메가 포션", {
		"ingredients": "health_potion:2, slime_gel:1",
		"result_item": "mega_potion",
	}))
	group.entities.append(_make_entity(&"recipe_iron_sword", "철검", {
		"ingredients": "iron_ore:3, wood:1",
		"result_item": "iron_sword",
		"station": "workbench",
	}))
	group.entities.append(_make_entity(&"recipe_rifle", "소총", {
		"ingredients": "pistol:1, iron_ore:5, wood:2",
		"result_item": "rifle",
		"station": "workbench",
	}))


func _build_buildings(db: DataDatabase, buildable: DataCategory) -> void:
	var group := DataGroup.new()
	group.group_name = "Building"
	group.categories.append(buildable)
	db.root.groups.append(group)
	group.entities.append(_make_entity(&"wall", "나무 벽", {
		"build_cost": "wood:2",
		"max_health": 150.0,
		"piece_type": "wall",
		"color": Color(0.62, 0.45, 0.28),
		"icon": _icon("wall"),
	}))
	group.entities.append(_make_entity(&"chest", "보관함", {
		"build_cost": "wood:4",
		"max_health": 80.0,
		"piece_type": "chest",
		"color": Color(0.55, 0.38, 0.22),
		"icon": _icon("chest"),
	}))
	group.entities.append(_make_entity(&"workbench", "작업대", {
		"build_cost": "wood:6, stone:2",
		"max_health": 100.0,
		"piece_type": "workbench",
		"color": Color(0.65, 0.5, 0.32),
		"icon": _icon("workbench"),
	}))


# ---------------------------------------------------------------- 기존 데이터 패치

## 장비 카테고리에 stat_bonus 속성을 추가하고 기존 장비에 보너스를 부여한다.
func _patch_equipment(db: DataDatabase) -> void:
	var equipment := db.get_category("equipment")
	if equipment != null and not equipment.has_property("stat_bonus"):
		equipment.properties.append(_make_def("stat_bonus", DataPropertyDef.PropertyType.STRING, ""))
	_set_value(db, &"leather_armor", "stat_bonus", "vitality:1, agility:1")
	_set_value(db, &"iron_armor", "stat_bonus", "vitality:3")
	_set_value(db, &"power_ring", "stat_bonus", "strength:3")
	_set_value(db, &"flame_sword", "stat_bonus", "strength:1")


## 소비 아이템 카테고리에 버프 속성을 추가한다.
func _patch_consumables(db: DataDatabase) -> void:
	var consumable := db.get_category("consumable")
	if consumable == null:
		return
	if not consumable.has_property("buff_stat"):
		consumable.properties.append(_make_def("buff_stat", DataPropertyDef.PropertyType.STRING, ""))
	if not consumable.has_property("buff_amount"):
		consumable.properties.append(_make_def("buff_amount", DataPropertyDef.PropertyType.INT, 0))
	if not consumable.has_property("buff_duration"):
		consumable.properties.append(_make_def("buff_duration", DataPropertyDef.PropertyType.FLOAT, 30.0))


## 적 전리품에 재료를 넣고 상인 재고에 재료를 추가한다.
func _patch_loot_and_stock(db: DataDatabase) -> void:
	_set_value(db, &"slime", "loot_table", "slime_gel:1:0.8, health_potion:1:0.2")
	_set_value(db, &"goblin", "loot_table", "iron_ore:1:0.5, wood:1:0.5, health_potion:1:0.3")
	var merchant := db.get_entity(&"shop_keeper")
	if merchant != null:
		var stock := str(merchant.get_value("stock"))
		for material_id: String in ["wood", "stone", "iron_ore"]:
			if not stock.contains(material_id):
				stock += ", " + material_id
		merchant.values["stock"] = stock


# ---------------------------------------------------------------- 유틸리티

## 재실행해도 중복되지 않도록 이 스크립트가 만드는 그룹/카테고리를 먼저 제거한다.
func _remove_existing(db: DataDatabase) -> void:
	for i in range(db.root.groups.size() - 1, -1, -1):
		var group := db.root.groups[i]
		if group != null and (group.group_name == "Character" or group.group_name == "Recipe" or group.group_name == "Building"):
			db.root.groups.remove_at(i)
	var item_group := db.get_group("Item")
	if item_group != null:
		for i in range(item_group.groups.size() - 1, -1, -1):
			var group := item_group.groups[i]
			if group != null and group.group_name == "Material":
				item_group.groups.remove_at(i)
		var consumable_group := item_group.find_child_group("Consumable")
		if consumable_group != null:
			for i in range(consumable_group.entities.size() - 1, -1, -1):
				var entity := consumable_group.entities[i]
				if entity != null and entity.id == &"strength_potion":
					consumable_group.entities.remove_at(i)
	var removed := ["stats", "recipe", "buildable"]
	for i in range(db.categories.size() - 1, -1, -1):
		var cat := db.categories[i]
		if cat != null and removed.has(cat.category_name):
			db.categories.remove_at(i)


func _set_value(db: DataDatabase, id: StringName, prop: String, value: Variant) -> void:
	var entity := db.get_entity(id)
	if entity != null:
		entity.values[prop] = value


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
