class_name CraftingWindow
extends PanelContainer

## 제작 창 (C: 맨손 제작 / 작업대 상호작용: workbench 레시피 포함).
## 재료 보유량에 따라 버튼이 활성화되고, 인벤토리가 바뀌면 갱신된다.

const STATION_TITLES: Dictionary[String, String] = {
	"hand": "제작",
	"workbench": "제작 — 작업대",
	"campfire": "요리 — 모닥불",
}

var _station := "hand"

@onready var _title: Label = %CraftTitle
@onready var _rows: VBoxContainer = %CraftRows


func _ready() -> void:
	Items.inventory.changed.connect(_on_items_changed)
	Items.hotbar.changed.connect(_on_items_changed)


func open(station: String) -> void:
	_station = station
	_title.text = STATION_TITLES.get(station, "제작")
	_rebuild()
	visible = true


func _on_items_changed() -> void:
	if visible:
		_rebuild()


func _rebuild() -> void:
	for child in _rows.get_children():
		child.queue_free()
	var recipes := CraftSystem.recipes_available(_station)
	if recipes.is_empty():
		var empty := Label.new()
		empty.text = "제작 가능한 레시피가 없습니다."
		empty.modulate = Color(1, 1, 1, 0.6)
		_rows.add_child(empty)
		return
	for recipe: DataEntity in recipes:
		_rows.add_child(_make_row(recipe))


func _make_row(recipe: DataEntity) -> Control:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var result := CraftSystem.result_of(recipe)

	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(26, 26)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if result != null:
		icon.texture = result.get_value("icon") as Texture2D
	head.add_child(icon)

	var name_label := Label.new()
	var result_name := result.display_name if result != null else str(recipe.get_value("result_item"))
	var count := CraftSystem.result_count(recipe)
	name_label.text = result_name + ("  x%d" % count if count > 1 else "")
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_label)

	var craft_button := Button.new()
	craft_button.text = "제작"
	craft_button.disabled = not CraftSystem.can_craft(recipe)
	craft_button.pressed.connect(func() -> void: CraftSystem.craft(recipe))
	head.add_child(craft_button)
	row.add_child(head)

	var ingredients := Label.new()
	ingredients.text = "    " + _describe_ingredients(recipe)
	ingredients.add_theme_font_size_override("font_size", 11)
	ingredients.modulate = Color(0.7, 1.0, 0.75) if CraftSystem.can_craft(recipe) else Color(1.0, 0.6, 0.55)
	row.add_child(ingredients)
	return row


func _describe_ingredients(recipe: DataEntity) -> String:
	var parts: PackedStringArray = []
	for req: ItemRequirement in CraftSystem.ingredients_of(recipe):
		parts.append("%s %d/%d" % [req.display_name(), Items.count_item(req.entity_id), req.count])
	return ", ".join(parts)
