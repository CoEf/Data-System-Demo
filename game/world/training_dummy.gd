class_name TrainingDummy
extends StaticBody2D

## 무기 테스트용 허수아비. 체력이 다하면 잠시 후 부활한다.

@export var max_health := 60
## 퀘스트 kill 목표에서 참조하는 대상 id.
@export var kill_id: StringName = &"dummy"

var health: int
var _status := StatusEffects.new()

@onready var _visual: Polygon2D = $Visual
@onready var _hp_label: Label = $HpLabel


func _ready() -> void:
	health = max_health
	_refresh_label()


func _process(delta: float) -> void:
	var burn_damage := _status.tick(delta)
	if burn_damage > 0.0:
		take_damage(burn_damage)
	_visual.self_modulate = _status.tint()


func apply_effect(type: String, duration: float, power: float) -> void:
	_status.apply(type, duration, power)


func take_damage(amount: float) -> void:
	health -= int(round(amount))
	WorldFx.float_text(self, global_position + Vector2(0, -44), str(int(round(amount))))
	_flash()
	if health <= 0:
		Quests.notify_kill(kill_id)
		health = max_health
	_refresh_label()


func _flash() -> void:
	_visual.modulate = Color(1.6, 0.5, 0.5)
	var tween := create_tween()
	tween.tween_property(_visual, "modulate", Color.WHITE, 0.25)


func _refresh_label() -> void:
	_hp_label.text = "%d / %d" % [health, max_health]
