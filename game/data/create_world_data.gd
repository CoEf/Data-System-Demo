@tool
extends EditorScript

## NPC/적 데이터 생성 스크립트.
## 스크립트 에디터에서 File > Run (Ctrl+Shift+X) 으로 실행한다.
## 기존 데이터베이스를 불러와 NPC/Enemy 부분만 새로 만들므로 아이템/퀘스트 데이터는 유지된다.

const DataIO := preload("res://addons/data_system/editor/data_io.gd")


func _run() -> void:
	var db: DataDatabase = DataIO.load_or_create()
	_remove_existing(db)

	# --- 카테고리 ---
	var npc := DataCategory.new()
	npc.category_name = "npc"
	npc.description = "NPC 정의. 퀘스트의 giver 는 NPC 엔티티 id 를 참조한다."
	npc.color = Color(0.5, 0.8, 0.9)
	npc.properties.append(_make_def("greeting", DataPropertyDef.PropertyType.TEXT, ""))
	var npc_color := DataPropertyDef.new()
	npc_color.property_name = "color"
	npc_color.type = DataPropertyDef.PropertyType.COLOR
	npc_color.default_value = Color(0.6, 0.7, 0.9)
	npc.properties.append(npc_color)

	var shop := DataCategory.new()
	shop.category_name = "shop"
	shop.description = "상점 NPC. stock 형식: 아이템id, 아이템id, ..."
	shop.color = Color(0.85, 0.7, 0.35)
	shop.properties.append(_make_def("stock", DataPropertyDef.PropertyType.STRING, ""))

	var enemy := DataCategory.new()
	enemy.category_name = "enemy"
	enemy.description = "적 스탯. kill 퀘스트 목표는 적 엔티티 id 를 참조한다."
	enemy.color = Color(0.85, 0.35, 0.35)
	enemy.properties.append(_make_def("max_health", DataPropertyDef.PropertyType.FLOAT, 30.0))
	enemy.properties.append(_make_def("move_speed", DataPropertyDef.PropertyType.FLOAT, 100.0))
	enemy.properties.append(_make_def("damage", DataPropertyDef.PropertyType.FLOAT, 5.0))
	enemy.properties.append(_make_def("attack_cooldown", DataPropertyDef.PropertyType.FLOAT, 1.0))
	enemy.properties.append(_make_def("aggro_range", DataPropertyDef.PropertyType.FLOAT, 220.0))
	var enemy_color := DataPropertyDef.new()
	enemy_color.property_name = "color"
	enemy_color.type = DataPropertyDef.PropertyType.COLOR
	enemy_color.default_value = Color(0.7, 0.3, 0.3)
	enemy.properties.append(enemy_color)

	var loot := DataCategory.new()
	loot.category_name = "loot"
	loot.description = "처치 보상. loot_table 형식: 아이템id:개수:확률, ..."
	loot.color = Color(0.95, 0.8, 0.3)
	loot.properties.append(_make_def("loot_table", DataPropertyDef.PropertyType.STRING, ""))
	loot.properties.append(_make_def("gold_min", DataPropertyDef.PropertyType.INT, 0))
	loot.properties.append(_make_def("gold_max", DataPropertyDef.PropertyType.INT, 0))

	db.categories.append_array([npc, shop, enemy, loot])

	# --- NPC 그룹/엔티티 ---
	var npc_group := DataGroup.new()
	npc_group.group_name = "NPC"
	npc_group.categories.append(npc)
	db.root.groups.append(npc_group)

	var merchant := _make_entity(&"shop_keeper", "상인", {
		"greeting": "어서 오게. 좋은 물건 많다네.",
		"color": Color(0.7, 0.4, 0.85),
		"stock": "iron_sword, flame_sword, pistol, rifle, leather_armor, iron_armor, power_ring, health_potion, mega_potion",
	})
	merchant.categories.append(shop)
	npc_group.entities.append(merchant)

	npc_group.entities.append(_make_entity(&"elder", "촌장", {
		"greeting": "마을에 온 것을 환영하네.",
		"color": Color(0.35, 0.7, 0.5),
	}))

	# --- Enemy 그룹/엔티티 ---
	var enemy_group := DataGroup.new()
	enemy_group.group_name = "Enemy"
	enemy_group.categories.append_array([enemy, loot])
	db.root.groups.append(enemy_group)

	enemy_group.entities.append(_make_entity(&"slime", "슬라임", {
		"max_health": 20.0,
		"move_speed": 80.0,
		"damage": 4.0,
		"attack_cooldown": 1.2,
		"aggro_range": 200.0,
		"color": Color(0.4, 0.75, 0.55),
		"loot_table": "slime_gel:1:0.8, health_potion:1:0.2",
		"gold_min": 2,
		"gold_max": 6,
	}))
	enemy_group.entities.append(_make_entity(&"goblin", "고블린", {
		"max_health": 45.0,
		"move_speed": 140.0,
		"damage": 10.0,
		"attack_cooldown": 1.0,
		"aggro_range": 260.0,
		"color": Color(0.75, 0.45, 0.3),
		"loot_table": "iron_ore:1:0.5, wood:1:0.5, health_potion:1:0.3",
		"gold_min": 8,
		"gold_max": 20,
	}))

	DataIO.save_all(db)
	print("NPC/적 데이터 생성 완료 → res://data/  (에디터 상단 'Data' 탭에서 확인)")


## 재실행해도 중복되지 않도록 기존 NPC/Enemy 그룹과 카테고리를 먼저 제거한다.
func _remove_existing(db: DataDatabase) -> void:
	for i in range(db.root.groups.size() - 1, -1, -1):
		var group := db.root.groups[i]
		if group != null and (group.group_name == "NPC" or group.group_name == "Enemy"):
			db.root.groups.remove_at(i)
	var removed := ["npc", "shop", "enemy", "loot"]
	for i in range(db.categories.size() - 1, -1, -1):
		var cat := db.categories[i]
		if cat != null and removed.has(cat.category_name):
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
