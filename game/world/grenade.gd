class_name Grenade
extends Area2D

## 유탄. 일정 거리를 날아가거나 적에 닿으면 폭발해 범위 피해를 준다.

var direction := Vector2.RIGHT
var speed := 600.0
var damage := 25.0
var fuse_distance := 380.0
var aoe_radius := 90.0
var effect_type := ""
var effect_duration := 0.0
var effect_power := 0.0

var _travelled := 0.0
var _exploded := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	_travelled += speed * delta
	rotation += 9.0 * delta
	if _travelled >= fuse_distance:
		_explode()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy"):
		_explode()


func _explode() -> void:
	if _exploded:
		return
	_exploded = true
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		var body := node as Node2D
		if body == null or not body.has_method("take_damage"):
			continue
		if global_position.distance_to(body.global_position) <= aoe_radius:
			body.call("take_damage", damage)
			if not effect_type.is_empty() and body.has_method("apply_effect"):
				body.call("apply_effect", effect_type, effect_duration, effect_power)
	WorldFx.explosion(self, global_position, aoe_radius)
	queue_free()
