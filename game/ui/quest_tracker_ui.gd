class_name QuestTrackerUI
extends VBoxContainer

## 화면 우상단 퀘스트 추적기. 진행 중/완료 가능 퀘스트의 목표를 표시한다.

const TITLE_COLOR := Color(1.0, 0.85, 0.4)
const READY_COLOR := Color(0.5, 1.0, 0.6)
const DONE_COLOR := Color(0.6, 0.9, 0.6, 0.8)
const PENDING_COLOR := Color(1, 1, 1, 0.75)


func _ready() -> void:
	Quests.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	for child in get_children():
		child.queue_free()
	for quest: DataEntity in Quests.all_quests():
		var state := Quests.state_of(quest)
		if state != QuestState.State.ACTIVE and state != QuestState.State.READY:
			continue
		var title := Label.new()
		title.text = quest.display_name + ("  (완료 가능)" if state == QuestState.State.READY else "")
		title.add_theme_font_size_override("font_size", 14)
		title.add_theme_color_override(
				"font_color", READY_COLOR if state == QuestState.State.READY else TITLE_COLOR)
		add_child(title)
		var objectives := Quests.objectives_of(quest)
		for i in objectives.size():
			var progress: int = Quests.progress_of(quest, i)
			var done := progress >= objectives[i].required
			var line := Label.new()
			line.text = "  %s %s  %d / %d" % [
				"✔" if done else "·",
				objectives[i].describe(),
				progress,
				objectives[i].required,
			]
			line.add_theme_font_size_override("font_size", 12)
			line.add_theme_color_override("font_color", DONE_COLOR if done else PENDING_COLOR)
			add_child(line)
