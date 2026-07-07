class_name ItemRarity
extends Object

## "item" 카테고리의 rarity 값 → 표시 색상/이름 매핑.

const COLORS: Dictionary[String, Color] = {
	"common": Color(0.75, 0.75, 0.75),
	"rare": Color(0.3, 0.55, 0.95),
	"epic": Color(0.68, 0.35, 0.92),
	"legendary": Color(0.95, 0.65, 0.15),
}
const DEFAULT_COLOR := Color(0.35, 0.38, 0.45)


static func color_of(entity: DataEntity) -> Color:
	if entity == null:
		return DEFAULT_COLOR
	var rarity: Variant = entity.get_value("rarity")
	return COLORS.get(rarity, DEFAULT_COLOR) if rarity is String else DEFAULT_COLOR


static func label_of(entity: DataEntity) -> String:
	if entity == null:
		return ""
	var rarity: Variant = entity.get_value("rarity")
	return str(rarity).capitalize() if rarity is String else ""
