@tool
extends EditorScript

## 확장 무기 데이터 생성 스크립트.
## 스크립트 에디터에서 File > Run (Ctrl+Shift+X) 으로 실행한다.
## 기존 데이터베이스를 불러와 다음을 수행한다 (기존 데이터 유지):
##  1. weapon 카테고리 확장: weapon_type 8종 + 상태이상/범위/넉백 속성
##  2. 신규 무기 7종 (창/망치/서리검/유도 로켓/유탄발사기/레이저/파동 블래스터)
##  3. 패치: 화염검에 화상 효과, 상인 재고에 신규 무기 추가

const DataIO := preload("res://addons/data_system/editor/data_io.gd")
const ICON_DIR := "res://game/assets/icons/"

const WEAPON_TYPES: PackedStringArray = [
	"sword", "spear", "hammer", "gun", "homing", "grenade", "laser", "wave",
]
const NEW_MELEE_IDS: Array[StringName] = [&"iron_spear", &"war_hammer", &"frost_blade"]
const NEW_GUN_IDS: Array[StringName] = [
	&"rocket_launcher", &"grenade_launcher", &"laser_rifle", &"wave_blaster",
]


func _run() -> void:
	var db: DataDatabase = DataIO.load_or_create()
	var weapon := db.get_category("weapon")
	var sword_group := db.get_group("Item/Equip/Weapon/Sword")
	var gun_group := db.get_group("Item/Equip/Weapon/Gun")
	if weapon == null or sword_group == null or gun_group == null:
		push_warning("weapon 카테고리/그룹이 없습니다. create_item_data.gd 를 먼저 실행하세요.")
		return
	_remove_existing(sword_group, gun_group)
	_patch_weapon_category(weapon)

	# --- 신규 근접 무기 ---
	sword_group.entities.append(_make_entity(&"iron_spear", "철창", {
		"description": "리치가 긴 찌르기 무기.",
		"price": 180,
		"icon": _icon("iron_spear"),
		"weapon_type": "spear",
		"damage": 14.0,
		"cooldown": 0.5,
	}))
	sword_group.entities.append(_make_entity(&"war_hammer", "전쟁 망치", {
		"description": "느리지만 넓게 휘두르고 적을 밀쳐낸다.",
		"price": 400,
		"rarity": "rare",
		"icon": _icon("war_hammer"),
		"weapon_type": "hammer",
		"damage": 30.0,
		"cooldown": 1.1,
		"knockback": 320.0,
	}))
	sword_group.entities.append(_make_entity(&"frost_blade", "서리검", {
		"description": "베인 적을 얼려 느려지게 한다.",
		"price": 380,
		"rarity": "epic",
		"icon": _icon("frost_blade"),
		"weapon_type": "sword",
		"damage": 16.0,
		"cooldown": 0.55,
		"effect_type": "freeze",
		"effect_duration": 2.5,
		"effect_power": 0.5,
	}))

	# --- 신규 원거리 무기 ---
	gun_group.entities.append(_make_entity(&"rocket_launcher", "유도 로켓", {
		"description": "가장 가까운 적을 스스로 쫓아가는 로켓.",
		"price": 520,
		"rarity": "epic",
		"icon": _icon("rocket_launcher"),
		"weapon_type": "homing",
		"damage": 20.0,
		"cooldown": 1.0,
		"projectile_speed": 500.0,
		"homing_turn_rate": 5.0,
	}))
	gun_group.entities.append(_make_entity(&"grenade_launcher", "유탄발사기", {
		"description": "폭발하며 범위 피해와 화상을 남기는 유탄.",
		"price": 560,
		"rarity": "epic",
		"icon": _icon("grenade_launcher"),
		"weapon_type": "grenade",
		"damage": 26.0,
		"cooldown": 1.2,
		"projectile_speed": 600.0,
		"range": 380.0,
		"aoe_radius": 90.0,
		"effect_type": "burn",
		"effect_duration": 3.0,
		"effect_power": 4.0,
	}))
	gun_group.entities.append(_make_entity(&"laser_rifle", "레이저 소총", {
		"description": "사선 위의 모든 적을 관통하는 즉발 빔.",
		"price": 650,
		"rarity": "legendary",
		"icon": _icon("laser_rifle"),
		"weapon_type": "laser",
		"damage": 14.0,
		"cooldown": 0.35,
		"range": 620.0,
	}))
	gun_group.entities.append(_make_entity(&"wave_blaster", "파동 블래스터", {
		"description": "물결치는 궤적의 냉기탄을 빠르게 쏜다.",
		"price": 480,
		"rarity": "rare",
		"icon": _icon("wave_blaster"),
		"weapon_type": "wave",
		"damage": 9.0,
		"cooldown": 0.22,
		"projectile_speed": 700.0,
		"wave_amplitude": 40.0,
		"wave_frequency": 4.0,
		"effect_type": "freeze",
		"effect_duration": 1.5,
		"effect_power": 0.35,
	}))

	# --- 기존 무기 패치: 화염검 = 화상 ---
	var flame_sword := db.get_entity(&"flame_sword")
	if flame_sword != null:
		flame_sword.values["effect_type"] = "burn"
		flame_sword.values["effect_duration"] = 3.0
		flame_sword.values["effect_power"] = 5.0

	# --- 상인 재고 패치 ---
	var merchant := db.get_entity(&"shop_keeper")
	if merchant != null:
		var stock := str(merchant.get_value("stock"))
		for id: StringName in NEW_MELEE_IDS + NEW_GUN_IDS:
			if not stock.contains(String(id)):
				stock += ", " + String(id)
		merchant.values["stock"] = stock

	DataIO.save_all(db)
	print("확장 무기 데이터 생성 완료 → res://data/  (에디터 상단 'Data' 탭에서 확인)")


## weapon_type 선택지를 8종으로 넓히고 새 속성 정의를 추가한다.
func _patch_weapon_category(weapon: DataCategory) -> void:
	var type_def := weapon.get_property_def("weapon_type")
	if type_def != null:
		type_def.enum_options = WEAPON_TYPES
	_ensure_def(weapon, "range", DataPropertyDef.PropertyType.FLOAT, 500.0)
	_ensure_def(weapon, "aoe_radius", DataPropertyDef.PropertyType.FLOAT, 90.0)
	_ensure_def(weapon, "knockback", DataPropertyDef.PropertyType.FLOAT, 0.0)
	_ensure_def(weapon, "homing_turn_rate", DataPropertyDef.PropertyType.FLOAT, 4.0)
	_ensure_def(weapon, "wave_amplitude", DataPropertyDef.PropertyType.FLOAT, 36.0)
	_ensure_def(weapon, "wave_frequency", DataPropertyDef.PropertyType.FLOAT, 4.0)
	if not weapon.has_property("effect_type"):
		var effect_def := DataPropertyDef.new()
		effect_def.property_name = "effect_type"
		effect_def.type = DataPropertyDef.PropertyType.ENUM
		effect_def.enum_options = PackedStringArray(["none", "burn", "freeze"])
		effect_def.default_value = "none"
		weapon.properties.append(effect_def)
	_ensure_def(weapon, "effect_duration", DataPropertyDef.PropertyType.FLOAT, 3.0)
	_ensure_def(weapon, "effect_power", DataPropertyDef.PropertyType.FLOAT, 4.0)


func _ensure_def(cat: DataCategory, prop: String, type: DataPropertyDef.PropertyType, default_value: Variant) -> void:
	if cat.has_property(prop):
		return
	var def := DataPropertyDef.new()
	def.property_name = prop
	def.type = type
	def.default_value = default_value
	cat.properties.append(def)


## 재실행해도 중복되지 않도록 이 스크립트가 만드는 무기를 먼저 제거한다.
func _remove_existing(sword_group: DataGroup, gun_group: DataGroup) -> void:
	_remove_entities(sword_group, NEW_MELEE_IDS)
	_remove_entities(gun_group, NEW_GUN_IDS)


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


func _make_entity(id: StringName, display_name: String, values: Dictionary) -> DataEntity:
	var entity := DataEntity.new()
	entity.id = id
	entity.display_name = display_name
	for key: String in values:
		entity.values[key] = values[key]
	return entity
