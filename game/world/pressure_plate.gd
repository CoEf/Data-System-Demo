class_name PressurePlate
extends Area2D

## 압력판. 블록("pushable")이나 플레이어가 올라가면 연결된 문을 연다.

@export var door_path: NodePath
## true 면 한 번 눌리면 계속 열려 있는다.
@export var stay_open := false

var _pressed := false

@onready var _visual: Polygon2D = $Visual


func _physics_process(_delta: float) -> void:
	var now := false
	for body: Node2D in get_overlapping_bodies():
		if body.is_in_group("pushable") or body.is_in_group("player"):
			now = true
			break
	if now == _pressed:
		return
	if not now and stay_open and _pressed:
		return
	_pressed = now
	_visual.color = Color(0.4, 0.85, 0.5) if _pressed else Color(0.45, 0.42, 0.38)
	var door := get_node_or_null(door_path)
	if door == null:
		return
	if _pressed and door.has_method("open"):
		door.call("open")
	elif not _pressed and door.has_method("close"):
		door.call("close")
