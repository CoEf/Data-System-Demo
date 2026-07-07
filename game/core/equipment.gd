class_name Equipment
extends RefCounted

## 장비창. 슬롯 이름은 "equipment" 카테고리의 slot ENUM 값과 일치해야 한다.

signal changed

const SLOTS: PackedStringArray = ["weapon", "armor", "accessory"]

var _equipped: Dictionary[String, ItemStack] = {}


static func slot_of(entity: DataEntity) -> String:
	if entity == null or not entity.has_category("equipment"):
		return ""
	return str(entity.get_value("slot"))


func get_equipped(slot: String) -> ItemStack:
	return _equipped.get(slot)


func set_equipped(slot: String, stack: ItemStack) -> void:
	if not SLOTS.has(slot):
		return
	if stack == null or stack.count <= 0:
		_equipped.erase(slot)
	else:
		_equipped[slot] = stack
	changed.emit()


func can_hold(slot: String, stack: ItemStack) -> bool:
	return stack != null and slot_of(stack.entity()) == slot


# ---------------------------------------------------------------- 세이브

func to_save_data() -> Dictionary:
	var out: Dictionary = {}
	for slot: String in _equipped:
		var stack := _equipped[slot]
		out[slot] = {"id": String(stack.entity_id), "count": stack.count}
	return out


func load_save_data(data: Dictionary) -> void:
	_equipped.clear()
	for slot: String in SLOTS:
		var entry: Variant = data.get(slot)
		if entry is Dictionary:
			_equipped[slot] = ItemStack.new(StringName(str(entry.get("id", ""))), int(entry.get("count", 1)))
	changed.emit()
