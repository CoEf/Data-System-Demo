**English** | [한국어](README.ko.md)

# Fable Data System — Demo

A top-down 2D action-RPG demo built to showcase the
[**Data System**](addons/data_system/README.md) addon: a resource-driven data
management plugin for Godot. Every item, monster, quest, dungeon, NPC, and
building in this demo is defined as data — a combination of categories/components
— and driven by generic game systems that read it through `GameDB`.

## What's Here

- [`addons/data_system/`](addons/data_system/README.md) — the addon itself
  (see its own README for the editor/runtime API docs)
- `game/` — this demo's systems, world scenes, and UI
- `data/` — this demo's data: 18 categories, ~70 entities (items, enemies,
  quests, dungeons, NPCs, recipes, buildables...)

## Requirements

- Godot 4.7+ (uses the `Forward Plus` renderer and Jolt physics)

## Running

Open the project in Godot and run it — the main scene is `game/main.tscn`.

## Controls

| Action | Key |
|---|---|
| Move | WASD / Arrow keys |
| Attack | Left mouse button |
| Interact | F |
| Inventory | I / Tab |
| Crafting | C |
| Build mode | B |
| Quest journal | J |
| Hotbar select | 1–5 |
| Save | F5 |
| Load | F9 |

## Systems

Seven autoloads drive the demo. Each keeps only playtime state and reads its
definitions from `GameDB` (the addon's runtime API):

| Autoload | Script | Responsibility |
|---|---|---|
| `Items` | `game/core/item_system.gd` | Inventory, hotbar, equipment, drag cursor, shop, gold |
| `Quests` | `game/quests/quest_system.gd` | Quest progression: LOCKED → AVAILABLE → ACTIVE → READY → COMPLETED |
| `Stats` | `game/stats/stat_system.gd` | Base stats + equipment bonuses + buffs, derived formulas (health/attack/speed) |
| `Builds` | `game/build/build_system.gd` | Grid-based base building: placement/demolition |
| `Dungeons` | `game/dungeon/dungeon_system.gd` | Wave-based combat arenas, including bosses |
| `Affinity` | `game/npc/affinity_system.gd` | NPC affinity via gifts/conversation/quests → shop discounts |
| `Saves` | `game/core/save_manager.gd` | Save/load to a JSON file under `user://` |

## Data Categories

Defined under `data/categories/`; each `.tres` file is a `DataCategory` used to
compose the entities in `data/entities/`:

```
buildable, consumable, crop, dungeon, enemy, equipment, harvestable,
item, loot, npc, quest, quest_reward, recipe, shop, stats, tool, trap, weapon
```

The `game/data/create_*.gd` scripts generate the initial dataset (items,
weapons, quests, dungeons, farming, bosses, world objects...) that populates
`data/`. Category logic scripts live in `game/data/logic/`
(`consumable_logic.gd`, `quest_logic.gd`, `stat_logic.gd`).

## Project Structure

```
game/
├── main.gd / main.tscn  # entry scene: connects player/UI, spawns world items & buildings
├── core/                # item system, inventory, equipment, save manager
├── craft/                # crafting logic
├── build/                # base building
├── dungeon/              # wave arenas
├── npc/                  # affinity system
├── quests/               # quest system
├── stats/                # stat system
├── data/                 # data-generation scripts + category logic
├── world/                # player, enemies, boss, buildings, farm plots, traps...
└── ui/                   # inventory, hotbar, crafting, shop, quest journal...
```
