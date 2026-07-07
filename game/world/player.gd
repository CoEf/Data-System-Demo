class_name Player
extends CharacterBody2D

## 플레이어. 활성 무기(핫바 선택 → 장비창 순)의 weapon_type 에 따라
## 검은 휘두르고(근접 판정) 총은 탄환을 발사한다.

signal health_changed(current: int, max_health: int)

const BulletScene := preload("res://game/world/bullet.tscn")
const GrenadeScene := preload("res://game/world/grenade.tscn")

## 의상 스타일별 몸통 폴리곤.
const OUTFIT_SHAPES: Dictionary[String, PackedVector2Array] = {
	"tunic": [Vector2(14, 0), Vector2(9.9, 9.9), Vector2(0, 14), Vector2(-9.9, 9.9), Vector2(-14, 0), Vector2(-9.9, -9.9), Vector2(0, -14), Vector2(9.9, -9.9)],
	"robe": [Vector2(16, 0), Vector2(13, 10), Vector2(6, 16), Vector2(-6, 16), Vector2(-13, 10), Vector2(-16, 0), Vector2(-13, -10), Vector2(-6, -15), Vector2(6, -15), Vector2(13, -10)],
	"coat": [Vector2(15, -4), Vector2(17, 4), Vector2(10, 10), Vector2(0, 14), Vector2(-10, 10), Vector2(-17, 4), Vector2(-15, -4), Vector2(-10, -12), Vector2(10, -12)],
}

## 근접 무기 타입별 판정 크기/모션 설정.
const MELEE_CONFIG: Dictionary[String, Dictionary] = {
	"sword": {"size": Vector2(38, 30), "pos": Vector2(26, 0), "arc": 2.4, "time": 0.18},
	"spear": {"size": Vector2(56, 14), "pos": Vector2(36, 0), "thrust": 22.0, "time": 0.12},
	"hammer": {"size": Vector2(46, 38), "pos": Vector2(28, 0), "arc": 3.2, "time": 0.3},
}
const LASER_HIT_WIDTH := 18.0

@export var move_speed := 300.0
@export var max_health := 100

var health: int
var _cooldown := 0.0
var _invuln := 0.0
var _spawn_position := Vector2.ZERO
var _swing_active := false
var _swing_damage := 0.0
var _swing_knockback := 0.0
var _swing_effect := {"type": "", "duration": 0.0, "power": 0.0}
var _swing_weapon: DataEntity
var _swing_hits: Array[Node] = []
## 끈적이 장판 등 외부 감속 (매 프레임 리셋).
var _external_slow := 1.0

@onready var _body_rig: Node2D = $BodyRig
@onready var _outfit: Polygon2D = $BodyRig/Outfit
@onready var _armor_overlay: Polygon2D = $BodyRig/ArmorOverlay
@onready var _head: Polygon2D = $BodyRig/Head
@onready var _weapon_pivot: Node2D = $WeaponPivot
@onready var _swing_pivot: Node2D = $WeaponPivot/SwingPivot
@onready var _held_sprite: Sprite2D = $WeaponPivot/SwingPivot/HeldSprite
@onready var _muzzle: Marker2D = $WeaponPivot/SwingPivot/Muzzle
@onready var _swing_area: Area2D = $WeaponPivot/SwingPivot/SwingArea
@onready var _swing_shape: CollisionShape2D = $WeaponPivot/SwingPivot/SwingArea/CollisionShape2D


func _ready() -> void:
	health = max_health
	_spawn_position = global_position
	Items.player = self
	Items.hotbar.changed.connect(_update_held_weapon)
	Items.equipment.changed.connect(_update_held_weapon)
	Items.hotbar_selection_changed.connect(func(_index: int) -> void: _update_held_weapon())
	Stats.stats_changed.connect(_on_stats_changed)
	_swing_area.body_entered.connect(_on_swing_body_entered)
	_update_held_weapon()
	_on_stats_changed()


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	_invuln = maxf(0.0, _invuln - delta)
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input * move_speed * _external_slow
	_external_slow = 1.0
	move_and_slide()
	for i in get_slide_collision_count():
		var block := get_slide_collision(i).get_collider() as PushableBlock
		if block != null:
			block.push(-get_slide_collision(i).get_normal())
	if not _swing_active:
		_weapon_pivot.rotation = (get_global_mouse_position() - global_position).angle()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("attack"):
		return
	# 커서 아이템은 GameUI 가 드롭으로, 건설 모드 클릭은 BuildController 가 처리한다.
	if Items.cursor != null or Items.ui_open or Builds.build_mode:
		return
	_try_attack()


func heal(amount: int) -> void:
	health = mini(max_health, health + amount)
	health_changed.emit(health, max_health)


## 끈적이 장판 등이 매 물리 프레임 호출한다.
func apply_slow(factor: float) -> void:
	_external_slow = minf(_external_slow, clampf(factor, 0.1, 1.0))


func take_damage(amount: float) -> void:
	if _invuln > 0.0:
		return
	_invuln = 0.6
	health = maxi(0, health - int(round(amount)))
	health_changed.emit(health, max_health)
	WorldFx.float_text(self, global_position + Vector2(0, -28), str(int(round(amount))), Color(1, 0.35, 0.35))
	modulate = Color(1.5, 0.6, 0.6)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.3)
	if health <= 0:
		_die()


## 사망 패널티: 골드 10% 를 잃고 시작 지점에서 부활한다.
func _die() -> void:
	Items.gold = int(Items.gold * 0.9)
	global_position = _spawn_position
	health = max_health
	health_changed.emit(health, max_health)


## 세이브 로드 시 위치/체력 복원.
func restore(at: Vector2, new_health: int) -> void:
	global_position = at
	health = clampi(new_health, 1, max_health)
	health_changed.emit(health, max_health)


func _try_attack() -> void:
	if _cooldown > 0.0:
		return
	var weapon := Items.get_active_weapon()
	if weapon == null:
		return
	_cooldown = maxf(0.1, _weapon_float(weapon, "cooldown", 0.5))
	var type := str(weapon.get_value("weapon_type"))
	match type:
		"sword", "spear", "hammer":
			_melee(weapon, type)
		"gun", "homing", "wave":
			_shoot(weapon, type)
		"grenade":
			_launch_grenade(weapon)
		"laser":
			_fire_laser(weapon)


func _on_stats_changed() -> void:
	move_speed = Stats.move_speed()
	var new_max := Stats.max_health()
	if new_max != max_health:
		max_health = new_max
		health = mini(health, max_health)
		health_changed.emit(health, max_health)


func _melee(weapon: DataEntity, type: String) -> void:
	var config: Dictionary = MELEE_CONFIG[type]
	(_swing_shape.shape as RectangleShape2D).size = config["size"]
	_swing_shape.position = config["pos"]
	_swing_damage = float(weapon.get_value("damage")) + Stats.attack_bonus()
	_swing_knockback = _weapon_float(weapon, "knockback", 0.0)
	_swing_effect = _weapon_effect(weapon)
	_swing_weapon = weapon
	_swing_hits.clear()
	_swing_active = true
	_swing_shape.set_deferred("disabled", false)
	var duration: float = config["time"]
	var tween := create_tween()
	if config.has("thrust"):
		tween.tween_property(_swing_pivot, "position:x", config["thrust"], duration)
		tween.tween_property(_swing_pivot, "position:x", 0.0, 0.1)
	else:
		var arc: float = config["arc"]
		_swing_pivot.rotation = -arc * 0.5
		tween.tween_property(_swing_pivot, "rotation", arc * 0.5, duration)
		tween.tween_property(_swing_pivot, "rotation", 0.0, 0.08)
	tween.tween_callback(func() -> void:
		_swing_active = false
		_swing_pivot.rotation = 0.0
		_swing_pivot.position = Vector2.ZERO
		_swing_shape.set_deferred("disabled", true))


func _shoot(weapon: DataEntity, type: String) -> void:
	var bullet := BulletScene.instantiate() as Bullet
	bullet.damage = float(weapon.get_value("damage")) + Stats.attack_bonus()
	bullet.speed = _weapon_float(weapon, "projectile_speed", 900.0)
	bullet.direction = Vector2.RIGHT.rotated(_weapon_pivot.global_rotation)
	var effect := _weapon_effect(weapon)
	bullet.effect_type = effect["type"]
	bullet.effect_duration = effect["duration"]
	bullet.effect_power = effect["power"]
	match type:
		"homing":
			bullet.homing = true
			bullet.turn_rate = _weapon_float(weapon, "homing_turn_rate", 4.0)
			bullet.modulate = Color(1.0, 0.72, 0.4)
			bullet.lifetime = 3.0
		"wave":
			bullet.wave = true
			bullet.wave_amplitude = _weapon_float(weapon, "wave_amplitude", 36.0)
			bullet.wave_frequency = _weapon_float(weapon, "wave_frequency", 4.0)
			bullet.modulate = Color(0.5, 0.9, 1.0)
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = _muzzle.global_position
	bullet.rotation = _weapon_pivot.global_rotation


func _launch_grenade(weapon: DataEntity) -> void:
	var grenade := GrenadeScene.instantiate() as Grenade
	grenade.damage = float(weapon.get_value("damage")) + Stats.attack_bonus()
	grenade.speed = _weapon_float(weapon, "projectile_speed", 600.0)
	grenade.fuse_distance = _weapon_float(weapon, "range", 380.0)
	grenade.aoe_radius = _weapon_float(weapon, "aoe_radius", 90.0)
	grenade.direction = Vector2.RIGHT.rotated(_weapon_pivot.global_rotation)
	var effect := _weapon_effect(weapon)
	grenade.effect_type = effect["type"]
	grenade.effect_duration = effect["duration"]
	grenade.effect_power = effect["power"]
	get_tree().current_scene.add_child(grenade)
	grenade.global_position = _muzzle.global_position


## 즉발 관통 빔. 사선 위의 모든 적을 맞힌다.
func _fire_laser(weapon: DataEntity) -> void:
	var from := _muzzle.global_position
	var direction := Vector2.RIGHT.rotated(_weapon_pivot.global_rotation)
	var to := from + direction * _weapon_float(weapon, "range", 600.0)
	var damage := float(weapon.get_value("damage")) + Stats.attack_bonus()
	var effect := _weapon_effect(weapon)
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		var body := node as Node2D
		if body == null or not body.has_method("take_damage"):
			continue
		var closest := Geometry2D.get_closest_point_to_segment(body.global_position, from, to)
		if body.global_position.distance_to(closest) <= LASER_HIT_WIDTH:
			body.call("take_damage", damage)
			if not str(effect["type"]).is_empty() and body.has_method("apply_effect"):
				body.call("apply_effect", effect["type"], effect["duration"], effect["power"])
	var beam_color := Color(1.0, 0.35, 0.35)
	if str(effect["type"]) == "freeze":
		beam_color = Color(0.45, 0.75, 1.0)
	WorldFx.laser_beam(self, from, to, beam_color)


func _on_swing_body_entered(body: Node2D) -> void:
	if not _swing_active or _swing_hits.has(body):
		return
	if body.is_in_group("harvestable") and body.has_method("take_hit"):
		_swing_hits.append(body)
		body.call("take_hit", _swing_weapon, _swing_damage)
		return
	if body.is_in_group("enemy") and body.has_method("take_damage"):
		_swing_hits.append(body)
		body.call("take_damage", _swing_damage)
		var effect_type := str(_swing_effect["type"])
		if not effect_type.is_empty() and body.has_method("apply_effect"):
			body.call("apply_effect", effect_type, _swing_effect["duration"], _swing_effect["power"])
		if _swing_knockback > 0.0 and body.has_method("apply_knockback"):
			var push := (body.global_position - global_position).normalized() * _swing_knockback
			body.call("apply_knockback", push)


func _weapon_float(weapon: DataEntity, prop: String, fallback: float) -> float:
	var value: Variant = weapon.get_value(prop)
	if value is float:
		return value
	if value is int:
		return float(value)
	return fallback


## effect_type/duration/power 를 읽는다. "none" 은 빈 문자열로 정규화.
func _weapon_effect(weapon: DataEntity) -> Dictionary:
	var type: Variant = weapon.get_value("effect_type")
	var normalized := str(type) if type is String and type != "none" else ""
	return {
		"type": normalized,
		"duration": _weapon_float(weapon, "effect_duration", 3.0),
		"power": _weapon_float(weapon, "effect_power", 4.0),
	}



func _update_held_weapon() -> void:
	var weapon := Items.get_active_weapon()
	if weapon == null:
		_held_sprite.visible = false
		return
	_held_sprite.texture = weapon.get_value("icon") as Texture2D
	_held_sprite.visible = _held_sprite.texture != null
