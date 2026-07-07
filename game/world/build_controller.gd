class_name BuildController
extends Node2D

## 건설 모드 조작. B 로 토글, 고스트 미리보기를 그리드에 스냅해 표시하고
## 좌클릭 설치 / 우클릭 철거 / ESC 종료를 처리한다.

const OK_COLOR := Color(0.4, 1.0, 0.5, 0.45)
const BAD_COLOR := Color(1.0, 0.35, 0.35, 0.45)

@onready var _ghost: Polygon2D = $Ghost


func _process(_delta: float) -> void:
	var active := Builds.build_mode and Builds.selected_id != &"" and not Items.ui_open
	_ghost.visible = active
	if not active:
		return
	var cell := Builds.world_to_cell(get_global_mouse_position())
	_ghost.global_position = Builds.cell_to_world(cell)
	var entity := GameDB.get_entity(Builds.selected_id)
	_ghost.color = OK_COLOR if Builds.can_place(entity, cell) else BAD_COLOR


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_build"):
		Builds.build_mode = not Builds.build_mode
		get_viewport().set_input_as_handled()
		return
	if not Builds.build_mode or Items.ui_open:
		return
	if event.is_action_pressed("ui_cancel"):
		Builds.build_mode = false
		get_viewport().set_input_as_handled()
		return
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or Items.cursor != null:
		return
	var cell := Builds.world_to_cell(get_global_mouse_position())
	if button.button_index == MOUSE_BUTTON_LEFT:
		Builds.place(Builds.selected_id, cell)
		get_viewport().set_input_as_handled()
	elif button.button_index == MOUSE_BUTTON_RIGHT and Builds.piece_at(cell) != null:
		Builds.demolish(cell)
		get_viewport().set_input_as_handled()
