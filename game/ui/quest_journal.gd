class_name QuestJournal
extends PanelContainer

## 퀘스트 일지 (J). 좌측 목록에서 선택하면 우측에 상세를 보여준다.
## 수락 가능 → [수락], 완료 가능 → [완료] 버튼이 뜬다. 잠긴 퀘스트는 숨긴다.

const STATE_ORDER: Array[QuestState.State] = [
	QuestState.State.READY,
	QuestState.State.ACTIVE,
	QuestState.State.AVAILABLE,
	QuestState.State.COMPLETED,
]

var _listed: Array[DataEntity] = []
var _selected_id: StringName = &""

@onready var _list: ItemList = %QuestList
@onready var _title: Label = %DetailTitle
@onready var _state_label: Label = %DetailState
@onready var _description: Label = %DetailDescription
@onready var _objectives_box: VBoxContainer = %DetailObjectives
@onready var _reward_label: Label = %DetailReward
@onready var _action_button: Button = %ActionButton


func _ready() -> void:
	Quests.changed.connect(_refresh)
	_list.item_selected.connect(_on_list_selected)
	_action_button.pressed.connect(_on_action_pressed)
	visibility_changed.connect(func() -> void:
		if visible:
			_refresh())
	_refresh()


func _refresh() -> void:
	_list.clear()
	_listed.clear()
	for wanted_state: QuestState.State in STATE_ORDER:
		for quest: DataEntity in Quests.all_quests():
			if Quests.state_of(quest) != wanted_state:
				continue
			var index := _list.add_item("[%s]  %s" % [QuestState.NAMES[wanted_state], quest.display_name])
			if wanted_state == QuestState.State.COMPLETED:
				_list.set_item_custom_fg_color(index, Color(1, 1, 1, 0.45))
			_listed.append(quest)
	var selected := _find_listed_index(_selected_id)
	if selected < 0 and not _listed.is_empty():
		selected = 0
	if selected >= 0:
		_list.select(selected)
		_show_details(_listed[selected])
	else:
		_show_details(null)


func _find_listed_index(quest_id: StringName) -> int:
	for i in _listed.size():
		if _listed[i].id == quest_id:
			return i
	return -1


func _on_list_selected(index: int) -> void:
	_selected_id = _listed[index].id
	_show_details(_listed[index])


func _show_details(quest: DataEntity) -> void:
	for child in _objectives_box.get_children():
		child.queue_free()
	if quest == null:
		_title.text = "퀘스트 없음"
		_state_label.text = ""
		_description.text = "촌장에게 말을 걸어 퀘스트를 받아 보세요."
		_reward_label.text = ""
		_action_button.visible = false
		return
	_selected_id = quest.id
	var state := Quests.state_of(quest)
	var giver := StringName(str(quest.get_value("giver")))
	_title.text = quest.display_name
	_state_label.text = "%s  ·  의뢰인: %s" % [
		QuestState.NAMES[state],
		QuestObjective.TARGET_NAMES.get(giver, String(giver)),
	]
	_description.text = str(quest.get_value("description"))
	var objectives := Quests.objectives_of(quest)
	for i in objectives.size():
		var progress: int = Quests.progress_of(quest, i)
		var line := Label.new()
		line.text = "%s %s  %d / %d" % [
			"✔" if progress >= objectives[i].required else "·",
			objectives[i].describe(),
			progress,
			objectives[i].required,
		]
		_objectives_box.add_child(line)
	_reward_label.text = _describe_rewards(quest)
	match state:
		QuestState.State.AVAILABLE:
			_action_button.text = "수락"
			_action_button.visible = true
		QuestState.State.READY:
			_action_button.text = "완료"
			_action_button.visible = true
		_:
			_action_button.visible = false


func _on_action_pressed() -> void:
	var index := _find_listed_index(_selected_id)
	if index < 0:
		return
	var quest := _listed[index]
	match Quests.state_of(quest):
		QuestState.State.AVAILABLE:
			Quests.start(quest)
		QuestState.State.READY:
			Quests.turn_in(quest)


func _describe_rewards(quest: DataEntity) -> String:
	var parts: PackedStringArray = []
	var gold: Variant = quest.get_value("reward_gold")
	if gold is int and gold > 0:
		parts.append("%d G" % gold)
	var items := ItemRequirement.parse_list(str(quest.get_value("reward_items")))
	if not items.is_empty():
		parts.append(ItemRequirement.describe(items))
	return "보상:  " + ", ".join(parts) if not parts.is_empty() else ""
