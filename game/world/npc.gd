class_name Npc
extends Area2D

## 데이터 기반 NPC. npc_id 로 GameDB 의 "npc" 카테고리 엔티티를 찾아
## 이름/색/인사말을 읽고, "shop" 카테고리가 있으면 상점을 연다.
## 머리 위 마커: ! = 수락 가능 퀘스트, ? = 완료 가능 퀘스트.
## 상호작용(F) 우선순위: 퀘스트 완료 → 퀘스트 수락 → 상점 → 인사말.

@export var npc_id: StringName = &""

var _player_near := false
var _entity: DataEntity
var _bubble_tween: Tween

@onready var _visual: Polygon2D = $Visual
@onready var _prompt: Label = $Prompt
@onready var _marker: Label = $Marker
@onready var _bubble: Label = $Bubble


func _ready() -> void:
	_entity = GameDB.get_entity(npc_id)
	if _entity == null:
		push_warning("Npc: 엔티티가 없습니다: %s (create_world_data.gd 실행 필요)" % npc_id)
	else:
		var color: Variant = _entity.get_value("color")
		if color is Color:
			_visual.color = color
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	Quests.changed.connect(_refresh)
	Affinity.affinity_changed.connect(func(_id: StringName, _points: int) -> void: _refresh())
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	_interact()


func display_name() -> String:
	if _entity != null and not _entity.display_name.is_empty():
		return _entity.display_name
	return String(npc_id)


func _interact() -> void:
	# 커서에 아이템을 들고 말을 걸면 선물.
	if Items.cursor != null:
		_receive_gift()
		return
	Quests.notify_talk(npc_id)
	Affinity.add_talk(npc_id)
	for quest: DataEntity in Quests.quests_for_giver(npc_id):
		if Quests.state_of(quest) == QuestState.State.READY:
			Quests.turn_in(quest)
			_say("고맙네! 약속한 보상일세.")
			return
	for quest: DataEntity in Quests.quests_for_giver(npc_id):
		if Quests.state_of(quest) == QuestState.State.AVAILABLE:
			Quests.start(quest)
			_say("'%s' — 부탁하지." % quest.display_name)
			return
	if _entity != null and _entity.has_category("shop"):
		Items.shop_discount = Affinity.discount_of(npc_id)
		Items.shop_requested.emit(_stock())
		return
	var greeting := str(_entity.get_value("greeting")) if _entity != null else ""
	_say(greeting if not greeting.is_empty() else "...")


func _receive_gift() -> void:
	var stack := Items.cursor
	var item := stack.entity()
	if item == null:
		return
	var points := Affinity.gift_points(_entity, item)
	var liked := Affinity.is_liked(_entity, item)
	stack.count -= 1
	Items.cursor = stack
	Affinity.add(npc_id, points)
	_say("오, 정말 좋아하는 걸세! (+%d)" % points if liked else "선물 고맙네. (+%d)" % points)
	WorldFx.float_text(self, global_position + Vector2(0, -70), "♥ +%d" % points, Color(1.0, 0.5, 0.65))


func _stock() -> Array[StringName]:
	var result: Array[StringName] = []
	for part: String in str(_entity.get_value("stock")).split(",", false):
		var id := part.strip_edges()
		if not id.is_empty():
			result.append(StringName(id))
	return result


func _say(text: String) -> void:
	if _bubble_tween != null and _bubble_tween.is_valid():
		_bubble_tween.kill()
	_bubble.text = text
	_bubble.modulate = Color.WHITE
	_bubble.visible = true
	_bubble_tween = create_tween()
	_bubble_tween.tween_interval(1.8)
	_bubble_tween.tween_property(_bubble, "modulate:a", 0.0, 0.5)
	_bubble_tween.tween_callback(func() -> void: _bubble.visible = false)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = true
		_refresh()


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = false
		_refresh()


func _refresh() -> void:
	var has_ready := false
	var has_available := false
	for quest: DataEntity in Quests.quests_for_giver(npc_id):
		match Quests.state_of(quest):
			QuestState.State.READY:
				has_ready = true
			QuestState.State.AVAILABLE:
				has_available = true
	if has_ready:
		_marker.text = "?"
		_marker.modulate = Color(0.5, 1.0, 0.6)
	elif has_available:
		_marker.text = "!"
		_marker.modulate = Color(1.0, 0.85, 0.3)
	else:
		_marker.text = ""
	var shown_name := display_name()
	var heart_text := Affinity.hearts(Affinity.points_of(npc_id))
	if not heart_text.is_empty():
		shown_name += " " + heart_text
	_prompt.text = "%s [F]" % shown_name if _player_near else shown_name
	_prompt.modulate = Color(1, 0.9, 0.4) if _player_near else Color(1, 1, 1, 0.8)
