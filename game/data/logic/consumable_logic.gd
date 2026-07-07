extends CategoryLogic

## "consumable" 카테고리 로직. 사용 성공 시 true 를 반환해야 개수가 줄어든다.
## heal_amount 로 회복하고, buff_stat 이 있으면 일정 시간 스탯 버프를 건다.


func use(user: Node) -> bool:
	var used := false
	var heal: Variant = value("heal_amount")
	if heal is int and heal > 0 and user != null and user.has_method("heal"):
		user.call("heal", heal)
		used = true
	var buff_stat: Variant = value("buff_stat")
	if buff_stat is String and not buff_stat.is_empty():
		var amount: Variant = value("buff_amount")
		var duration: Variant = value("buff_duration")
		Stats.add_buff(
				buff_stat,
				float(amount) if amount is int or amount is float else 0.0,
				float(duration) if duration is int or duration is float else 30.0)
		used = true
	return used
