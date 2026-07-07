extends CategoryLogic

## "stats" 카테고리 로직. 파생 스탯 공식을 데이터 쪽에서 정의한다.
## 이 스크립트만 바꾸면 코드 수정 없이 밸런스 공식을 교체할 수 있다.


func max_health(total_vitality: float) -> float:
	return 80.0 + total_vitality * 10.0


func attack_bonus(total_strength: float) -> float:
	return total_strength * 1.5


func move_speed(total_agility: float) -> float:
	return 260.0 + total_agility * 8.0
