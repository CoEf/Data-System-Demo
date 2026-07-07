class_name DungeonPortal
extends Area2D

## 던전 입구. F 로 입장하면 아레나로 이동한다.

@export var dungeon_id: StringName = &""

var _player_near := false

@onready var _visual: Polygon2D = $Visual
@onready var _prompt: Label = $Prompt


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_refresh()


func _process(delta: float) -> void:
	_visual.rotation += delta * 1.5


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	Dungeons.enter(dungeon_id, global_position + Vector2(0, 60))


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = true
		_refresh()


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = false
		_refresh()


func _refresh() -> void:
	var entity := GameDB.get_entity(dungeon_id)
	var portal_name := entity.display_name if entity != null else String(dungeon_id)
	_prompt.text = "%s [F: 입장]" % portal_name if _player_near else portal_name
	_prompt.modulate = Color(1, 0.9, 0.4) if _player_near else Color(1, 1, 1, 0.8)