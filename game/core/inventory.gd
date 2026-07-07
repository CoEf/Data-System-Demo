class_name Inventory
extends RefCounted

## 고정 크기 슬롯 배열. 빈 슬롯은 null.
## 인벤토리/핫바 모두 이 클래스를 사용한다.

signal changed

var _slots: Array[ItemStack] = []


func _init(slot_count: int = 24) -> void:
	_slots.resize(slot_count)


func size() -> int:
	return _slots.size()


func slot_at(index: int) -> ItemStack:
	if index < 0 or index >= _slots.size():
		return null
	return _slots[index]


## count 가 0 이하인 스택은 빈 슬롯으로 정규화한다.
func set_stack(index: int, stack: ItemStack) -> void:
	if index < 0 or index >= _slots.size():
		return
	_slots[index] = stack if stack != null and stack.count > 0 else null
	changed.emit()


func take_all(index: int) -> ItemStack:
	var stack := slot_at(index)
	if stack != null:
		_slots[index] = null
		changed.emit()
	return stack


## 기존 스택에 합친 뒤 빈 슬롯에 넣는다. 넣지 못한 개수를 반환.
func add(id: StringName, amount: int) -> int:
	if id == &"" or amount <= 0:
		return 0
	var remaining := amount
	var cap := ItemStack.new(id, 1).max_stack()
	if cap > 1:
		for stack: ItemStack in _slots:
			if remaining <= 0:
				break
			if stack != null and stack.entity_id == id and stack.count < cap:
				var moved := mini(cap - stack.count, remaining)
				stack.count += moved
				remaining -= moved
	for i in _slots.size():
		if remaining <= 0:
			break
		if _slots[i] == null:
			var put := mini(cap, remaining)
			_slots[i] = ItemStack.new(id, put)
			remaining -= put
	if remaining != amount:
		changed.emit()
	return remaining


func add_stack(stack: ItemStack) -> int:
	return add(stack.entity_id, stack.count) if stack != null else 0


func count_of(id: StringName) -> int:
	var total := 0
	for stack: ItemStack in _slots:
		if stack != null and stack.entity_id == id:
			total += stack.count
	return total


## 앞 슬롯부터 지운다. 실제 제거한 개수를 반환.
func remove(id: StringName, amount: int) -> int:
	var remaining := amount
	for i in _slots.size():
		if remaining <= 0:
			break
		var stack := _slots[i]
		if stack != null and stack.entity_id == id:
			var taken := mini(stack.count, remaining)
			stack.count -= taken
			remaining -= taken
			if stack.count <= 0:
				_slots[i] = null
	if remaining != amount:
		changed.emit()
	return amount - remaining


## 슬롯 내용을 직접 수정한 뒤 UI 갱신이 필요할 때 호출.
func notify_changed() -> void:
	changed.emit()


# ---------------------------------------------------------------- 세이브

func to_save_data() -> Array:
	var out: Array = []
	for stack: ItemStack in _slots:
		if stack == null:
			out.append(null)
		else:
			out.append({"id": String(stack.entity_id), "count": stack.count})
	return out


func load_save_data(data: Array) -> void:
	for i in _slots.size():
		_slots[i] = null
		if i < data.size() and data[i] is Dictionary:
			var entry: Dictionary = data[i]
			_slots[i] = ItemStack.new(StringName(str(entry.get("id", ""))), int(entry.get("count", 1)))
	changed.emit()
