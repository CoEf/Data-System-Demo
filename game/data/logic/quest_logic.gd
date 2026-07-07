extends CategoryLogic

## "quest" 카테고리 로직. 퀘스트 완료 시 훅.
## 필요하면 entity.id 로 분기해 퀘스트별 연출을 넣을 수 있다.


## 완료 보너스: 체력 전체 회복.
func on_completed(user: Node) -> void:
	if user != null and user.has_method("heal"):
		user.call("heal", 9999)
