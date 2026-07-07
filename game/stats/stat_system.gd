extends Node

## 캐릭터 스탯 (오토로드 "Stats").
## 기본 스탯은 "stats" 카테고리의 hero 엔티티에서, 보너스는 장비의
## stat_bonus DSL("strength:2,vitality:3")과 소비 아이템 버프에서 합산한다.
## 파생 공식(최대체력/공격력/이속)은 stat_logic.gd 가 정의한다.

signal stats_changed

const HERO_ID := &"hero"
const STAT_KEYS: PackedStringArray = ["strength", "vitality", "agility"]

var _buffs: Array[Buff] = []


class Buff:
	extends RefCounted
	var stat := ""
	var amount := 0.0
	var time_left := 0.0


func _ready() -> void:
	Items.equipment.changed.connect(func() -> void: stats_changed.emit())


func _process(delta: float) -> void:
	var expired := false
	for i in range(_buffs.size() - 1, -1, -1):
		_buffs[i].time_left -= delta
		if _buffs[i].time_left <= 0.0:
			_buffs.remove_at(i)
			expired = true
	if expired:
		stats_changed.emit()


# ---------------------------------------------------------------- 스탯 값

func hero() -> DataEntity:
	return GameDB.get_entity(HERO_ID)


func base_value(stat: String) -> float:
	var entity := hero()
	if entity == null:
		return 0.0
	var value: Variant = entity.get_value(stat)
	if value is float:
		return value
	if value is int:
		return float(value)
	return 0.0


func equipment_bonus(stat: String) -> float:
	var total := 0.0
	for slot: String in Equipment.SLOTS:
		var stack := Items.equipment.get_equipped(slot)
		if stack == null or stack.entity() == null:
			continue
		var bonus: Variant = stack.entity().get_value("stat_bonus")
		if bonus is String:
			total += _parse_bonus(bonus).get(stat, 0.0)
	return total


func buff_bonus(stat: String) -> float:
	var total := 0.0
	for buff: Buff in _buffs:
		if buff.stat == stat:
			total += buff.amount
	return total


func total(stat: String) -> float:
	return base_value(stat) + equipment_bonus(stat) + buff_bonus(stat)


func add_buff(stat: String, amount: float, duration: float) -> void:
	if stat.is_empty() or amount == 0.0 or duration <= 0.0:
		return
	var buff := Buff.new()
	buff.stat = stat
	buff.amount = amount
	buff.time_left = duration
	_buffs.append(buff)
	stats_changed.emit()


func active_buffs() -> Array[Buff]:
	return _buffs


# ---------------------------------------------------------------- 파생 스탯

func max_health() -> int:
	return int(_formula("max_health", total("vitality"), 80.0 + total("vitality") * 10.0))


func attack_bonus() -> float:
	return _formula("attack_bonus", total("strength"), total("strength") * 1.5)


func move_speed() -> float:
	return _formula("move_speed", total("agility"), 260.0 + total("agility") * 8.0)


## stat_logic.gd 의 공식을 우선 쓰고, 없으면 기본 공식으로 동작한다.
func _formula(method: String, arg: float, fallback: float) -> float:
	var entity := hero()
	if entity != null:
		var logic := entity.get_logic("stats")
		if logic != null and logic.has_method(method):
			var result: Variant = logic.call(method, arg)
			if result is float:
				return result
	return fallback


func _parse_bonus(text: String) -> Dictionary:
	var out: Dictionary = {}
	for req: ItemRequirement in ItemRequirement.parse_list(text):
		out[String(req.entity_id)] = out.get(String(req.entity_id), 0.0) + float(req.count)
	return out


# ---------------------------------------------------------------- 세이브

func to_save_data() -> Dictionary:
	var buffs: Array = []
	for buff: Buff in _buffs:
		buffs.append({"stat": buff.stat, "amount": buff.amount, "time_left": buff.time_left})
	return {"buffs": buffs}


func load_save_data(data: Dictionary) -> void:
	_buffs.clear()
	for entry: Variant in data.get("buffs", []) as Array:
		if entry is Dictionary:
			var buff := Buff.new()
			buff.stat = str(entry.get("stat", ""))
			buff.amount = float(entry.get("amount", 0.0))
			buff.time_left = float(entry.get("time_left", 0.0))
			if not buff.stat.is_empty() and buff.time_left > 0.0:
				_buffs.append(buff)
	stats_changed.emit()
