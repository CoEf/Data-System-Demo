extends Node

## 퀘스트 시스템 전역 상태 (오토로드 "Quests").
## 퀘스트 정의는 data_system 의 "quest" 카테고리 엔티티에서 읽고,
## 여기서는 진행 상태(시작/이벤트 카운트/완료)만 관리한다.
##
## 상태 흐름: LOCKED(선행퀘 미완) → AVAILABLE → ACTIVE → READY(목표 달성) → COMPLETED(보상 수령)
## kill/talk 목표는 notify_*() 이벤트로 세고, collect 목표는 인벤토리를 실시간 집계한다.

signal changed
signal quest_completed(quest_id: StringName)

var _started: Dictionary[StringName, bool] = {}
var _completed: Dictionary[StringName, bool] = {}
## quest_id → { 목표 인덱스: 이벤트 카운트 }. collect 는 저장하지 않는다.
var _counts: Dictionary[StringName, Dictionary] = {}
var _objective_cache: Dictionary[StringName, Array] = {}


func _ready() -> void:
	# collect 목표는 인벤토리 내용이 진행도이므로 변화를 그대로 전파한다.
	Items.inventory.changed.connect(_on_items_changed)
	Items.hotbar.changed.connect(_on_items_changed)


# ---------------------------------------------------------------- 조회

func all_quests() -> Array[DataEntity]:
	return GameDB.get_entities_with_category("quest")


func quests_for_giver(npc_id: StringName) -> Array[DataEntity]:
	var result: Array[DataEntity] = []
	for quest: DataEntity in all_quests():
		if StringName(str(quest.get_value("giver"))) == npc_id:
			result.append(quest)
	return result


func objectives_of(quest: DataEntity) -> Array[QuestObjective]:
	if not _objective_cache.has(quest.id):
		_objective_cache[quest.id] = QuestObjective.parse_list(str(quest.get_value("objectives")))
	var result: Array[QuestObjective] = []
	result.assign(_objective_cache[quest.id])
	return result


func state_of(quest: DataEntity) -> QuestState.State:
	if _completed.has(quest.id):
		return QuestState.State.COMPLETED
	if _started.has(quest.id):
		return QuestState.State.READY if _all_objectives_met(quest) else QuestState.State.ACTIVE
	var prerequisite := str(quest.get_value("prerequisite")).strip_edges()
	if prerequisite.is_empty() or _completed.has(StringName(prerequisite)):
		return QuestState.State.AVAILABLE
	return QuestState.State.LOCKED


func progress_of(quest: DataEntity, objective_index: int) -> int:
	var objectives := objectives_of(quest)
	if objective_index < 0 or objective_index >= objectives.size():
		return 0
	var objective := objectives[objective_index]
	if objective.type == QuestObjective.Type.COLLECT:
		return mini(objective.required, Items.count_item(objective.target))
	var counts: Dictionary = _counts.get(quest.id, {})
	return mini(objective.required, counts.get(objective_index, 0))


# ---------------------------------------------------------------- 진행

func start(quest: DataEntity) -> void:
	if state_of(quest) != QuestState.State.AVAILABLE:
		return
	_started[quest.id] = true
	_counts[quest.id] = {}
	changed.emit()


## 보상 수령. collect 목표의 아이템은 이때 회수한다.
func turn_in(quest: DataEntity) -> bool:
	if state_of(quest) != QuestState.State.READY:
		return false
	for objective: QuestObjective in objectives_of(quest):
		if objective.type == QuestObjective.Type.COLLECT:
			Items.remove_item(objective.target, objective.required)
	var gold: Variant = quest.get_value("reward_gold")
	if gold is int and gold > 0:
		Items.gold += gold
	ItemRequirement.give_all(ItemRequirement.parse_list(str(quest.get_value("reward_items"))))
	_completed[quest.id] = true
	var giver := str(quest.get_value("giver")).strip_edges()
	if not giver.is_empty():
		Affinity.add(StringName(giver), Affinity.QUEST_POINTS)
	var logic := quest.get_logic("quest")
	if logic != null and logic.has_method("on_completed"):
		logic.call("on_completed", Items.player)
	quest_completed.emit(quest.id)
	changed.emit()
	return true


## 월드 이벤트 알림: 적 처치.
func notify_kill(target: StringName) -> void:
	_bump_counts(QuestObjective.Type.KILL, target)


## 월드 이벤트 알림: NPC 와 대화.
func notify_talk(npc_id: StringName) -> void:
	_bump_counts(QuestObjective.Type.TALK, npc_id)


## 월드 이벤트 알림: 던전 클리어.
func notify_clear(dungeon_id: StringName) -> void:
	_bump_counts(QuestObjective.Type.CLEAR, dungeon_id)


# ---------------------------------------------------------------- 세이브

func to_save_data() -> Dictionary:
	var started: Array = []
	for id: StringName in _started:
		started.append(String(id))
	var completed: Array = []
	for id: StringName in _completed:
		completed.append(String(id))
	var counts: Dictionary = {}
	for id: StringName in _counts:
		var per: Dictionary = {}
		for index: Variant in _counts[id]:
			per[str(index)] = _counts[id][index]
		counts[String(id)] = per
	return {"started": started, "completed": completed, "counts": counts}


func load_save_data(data: Dictionary) -> void:
	_started.clear()
	_completed.clear()
	_counts.clear()
	for id: Variant in data.get("started", []) as Array:
		_started[StringName(str(id))] = true
	for id: Variant in data.get("completed", []) as Array:
		_completed[StringName(str(id))] = true
	var counts_data: Variant = data.get("counts", {})
	if counts_data is Dictionary:
		for id: Variant in counts_data:
			var per: Dictionary = {}
			var src: Variant = counts_data[id]
			if src is Dictionary:
				for index: Variant in src:
					per[str(index).to_int()] = int(src[index])
			_counts[StringName(str(id))] = per
	changed.emit()


# ---------------------------------------------------------------- 내부

func _bump_counts(type: QuestObjective.Type, target: StringName) -> void:
	var dirty := false
	for quest: DataEntity in all_quests():
		if not _started.has(quest.id) or _completed.has(quest.id):
			continue
		var objectives := objectives_of(quest)
		var counts: Dictionary = _counts.get(quest.id, {})
		for i in objectives.size():
			var objective := objectives[i]
			if objective.type != type or objective.target != target:
				continue
			var current: int = counts.get(i, 0)
			if current < objective.required:
				counts[i] = current + 1
				dirty = true
		_counts[quest.id] = counts
	if dirty:
		changed.emit()


func _all_objectives_met(quest: DataEntity) -> bool:
	var objectives := objectives_of(quest)
	for i in objectives.size():
		if progress_of(quest, i) < objectives[i].required:
			return false
	return true


func _on_items_changed() -> void:
	changed.emit()
