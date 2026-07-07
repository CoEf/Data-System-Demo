class_name WorldItem
extends Area2D

## 바닥에 떨어진 아이템. 플레이어가 닿으면 핫바 → 인벤토리 순으로 들어간다.
## 가득 차서 못 주운 개수는 그대로 남는다.

const RETRY_INTERVAL := 0.6

@export var entity_id: StringName = &""
@export var count := 1

## 버린 직후 바로 다시 줍지 않도록 하는 대기 시간.
var pickup_delay := 0.0
var toss_velocity := Vector2.ZERO

var _time := 0.0
var _retry := 0.0
var _player_inside: Node2D

@onready var _icon: Sprite2D = $Icon


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_refresh_icon()


func _process(delta: float) -> void:
	_time += delta
	pickup_delay = maxf(0.0, pickup_delay - delta)
	position += toss_velocity * delta
	toss_velocity = toss_velocity.move_toward(Vector2.ZERO, 300.0 * delta)
	_icon.position.y = sin(_time * 3.0) * 3.0
	if _player_inside != null and pickup_delay <= 0.0:
		_retry -= delta
		if _retry <= 0.0:
			_retry = RETRY_INTERVAL
			_try_pickup()


func setup(id: StringName, amount: int, toss := Vector2.ZERO, delay := 0.0) -> void:
	entity_id = id
	count = amount
	toss_velocity = toss
	pickup_delay = delay
	if is_inside_tree():
		_refresh_icon()


func _refresh_icon() -> void:
	var entity := GameDB.get_entity(entity_id)
	if entity != null:
		_icon.texture = entity.get_value("icon") as Texture2D


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_inside = body
		_retry = 0.0


func _on_body_exited(body: Node2D) -> void:
	if body == _player_inside:
		_player_inside = null


func _try_pickup() -> void:
	var stack := ItemStack.new(entity_id, count)
	Items.pick_up(stack)
	if stack.count <= 0:
		queue_free()
	else:
		count = stack.count
