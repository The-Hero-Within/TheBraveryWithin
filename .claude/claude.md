# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

**Tradeoff:** These guidelines bias toward caution over speed. For trivial tasks, use judgment.

## 1. Think Before Coding

**Don't assume. Don't hide confusion. Surface tradeoffs.**

Before implementing:
- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them - don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.

## 2. Simplicity First

**Minimum code that solves the problem. Nothing speculative.**

- No features beyond what was asked.
- No abstractions for single-use code.
- No "flexibility" or "configurability" that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.

Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

## 3. Surgical Changes

**Touch only what you must.**

When editing existing code:
- Don't refactor things that aren't broken.

When your changes create orphans:
- Remove imports/variables/functions that YOUR changes made unused.
- Don't remove pre-existing dead code unless asked.

The test: Every changed line should trace directly to the user's request.

**These guidelines are working if:** fewer unnecessary changes in diffs, fewer rewrites due to overcomplication, and clarifying questions come before implementation rather than after mistakes.

## 4. Do not make assumptions

**Do not waste time by thinking too hard when it can be solved with a simple question for clarification**

- If "But wait", "Actually", "Wait" appears in your thinking, make sure to ask me for more specifics.

---

## Running the Game

This is a **Godot 4** project. There is no CLI build step.

- **Run:** Open in the Godot editor and press **F5** (run project) or **F6** (run current scene).
- **Verify changes:** The user play-tests the game themselves. Use the `mcp__godot-ai__*` MCP tools or `mcp__godot-ai__logs_read` to observe runtime behavior without running the project yourself.
- **No automated tests** exist for game logic. There is a `addons/godot_ai` test harness, but it is for the Godot AI addon only — do not add game tests there.

---

## Architecture

### Two Battle Systems (Legacy vs. Current)

There are **two separate battle implementations**. The legacy one lives in `Scripts/game.gd` (attached to `Scenes/game.tscn`). The **current system** lives in `Scripts/Battle/` and is used by `Scenes/BattleUI.tscn` and `Scenes/BattleActors/`. All new battle work should go into the current system.

### Current Battle System (`Scripts/Battle/`)

The current system uses a **CTB (Conditional Turn-Based)** model. Every unit has a `next_act_time` on a shared tick counter; `turn_delay = 100 / speed`, so faster units act more often. Time is frozen while the player is in a menu.

Key class responsibilities:

| Class | Role |
|---|---|
| `BattleController` | Owns the game loop: picks next actor, routes player turns to `BattleUI`, runs enemy turns, calls `next_turn()` after each action. |
| `BattleLogic` | Pure calculations only — damage, crit/weak rolls, turn forecasting. No node references. |
| `BattleActor` | The in-scene character node. Plays animations, owns `current_hp`, holds a `BattleUnitData` resource. |
| `BattleUnitData` | Resource: stats (HP, speed, defense, crit chance) + an `Array[BattleMoveData]`. |
| `BattleMoveData` | Resource: one attack's numbers (damage multiplier, accuracy, crit bonus, animation name). |
| `BattleUI` | CanvasLayer: draws menus, damage floaters, and the turn-order strip. Communicates back to `BattleController` via signals (`attack_pressed`, `move_chosen`, etc.). |
| `WaveManager` | Spawns enemy scenes for the current wave, clears them between waves, emits `actor_will_be_cleared` so `BattleController` can clean up its arrays. |
| `BattleEncounterData` | Resource: up to 5 `BattleWaveData` slots that define a full encounter. |
| `BattleWaveData` | Resource: up to 5 `PackedScene` slots (enemy actors) per wave. |
| `TurnIndicator` | Pure visual: a bobbing arrow + ground ring drawn with `_draw()`. `BattleController` moves it and toggles visibility; this script only animates. |

### Groups

Actors are identified by Godot groups, not by type checks:
- `"battle_players"` — player-controlled actors
- `"battle_enemies"` — enemy actors (added at spawn by `WaveManager`)

`BattleController.collect_battle_actors()` rebuilds `player_actors` and `enemy_actors` arrays from these groups at the start of each wave.

### Resource Data Flow

`BattleEncounterData` → `BattleWaveData[]` → `PackedScene[]` (enemy actors) → spawned `BattleActor` nodes with `BattleUnitData` attached.

Authored resources live in `Resources/`:
- `Resources/BattleUnits/` — unit stat files (`.tres`)
- `Resources/BattleMoves/` — move definition files (`.tres`)
- `Resources/BattleWaves/` — wave compositions
- `Resources/BattleEncounters/` — full encounter definitions

### Signals Flow (Player Turn)

`BattleUI` → signal → `BattleController` → calls `use_move()` → `await` animation → `BattleLogic.calculate_damage()` → apply HP → `next_turn()`

### `VERSION CHECK` Comments

Resource scripts (`BattleEncounterData`, `BattleWaveData`) have `# VERSION CHECK:` header comments. These guard against Godot editor reload races where a class isn't registered yet. Do not remove them.
