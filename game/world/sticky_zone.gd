class_name StickyZone
extends Area2D

## 끈적이 장판. 위에 있는 동안 플레이어를 감속시키고 적에게도 짧은 감속을 건다.

@export var trap_id: StringName = &"sticky_patch"

var slow_factor := 0.45


func _ready() -> void:
	var entity := GameDB.get_entity(trap_id)
	if entity != null:
		var value: Variant = entity.get_value("slow_factor")
		if value is float:
			slow_factor = clampf(value, 0.1, 1.0)


func _physics_process(_delta: float) -> void:
	for body: Node2D in get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("apply_slow"):
			body.call("apply_slow", slow_factor)
		elif body.is_in_group("enemy") and body.has_method("apply_effect"):
			body.call("apply_effect", "freeze", 0.15, 1.0 - slow_factor)
