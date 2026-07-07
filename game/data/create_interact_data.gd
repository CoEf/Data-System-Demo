@tool
extends EditorScript

## 함정/인터렉트 데이터 생성 스크립트.
## 스크립트 에디터에서 File > Run (Ctrl+Shift+X) 으로 실행한다.
## 기존 데이터베이스를 불러와 다음을 수행한다 (기존 데이터 유지):
##  1. tool 카테고리 + 도끼/강철 망치 (도구 등급)
##  2. harvestable 카테고리 + 풀/나무/바위/상자 (채집·파괴 오브젝트)
##  3. trap 카테고리 + 가시 함정/끈적이 장판/수상한 상자
##  4. 상인 재고에 도구 추가
## 사전 조건: create_item/world_data 실행 완료.

const DataIO := preload("res://addons/data_system/editor/data_io.gd")
const ICON_DIR := "res://game/assets/icons/"

const NEW_TOOL_IDS: Array[StringName] = [&"iron_axe", &"steel_axe", &"sturdy_hammer"]


func _run() -> void:
	var db: DataDatabase = DataIO.load_or_create()
	_remove_existing(db)

	# --- tool 카테고리 ---
	var tool_cat := DataCategory.new()
	tool_cat.category_name = "tool"
	tool_cat.description = "채집 도구 능력. 검/망치 무기는 자동으로 1등급 취급된다."
	tool_cat.color = Color(0.65, 0.6, 0.5)
	var tool_type := DataPropertyDef.new()
	tool_type.property_name = "tool_type"
	tool_type.type = DataPropertyDef.PropertyType.ENUM
	tool_type.enum_options = PackedStringArray(["axe", "hammer"])
	tool_type.default_value = "axe"
	tool_cat.properties.append(tool_type)
	tool_cat.properties.append(_make_def("tool_tier", DataPropertyDef.PropertyType.INT, 1))
	db.categories.append(tool_cat)

	# --- 도구 무기 ---
	var sword_group := db.get_group("Item/Equip/Weapon/Sword")
	if sword_group != null:
		var iron_axe := _make_entity(&"iron_axe", "철 도끼", {
			"description": "일반 나무(1등급)를 벨 수 있다.",
			"price": 150, "icon": _icon("iron_axe"),
			"weapon_type": "sword", "damage": 10.0, "cooldown": 0.5,
			"tool_type": "axe", "tool_tier": 1,
		})
		iron_axe.categories.append(tool_cat)
		sword_group.entities.append(iron_axe)

		var steel_axe := _make_entity(&"steel_axe", "강철 도끼", {
			"description": "단단한 철목(2등급)까지 벨 수 있다.",
			"price": 420, "rarity": "rare", "icon": _icon("steel_axe"),
			"weapon_type": "sword", "damage": 16.0, "cooldown": 0.55,
			"tool_type": "axe", "tool_tier": 2,
		})
		steel_axe.categories.append(tool_cat)
		sword_group.entities.append(steel_axe)

		var sturdy_hammer := _make_entity(&"sturdy_hammer", "강철 망치", {
			"description": "화강암(2등급)까지 깰 수 있는 묵직한 망치.",
			"price": 620, "rarity": "rare", "icon": _icon("sturdy_hammer"),
			"weapon_type": "hammer", "damage": 34.0, "cooldown": 1.2, "knockback": 340.0,
			"tool_type": "hammer", "tool_tier": 2,
		})
		sturdy_hammer.categories.append(tool_cat)
		sword_group.entities.append(sturdy_hammer)

	# --- harvestable 카테고리 ---
	var harvestable := DataCategory.new()
	harvestable.category_name = "harvestable"
	harvestable.description = "채집/파괴 오브젝트. required_tool 등급이 부족하면 캘 수 없다."
	harvestable.color = Color(0.45, 0.65, 0.35)
	var node_type := DataPropertyDef.new()
	node_type.property_name = "node_type"
	node_type.type = DataPropertyDef.PropertyType.ENUM
	node_type.enum_options = PackedStringArray(["grass", "tree", "rock", "crate"])
	node_type.default_value = "grass"
	harvestable.properties.append(node_type)
	var required_tool := DataPropertyDef.new()
	required_tool.property_name = "required_tool"
	required_tool.type = DataPropertyDef.PropertyType.ENUM
	required_tool.enum_options = PackedStringArray(["none", "sword", "axe", "hammer"])
	required_tool.default_value = "none"
	harvestable.properties.append(required_tool)
	harvestable.properties.append(_make_def("required_tier", DataPropertyDef.PropertyType.INT, 0))
	harvestable.properties.append(_make_def("max_health", DataPropertyDef.PropertyType.FLOAT, 10.0))
	harvestable.properties.append(_make_def("loot_table", DataPropertyDef.PropertyType.STRING, ""))
	harvestable.properties.append(_make_def("respawn_time", DataPropertyDef.PropertyType.FLOAT, 45.0))
	var harvest_color := DataPropertyDef.new()
	harvest_color.property_name = "color"
	harvest_color.type = DataPropertyDef.PropertyType.COLOR
	harvest_color.default_value = Color(0.45, 0.75, 0.35)
	harvestable.properties.append(harvest_color)
	db.categories.append(harvestable)

	var harvest_group := DataGroup.new()
	harvest_group.group_name = "Harvest"
	harvest_group.categories.append(harvestable)
	db.root.groups.append(harvest_group)

	harvest_group.entities.append(_make_entity(&"grass", "풀", {
		"node_type": "grass", "required_tool": "sword", "required_tier": 1,
		"max_health": 1.0, "respawn_time": 30.0,
		"loot_table": "wheat_seed:1:0.2, carrot_seed:1:0.12",
		"color": Color(0.45, 0.75, 0.35),
	}))
	harvest_group.entities.append(_make_entity(&"oak_tree", "참나무", {
		"node_type": "tree", "required_tool": "axe", "required_tier": 1,
		"max_health": 30.0, "respawn_time": 60.0,
		"loot_table": "wood:2:1.0, wood:1:0.5",
		"color": Color(0.36, 0.52, 0.3),
	}))
	harvest_group.entities.append(_make_entity(&"ironwood_tree", "철목", {
		"node_type": "tree", "required_tool": "axe", "required_tier": 2,
		"max_health": 60.0, "respawn_time": 90.0,
		"loot_table": "wood:4:1.0, iron_ore:1:0.35",
		"color": Color(0.32, 0.4, 0.38),
	}))
	harvest_group.entities.append(_make_entity(&"rock", "바위", {
		"node_type": "rock", "required_tool": "hammer", "required_tier": 1,
		"max_health": 30.0, "respawn_time": 75.0,
		"loot_table": "stone:2:1.0",
		"color": Color(0.55, 0.55, 0.58),
	}))
	harvest_group.entities.append(_make_entity(&"granite", "화강암", {
		"node_type": "rock", "required_tool": "hammer", "required_tier": 2,
		"max_health": 60.0, "respawn_time": 100.0,
		"loot_table": "stone:3:1.0, iron_ore:1:0.6",
		"color": Color(0.68, 0.66, 0.7),
	}))
	harvest_group.entities.append(_make_entity(&"crate", "나무 상자", {
		"node_type": "crate", "required_tool": "none", "required_tier": 0,
		"max_health": 8.0, "respawn_time": 0.0,
		"loot_table": "wood:1:0.6, health_potion:1:0.4, mega_potion:1:0.08",
		"color": Color(0.6, 0.45, 0.28),
	}))

	# --- trap 카테고리 ---
	var trap := DataCategory.new()
	trap.category_name = "trap"
	trap.description = "함정 수치. 가시(damage/interval/active_time), 장판(slow_factor), 상자(spawn/loot)."
	trap.color = Color(0.75, 0.3, 0.3)
	trap.properties.append(_make_def("damage", DataPropertyDef.PropertyType.FLOAT, 12.0))
	trap.properties.append(_make_def("interval", DataPropertyDef.PropertyType.FLOAT, 2.4))
	trap.properties.append(_make_def("active_time", DataPropertyDef.PropertyType.FLOAT, 0.9))
	trap.properties.append(_make_def("slow_factor", DataPropertyDef.PropertyType.FLOAT, 0.45))
	trap.properties.append(_make_def("spawn_id", DataPropertyDef.PropertyType.STRING, ""))
	trap.properties.append(_make_def("spawn_count", DataPropertyDef.PropertyType.INT, 2))
	trap.properties.append(_make_def("loot_table", DataPropertyDef.PropertyType.STRING, ""))
	db.categories.append(trap)

	var trap_group := DataGroup.new()
	trap_group.group_name = "Trap"
	trap_group.categories.append(trap)
	db.root.groups.append(trap_group)

	trap_group.entities.append(_make_entity(&"spike_trap", "가시 함정", {
		"damage": 12.0, "interval": 2.4, "active_time": 0.9,
	}))
	trap_group.entities.append(_make_entity(&"sticky_patch", "끈적이 장판", {
		"slow_factor": 0.45,
	}))
	trap_group.entities.append(_make_entity(&"trapped_chest", "수상한 상자", {
		"spawn_id": "bomber_slime", "spawn_count": 2,
		"loot_table": "mega_potion:1:1.0, iron_ore:2:0.7",
	}))

	# --- 상인 재고 ---
	var merchant := db.get_entity(&"shop_keeper")
	if merchant != null:
		var stock := str(merchant.get_value("stock"))
		for id: StringName in NEW_TOOL_IDS:
			if not stock.contains(String(id)):
				stock += ", " + String(id)
		merchant.values["stock"] = stock

	DataIO.save_all(db)
	print("함정/인터렉트 데이터 생성 완료 → res://data/")


## 재실행해도 중복되지 않도록 이 스크립트가 만드는 데이터를 먼저 제거한다.
func _remove_existing(db: DataDatabase) -> void:
	for i in range(db.root.groups.size() - 1, -1, -1):
		var group := db.root.groups[i]
		if group != null and (group.group_name == "Harvest" or group.group_name == "Trap"):
			db.root.groups.remove_at(i)
	var sword_group := db.get_group("Item/Equip/Weapon/Sword")
	if sword_group != null:
		for i in range(sword_group.entities.size() - 1, -1, -1):
			var entity := sword_group.entities[i]
			if entity != null and NEW_TOOL_IDS.has(entity.id):
				sword_group.entities.remove_at(i)
	var removed := ["tool", "harvestable", "trap"]
	for i in range(db.categories.size() - 1, -1, -1):
		var cat := db.categories[i]
		if cat != null and removed.has(cat.category_name):
			db.categories.remove_at(i)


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
