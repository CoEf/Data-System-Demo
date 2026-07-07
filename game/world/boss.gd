class_name Boss
extends Enemy

## 보스. "boss" 카테고리 데이터로 페이즈/패턴 수치를 정의한다.
## 패턴: 돌진(charge) / 원형 탄막(burst) / 부하 소환(summon) / 충격파(slam, 격노 전용)
## HP 가 phase_threshold 이하로 떨어지면 격노: 빨라지고 패턴 간격이 줄고 충격파가 풀린다.

enum Pattern { NONE, CHARGE, BURST, SUMMON, SLAM }

const EnemyScene := preload("res://game/world/enemy.tscn")
const CHARGE_DURATION := 0.75

var phase_threshold := 0.5
var pattern_cooldown := 3.5
var charge_speed := 520.0
var burst_count := 12
var burst_damage := 8.0
var burst_speed := 380.0
var summon_id: StringName = &"slime"
var summon_count := 2
var slam_radius := 140.0
var slam_damage := 18.0

var _pattern := Pattern.NONE
var _pattern_wait := 2.0
var _telegraph := 0.0
var _charge_dir := Vector2.ZERO
var _charge_left := 0.0
var _enraged := false


func _ready() -> void:
	super()
	contact_range = 46.0
	var entity := GameDB.get_entity(entity_id)
	if entity == null or not entity.has_category("boss"):
		push_warning("Boss: 'boss' 카테고리가 없습니다: %s (create_boss_data.gd 실행 필요)" % entity_id)
		return
	phase_threshold = _read_float(entity, "phase_threshold", phase_threshold)
	pattern_cooldown = _read_float(entity, "pattern_cooldown", pattern_cooldown)
	charge_speed = _read_float(entity, "charge_speed", charge_speed)
	burst_count = int(_read_float(entity, "burst_count", float(burst_count)))
	burst_damage = _read_float(entity, "burst_damage", burst_damage)
	burst_speed = _read_float(entity, "burst_speed", burst_speed)
	summon_id = StringName(str(entity.get_value("summon_id")))
	summon_count = int(_read_float(entity, "summon_count", float(summon_count)))
	slam_radius = _read_float(entity, "slam_radius", slam_radius)
	slam_damage = _read_float(entity, "slam_damage", slam_damage)


func boss_name() -> String:
	var entity := GameDB.get_entity(entity_id)
	if entity != null and not entity.display_name.is_empty():
		return entity.display_name
	return String(entity_id)


func _compute_velocity(delta: float) -> Vector2:
	var player := Items.player
	if player == null:
		return Vector2.ZERO
	_check_enrage()
	match _pattern:
		Pattern.NONE:
			_pattern_wait -= delta
			if _pattern_wait <= 0.0 and global_position.distance_to(player.global_position) <= aggro_range:
				_start_pattern()
				return Vector2.ZERO
			return super(delta)
		Pattern.CHARGE:
			if _telegraph > 0.0:
				_telegraph -= delta
				if _telegraph <= 0.0:
					_charge_dir = (player.global_position - global_position).normalized()
					_charge_left = CHARGE_DURATION
				return Vector2.ZERO
			_charge_left -= delta
			_try_contact_attack(player, global_position.distance_to(player.global_position))
			if _charge_left <= 0.0:
				_end_pattern()
			return _charge_dir * charge_speed
		Pattern.BURST:
			_telegraph -= delta
			if _telegraph <= 0.0:
				_fire_burst()
				_end_pattern()
			return Vector2.ZERO
		Pattern.SUMMON:
			_telegraph -= delta
			if _telegraph <= 0.0:
				_summon_minions()
				_end_pattern()
			return Vector2.ZERO
		Pattern.SLAM:
			_telegraph -= delta
			if _telegraph <= 0.0:
				_slam(player)
				_end_pattern()
			return Vector2.ZERO
	return Vector2.ZERO


func _die() -> void:
	WorldFx.explosion(self, global_position, 90.0, Color(0.55, 1.0, 0.65, 0.5))
	super()


# ---------------------------------------------------------------- 페이즈/패턴

func _check_enrage() -> void:
	if _enraged or health > max_health * phase_threshold:
		return
	_enraged = true
	pattern_cooldown *= 0.55
	move_speed *= 1.3
	_visual.color = _visual.color.lerp(Color(1.0, 0.25, 0.2), 0.45)
	WorldFx.float_text(self, global_position + Vector2(0, -64), "격노!", Color(1.0, 0.4, 0.3))


func _start_pattern() -> void:
	var pool: Array[Pattern] = [Pattern.CHARGE, Pattern.BURST, Pattern.SUMMON]
	if _enraged:
		pool.append(Pattern.SLAM)
		pool.append(Pattern.SLAM)
	_pattern = pool.pick_random()
	match _pattern:
		Pattern.CHARGE:
			_telegraph = 0.5
		Pattern.BURST:
			_telegraph = 0.6
		Pattern.SUMMON:
			_telegraph = 0.7
		Pattern.SLAM:
			_telegraph = 0.8
	# 예고 동작: 잠깐 밝게 번쩍인다.
	_visual.modulate = Color(1.8, 1.5, 1.3)
	var tween := create_tween()
	tween.tween_property(_visual, "modulate", Color.WHITE, maxf(0.2, _telegraph))


func _end_pattern() -> void:
	_pattern = Pattern.NONE
	_pattern_wait = pattern_cooldown


func _fire_burst() -> void:
	for i in burst_count:
		var bullet := BulletScene.instantiate() as Bullet
		bullet.target_group = "player"
		bullet.damage = burst_damage
		bullet.speed = burst_speed
		bullet.direction = Vector2.RIGHT.rotated(TAU * i / burst_count)
		bullet.modulate = Color(0.6, 1.0, 0.55)
		bullet.lifetime = 2.5
		get_tree().current_scene.add_child(bullet)
		bullet.global_position = global_position + bullet.direction * 24.0


func _summon_minions() -> void:
	if GameDB.get_entity(summon_id) == null:
		return
	for i in summon_count:
		var minion := EnemyScene.instantiate() as Enemy
		minion.entity_id = summon_id
		minion.add_to_group("spawned_enemy")
		get_tree().current_scene.add_child(minion)
		minion.global_position = global_position + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(44.0, 80.0)
	WorldFx.float_text(self, global_position + Vector2(0, -64), "소환!", Color(0.7, 0.9, 1.0))


func _slam(player: Node2D) -> void:
	WorldFx.explosion(self, global_position, slam_radius, Color(0.95, 0.55, 0.3, 0.5))
	if global_position.distance_to(player.global_position) <= slam_radius and player.has_method("take_damage"):
		player.call("take_damage", slam_damage)
