class_name PushableBlock
extends CharacterBody2D

## 밀 수 있는 블록. 플레이어가 부딪히면 밀린다 (플레이어 쪽에서 push 호출).

const PUSH_SPEED := 60.0

var _push_dir := Vector2.ZERO


func push(direction: Vector2) -> void:
	_push_dir = direction


func _physics_process(_delta: float) -> void:
	velocity = _push_dir * PUSH_SPEED
	_push_dir = Vector2.ZERO
	move_and_slide()
