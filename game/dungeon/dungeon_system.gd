extends Node

## 던전 시스템 (오토로드 "Dungeons").
## "dungeon" 카테고리 엔티티 정의로 웨이브 전투 아레나를 운영한다.
## 아레나는 메인 씬 안의 먼 좌표에 동적으로 만들어서
## 드롭/세이브/보스 체력바 등 기존 시스템이 그대로 동작한다.

signal dungeon_started(dungeon_name: String)
signal wave_changed(current: int, total: int)
signal dungeon_cleared
signal dungeon_ended

const ExitPortalScene := preload("res://game/world/dungeon_exit.tscn")
const EnemyScene := preload("res://game/world/enemy.tscn")
const BossScene := preload("res://game/world/boss.tscn")

const ARENA_CENTER := Vector2(4200.0, 0.0)
const ARENA_SIZE := Vector2(920.0, 640.0)
const WALL_THICKNESS := 40.0
const SPAWN_MARGIN := 90.0
const WAVE_DELAY := 2.5
## 아레나에서 이만큼 벗어나면(사망 부활 등) 던전이 종료된다.
const FAIL_DISTANCE := 2200.0

var active := false
var dungeon_id: StringName = &""
var wave := 0
var total_waves := 0

var _return_position := Vector2.ZERO
var _arena: Node2D
var _wave_timer := 0.0
var _cleared := false


func _process(delta: float) -> void:
	if not active:
		return
	var player := Items.player
	if player == null:
		return
	if player.global_position.distance_to(ARENA_CENTER) > FAIL_DISTANCE:
		_cleanup()
		dungeon_ended.emit()
		return
	if _remaining_enemies() > 0:
		return
	if wave >= total_waves:
		if not _cleared:
			_finish()
		return
	_wave_timer -= delta
	if _wave_timer <= 0.0:
		_start_next_wave()


## 아레나 안에 살아 있는 적 수. 분열체 등 전투 중 생긴 적도 포함된다.
func _remaining_enemies() -> int:
	if _arena == null or not is_instance_valid(_arena):
		return 0
	var count := 0
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(node) and not node.is_queued_for_deletion() and _arena.is_ancestor_of(node):
			count += 1
	return count


func dungeon_name() -> String:
	var entity := GameDB.get_entity(dungeon_id)
	return entity.display_name if entity != null else String(dungeon_id)


# ---------------------------------------------------------------- 입장/퇴장

func enter(id: StringName, return_position: Vector2) -> void:
	if active:
		return
	var entity := GameDB.get_entity(id)
	if entity == null or not entity.has_category("dungeon"):
		push_warning("Dungeons: 던전 엔티티가 없습니다: %s (create_dungeon_data.gd 실행 필요)" % id)
		return
	dungeon_id = id
	active = true
	_cleared = false
	wave = 0
	_return_position = return_position
	var waves: Variant = entity.get_value("waves")
	total_waves = maxi(1, waves) if waves is int else 3
	_build_arena()
	var player := Items.player
	if player != null:
		player.global_position = ARENA_CENTER + Vector2(0, ARENA_SIZE.y * 0.5 - 90.0)
	_wave_timer = 1.5
	dungeon_started.emit(entity.display_name)
	wave_changed.emit(0, total_waves)


func exit_dungeon() -> void:
	if not active:
		return
	var player := Items.player
	if player != null:
		player.global_position = _return_position
	_cleanup()
	dungeon_ended.emit()


# ---------------------------------------------------------------- 웨이브

func _start_next_wave() -> void:
	wave += 1
	_wave_timer = WAVE_DELAY
	var entity := GameDB.get_entity(dungeon_id)
	if entity == null:
		return
	var growth := _read_float(entity, "wave_growth", 0.4)
	for req: ItemRequirement in ItemRequirement.parse_list(str(entity.get_value("enemies"))):
		var count := ceili(req.count * (1.0 + growth * (wave - 1)))
		for i in count:
			_spawn(EnemyScene, req.entity_id)
	if wave == total_waves:
		var boss_id := str(entity.get_value("boss_id")).strip_edges()
		if not boss_id.is_empty() and GameDB.get_entity(StringName(boss_id)) != null:
			_spawn(BossScene, StringName(boss_id))
	wave_changed.emit(wave, total_waves)


func _spawn(scene: PackedScene, id: StringName) -> void:
	var enemy := scene.instantiate() as Enemy
	enemy.entity_id = id
	enemy.add_to_group("spawned_enemy")
	_arena.add_child(enemy)
	enemy.global_position = ARENA_CENTER + Vector2(
			randf_range(-ARENA_SIZE.x * 0.5 + SPAWN_MARGIN, ARENA_SIZE.x * 0.5 - SPAWN_MARGIN),
			randf_range(-ARENA_SIZE.y * 0.5 + SPAWN_MARGIN, ARENA_SIZE.y * 0.5 - SPAWN_MARGIN))
	# 아레나 안에서는 배회하지 않고 곧장 플레이어를 쫓는다.
	enemy.aggro_range = 3000.0


func _finish() -> void:
	_cleared = true
	var entity := GameDB.get_entity(dungeon_id)
	if entity != null:
		var gold_min := int(_read_float(entity, "reward_gold_min", 0.0))
		var gold_max := int(_read_float(entity, "reward_gold_max", 0.0))
		if gold_max > 0:
			Items.gold += randi_range(gold_min, gold_max)
		var scene := get_tree().current_scene
		if scene != null and scene.has_method("spawn_world_item"):
			# reward_loot 형식: "아이템id:개수:확률, ..."
			for part: String in str(entity.get_value("reward_loot")).split(",", false):
				var fields := part.strip_edges().split(":", false)
				if fields.is_empty():
					continue
				var count := maxi(1, fields[1].to_int()) if fields.size() > 1 else 1
				var chance := fields[2].to_float() if fields.size() > 2 else 1.0
				if randf() <= chance:
					var toss := Vector2.RIGHT.rotated(randf() * TAU) * randf_range(60.0, 140.0)
					scene.call("spawn_world_item", StringName(fields[0]), count, ARENA_CENTER, toss, 0.4)
	WorldFx.explosion(self, ARENA_CENTER, 120.0, Color(1.0, 0.9, 0.4, 0.4))
	Quests.notify_clear(dungeon_id)
	dungeon_cleared.emit()


# ---------------------------------------------------------------- 아레나 구성

func _build_arena() -> void:
	_arena = Node2D.new()
	_arena.name = "DungeonArena"
	get_tree().current_scene.add_child(_arena)
	_arena.global_position = ARENA_CENTER

	var floor_visual := Polygon2D.new()
	var half := ARENA_SIZE * 0.5
	floor_visual.polygon = PackedVector2Array([
		Vector2(-half.x, -half.y), Vector2(half.x, -half.y),
		Vector2(half.x, half.y), Vector2(-half.x, half.y),
	])
	floor_visual.color = Color(0.13, 0.11, 0.17)
	_arena.add_child(floor_visual)

	_make_wall(Vector2(0, -half.y), Vector2(ARENA_SIZE.x + WALL_THICKNESS * 2.0, WALL_THICKNESS))
	_make_wall(Vector2(0, half.y), Vector2(ARENA_SIZE.x + WALL_THICKNESS * 2.0, WALL_THICKNESS))
	_make_wall(Vector2(-half.x, 0), Vector2(WALL_THICKNESS, ARENA_SIZE.y))
	_make_wall(Vector2(half.x, 0), Vector2(WALL_THICKNESS, ARENA_SIZE.y))

	var exit_portal := ExitPortalScene.instantiate()
	_arena.add_child(exit_portal)
	exit_portal.position = Vector2(0, half.y - 50.0)


func _make_wall(at: Vector2, size: Vector2) -> void:
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	wall.add_child(shape)
	var visual := Polygon2D.new()
	var half := size * 0.5
	visual.polygon = PackedVector2Array([
		Vector2(-half.x, -half.y), Vector2(half.x, -half.y),
		Vector2(half.x, half.y), Vector2(-half.x, half.y),
	])
	visual.color = Color(0.32, 0.28, 0.4)
	wall.add_child(visual)
	_arena.add_child(wall)
	wall.position = at


func _cleanup() -> void:
	active = false
	dungeon_id = &""
	wave = 0
	total_waves = 0
	_cleared = false
	# 적들은 아레나의 자식이므로 아레나와 함께 정리된다.
	if _arena != null and is_instance_valid(_arena):
		_arena.queue_free()
	_arena = null


# ---------------------------------------------------------------- 세이브

func to_save_data() -> Dictionary:
	return {"active": active, "x": _return_position.x, "y": _return_position.y}


## 던전 진행은 저장하지 않는다. 던전 안에서 저장했다면 입구 앞으로 복귀시킨다.
func load_save_data(data: Dictionary) -> void:
	var was_active: bool = data.get("active", false)
	var return_position := Vector2(float(data.get("x", 0.0)), float(data.get("y", 0.0)))
	_cleanup()
	dungeon_ended.emit()
	if was_active and Items.player != null:
		Items.player.global_position = return_position


func _read_float(entity: DataEntity, prop: String, fallback: float) -> float:
	var value: Variant = entity.get_value(prop)
	if value is float:
		return value
	if value is int:
		return float(value)
	return fallback
