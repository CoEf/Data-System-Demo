class_name Enemy
extends CharacterBody2D

## 데이터 기반 적. entity_id 로 "enemy" 카테고리 엔티티에서 스탯을 읽는다.
## ai_type 에 따라 행동이 달라지고, 죽으면 "loot" 드롭 테이블로 골드/아이템을 떨군다.
##
## ai_type: chaser(추격) / shooter(원거리 사격) / dasher(돌진) /
##          exploder(자폭) / splitter(사망 시 분열) / tank(넉백 저항)

const BulletScene := preload("res://game/world/bullet.tscn")
const DASH_TELEGRAPH := 0.5
const DASH_DURATION := 0.45
const DASH_SPEED_MULT := 3.5
const DASH_TRIGGER_RANGE := 250.0
const EXPLODE_TRIGGER_RANGE := 64.0
const EXPLODE_FUSE := 0.7
const EXPLODE_RADIUS := 90.0

@export var entity_id: StringName = &"slime"

## 접촉 공격 거리. 몸집이 큰 보스는 늘려 잡는다.
var contact_range := 30.0
var ai_type := "chaser"
var shot_speed := 420.0
var shoot_range := 260.0
var split_id: StringName = &""
var split_count := 2

var max_health := 30.0
var health := 30.0
var move_speed := 100.0
var damage := 5.0
var attack_cooldown := 1.0
var aggro_range := 220.0

var _dead := false
var _attack_wait := 0.0
var _wander := Vector2.ZERO
var _wander_wait := 0.0
var _status := StatusEffects.new()
var _knockback := Vector2.ZERO
## dasher 전용: 0=평소 1=예고 2=돌진.
var _dash_phase := 0
var _dash_timer := 0.0
var _dash_cooldown := 0.0
var _dash_dir := Vector2.ZERO
## exploder 전용: 0 이상이면 자폭 카운트다운 중.
var _fuse := -1.0

@onready var _visual: Polygon2D = $Visual


func _ready() -> void:
	var entity := GameDB.get_entity(entity_id)
	if entity == null:
		push_warning("Enemy: 엔티티가 없습니다: %s (create_world_data.gd 실행 필요)" % entity_id)
	else:
		max_health = _read_float(entity, "max_health", max_health)
		move_speed = _read_float(entity, "move_speed", move_speed)
		damage = _read_float(entity, "damage", damage)
		attack_cooldown = _read_float(entity, "attack_cooldown", attack_cooldown)
		aggro_range = _read_float(entity, "aggro_range", aggro_range)
		var color: Variant = entity.get_value("color")
		if color is Color:
			_visual.color = color
		var type: Variant = entity.get_value("ai_type")
		if type is String and not type.is_empty():
			ai_type = type
		shot_speed = _read_float(entity, "shot_speed", shot_speed)
		shoot_range = _read_float(entity, "shoot_range", shoot_range)
		var split: Variant = entity.get_value("split_id")
		if split is String:
			split_id = StringName(split.strip_edges())
		split_count = int(_read_float(entity, "split_count", float(split_count)))
	health = max_health


func _physics_process(delta: float) -> void:
	_attack_wait = maxf(0.0, _attack_wait - delta)
	var burn_damage := _status.tick(delta)
	if burn_damage > 0.0:
		take_damage(burn_damage, true)
	if _dead:
		return
	_visual.self_modulate = _status.tint()
	velocity = _compute_velocity(delta) * _status.speed_multiplier() + _knockback
	_knockback = _knockback.move_toward(Vector2.ZERO, 900.0 * delta)
	move_and_slide()


## 이동 AI. 보스 등 하위 클래스가 재정의한다.
func _compute_velocity(delta: float) -> Vector2:
	var player := Items.player
	match ai_type:
		"shooter":
			return _shooter_velocity(delta, player)
		"dasher":
			return _dasher_velocity(delta, player)
		"exploder":
			return _exploder_velocity(delta, player)
	# chaser / tank / splitter 는 기본 추격.
	return _chase_velocity(delta, player)


func _chase_velocity(delta: float, player: Node2D) -> Vector2:
	if player != null and global_position.distance_to(player.global_position) <= aggro_range:
		var to_player := player.global_position - global_position
		_try_contact_attack(player, to_player.length())
		return to_player.normalized() * move_speed
	return _wander_velocity(delta)


func _wander_velocity(delta: float) -> Vector2:
	_wander_wait -= delta
	if _wander_wait <= 0.0:
		_wander_wait = randf_range(1.5, 3.0)
		if randf() < 0.7:
			_wander = Vector2.RIGHT.rotated(randf() * TAU) * move_speed * 0.3
		else:
			_wander = Vector2.ZERO
	return _wander


## 사거리를 유지하며 탄환을 쏜다. 너무 가까우면 물러난다.
func _shooter_velocity(delta: float, player: Node2D) -> Vector2:
	if player == null:
		return _wander_velocity(delta)
	var distance := global_position.distance_to(player.global_position)
	if distance > aggro_range:
		return _wander_velocity(delta)
	if _attack_wait <= 0.0 and distance <= shoot_range * 1.1:
		_shoot_at(player)
		_attack_wait = attack_cooldown
	var direction := (player.global_position - global_position).normalized()
	if distance > shoot_range:
		return direction * move_speed
	if distance < shoot_range * 0.55:
		return -direction * move_speed
	return Vector2.ZERO


## 예고 후 빠르게 돌진한다.
func _dasher_velocity(delta: float, player: Node2D) -> Vector2:
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	if _dash_phase == 1:
		_dash_timer -= delta
		if _dash_timer <= 0.0:
			_dash_phase = 2
			_dash_timer = DASH_DURATION
			if player != null:
				_dash_dir = (player.global_position - global_position).normalized()
		return Vector2.ZERO
	if _dash_phase == 2:
		_dash_timer -= delta
		if player != null:
			_try_contact_attack(player, global_position.distance_to(player.global_position))
		if _dash_timer <= 0.0:
			_dash_phase = 0
			_dash_cooldown = attack_cooldown * 3.0
		return _dash_dir * move_speed * DASH_SPEED_MULT
	if player == null or global_position.distance_to(player.global_position) > aggro_range:
		return _wander_velocity(delta)
	var distance := global_position.distance_to(player.global_position)
	if distance < DASH_TRIGGER_RANGE and _dash_cooldown <= 0.0:
		_dash_phase = 1
		_dash_timer = DASH_TELEGRAPH
		_visual.modulate = Color(1.8, 1.4, 1.2)
		var tween := create_tween()
		tween.tween_property(_visual, "modulate", Color.WHITE, DASH_TELEGRAPH)
		return Vector2.ZERO
	_try_contact_attack(player, distance)
	return (player.global_position - global_position).normalized() * move_speed


## 플레이어에게 붙어 자폭한다.
func _exploder_velocity(delta: float, player: Node2D) -> Vector2:
	if _fuse >= 0.0:
		_fuse -= delta
		# 자폭 직전 빠르게 점멸.
		_visual.modulate = Color(2.0, 0.6, 0.5) if fmod(_fuse, 0.16) < 0.08 else Color.WHITE
		if _fuse <= 0.0:
			_explode(player)
			return Vector2.ZERO
		if player != null:
			return (player.global_position - global_position).normalized() * move_speed * 0.25
		return Vector2.ZERO
	if player == null or global_position.distance_to(player.global_position) > aggro_range:
		return _wander_velocity(delta)
	if global_position.distance_to(player.global_position) < EXPLODE_TRIGGER_RANGE:
		_fuse = EXPLODE_FUSE
	return (player.global_position - global_position).normalized() * move_speed


func _shoot_at(player: Node2D) -> void:
	var bullet := BulletScene.instantiate() as Bullet
	bullet.target_group = "player"
	bullet.damage = damage
	bullet.speed = shot_speed
	bullet.direction = (player.global_position - global_position).normalized()
	bullet.modulate = Color(1.0, 0.55, 0.5)
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = global_position + bullet.direction * 18.0


func _explode(player: Node2D) -> void:
	WorldFx.explosion(self, global_position, EXPLODE_RADIUS, Color(1.0, 0.55, 0.3, 0.55))
	if player != null and player.has_method("take_damage"):
		if global_position.distance_to(player.global_position) <= EXPLODE_RADIUS:
			player.call("take_damage", damage)
	_die()


func _try_contact_attack(player: Node2D, distance: float) -> void:
	if distance <= contact_range and _attack_wait <= 0.0 and player.has_method("take_damage"):
		player.call("take_damage", damage)
		_attack_wait = attack_cooldown


func take_damage(amount: float, from_effect := false) -> void:
	if _dead:
		return
	health -= amount
	var color := Color(1.0, 0.6, 0.25) if from_effect else Color(1.0, 0.55, 0.4)
	WorldFx.float_text(self, global_position + Vector2(0, -26), str(int(round(amount))), color)
	if not from_effect:
		_visual.modulate = Color(1.6, 0.5, 0.5)
		var tween := create_tween()
		tween.tween_property(_visual, "modulate", Color.WHITE, 0.25)
	if health <= 0.0:
		_die()


func apply_effect(type: String, duration: float, power: float) -> void:
	_status.apply(type, duration, power)


func apply_knockback(impulse: Vector2) -> void:
	# tank 타입은 넉백에 거의 밀리지 않는다.
	_knockback = impulse * (0.15 if ai_type == "tank" else 1.0)


func _die() -> void:
	_dead = true
	Quests.notify_kill(entity_id)
	_drop_loot()
	if split_id != &"" and split_count > 0 and GameDB.get_entity(split_id) != null:
		# 물리 충돌 신호 중에도 죽을 수 있으므로 분열체 생성은 지연시킨다.
		_spawn_splits.call_deferred()
	queue_free()


func _spawn_splits() -> void:
	var parent := get_parent()
	if parent == null:
		return
	# 자기 씬을 스크립트에서 preload 하면 순환 참조가 되므로 지연 로드한다.
	var scene: PackedScene = load("res://game/world/enemy.tscn")
	for i in split_count:
		var child := scene.instantiate() as Enemy
		child.entity_id = split_id
		child.add_to_group("spawned_enemy")
		parent.add_child(child)
		child.global_position = global_position + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(18.0, 38.0)
		child.aggro_range = maxf(child.aggro_range, aggro_range)


func _drop_loot() -> void:
	var entity := GameDB.get_entity(entity_id)
	if entity == null or not entity.has_category("loot"):
		return
	var gold_min := int(_read_float(entity, "gold_min", 0.0))
	var gold_max := int(_read_float(entity, "gold_max", 0.0))
	if gold_max > 0:
		var gold := randi_range(gold_min, gold_max)
		if gold > 0:
			Items.gold += gold
			WorldFx.float_text(self, global_position + Vector2(0, -10), "+%d G" % gold, Color(1.0, 0.85, 0.4))
	var scene := get_tree().current_scene
	if scene == null or not scene.has_method("spawn_world_item"):
		return
	# loot_table 형식: "아이템id:개수:확률, ..." 예) "health_potion:1:0.5"
	for part: String in str(entity.get_value("loot_table")).split(",", false):
		var fields := part.strip_edges().split(":", false)
		if fields.is_empty():
			continue
		var count := maxi(1, fields[1].to_int()) if fields.size() > 1 else 1
		var chance := fields[2].to_float() if fields.size() > 2 else 1.0
		if randf() <= chance:
			var toss := Vector2.RIGHT.rotated(randf() * TAU) * randf_range(60.0, 120.0)
			scene.call("spawn_world_item", StringName(fields[0]), count, global_position, toss, 0.4)


func _read_float(entity: DataEntity, prop: String, fallback: float) -> float:
	var value: Variant = entity.get_value(prop)
	if value is float:
		return value
	if value is int:
		return float(value)
	return fallback
