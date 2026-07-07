class_name FarmPlot
extends BuildingPiece

## 밭. 핫바에 선택한 씨앗("crop" 카테고리 아이템)을 F 로 심고,
## 실시간으로 자라며 다 자라면 F 로 수확한다.

var crop_id: StringName = &""
## 0.0 ~ 1.0 성장도.
var growth := 0.0

@onready var _plant: Polygon2D = $Plant


func _process(delta: float) -> void:
	if crop_id != &"" and growth < 1.0:
		growth = minf(1.0, growth + delta / _grow_time())
		_update_plant()
	if _player_near:
		_refresh_prompt()


func _is_interactive() -> bool:
	return true


func _interact() -> void:
	if crop_id == &"":
		_plant_selected_seed()
	elif growth >= 1.0:
		_harvest()


func farm_save_data() -> Dictionary:
	return {"crop": String(crop_id), "growth": growth}


func farm_load_data(data: Dictionary) -> void:
	crop_id = StringName(str(data.get("crop", "")))
	growth = clampf(float(data.get("growth", 0.0)), 0.0, 1.0)
	_update_plant()


# ---------------------------------------------------------------- 심기/수확

func _plant_selected_seed() -> void:
	var stack := Items.hotbar.slot_at(Items.selected_hotbar)
	var entity := stack.entity() if stack != null else null
	if entity == null or not entity.has_category("crop"):
		WorldFx.float_text(self, global_position + Vector2(0, -24), "핫바에서 씨앗을 선택하세요", Color(1, 1, 1, 0.85))
		return
	crop_id = entity.id
	growth = 0.0
	stack.count -= 1
	Items.hotbar.set_stack(Items.selected_hotbar, stack)
	_update_plant()
	_refresh_prompt()


func _harvest() -> void:
	var crop := GameDB.get_entity(crop_id)
	if crop != null:
		var harvest_id := StringName(str(crop.get_value("harvest_item")))
		var low := _read_int(crop, "harvest_count_min", 1)
		var high := _read_int(crop, "harvest_count_max", low)
		var count := randi_range(low, maxi(low, high))
		if GameDB.get_entity(harvest_id) != null and count > 0:
			Items.give_item(harvest_id, count)
			var harvest_name := GameDB.get_entity(harvest_id).display_name
			WorldFx.float_text(self, global_position + Vector2(0, -24), "+%s x%d" % [harvest_name, count], Color(0.6, 1.0, 0.7))
		var seed_chance: Variant = crop.get_value("seed_return_chance")
		if seed_chance is float and randf() < seed_chance:
			Items.give_item(crop_id, 1)
			WorldFx.float_text(self, global_position + Vector2(0, -42), "+%s x1" % crop.display_name, Color(0.85, 0.95, 0.6))
	crop_id = &""
	growth = 0.0
	_update_plant()
	_refresh_prompt()


# ---------------------------------------------------------------- 표시

func _refresh_prompt() -> void:
	_prompt.visible = _player_near
	if not _prompt.visible:
		return
	if crop_id == &"":
		_prompt.text = "%s [F: 심기]" % display_name()
		return
	var crop := GameDB.get_entity(crop_id)
	var crop_name := crop.display_name if crop != null else String(crop_id)
	if growth < 1.0:
		_prompt.text = "%s  %d%%" % [crop_name, int(growth * 100.0)]
	else:
		_prompt.text = "%s [F: 수확]" % crop_name


func _update_plant() -> void:
	_plant.visible = crop_id != &""
	if not _plant.visible:
		return
	var crop := GameDB.get_entity(crop_id)
	if crop != null:
		var color: Variant = crop.get_value("crop_color")
		if color is Color:
			_plant.color = color
	_plant.scale = Vector2.ONE * lerpf(0.35, 1.0, growth)
	_plant.modulate = Color(1.25, 1.25, 1.0) if growth >= 1.0 else Color.WHITE


func _grow_time() -> float:
	var crop := GameDB.get_entity(crop_id)
	if crop != null:
		var time: Variant = crop.get_value("grow_time")
		if time is float and time > 0.0:
			return time
	return 30.0


func _read_int(entity: DataEntity, prop: String, fallback: int) -> int:
	var value: Variant = entity.get_value(prop)
	return value if value is int else fallback
