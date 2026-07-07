class_name Bullet
extends Area2D

## 투사체. 직선(gun) 외에 유도(homing)/파동 궤적(wave)을 지원하고
## 명중 시 상태이상(effect_*)을 적용할 수 있다.

const HOMING_SEARCH_RANGE := 520.0

var direction := Vector2.RIGHT
var speed := 900.0
var damage := 5.0
var homing := false
var turn_rate := 4.0
var wave := false
var wave_amplitude := 36.0
var wave_frequency := 4.0
var effect_type := ""
var effect_duration := 0.0
var effect_power := 0.0
var lifetime := 2.0
## 명중 대상 그룹. 플레이어 탄환은 "enemy", 보스 탄막은 "player".
var target_group := "enemy"

var _travelled := 0.0
var _base_position := Vector2.ZERO
# 생성자가 add_child 이후에 global_position 을 정하므로 첫 물리 프레임에 기준점을 잡는다.
var _initialized := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if not _initialized:
		_initialized = true
		_base_position = global_position
	if homing:
		_steer_to_target(delta)
	_base_position += direction * speed * delta
	_travelled += speed * delta
	if wave:
		var offset := direction.orthogonal() * sin(_travelled * 0.02 * wave_frequency) * wave_amplitude
		global_position = _base_position + offset
	else:
		global_position = _base_position
	rotation = direction.angle()
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _steer_to_target(delta: float) -> void:
	var target := _nearest_enemy()
	if target == null:
		return
	var desired := (target.global_position - global_position).angle()
	var diff := angle_difference(direction.angle(), desired)
	direction = direction.rotated(clampf(diff, -turn_rate * delta, turn_rate * delta))


func _nearest_enemy() -> Node2D:
	var nearest: Node2D = null
	var best := HOMING_SEARCH_RANGE
	for node: Node in get_tree().get_nodes_in_group(target_group):
		var body := node as Node2D
		if body == null or body.is_queued_for_deletion():
			continue
		var distance := global_position.distance_to(body.global_position)
		if distance < best:
			best = distance
			nearest = body
	return nearest


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group(target_group) or not body.has_method("take_damage"):
		return
	body.call("take_damage", damage)
	if not effect_type.is_empty() and body.has_method("apply_effect"):
		body.call("apply_effect", effect_type, effect_duration, effect_power)
	queue_free()
