class_name DungeonExit
extends Area2D

## 던전 출구. F 로 입구 앞으로 귀환한다. 클리어 전에도 도망칠 수 있다.

var _player_near := false

@onready var _visual: Polygon2D = $Visual
@onready var _prompt: Label = $Prompt


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_refresh()


func _process(delta: float) -> void:
	_visual.rotation -= delta * 1.5


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	Dungeons.exit_dungeon()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = true
		_refresh()


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = false
		_refresh()


func _refresh() -> void:
	_prompt.text = "나가기 [F]" if _player_near else "출구"
	_prompt.modulate = Color(1, 0.9, 0.4) if _player_near else Color(1, 1, 1, 0.8)