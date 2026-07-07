extends Node

## 플레이어 외형 (오토로드 "Appearance").
## 체형("body_type" 카테고리)과 의상("outfit" 카테고리)은 데이터 엔티티로 정의하고,
## 여기서는 현재 선택(체형/피부색/의상)만 관리한다.

signal changed

const SKIN_PRESETS: Array[Color] = [
	Color(0.98, 0.85, 0.72),
	Color(0.88, 0.68, 0.5),
	Color(0.6, 0.42, 0.3),
	Color(0.78, 0.83, 0.88),
]

var body_type_id: StringName = &"body_normal"
var outfit_id: StringName = &"outfit_green"
var skin_color := SKIN_PRESETS[0]


func set_body_type(id: StringName) -> void:
	body_type_id = id
	changed.emit()


func set_outfit(id: StringName) -> void:
	outfit_id = id
	changed.emit()


func set_skin(color: Color) -> void:
	skin_color = color
	changed.emit()


# ---------------------------------------------------------------- 조회

func body_types() -> Array[DataEntity]:
	return GameDB.get_entities_with_category("body_type")


func outfits() -> Array[DataEntity]:
	return GameDB.get_entities_with_category("outfit")


func body_scale() -> Vector2:
	var entity := GameDB.get_entity(body_type_id)
	if entity == null:
		return Vector2.ONE
	return Vector2(_read_float(entity, "scale_x", 1.0), _read_float(entity, "scale_y", 1.0))


func outfit_color() -> Color:
	var entity := GameDB.get_entity(outfit_id)
	if entity != null:
		var color: Variant = entity.get_value("outfit_color")
		if color is Color:
			return color
	return Color(0.35, 0.6, 0.95)


func outfit_style() -> String:
	var entity := GameDB.get_entity(outfit_id)
	if entity != null:
		var style: Variant = entity.get_value("style")
		if style is String and not style.is_empty():
			return style
	return "tunic"


# ---------------------------------------------------------------- 세이브

func to_save_data() -> Dictionary:
	return {
		"body_type": String(body_type_id),
		"outfit": String(outfit_id),
		"skin_r": skin_color.r,
		"skin_g": skin_color.g,
		"skin_b": skin_color.b,
	}


func load_save_data(data: Dictionary) -> void:
	body_type_id = StringName(str(data.get("body_type", "body_normal")))
	outfit_id = StringName(str(data.get("outfit", "outfit_green")))
	skin_color = Color(
			float(data.get("skin_r", SKIN_PRESETS[0].r)),
			float(data.get("skin_g", SKIN_PRESETS[0].g)),
			float(data.get("skin_b", SKIN_PRESETS[0].b)))
	changed.emit()


func _read_float(entity: DataEntity, prop: String, fallback: float) -> float:
	var value: Variant = entity.get_value(prop)
	if value is float:
		return value
	if value is int:
		return float(value)
	return fallback
