class_name PuzzleDoor
extends StaticBody2D

## 압력판 등으로 여닫는 문. 열리면 통행 가능해지고 반투명해진다.

@onready var _shape: CollisionShape2D = $CollisionShape2D


func open() -> void:
	_shape.set_deferred("disabled", true)
	modulate = Color(1, 1, 1, 0.25)


func close() -> void:
	_shape.set_deferred("disabled", false)
	modulate = Color.WHITE
