class_name QuestState
extends Object

## 퀘스트 진행 상태 정의. (오토로드 enum 은 타입 힌트로 못 쓰므로 전역 클래스로 분리)

enum State { LOCKED, AVAILABLE, ACTIVE, READY, COMPLETED }

const NAMES: Dictionary[State, String] = {
	State.LOCKED: "잠김",
	State.AVAILABLE: "수락 가능",
	State.ACTIVE: "진행 중",
	State.READY: "완료 가능",
	State.COMPLETED: "완료",
}
