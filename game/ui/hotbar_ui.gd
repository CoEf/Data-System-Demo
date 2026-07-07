class_name HotbarUI
extends HBoxContainer

## 화면 하단 핫바. 슬롯 수는 Items.hotbar 크기에 맞춰 생성한다.

const SlotScene := preload("res://game/ui/item_slot_ui.tscn")

var _slots: Array[ItemSlotUI] = []


func _ready() -> void:
	for i in Items.hotbar.size():
		var slot := SlotScene.instantiate() as ItemSlotUI
		add_child(slot)
		slot.set_hint(str(i + 1))
		slot.left_clicked.connect(Items.slot_clicked.bind(Items.hotbar, i))
		slot.right_clicked.connect(Items.slot_right_clicked.bind(Items.hotbar, i))
		_slots.append(slot)
	Items.hotbar.changed.connect(_refresh)
	Items.hotbar_selection_changed.connect(func(_index: int) -> void: _refresh())
	_refresh()


func _refresh() -> void:
	for i in _slots.size():
		_slots[i].display(Items.hotbar.slot_at(i))
		_slots[i].set_selected(i == Items.selected_hotbar)
