class_name ShopWindow
extends PanelContainer

## 상점 창. 재고 목록에서 구매하고, 열려 있는 동안 인벤토리 우클릭으로 판매한다.

@onready var _rows: VBoxContainer = %ShopRows
@onready var _title: Label = $Layout/Title


func setup(stock: Array[StringName]) -> void:
	if Items.shop_discount > 0.0:
		_title.text = "상점  (단골 할인 %d%%)" % int(Items.shop_discount * 100.0)
	else:
		_title.text = "상점"
	for child in _rows.get_children():
		child.queue_free()
	for id: StringName in stock:
		var entity := GameDB.get_entity(id)
		if entity == null:
			push_warning("상점 재고에 없는 엔티티: %s" % id)
			continue
		_rows.add_child(_make_row(entity))


func _make_row(entity: DataEntity) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var icon := TextureRect.new()
	icon.texture = entity.get_value("icon") as Texture2D
	icon.custom_minimum_size = Vector2(28, 28)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)

	var name_label := Label.new()
	name_label.text = entity.display_name
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)

	var price_label := Label.new()
	price_label.text = "%d G" % Items.discounted_price(entity)
	price_label.modulate = Color(1.0, 0.85, 0.4)
	row.add_child(price_label)

	var buy := Button.new()
	buy.text = "구매"
	buy.pressed.connect(Items.buy.bind(entity.id))
	row.add_child(buy)
	return row
