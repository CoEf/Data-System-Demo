class_name InventoryScreen
extends CenterContainer

## 인벤토리 + 장비창. 그리드 슬롯은 인벤토리 크기에 맞춰 생성한다.

const SlotScene := preload("res://game/ui/item_slot_ui.tscn")
const EQUIP_SLOT_NAMES: Dictionary[String, String] = {
	"weapon": "무기",
	"armor": "방어구",
	"accessory": "장신구",
}

const STAT_LABELS: Dictionary[String, String] = {
	"strength": "힘",
	"vitality": "활력",
	"agility": "민첩",
}

var _grid_slots: Array[ItemSlotUI] = []
var _equip_slots: Dictionary[String, ItemSlotUI] = {}

@onready var _grid: GridContainer = %InventoryGrid
@onready var _equip_box: VBoxContainer = %EquipSlotBox
@onready var _stats_box: VBoxContainer = %StatsBox


func _ready() -> void:
	for i in Items.inventory.size():
		var slot := SlotScene.instantiate() as ItemSlotUI
		_grid.add_child(slot)
		slot.left_clicked.connect(Items.slot_clicked.bind(Items.inventory, i))
		slot.right_clicked.connect(Items.slot_right_clicked.bind(Items.inventory, i))
		_grid_slots.append(slot)
	for slot_name: String in Equipment.SLOTS:
		var slot := SlotScene.instantiate() as ItemSlotUI
		_equip_box.add_child(slot)
		slot.set_hint(EQUIP_SLOT_NAMES.get(slot_name, slot_name))
		slot.left_clicked.connect(Items.equipment_slot_clicked.bind(slot_name))
		slot.right_clicked.connect(Items.equipment_slot_right_clicked.bind(slot_name))
		_equip_slots[slot_name] = slot
	Items.inventory.changed.connect(_refresh_inventory)
	Items.equipment.changed.connect(_refresh_equipment)
	Stats.stats_changed.connect(_refresh_stats)
	_refresh_inventory()
	_refresh_equipment()
	_refresh_stats()


func _refresh_inventory() -> void:
	for i in _grid_slots.size():
		_grid_slots[i].display(Items.inventory.slot_at(i))


func _refresh_equipment() -> void:
	for slot_name: String in _equip_slots:
		_equip_slots[slot_name].display(Items.equipment.get_equipped(slot_name))


func _refresh_stats() -> void:
	for child in _stats_box.get_children():
		child.queue_free()
	_add_stat_line("최대 체력  %d" % Stats.max_health())
	_add_stat_line("공격력 보너스  +%.0f" % Stats.attack_bonus())
	_add_stat_line("이동 속도  %.0f" % Stats.move_speed())
	for stat: String in Stats.STAT_KEYS:
		var bonus := Stats.equipment_bonus(stat) + Stats.buff_bonus(stat)
		var text := "%s  %.0f" % [STAT_LABELS.get(stat, stat), Stats.total(stat)]
		if bonus != 0.0:
			text += "  (+%.0f)" % bonus
		_add_stat_line(text)
	for buff: Variant in Stats.active_buffs():
		var line := _add_stat_line("%s +%.0f  (%.0f초)" % [
			STAT_LABELS.get(buff.stat, buff.stat), buff.amount, buff.time_left,
		])
		line.modulate = Color(0.6, 1.0, 0.7)


func _add_stat_line(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 12)
	_stats_box.add_child(label)
	return label
