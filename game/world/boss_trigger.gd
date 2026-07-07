class_name BossTrigger
extends Area2D

## 보스 소환 지역. 플레이어가 들어오면 보스를 소환한다.
## linked_quest 가 완료 상태면 다시 등장하지 않는다 (비우면 항상 등장).

const BossScene := preload("res://game/world/boss.tscn")

@export var boss_id: StringName = &"slime_king"
@export var linked_quest: StringName = &""

var _boss: Boss


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	if _boss != null and is_instance_valid(_boss):
		return
	if linked_quest != &"":
		var quest := GameDB.get_entity(linked_quest)
		if quest != null and Quests.state_of(quest) == QuestState.State.COMPLETED:
			return
	# body_entered 는 물리 플러시 중이라 물리 바디 추가는 지연시킨다.
	_spawn_boss.call_deferred()


func _spawn_boss() -> void:
	if _boss != null and is_instance_valid(_boss):
		return
	_boss = BossScene.instantiate() as Boss
	_boss.entity_id = boss_id
	_boss.add_to_group("spawned_enemy")
	get_tree().current_scene.add_child(_boss)
	_boss.global_position = global_position + Vector2(0, -60)
	WorldFx.float_text(self, global_position + Vector2(0, -90), _boss.boss_name() + " 등장!", Color(1.0, 0.45, 0.35))
