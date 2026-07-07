class_name EnemySpawner
extends Node2D

## 주기적으로 적을 생성해 max_alive 마리를 유지한다.
## 생성된 적은 "spawned_enemy" 그룹에 넣어 세이브 로드 시 정리한다.

const EnemyScene := preload("res://game/world/enemy.tscn")

@export var entity_id: StringName = &"slime"
@export var max_alive := 3
@export var spawn_interval := 6.0
@export var spawn_radius := 80.0

var _alive: Array[Enemy] = []
var _wait := 1.0


func _process(delta: float) -> void:
	for i in range(_alive.size() - 1, -1, -1):
		if not is_instance_valid(_alive[i]):
			_alive.remove_at(i)
	if _alive.size() >= max_alive:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = spawn_interval
	_spawn()


func _spawn() -> void:
	var enemy := EnemyScene.instantiate() as Enemy
	enemy.entity_id = entity_id
	enemy.add_to_group("spawned_enemy")
	add_child(enemy)
	enemy.global_position = global_position + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(10.0, spawn_radius)
	_alive.append(enemy)
