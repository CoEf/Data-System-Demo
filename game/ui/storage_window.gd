class_name StorageWindow
extends PanelContainer

## 보관함 창. 어떤 Inventory 든 열 수 있고,
## 커서 시스템(Items.slot_clicked)을 그대로 써서 인벤토리와 아이템을 주고받는다.

const SlotScene := preload("res://game/ui/item_slot_ui.tscn")

var _storage: Inventory
var _slots: Array[ItemSlotUI] = []

@onready var _title: Label = %StorageTitle
@onready var _grid: GridContainer = %StorageGrid


func open(storage: Inventory, title: String) -> void:
	if _storage != null and _storage.changed.is_connected(_refresh):
		_storage.changed.disconnect(_refresh)
	_storage = storage
	_storage.changed.connect(_refresh)
	_title.text = title
	for child in _grid.get_children():
		child.queue_free()
	_slots.clear()
	for i in _storage.size():
		var slot := SlotScene.instantiate() as ItemSlotUI
		_grid.add_child(slot)
		slot.left_clicked.connect(Items.slot_clicked.bind(_storage, i))
		slot.right_clicked.connect(Items.slot_right_clicked.bind(_storage, i))
		_slots.append(slot)
	_refresh()
	visible = true


func close() -> void:
	if _storage != null and _storage.changed.is_connected(_refresh):
		_storage.changed.disconnect(_refresh)
	_storage = null
	visible = false


func _refresh() -> void:
	if _storage == null:
		return
	for i in _slots.size():
		_slots[i].display(_storage.slot_at(i))
