class_name StatusEffects
extends RefCounted

## 화상(지속 피해)/빙결(감속) 상태이상. 적/허수아비가 공유하는 헬퍼.
## 소유자는 매 프레임 tick() 을 호출하고 반환된 화상 피해를 적용한다.

const BURN_TICK_INTERVAL := 0.5
const BURN_TINT := Color(1.4, 0.75, 0.5)
const FREEZE_TINT := Color(0.6, 0.78, 1.4)

var _burn_left := 0.0
var _burn_dps := 0.0
var _burn_accum := 0.0
var _freeze_left := 0.0
var _freeze_slow := 1.0


## type: "burn"(power = 초당 피해) / "freeze"(power = 감속 비율 0~1)
func apply(type: String, duration: float, power: float) -> void:
	if duration <= 0.0:
		return
	match type:
		"burn":
			_burn_left = maxf(_burn_left, duration)
			_burn_dps = maxf(_burn_dps, power)
		"freeze":
			_freeze_left = maxf(_freeze_left, duration)
			_freeze_slow = clampf(1.0 - power, 0.05, 1.0)


## 이번 프레임에 입힐 화상 피해를 반환한다 (0.5초 간격 틱).
func tick(delta: float) -> float:
	var damage := 0.0
	if _burn_left > 0.0:
		_burn_left -= delta
		_burn_accum += delta
		if _burn_accum >= BURN_TICK_INTERVAL:
			_burn_accum -= BURN_TICK_INTERVAL
			damage = _burn_dps * BURN_TICK_INTERVAL
		if _burn_left <= 0.0:
			_burn_dps = 0.0
	if _freeze_left > 0.0:
		_freeze_left -= delta
	return damage


func speed_multiplier() -> float:
	return _freeze_slow if _freeze_left > 0.0 else 1.0


func tint() -> Color:
	if _freeze_left > 0.0:
		return FREEZE_TINT
	if _burn_left > 0.0:
		return BURN_TINT
	return Color.WHITE
