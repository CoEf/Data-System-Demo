class_name BuildMenu
extends PanelContainer

## 건설 모드일 때 좌측에 뜨는 건물 선택 메뉴.

var _buttons: Dictionary[StringName, Button] = {}

@onready var _rows: VBoxContainer = %BuildRows


func _ready() -> void:
	Builds.build_mode_changed.connect(_on_build_mode_changed)
	Builds.selection_changed.connect(_refresh)
	Items.inventory.changed.connect(_refresh)
	Items.hotbar.changed.connect(_refresh)
	visible = Builds.build_mode


func _on_build_mode_changed(active: bool) -> void:
	visible = active
	if active:
		_rebuild()


func _rebuild() -> void:
	for child in _rows.get_children():
		child.queue_free()
	_buttons.clear()
	for entity: DataEntity in Builds.buildables():
		var button := Button.new()
		button.toggle_mode = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.icon = entity.get_value("icon") as Texture2D
		button.expand_icon = true
		button.custom_minimum_size = Vector2(0, 34)
		button.pressed.connect(func() -> void: Builds.selected_id = entity.id)
		_rows.add_child(button)
		_buttons[entity.id] = button
	_refresh()


func _refresh() -> void:
	for id: StringName in _buttons:
		var entity := GameDB.get_entity(id)
		var button := _buttons[id]
		if not is_instance_valid(button) or entity == null:
			continue
		var cost := Builds.cost_of(entity)
		button.text = "%s   (%s)" % [entity.display_name, ItemRequirement.describe(cost)]
		button.button_pressed = id == Builds.selected_id
		button.modulate = Color.WHITE if ItemRequirement.has_all(cost) else Color(1, 0.6, 0.55)
