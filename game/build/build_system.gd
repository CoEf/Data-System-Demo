extends Node

## 기지 건설 (오토로드 "Builds"). 32px 그리드에 "buildable" 엔티티를 배치한다.
## 배치/철거 규칙과 점유 셀, 세이브를 관리하고 실제 노드 생성은 메인 씬에 맡긴다.

signal build_mode_changed(active: bool)
signal selection_changed
signal storage_requested(storage: Inventory, title: String)
signal crafting_requested(station: String)

const CELL_SIZE := 32
const MAX_BUILD_DISTANCE := 240.0
const MIN_BUILD_DISTANCE := 20.0

var build_mode := false:
	set(value):
		if build_mode == value:
			return
		build_mode = value
		if build_mode and selected_id == &"" and not buildables().is_empty():
			selected_id = buildables()[0].id
		build_mode_changed.emit(build_mode)
var selected_id: StringName = &"":
	set(value):
		selected_id = value
		selection_changed.emit()

var _cells: Dictionary[Vector2i, Node] = {}


# ---------------------------------------------------------------- 조회

func buildables() -> Array[DataEntity]:
	return GameDB.get_entities_with_category("buildable")


func cost_of(entity: DataEntity) -> Array[ItemRequirement]:
	return ItemRequirement.parse_list(str(entity.get_value("build_cost")))


func can_afford(entity: DataEntity) -> bool:
	return ItemRequirement.has_all(cost_of(entity))


func is_cell_free(cell: Vector2i) -> bool:
	return not _cells.has(cell)


func piece_at(cell: Vector2i) -> Node:
	return _cells.get(cell)


func world_to_cell(pos: Vector2) -> Vector2i:
	return Vector2i((pos / float(CELL_SIZE)).floor())


func cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2(cell) * CELL_SIZE + Vector2.ONE * (CELL_SIZE * 0.5)


func can_place(entity: DataEntity, cell: Vector2i) -> bool:
	if entity == null or not is_cell_free(cell) or not can_afford(entity):
		return false
	var player := Items.player
	if player == null:
		return false
	var distance := player.global_position.distance_to(cell_to_world(cell))
	return distance >= MIN_BUILD_DISTANCE and distance <= MAX_BUILD_DISTANCE


# ---------------------------------------------------------------- 배치/철거

func place(id: StringName, cell: Vector2i) -> bool:
	var entity := GameDB.get_entity(id)
	if not can_place(entity, cell):
		return false
	var scene := get_tree().current_scene
	if scene == null or not scene.has_method("spawn_building"):
		return false
	ItemRequirement.consume_all(cost_of(entity))
	scene.call("spawn_building", id, cell)
	return true


## 철거: 비용의 절반(내림)을 돌려주고, 보관함 내용물은 바닥에 쏟는다.
func demolish(cell: Vector2i) -> void:
	var piece := piece_at(cell)
	if piece == null:
		return
	var entity := GameDB.get_entity(piece.get("entity_id"))
	if entity != null:
		for req: ItemRequirement in cost_of(entity):
			var refund := req.count / 2
			if refund > 0:
				Items.give_item(req.entity_id, refund)
	if piece.has_method("dump_storage"):
		piece.call("dump_storage")
	piece.queue_free()


## BuildingPiece 가 _ready/_exit_tree 에서 호출한다.
func register_cell(cell: Vector2i, piece: Node) -> void:
	_cells[cell] = piece


func unregister_cell(cell: Vector2i, piece: Node) -> void:
	if _cells.get(cell) == piece:
		_cells.erase(cell)


# ---------------------------------------------------------------- 세이브

func to_save_data() -> Array:
	var out: Array = []
	for node: Node in get_tree().get_nodes_in_group("building"):
		if node.is_queued_for_deletion():
			continue
		var entry := {
			"id": String(node.get("entity_id")),
			"x": (node.get("cell") as Vector2i).x,
			"y": (node.get("cell") as Vector2i).y,
			"health": node.get("health"),
		}
		var storage: Variant = node.get("storage")
		if storage is Inventory:
			entry["storage"] = storage.to_save_data()
		if node.has_method("farm_save_data"):
			entry["farm"] = node.call("farm_save_data")
		out.append(entry)
	return out


func load_save_data(data: Variant) -> void:
	for node: Node in get_tree().get_nodes_in_group("building"):
		node.queue_free()
	_cells.clear()
	if not data is Array:
		return
	var scene := get_tree().current_scene
	if scene == null or not scene.has_method("spawn_building"):
		return
	for entry: Variant in data:
		if not entry is Dictionary:
			continue
		var cell := Vector2i(int(entry.get("x", 0)), int(entry.get("y", 0)))
		var piece: Node = scene.call("spawn_building", StringName(str(entry.get("id", ""))), cell)
		if piece == null:
			continue
		piece.set("health", float(entry.get("health", 100.0)))
		var storage: Variant = piece.get("storage")
		var storage_data: Variant = entry.get("storage")
		if storage is Inventory and storage_data is Array:
			storage.load_save_data(storage_data)
		var farm_data: Variant = entry.get("farm")
		if piece.has_method("farm_load_data") and farm_data is Dictionary:
			piece.call("farm_load_data", farm_data)
