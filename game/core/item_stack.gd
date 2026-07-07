class_name ItemStack
extends RefCounted

## 아이템 묶음 하나. 엔티티 id 와 개수만 가진다.
## 아이콘/스탯 등 실제 데이터는 GameDB 의 DataEntity 에서 읽는다.

var entity_id: StringName = &""
var count: int = 1


func _init(id: StringName = &"", amount: int = 1) -> void:
	entity_id = id
	count = amount


func entity() -> DataEntity:
	return GameDB.get_entity(entity_id)


func display_name() -> String:
	var data := entity()
	if data == null:
		return String(entity_id)
	return data.display_name if not data.display_name.is_empty() else String(data.id)


func icon() -> Texture2D:
	var data := entity()
	if data == null:
		return null
	return data.get_value("icon") as Texture2D


func max_stack() -> int:
	var data := entity()
	if data == null:
		return 1
	var value: Variant = data.get_value("max_stack")
	return maxi(1, value) if value is int else 1


func rarity_color() -> Color:
	return ItemRarity.color_of(entity())


func rarity_label() -> String:
	return ItemRarity.label_of(entity())


func can_merge_with(other: ItemStack) -> bool:
	return other != null and other.entity_id == entity_id and max_stack() > 1
