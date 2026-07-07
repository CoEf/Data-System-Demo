@tool
extends EditorScript

## 아이템 시스템용 데이터 생성 스크립트.
## 스크립트 에디터에서 이 파일을 열고 File > Run (Ctrl+Shift+X) 으로 실행하면
## res://data/ 아래에 카테고리/그룹/엔티티가 생성된다.
## 주의: 기존 res://data/database.tres 를 덮어쓴다.

const DataIO := preload("res://addons/data_system/editor/data_io.gd")
const ICON_DIR := "res://game/assets/icons/"


func _run() -> void:
	var db := DataDatabase.new()

	# --- 카테고리 ---
	var item := _make_category("item", "모든 아이템 공통 속성.", Color(0.75, 0.75, 0.75), [
		["description", DataPropertyDef.PropertyType.TEXT, ""],
		["max_stack", DataPropertyDef.PropertyType.INT, 1],
		["price", DataPropertyDef.PropertyType.INT, 0],
	])
	var icon_def := DataPropertyDef.new()
	icon_def.property_name = "icon"
	icon_def.type = DataPropertyDef.PropertyType.RESOURCE
	icon_def.resource_type = "Texture2D"
	item.properties.append(icon_def)
	var rarity_def := DataPropertyDef.new()
	rarity_def.property_name = "rarity"
	rarity_def.type = DataPropertyDef.PropertyType.ENUM
	rarity_def.enum_options = PackedStringArray(["common", "rare", "epic", "legendary"])
	rarity_def.default_value = "common"
	item.properties.append(rarity_def)

	var equipment := _make_category("equipment", "장비. 우클릭으로 장착.", Color(0.4, 0.6, 1.0), [])
	var slot_def := DataPropertyDef.new()
	slot_def.property_name = "slot"
	slot_def.type = DataPropertyDef.PropertyType.ENUM
	slot_def.enum_options = PackedStringArray(["weapon", "armor", "accessory"])
	slot_def.default_value = "weapon"
	equipment.properties.append(slot_def)

	var weapon := _make_category("weapon", "무기. weapon_type 에 따라 휘두르기/발사.", Color(0.95, 0.5, 0.35), [
		["damage", DataPropertyDef.PropertyType.FLOAT, 5.0],
		["cooldown", DataPropertyDef.PropertyType.FLOAT, 0.5],
		["projectile_speed", DataPropertyDef.PropertyType.FLOAT, 900.0],
	])
	var type_def := DataPropertyDef.new()
	type_def.property_name = "weapon_type"
	type_def.type = DataPropertyDef.PropertyType.ENUM
	type_def.enum_options = PackedStringArray(["sword", "gun"])
	type_def.default_value = "sword"
	weapon.properties.append(type_def)

	var consumable := _make_category("consumable", "소비 아이템. 우클릭으로 사용.", Color(0.4, 0.85, 0.5), [
		["heal_amount", DataPropertyDef.PropertyType.INT, 20],
	])
	consumable.logic_script = load("res://game/data/logic/consumable_logic.gd")

	db.categories.assign([item, equipment, weapon, consumable])

	# --- 그룹 트리 ---
	var item_group := _make_group("Item")
	item_group.categories.append(item)

	var equip := _make_group("Equip")
	equip.categories.append(equipment)
	var weapon_group := _make_group("Weapon")
	weapon_group.categories.append(weapon)
	var sword := _make_group("Sword")
	var gun := _make_group("Gun")
	weapon_group.groups.assign([sword, gun])
	var armor := _make_group("Armor")
	var accessory := _make_group("Accessory")
	equip.groups.assign([weapon_group, armor, accessory])

	var consumable_group := _make_group("Consumable")
	consumable_group.categories.append(consumable)

	item_group.groups.assign([equip, consumable_group])
	db.root.groups.assign([item_group])

	# --- 엔티티 ---
	sword.entities.append(_make_entity(&"iron_sword", "철검", {
		"description": "믿음직한 기본 검.",
		"price": 120,
		"icon": _icon("iron_sword"),
		"rarity": "common",
		"damage": 12.0,
		"cooldown": 0.45,
		"weapon_type": "sword",
	}))
	sword.entities.append(_make_entity(&"flame_sword", "화염검", {
		"description": "불꽃을 머금은 검.",
		"price": 320,
		"icon": _icon("flame_sword"),
		"rarity": "epic",
		"damage": 22.0,
		"cooldown": 0.6,
		"weapon_type": "sword",
	}))
	gun.entities.append(_make_entity(&"pistol", "권총", {
		"description": "빠르게 쏠 수 있는 소형 총.",
		"price": 200,
		"icon": _icon("pistol"),
		"rarity": "common",
		"damage": 7.0,
		"cooldown": 0.25,
		"projectile_speed": 900.0,
		"weapon_type": "gun",
	}))
	gun.entities.append(_make_entity(&"rifle", "소총", {
		"description": "강력하지만 느린 장총.",
		"price": 450,
		"icon": _icon("rifle"),
		"rarity": "rare",
		"damage": 18.0,
		"cooldown": 0.8,
		"projectile_speed": 1400.0,
		"weapon_type": "gun",
	}))
	armor.entities.append(_make_entity(&"leather_armor", "가죽 갑옷", {
		"description": "가벼운 가죽 갑옷.",
		"price": 80,
		"icon": _icon("leather_armor"),
		"rarity": "common",
		"slot": "armor",
	}))
	armor.entities.append(_make_entity(&"iron_armor", "철 갑옷", {
		"description": "묵직한 철제 갑옷.",
		"price": 220,
		"icon": _icon("iron_armor"),
		"rarity": "rare",
		"slot": "armor",
	}))
	accessory.entities.append(_make_entity(&"power_ring", "힘의 반지", {
		"description": "낀 사람에게 힘이 샘솟는 반지.",
		"price": 150,
		"icon": _icon("power_ring"),
		"rarity": "legendary",
		"slot": "accessory",
	}))
	consumable_group.entities.append(_make_entity(&"health_potion", "빨간 포션", {
		"description": "체력을 30 회복한다.",
		"price": 50,
		"max_stack": 10,
		"icon": _icon("health_potion"),
		"rarity": "common",
		"heal_amount": 30,
	}))
	consumable_group.entities.append(_make_entity(&"mega_potion", "메가 포션", {
		"description": "체력을 100 회복한다.",
		"price": 140,
		"max_stack": 5,
		"icon": _icon("mega_potion"),
		"rarity": "rare",
		"heal_amount": 100,
	}))

	DataIO.save_all(db)
	print("아이템 데이터 생성 완료 → res://data/  (에디터 상단 'Data' 탭에서 확인)")


func _icon(icon_name: String) -> Texture2D:
	var path := ICON_DIR + icon_name + ".svg"
	if not ResourceLoader.exists(path):
		push_warning("아이콘 없음: " + path)
		return null
	return load(path)


func _make_category(cat_name: String, desc: String, color: Color, defs: Array) -> DataCategory:
	var cat := DataCategory.new()
	cat.category_name = cat_name
	cat.description = desc
	cat.color = color
	for row: Array in defs:
		var def := DataPropertyDef.new()
		def.property_name = row[0]
		def.type = row[1]
		def.default_value = row[2]
		cat.properties.append(def)
	return cat


func _make_group(group_name: String) -> DataGroup:
	var group := DataGroup.new()
	group.group_name = group_name
	return group


func _make_entity(id: StringName, display_name: String, values: Dictionary) -> DataEntity:
	var entity := DataEntity.new()
	entity.id = id
	entity.display_name = display_name
	for key: String in values:
		entity.values[key] = values[key]
	return entity
