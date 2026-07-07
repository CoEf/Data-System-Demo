@tool
extends EditorScript

## 농사 데이터 생성 스크립트.
## 스크립트 에디터에서 File > Run (Ctrl+Shift+X) 으로 실행한다.
## 기존 데이터베이스를 불러와 다음을 수행한다 (기존 데이터 유지):
##  1. crop 카테고리 + 씨앗 (Item/Seed 그룹)
##  2. 수확물: 밀(재료) / 당근·빵(소비 아이템) + 빵 레시피
##  3. farm_plot 건물 (buildable 의 piece_type 선택지에 farm_plot 추가)
##  4. 패치: 상인 재고에 씨앗 추가, 사이드 퀘스트 "첫 수확" 추가
## 사전 조건: create_item_data / create_base_data 실행 완료.

const DataIO := preload("res://addons/data_system/editor/data_io.gd")
const ICON_DIR := "res://game/assets/icons/"

const NEW_ITEM_IDS: Array[StringName] = [&"wheat", &"carrot", &"bread"]


func _run() -> void:
	var db: DataDatabase = DataIO.load_or_create()
	_remove_existing(db)

	# --- crop 카테고리 ---
	var crop := DataCategory.new()
	crop.category_name = "crop"
	crop.description = "씨앗에 부착. 밭(farm_plot)에 심으면 grow_time 초 후 harvest_item 을 수확한다."
	crop.color = Color(0.55, 0.8, 0.4)
	crop.properties.append(_make_def("grow_time", DataPropertyDef.PropertyType.FLOAT, 30.0))
	crop.properties.append(_make_def("harvest_item", DataPropertyDef.PropertyType.STRING, ""))
	crop.properties.append(_make_def("harvest_count_min", DataPropertyDef.PropertyType.INT, 1))
	crop.properties.append(_make_def("harvest_count_max", DataPropertyDef.PropertyType.INT, 3))
	crop.properties.append(_make_def("seed_return_chance", DataPropertyDef.PropertyType.FLOAT, 0.5))
	var color_def := DataPropertyDef.new()
	color_def.property_name = "crop_color"
	color_def.type = DataPropertyDef.PropertyType.COLOR
	color_def.default_value = Color(0.5, 0.85, 0.4)
	crop.properties.append(color_def)
	db.categories.append(crop)

	# --- 씨앗 (Item/Seed) ---
	var item_group := db.get_group("Item")
	if item_group == null:
		push_warning("Item 그룹이 없습니다. create_item_data.gd 를 먼저 실행하세요.")
		return
	var seed_group := DataGroup.new()
	seed_group.group_name = "Seed"
	seed_group.categories.append(crop)
	item_group.groups.append(seed_group)

	seed_group.entities.append(_make_entity(&"wheat_seed", "밀 씨앗", {
		"description": "밭에 심으면 20초 후 밀이 된다.",
		"price": 10,
		"max_stack": 20,
		"icon": _icon("wheat_seed"),
		"grow_time": 20.0,
		"harvest_item": "wheat",
		"harvest_count_min": 1,
		"harvest_count_max": 3,
		"seed_return_chance": 0.6,
		"crop_color": Color(0.89, 0.73, 0.31),
	}))
	seed_group.entities.append(_make_entity(&"carrot_seed", "당근 씨앗", {
		"description": "밭에 심으면 35초 후 당근이 된다.",
		"price": 15,
		"max_stack": 20,
		"icon": _icon("carrot_seed"),
		"grow_time": 35.0,
		"harvest_item": "carrot",
		"harvest_count_min": 2,
		"harvest_count_max": 4,
		"seed_return_chance": 0.5,
		"crop_color": Color(0.91, 0.51, 0.23),
	}))

	# --- 수확물 ---
	var material_group := item_group.find_child_group("Material")
	if material_group != null:
		material_group.entities.append(_make_entity(&"wheat", "밀", {
			"description": "빵의 재료.", "price": 12, "max_stack": 30, "icon": _icon("wheat"),
		}))
	var consumable_group := item_group.find_child_group("Consumable")
	if consumable_group != null:
		consumable_group.entities.append(_make_entity(&"carrot", "당근", {
			"description": "아삭한 당근. 체력을 10 회복한다.",
			"price": 18, "max_stack": 10, "icon": _icon("carrot"), "heal_amount": 10,
		}))
		consumable_group.entities.append(_make_entity(&"bread", "빵", {
			"description": "갓 구운 빵. 체력을 40 회복한다.",
			"price": 45, "max_stack": 10, "icon": _icon("bread"), "heal_amount": 40,
		}))

	# --- 빵 레시피 ---
	var recipe_group := db.get_group("Recipe")
	if recipe_group != null:
		recipe_group.entities.append(_make_entity(&"recipe_bread", "빵", {
			"ingredients": "wheat:3",
			"result_item": "bread",
		}))

	# --- 밭 건물 ---
	var buildable := db.get_category("buildable")
	if buildable != null:
		var piece_type := buildable.get_property_def("piece_type")
		if piece_type != null and not piece_type.enum_options.has("farm_plot"):
			piece_type.enum_options.append("farm_plot")
	var building_group := db.get_group("Building")
	if building_group != null:
		building_group.entities.append(_make_entity(&"farm_plot", "밭", {
			"build_cost": "wood:2",
			"max_health": 40.0,
			"piece_type": "farm_plot",
			"color": Color(0.42, 0.3, 0.2),
			"icon": _icon("farm_plot"),
		}))

	# --- 상인 재고 패치 ---
	var merchant := db.get_entity(&"shop_keeper")
	if merchant != null:
		var stock := str(merchant.get_value("stock"))
		for seed_id: String in ["wheat_seed", "carrot_seed"]:
			if not stock.contains(seed_id):
				stock += ", " + seed_id
		merchant.values["stock"] = stock

	# --- 사이드 퀘스트: 첫 수확 ---
	var side_group := db.get_group("Quest/Side")
	if side_group != null:
		side_group.entities.append(_make_entity(&"quest_first_harvest", "첫 수확", {
			"description": "촌장이 농사를 권한다. 밭을 만들어 밀 3개를 수확해 가져다주자. (납품 시 회수됨)",
			"objectives": "collect wheat 3",
			"reward_gold": 150,
			"reward_items": "bread:2",
		}))

	DataIO.save_all(db)
	print("농사 데이터 생성 완료 → res://data/  (에디터 상단 'Data' 탭에서 확인)")


## 재실행해도 중복되지 않도록 이 스크립트가 만드는 데이터를 먼저 제거한다.
func _remove_existing(db: DataDatabase) -> void:
	var item_group := db.get_group("Item")
	if item_group != null:
		for i in range(item_group.groups.size() - 1, -1, -1):
			var group := item_group.groups[i]
			if group != null and group.group_name == "Seed":
				item_group.groups.remove_at(i)
		for child: DataGroup in item_group.groups:
			if child != null:
				_remove_entities(child, NEW_ITEM_IDS)
	var recipe_group := db.get_group("Recipe")
	if recipe_group != null:
		_remove_entities(recipe_group, [&"recipe_bread"])
	var building_group := db.get_group("Building")
	if building_group != null:
		_remove_entities(building_group, [&"farm_plot"])
	var side_group := db.get_group("Quest/Side")
	if side_group != null:
		_remove_entities(side_group, [&"quest_first_harvest"])
	for i in range(db.categories.size() - 1, -1, -1):
		var cat := db.categories[i]
		if cat != null and cat.category_name == "crop":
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
