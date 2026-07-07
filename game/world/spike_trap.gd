class_name SpikeTrap
extends Area2D

## 가시 함정. 주기적으로 예고 후 가시가 튀어나와 밟은 플레이어에게 피해를 준다.

const WARN_TIME := 0.45

enum Phase { REST, WARN, ACTIVE }

@export var trap_id: StringName = &"spike_trap"

var damage := 12.0
var interval := 2.4
var active_time := 0.9

var _phase := Phase.REST
var _timer := 0.0

@onready var _spikes: Polygon2D = $Spikes


func _ready() -> void:
	var entity := GameDB.get_entity(trap_id)
	if entity != null:
		damage = _read_float(entity, "damage", damage)
		interval = _read_float(entity, "interval", interval)
		active_time = _read_float(entity, "active_time", active_time)
	_timer = randf_range(0.0, interval)
	_apply_phase()


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		match _phase:
			Phase.REST:
				_phase = Phase.WARN
				_timer = WARN_TIME
			Phase.WARN:
				_phase = Phase.ACTIVE
				_timer = active_time
			Phase.ACTIVE:
				_phase = Phase.REST
				_timer = interval
		_apply_phase()
	if _phase == Phase.ACTIVE:
		for body: Node2D in get_overlapping_bodies():
			if body.is_in_group("player") and body.has_method("take_damage"):
				body.call("take_damage", damage)


func _apply_phase() -> void:
	match _phase:
		Phase.REST:
			_spikes.visible = false
		Phase.WARN:
			_spikes.visible = true
			_spikes.scale = Vector2.ONE * 0.35
			_spikes.modulate = Color(1, 1, 1, 0.5)
		Phase.ACTIVE:
			_spikes.visible = true
			_spikes.scale = Vector2.ONE
			_spikes.modulate = Color.WHITE


func _read_float(entity: DataEntity, prop: String, fallback: float) -> float:
	var value: Variant = entity.get_value(prop)
	if value is float:
		return value
	if value is int:
		return float(value)
	return fallback
