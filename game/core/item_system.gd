extends Node

## 아이템 시스템 전역 상태 (오토로드 "Items").
## 인벤토리/핫바/장비/커서(드래그)/골드와 모든 조작 규칙을 한곳에서 관리한다.
## UI 는 표시와 클릭 전달만 담당한다.
##
## 드래그 규칙: 슬롯 좌클릭 → 커서로 집기 / 커서 상태에서 슬롯 좌클릭 → 놓기(교체·병합)
##             커서 상태에서 UI 밖 좌클릭 → 월드에 드롭 (GameUI 가 처리)

signal cursor_changed
signal gold_changed(gold: int)
signal hotbar_selection_changed(index: int)
signal item_drop_requested(stack: ItemStack)
signal shop_requested(stock: Array[StringName])

const INVENTORY_SIZE := 24
const HOTBAR_SIZE := 5
const SELL_RATE := 0.5

var inventory := Inventory.new(INVENTORY_SIZE)
var hotbar := Inventory.new(HOTBAR_SIZE)
var equipment := Equipment.new()
## 마우스 커서에 들려 있는 스택 (드래그 중이 아니면 null).
var cursor: ItemStack:
	set(value):
		cursor = value if value != null and value.count > 0 else null
		cursor_changed.emit()
var selected_hotbar := 0:
	set(value):
		selected_hotbar = clampi(value, 0, HOTBAR_SIZE - 1)
		hotbar_selection_changed.emit(selected_hotbar)
var gold := 1000:
	set(value):
		gold = maxi(0, value)
		gold_changed.emit(gold)
var player: Node2D
## 인벤토리/상점 등 창이 열려 있으면 true. 공격 입력 차단용.
var ui_open := false
var shop_open := false
## 상점 할인율 (호감도). 상점을 연 NPC 가 설정한다.
var shop_discount := 0.0


# ---------------------------------------------------------------- 슬롯 클릭 (드래그)

## 좌클릭: 커서가 비었으면 집고, 들고 있으면 놓기/병합/교체.
func slot_clicked(inv: Inventory, index: int) -> void:
	var stack := inv.slot_at(index)
	if cursor == null:
		if stack != null:
			inv.set_stack(index, null)
			cursor = stack
		return
	if stack == null:
		inv.set_stack(index, cursor)
		cursor = null
	elif stack.can_merge_with(cursor):
		var moved := mini(stack.max_stack() - stack.count, cursor.count)
		stack.count += moved
		cursor.count -= moved
		inv.set_stack(index, stack)
		cursor = cursor
	else:
		inv.set_stack(index, cursor)
		cursor = stack


## 우클릭: 상점 열림 → 판매 / 장비 → 장착 / 소비 아이템 → 사용.
func slot_right_clicked(inv: Inventory, index: int) -> void:
	if cursor != null:
		return
	var stack := inv.slot_at(index)
	if stack == null:
		return
	if shop_open:
		_sell_one(inv, index)
		return
	var entity := stack.entity()
	if entity == null:
		return
	if entity.has_category("equipment"):
		_equip_from(inv, index)
	elif entity.has_category("consumable"):
		_consume_from(inv, index)


func equipment_slot_clicked(slot: String) -> void:
	var current := equipment.get_equipped(slot)
	if cursor == null:
		if current != null:
			equipment.set_equipped(slot, null)
			cursor = current
		return
	if not equipment.can_hold(slot, cursor):
		return
	equipment.set_equipped(slot, ItemStack.new(cursor.entity_id, 1))
	cursor.count -= 1
	if cursor.count <= 0:
		cursor = current
	else:
		cursor = cursor
		if current != null:
			_give_or_drop(current)


## 장비창 우클릭: 해제 후 인벤토리로.
func equipment_slot_right_clicked(slot: String) -> void:
	if cursor != null:
		return
	var stack := equipment.get_equipped(slot)
	if stack == null:
		return
	var leftover := inventory.add(stack.entity_id, stack.count)
	if leftover <= 0:
		equipment.set_equipped(slot, null)
	else:
		stack.count = leftover
		equipment.set_equipped(slot, stack)


# ---------------------------------------------------------------- 사용/장착

func _equip_from(inv: Inventory, index: int) -> void:
	var stack := inv.slot_at(index)
	var slot := Equipment.slot_of(stack.entity())
	if slot.is_empty():
		return
	var previous := equipment.get_equipped(slot)
	equipment.set_equipped(slot, ItemStack.new(stack.entity_id, 1))
	stack.count -= 1
	inv.set_stack(index, stack)
	if previous != null:
		if inv.slot_at(index) == null:
			inv.set_stack(index, previous)
		else:
			_give_or_drop(previous)


func _consume_from(inv: Inventory, index: int) -> void:
	var stack := inv.slot_at(index)
	var used: Variant = stack.entity().call_category("consumable", "use", [player])
	if used != true:
		return
	stack.count -= 1
	inv.set_stack(index, stack)


# ---------------------------------------------------------------- 월드 연동

## 넣고 남은 개수를 stack.count 에 남긴다. 전부 넣었으면 true.
func pick_up(stack: ItemStack) -> bool:
	if stack == null or stack.count <= 0:
		return true
	var leftover := hotbar.add(stack.entity_id, stack.count)
	if leftover > 0:
		leftover = inventory.add(stack.entity_id, leftover)
	stack.count = leftover
	return leftover == 0


func drop_cursor() -> void:
	if cursor == null:
		return
	var stack := cursor
	cursor = null
	request_drop(stack)


func request_drop(stack: ItemStack) -> void:
	if stack != null and stack.count > 0:
		item_drop_requested.emit(stack)


## 인벤토리에 넣고, 가득 차면 월드에 떨군다.
func _give_or_drop(stack: ItemStack) -> void:
	var leftover := inventory.add(stack.entity_id, stack.count)
	if leftover > 0:
		request_drop(ItemStack.new(stack.entity_id, leftover))


## 퀘스트 보상 등 외부 시스템의 아이템 지급용.
func give_item(id: StringName, amount: int) -> void:
	if amount > 0:
		_give_or_drop(ItemStack.new(id, amount))


func count_item(id: StringName) -> int:
	return hotbar.count_of(id) + inventory.count_of(id)


## 인벤토리 → 핫바 순으로 제거. 실제 제거한 개수를 반환.
func remove_item(id: StringName, amount: int) -> int:
	var removed := inventory.remove(id, amount)
	if removed < amount:
		removed += hotbar.remove(id, amount - removed)
	return removed


# ---------------------------------------------------------------- 상점

func buy(id: StringName) -> void:
	var entity := GameDB.get_entity(id)
	if entity == null:
		return
	var price := discounted_price(entity)
	if price <= 0 or gold < price:
		return
	gold -= price
	_give_or_drop(ItemStack.new(id, 1))


## 호감도 할인이 적용된 구매 가격.
func discounted_price(entity: DataEntity) -> int:
	var price := _price_of(entity)
	if price <= 0:
		return price
	return maxi(1, ceili(price * (1.0 - shop_discount)))


func _sell_one(inv: Inventory, index: int) -> void:
	var stack := inv.slot_at(index)
	var price := _price_of(stack.entity())
	if price <= 0:
		return
	gold += maxi(1, int(price * SELL_RATE))
	stack.count -= 1
	inv.set_stack(index, stack)


func _price_of(entity: DataEntity) -> int:
	if entity == null:
		return 0
	var value: Variant = entity.get_value("price")
	return value if value is int else 0


# ---------------------------------------------------------------- 세이브

func to_save_data() -> Dictionary:
	var cursor_data: Variant = null
	if cursor != null:
		cursor_data = {"id": String(cursor.entity_id), "count": cursor.count}
	return {
		"inventory": inventory.to_save_data(),
		"hotbar": hotbar.to_save_data(),
		"equipment": equipment.to_save_data(),
		"gold": gold,
		"selected_hotbar": selected_hotbar,
		"cursor": cursor_data,
	}


func load_save_data(data: Dictionary) -> void:
	inventory.load_save_data(data.get("inventory", []))
	hotbar.load_save_data(data.get("hotbar", []))
	equipment.load_save_data(data.get("equipment", {}))
	gold = int(data.get("gold", 0))
	selected_hotbar = int(data.get("selected_hotbar", 0))
	var cursor_data: Variant = data.get("cursor")
	if cursor_data is Dictionary:
		cursor = ItemStack.new(StringName(str(cursor_data.get("id", ""))), int(cursor_data.get("count", 1)))
	else:
		cursor = null


# ---------------------------------------------------------------- 무기

## 핫바 선택 슬롯이 무기면 그것을, 아니면 장비창의 무기를 사용한다.
func get_active_weapon() -> DataEntity:
	var stack := hotbar.slot_at(selected_hotbar)
	if stack != null:
		var entity := stack.entity()
		if entity != null and entity.has_category("weapon"):
			return entity
	var equipped := equipment.get_equipped("weapon")
	if equipped != null:
		var entity := equipped.entity()
		if entity != null and entity.has_category("weapon"):
			return entity
	return null
