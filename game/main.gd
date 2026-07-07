class_name Main
extends Node2D

## 메인 씬. 월드 드롭 요청을 받아 WorldItem 을 생성하고, 플레이어와 UI 를 연결한다.

const WorldItemScene := preload("res://game/world/world_item.tscn")
const BuildingPieceScene := preload("res://game/world/building_piece.tscn")
const FarmPlotScene := preload("res://game/world/farm_plot.tscn")

@onready var _player: Player = $Player
@onready var _game_ui: GameUI = $GameUI
@onready var _world_items: Node2D = $WorldItems
@onready var _buildings: Node2D = $Buildings


func _ready() -> void:
	Items.item_drop_requested.connect(_on_item_drop_requested)
	_player.health_changed.connect(_game_ui.set_health)
	_game_ui.set_health(_player.health, _player.max_health)


func _on_item_drop_requested(stack: ItemStack) -> void:
	var toss := Vector2.RIGHT.rotated(randf() * TAU) * randf_range(120.0, 180.0)
	spawn_world_item(stack.entity_id, stack.count, _player.global_position, toss, 0.9)


## 적 전리품/세이브 복원 등 외부에서도 사용하는 바닥 아이템 생성 API.
## 물리 충돌 신호(예: 적 처치) 도중에도 안전하게 호출할 수 있도록 내부에서 지연 처리한다.
func spawn_world_item(id: StringName, count: int, at: Vector2, toss := Vector2.ZERO, delay := 0.9) -> void:
	_spawn_world_item_deferred.call_deferred(id, count, at, toss, delay)


func _spawn_world_item_deferred(id: StringName, count: int, at: Vector2, toss: Vector2, delay: float) -> void:
	var item := WorldItemScene.instantiate() as WorldItem
	_world_items.add_child(item)
	item.global_position = at
	item.setup(id, count, toss, delay)


## 건설 시스템(Builds)의 배치/세이브 복원용 건물 생성 API.
## piece_type 에 따라 전용 씬(밭 등)을 고른다.
func spawn_building(id: StringName, cell: Vector2i) -> BuildingPiece:
	var entity := GameDB.get_entity(id)
	var scene := BuildingPieceScene
	if entity != null and str(entity.get_value("piece_type")) == "farm_plot":
		scene = FarmPlotScene
	var piece := scene.instantiate() as BuildingPiece
	piece.entity_id = id
	piece.cell = cell
	_buildings.add_child(piece)
	piece.global_position = Builds.cell_to_world(cell)
	return piece
