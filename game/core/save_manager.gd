extends Node

## 세이브/로드 (오토로드 "Saves"). F5 저장 / F9 불러오기.
## 각 시스템의 to_save_data()/load_save_data() 를 모아 user:// 에 JSON 으로 기록한다.
## 스포너가 만든 적은 저장하지 않고 로드 시 정리한다 (스포너가 다시 채운다).

signal saved
signal loaded

const SAVE_PATH := "user://save_game.json"
const SAVE_VERSION := 1


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("save_game"):
		save_game()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("load_game"):
		load_game()
		get_viewport().set_input_as_handled()


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> void:
	var data: Dictionary = {
		"version": SAVE_VERSION,
		"items": Items.to_save_data(),
		"quests": Quests.to_save_data(),
		"stats": Stats.to_save_data(),
		"builds": Builds.to_save_data(),
		"dungeons": Dungeons.to_save_data(),
		"affinity": Affinity.to_save_data(),
		"world_items": _collect_world_items(),
	}
	var player := Items.player
	if player != null:
		data["player"] = {
			"x": player.global_position.x,
			"y": player.global_position.y,
			"health": player.get("health"),
		}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Saves: 저장 실패: " + error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	saved.emit()


func load_game() -> void:
	if not has_save():
		push_warning("Saves: 세이브 파일이 없습니다.")
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not data is Dictionary:
		push_error("Saves: 세이브 파일이 손상되었습니다: " + SAVE_PATH)
		return
	Items.load_save_data(data.get("items", {}))
	Quests.load_save_data(data.get("quests", {}))
	Stats.load_save_data(data.get("stats", {}))
	Builds.load_save_data(data.get("builds", []))
	Affinity.load_save_data(data.get("affinity", {}))
	var player_data: Variant = data.get("player")
	var player := Items.player
	if player_data is Dictionary and player != null and player.has_method("restore"):
		player.call("restore",
				Vector2(float(player_data.get("x", 0.0)), float(player_data.get("y", 0.0))),
				int(player_data.get("health", 1)))
	_clear_spawned_enemies()
	_restore_world_items(data.get("world_items", []))
	# 던전 안에서 저장했다면 입구 앞으로 복귀시키므로 플레이어 복원 이후에 처리한다.
	Dungeons.load_save_data(data.get("dungeons", {}))
	loaded.emit()


func _collect_world_items() -> Array:
	var out: Array = []
	for node: Node in get_tree().get_nodes_in_group("world_item"):
		var item := node as WorldItem
		if item != null and not item.is_queued_for_deletion():
			out.append({
				"id": String(item.entity_id),
				"count": item.count,
				"x": item.global_position.x,
				"y": item.global_position.y,
			})
	return out


func _restore_world_items(list: Variant) -> void:
	if not list is Array:
		return
	for node: Node in get_tree().get_nodes_in_group("world_item"):
		node.queue_free()
	var scene := get_tree().current_scene
	if scene == null or not scene.has_method("spawn_world_item"):
		return
	for entry: Variant in list:
		if entry is Dictionary:
			scene.call("spawn_world_item",
					StringName(str(entry.get("id", ""))),
					int(entry.get("count", 1)),
					Vector2(float(entry.get("x", 0.0)), float(entry.get("y", 0.0))),
					Vector2.ZERO,
					0.5)


func _clear_spawned_enemies() -> void:
	for node: Node in get_tree().get_nodes_in_group("spawned_enemy"):
		node.queue_free()
