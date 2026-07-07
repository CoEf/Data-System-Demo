class_name HarvestNode
extends StaticBody2D

## 채집/파괴 오브젝트 (풀/나무/바위/상자). "harvestable" 카테고리 데이터로 정의한다.
## 근접 공격으로 때리며, required_tool / required_tier 를 만족해야 피해가 들어간다.
## 검·망치 무기는 암묵적으로 1등급 도구로 취급하고, "tool" 카테고리로 상위 등급을 부여한다.

const TOOL_NAMES: Dictionary[String, String] = {
	"sword": "검",
	"axe": "도끼",
	"hammer": "망치",
}
const SHAPES: Dictionary[String, PackedVector2Array] = {
	"grass": [Vector2(0, -14), Vector2(5, 2), Vector2(11, -10), Vector2(9, 6), Vector2(-9, 6), Vector2(-11, -10), Vector2(-5, 2)],
	"tree": [Vector2(0, -34), Vector2(16, -14), Vector2(8, -14), Vector2(20, 2), Vector2(5, 2), Vector2(5, 14), Vector2(-5, 14), Vector2(-5, 2), Vector2(-20, 2), Vector2(-8, -14), Vector2(-16, -14)],
	"rock": [Vector2(-14, 10), Vector2(-16, -2), Vector2(-8, -12), Vector2(6, -14), Vector2(16, -4), Vector2(14, 8), Vector2(4, 12)],
	"crate": [Vector2(-12, -12), Vector2(12, -12), Vector2(12, 12), Vector2(-12, 12)],
}

@export var node_id: StringName = &"grass"

var node_type := "grass"
var required_tool := "none"
var required_tier := 0
var max_health := 10.0
var health := 10.0
var respawn_time := 45.0

var _depleted := false
var _message_wait := 0.0

@onready var _visual: Polygon2D = $Visual
@onready var _shape: CollisionShape2D = $CollisionShape2D


## 무기가 가진 도구 능력 { 도구이름: 등급 }. 검/망치 무기는 암묵 1등급.
static func tools_of(weapon: DataEntity) -> Dictionary:
	var out: Dictionary = {}
	if weapon == null:
		return out
	match str(weapon.get_value("weapon_type")):
		"sword":
			out["sword"] = 1
		"hammer":
			out["hammer"] = 1
	if weapon.has_category("tool"):
		var tool_type := str(weapon.get_value("tool_type"))
		var tier: Variant = weapon.get_value("tool_tier")
		var tool_tier := maxi(1, tier) if tier is int else 1
		out[tool_type] = maxi(int(out.get(tool_type, 0)), tool_tier)
	return out


func _ready() -> void:
	var entity := GameDB.get_entity(node_id)
	if entity == null or not entity.has_category("harvestable"):
		push_warning("HarvestNode: 엔티티가 없습니다: %s (create_interact_data.gd 실행 필요)" % node_id)
	else:
		node_type = str(entity.get_value("node_type"))
		required_tool = str(entity.get_value("required_tool"))
		var tier: Variant = entity.get_value("required_tier")
		required_tier = tier if tier is int else 0
		max_health = _read_float(entity, "max_health", max_health)
		respawn_time = _read_float(entity, "respawn_time", respawn_time)
		var color: Variant = entity.get_value("color")
		if color is Color:
			_visual.color = color
	health = max_health
	if SHAPES.has(node_type):
		_visual.polygon = SHAPES[node_type]
	# 풀은 밟고 지나갈 수 있어야 하므로 몸통 레이어만 분리한다 (근접 판정 마스크에는 포함).
	if node_type == "grass":
		collision_layer = 2


func _process(delta: float) -> void:
	_message_wait = maxf(0.0, _message_wait - delta)


## 근접 공격이 명중했을 때 플레이어가 호출한다.
func take_hit(weapon: DataEntity, damage: float) -> void:
	if _depleted:
		return
	if required_tool != "none":
		var tier: int = tools_of(weapon).get(required_tool, 0)
		if tier <= 0:
			_notify("%s이(가) 필요합니다" % TOOL_NAMES.get(required_tool, required_tool))
			return
		if tier < required_tier:
			_notify("도구 등급이 낮습니다 (%d등급 필요)" % required_tier)
			return
	health -= damage
	WorldFx.float_text(self, global_position + Vector2(0, -22), str(int(round(damage))), Color(0.85, 0.9, 0.7))
	_visual.modulate = Color(1.5, 1.5, 1.2)
	var tween := create_tween()
	tween.tween_property(_visual, "modulate", Color.WHITE, 0.2)
	if health <= 0.0:
		_deplete()


func _notify(text: String) -> void:
	if _message_wait > 0.0:
		return
	_message_wait = 0.8
	WorldFx.float_text(self, global_position + Vector2(0, -26), text, Color(1, 0.8, 0.5))


func _deplete() -> void:
	_depleted = true
	_drop_loot()
	visible = false
	_shape.set_deferred("disabled", true)
	if respawn_time > 0.0:
		get_tree().create_timer(respawn_time).timeout.connect(_respawn)
	else:
		queue_free()


func _respawn() -> void:
	_depleted = false
	health = max_health
	visible = true
	_shape.disabled = false


func _drop_loot() -> void:
	var entity := GameDB.get_entity(node_id)
	var scene := get_tree().current_scene
	if entity == null or scene == null or not scene.has_method("spawn_world_item"):
		return
	# loot_table 형식: "아이템id:개수:확률, ..."
	for part: String in str(entity.get_value("loot_table")).split(",", false):
		var fields := part.strip_edges().split(":", false)
		if fields.is_empty():
			continue
		var count := maxi(1, fields[1].to_int()) if fields.size() > 1 else 1
		var chance := fields[2].to_float() if fields.size() > 2 else 1.0
		if randf() <= chance:
			var toss := Vector2.RIGHT.rotated(randf() * TAU) * randf_range(40.0, 90.0)
			scene.call("spawn_world_item", StringName(fields[0]), count, global_position, toss, 0.4)


func _read_float(entity: DataEntity, prop: String, fallback: float) -> float:
	var value: Variant = entity.get_value(prop)
	if value is float:
		return value
	if value is int:
		return float(value)
	return fallback
