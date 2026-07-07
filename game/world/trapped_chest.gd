class_name TrappedChest
extends Area2D

## 수상한 상자. 열면(F) 전리품을 떨구지만 매복 몬스터가 튀어나온다.

const EnemyScene := preload("res://game/world/enemy.tscn")

@export var trap_id: StringName = &"trapped_chest"

var _player_near := false
var _opened := false

@onready var _lid: Polygon2D = $Lid
@onready var _prompt: Label = $Prompt


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if _opened or not _player_near or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	_open()


func _open() -> void:
	_opened = true
	var entity := GameDB.get_entity(trap_id)
	if entity != null:
		_spawn_ambush(entity)
		_drop_loot(entity)
	_lid.position.y = -16.0
	_lid.rotation = -0.5
	_refresh()
	WorldFx.float_text(self, global_position + Vector2(0, -40), "매복이다!", Color(1, 0.5, 0.4))


func _spawn_ambush(entity: DataEntity) -> void:
	var spawn_id := StringName(str(entity.get_value("spawn_id")).strip_edges())
	if GameDB.get_entity(spawn_id) == null:
		return
	var count_value: Variant = entity.get_value("spawn_count")
	var count := maxi(1, count_value) if count_value is int else 2
	for i in count:
		var enemy := EnemyScene.instantiate() as Enemy
		enemy.entity_id = spawn_id
		enemy.add_to_group("spawned_enemy")
		get_tree().current_scene.add_child(enemy)
		enemy.global_position = global_position + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(30.0, 60.0)
		enemy.aggro_range = maxf(enemy.aggro_range, 500.0)


func _drop_loot(entity: DataEntity) -> void:
	var scene := get_tree().current_scene
	if scene == null or not scene.has_method("spawn_world_item"):
		return
	for part: String in str(entity.get_value("loot_table")).split(",", false):
		var fields := part.strip_edges().split(":", false)
		if fields.is_empty():
			continue
		var count := maxi(1, fields[1].to_int()) if fields.size() > 1 else 1
		var chance := fields[2].to_float() if fields.size() > 2 else 1.0
		if randf() <= chance:
			var toss := Vector2.RIGHT.rotated(randf() * TAU) * randf_range(50.0, 110.0)
			scene.call("spawn_world_item", StringName(fields[0]), count, global_position, toss, 0.6)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = true
		_refresh()


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = false
		_refresh()


func _refresh() -> void:
	if _opened:
		_prompt.visible = false
		return
	_prompt.visible = _player_near
	_prompt.text = "수상한 상자 [F]"