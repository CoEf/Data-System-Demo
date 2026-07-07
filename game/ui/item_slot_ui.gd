class_name ItemSlotUI
extends PanelContainer

## 아이템 슬롯 하나. 표시와 클릭 신호만 담당하고 규칙은 Items 오토로드가 처리한다.

signal left_clicked
signal right_clicked

@onready var _icon: TextureRect = %Icon
@onready var _fallback: Label = %FallbackLabel
@onready var _count: Label = %CountLabel
@onready var _hint: Label = %HintLabel
@onready var _select_rect: ColorRect = %SelectRect

## 슬롯마다 독립된 테두리 색을 가지려면 공유 StyleBox 를 복제해야 한다.
var _panel_style: StyleBoxFlat


func _ready() -> void:
	_panel_style = (get_theme_stylebox("panel") as StyleBoxFlat).duplicate()
	add_theme_stylebox_override("panel", _panel_style)


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_LEFT:
		left_clicked.emit()
		accept_event()
	elif button.button_index == MOUSE_BUTTON_RIGHT:
		right_clicked.emit()
		accept_event()


func display(stack: ItemStack) -> void:
	if stack == null:
		_icon.texture = null
		_fallback.text = ""
		_count.text = ""
		tooltip_text = ""
		_panel_style.border_color = ItemRarity.DEFAULT_COLOR
		return
	var texture := stack.icon()
	_icon.texture = texture
	_fallback.text = "" if texture != null else stack.display_name().left(1)
	_count.text = str(stack.count) if stack.count > 1 else ""
	tooltip_text = _build_tooltip(stack)
	_panel_style.border_color = stack.rarity_color()


## 핫바 번호나 장비 슬롯 이름 등 좌상단 보조 표시.
func set_hint(text: String) -> void:
	_hint.text = text


func set_selected(selected: bool) -> void:
	_select_rect.visible = selected


func _build_tooltip(stack: ItemStack) -> String:
	var entity := stack.entity()
	if entity == null:
		return String(stack.entity_id)
	var lines: PackedStringArray = [stack.display_name()]
	var rarity_label := stack.rarity_label()
	if not rarity_label.is_empty():
		lines.append(rarity_label)
	var description: Variant = entity.get_value("description")
	if description is String and not description.is_empty():
		lines.append(description)
	if entity.has_category("weapon"):
		lines.append("공격력 %.0f" % float(entity.get_value("damage")))
		var effect: Variant = entity.get_value("effect_type")
		if effect is String and effect != "none" and not effect.is_empty():
			lines.append("효과: " + ("화상" if effect == "burn" else "빙결"))
	if entity.has_category("consumable"):
		lines.append("회복량 %d" % int(entity.get_value("heal_amount")))
	var price: Variant = entity.get_value("price")
	if price is int and price > 0:
		lines.append("가격 %d G" % price)
	return "\n".join(lines)
