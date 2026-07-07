[English](README.md) | **한국어**

# Fable Data System — 데모

[**Data System**](addons/data_system/README.ko.md) 애드온을 보여주기 위해 만든
탑다운 2D 액션 RPG 데모다. Data System 은 Godot 용 리소스 기반 데이터 관리
애드온이며, 이 데모의 모든 아이템·몬스터·퀘스트·던전·NPC·건설물은 카테고리(컴포넌트)
조합으로 정의된 데이터이고, 범용 게임 시스템들이 `GameDB` 를 통해 그 데이터를 읽어
동작한다.

## 구성

- [`addons/data_system/`](addons/data_system/README.ko.md) — 애드온 본체
  (에디터/런타임 API 문서는 해당 폴더의 README 참고)
- `game/` — 이 데모의 시스템, 월드 씬, UI
- `data/` — 이 데모의 데이터: 카테고리 18개, 엔티티 약 70개 (아이템, 몬스터,
  퀘스트, 던전, NPC, 레시피, 건설물 등)

## 요구 사항

- Godot 4.7 이상 (`Forward Plus` 렌더러, Jolt 물리 엔진 사용)

## 실행

Godot 에서 프로젝트를 열고 실행하면 된다. 메인 씬은 `game/main.tscn`.

## 조작법

| 동작 | 키 |
|---|---|
| 이동 | WASD / 방향키 |
| 공격 | 마우스 좌클릭 |
| 상호작용 | F |
| 인벤토리 | I / Tab |
| 제작 | C |
| 건설 모드 | B |
| 퀘스트 저널 | J |
| 핫바 선택 | 1–5 |
| 저장 | F5 |
| 불러오기 | F9 |

## 시스템

7개의 오토로드가 데모를 구동한다. 각 시스템은 진행 상태만 관리하고, 정의(데이터)는
애드온의 런타임 API 인 `GameDB` 에서 읽는다:

| 오토로드 | 스크립트 | 역할 |
|---|---|---|
| `Items` | `game/core/item_system.gd` | 인벤토리, 핫바, 장비, 드래그 커서, 상점, 골드 |
| `Quests` | `game/quests/quest_system.gd` | 퀘스트 진행: LOCKED → AVAILABLE → ACTIVE → READY → COMPLETED |
| `Stats` | `game/stats/stat_system.gd` | 기본 스탯 + 장비 보너스 + 버프 합산, 파생 공식(체력/공격력/이속) |
| `Builds` | `game/build/build_system.gd` | 그리드 기반 기지 건설: 배치/철거 |
| `Dungeons` | `game/dungeon/dungeon_system.gd` | 웨이브 전투 아레나 (보스 포함) |
| `Affinity` | `game/npc/affinity_system.gd` | 선물/대화/퀘스트를 통한 NPC 호감도 → 상점 할인 |
| `Saves` | `game/core/save_manager.gd` | `user://` 하위 JSON 파일로 저장/불러오기 |

## 데이터 카테고리

`data/categories/` 아래 정의되어 있으며, 각 `.tres` 파일은 `data/entities/` 의
엔티티를 구성하는 `DataCategory` 다:

```
buildable, consumable, crop, dungeon, enemy, equipment, harvestable,
item, loot, npc, quest, quest_reward, recipe, shop, stats, tool, trap, weapon
```

`game/data/create_*.gd` 스크립트들이 초기 데이터(아이템, 무기, 퀘스트, 던전,
농사, 보스, 월드 오브젝트 등)를 생성해 `data/` 를 채운다. 카테고리 로직 스크립트는
`game/data/logic/` 에 있다 (`consumable_logic.gd`, `quest_logic.gd`,
`stat_logic.gd`).

## 프로젝트 구조

```
game/
├── main.gd / main.tscn  # 진입 씬: 플레이어/UI 연결, 월드 아이템·건물 스폰
├── core/                # 아이템 시스템, 인벤토리, 장비, 세이브 매니저
├── craft/                # 제작 로직
├── build/                # 기지 건설
├── dungeon/              # 웨이브 아레나
├── npc/                  # 호감도 시스템
├── quests/               # 퀘스트 시스템
├── stats/                # 스탯 시스템
├── data/                 # 데이터 생성 스크립트 + 카테고리 로직
├── world/                # 플레이어, 적, 보스, 건물, 농장, 함정...
└── ui/                   # 인벤토리, 핫바, 제작창, 상점, 퀘스트 저널...
```
