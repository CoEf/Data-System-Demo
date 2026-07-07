class_name BuildingPiece
extends StaticBody2D

## 배치된 건물 조각. entity_id 로 "buildable" 엔티티에서 스탯/모양을 읽는다.
## piece_type: wall(벽) / chest(보관함, F 로 열기) / workbench(작업대, F 로 제작)

const SHAPES: Dictionary[String, PackedVector2Array] = {
	"wall": [Vector2(-16, -16), Vector2(16, -16), Vector2(16, 16), Vector2(-16, 16)],
	"chest": [Vector2(-14, -10), Vector2(14, -10), Vector2(14, 14), Vector2(-14, 14)],
	"workbench": [
		Vector2(-16, -8), Vector2(16, -8), Vector2(16, -2), Vector2(10, -2), Vector2(10, 14),
		Vector2(5, 14), Vector2(5, -2), Vector2(-5, -2), Vector2(-5, 14), Vector2(-10, 14),
		Vector2(-10, -2), Vector2(-16, -2),
	],
	"campfire": [
		Vector2(0, -15), Vector2(5, -6), Vector2(12, -9), Vector2(9, 2), Vector2(15, 8),
		Vector2(0, 13), Vector2(-15, 8), Vector2(-9, 2), Vector2(-12, -9), Vector2(-5, -6),
	],
}

@export var entity_id: StringName = &""

var cell := Vector2i.ZERO
var piece_type := "wall"
var max_health := 100.0
var health := 100.0
## chest 타입일 때만 생성된다.
var storage: Inventory

var _player_near := false

@onready var _visual: Polygon2D = $Visual
@onready var _prompt: Label = $Prompt


func _ready() -> void:
	var entity := GameDB.get_entity(entity_id)
	if entity == null:
		push_warning("BuildingPiece: 엔티티가 없습니다: %s" % entity_id)
	else:
		piece_type = str(entity.get_value("piece_type"))
		var hp: Variant = entity.get_value("max_health")
		if hp is float:
			max_health = hp
		var color: Variant = entity.get_value("color")
		if color is Color:
			_visual.color = color
	health = max_health
	if SHAPES.has(piece_type):
		_visual.polygon = SHAPES[piece_type]
	if piece_type == "chest":
		storage = Inventory.new(12)
	$InteractArea.body_entered.connect(_on_body_entered)
	$InteractArea.body_exited.connect(_on_body_exited)
	Builds.register_cell(cell, self)
	_refresh_prompt()


func _exit_tree() -> void:
	Builds.unregister_cell(cell, self)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or not event.is_action_pressed("interact"):
		return
	if not _is_interactive():
		return
	get_viewport().set_input_as_handled()
	_interact()


## 하위 클래스(예: FarmPlot)가 상호작용을 확장할 수 있는 지점.
func _is_interactive() -> bool:
	return piece_type == "chest" or piece_type == "workbench" or piece_type == "campfire"


func _interact() -> void:
	match piece_type:
		"chest":
			Builds.storage_requested.emit(storage, display_name())
		"workbench":
			Builds.crafting_requested.emit("workbench")
		"campfire":
			Builds.crafting_requested.emit("campfire")


func display_name() -> String:
	var entity := GameDB.get_entity(entity_id)
	return entity.display_name if entity != null else String(entity_id)


func take_damage(amount: float) -> void:
	health -= amount
	WorldFx.float_text(self, global_position + Vector2(0, -20), str(int(round(amount))))
	_visual.modulate = Color(1.6, 0.5, 0.5)
	var tween := create_tween()
	tween.tween_property(_visual, "modulate", Color.WHITE, 0.25)
	if health <= 0.0:
		dump_storage()
		queue_free()


## 보관함 내용물을 바닥에 쏟는다. 파괴/철거 시 호출.
func dump_storage() -> void:
	if storage == null:
		return
	var scene := get_tree().current_scene
	if scene == null or not scene.has_method("spawn_world_item"):
		return
	for i in storage.size():
		var stack := storage.slot_at(i)
		if stack != null:
			var toss := Vector2.RIGHT.rotated(randf() * TAU) * randf_range(60.0, 120.0)
			scene.call("spawn_world_item", stack.entity_id, stack.count, global_position, toss, 0.4)
	storage = null


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = true
		_refresh_prompt()


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = false
		_refresh_prompt()


func _refresh_prompt() -> void:
	_prompt.visible = _player_near and _is_interactive()
	if _prompt.visible:
		_prompt.text = "%s [F]" % display_name()
