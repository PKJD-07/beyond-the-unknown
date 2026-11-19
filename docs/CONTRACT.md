# Architecture

One autoload, `GameManager` (`scripts/game_manager.gd`), owns all rules and state.
Scenes only call its functions and listen to its signals. It has no visuals.

## GameManager API

### State (read only from outside)
- `cells: int` power cells collected
- `is_over: bool` true after win or game over (player and monster freeze)
- `checkpoint: Vector2` where the player respawns
- `current_room: Node` room the player is in; `creature_room: Node` room the monster is in

### Functions
| Call | Who calls it | What it does |
|---|---|---|
| `start_new_game()` | main.gd on restart, then `get_tree().reload_current_scene()` | Reset all state |
| `enter_room(room)` | room.gd, player entered | Save checkpoint, set `current_room` |
| `creature_entered_room(room)` | room.gd, monster entered | Set `creature_room` |
| `kill_player()` | creature.gd on touch | +1 death in `current_room`; 3 = game over, else respawn |
| `collect_cell()` | power_cell.gd | +1 cell; at 3 emits `exit_unlocked` |
| `can_exit() -> bool` | exit_door.gd | True when `cells >= CELLS_TO_EXIT` |
| `player_escaped()` | exit_door.gd | Win if `can_exit()` |
| `drop_player(door)` | trap_door.gd on E | Pick landing room (risky door = monster's room), emit `player_dropped` |
| `creature_fell()` | trap_door.gd, monster walked on lured door | Emit `creature_gone` |
| `creature_speed_bonus() -> float` | creature.gd | `cells * SPEED_PER_CELL` |
| `deaths_here() -> int` | HUD | Deaths in `current_room` |
| `current_room_name() -> String` | HUD | Name of `current_room`, or "nowhere" |

### Signals
| Signal | Listeners |
|---|---|
| `checkpoint_saved(room_name: String)` | HUD (flash "Checkpoint") |
| `player_died(deaths_here: int)` | HUD, audio |
| `player_respawned(position: Vector2)` | player (teleport), creature (move to a far spawn) |
| `player_dropped(position: Vector2, risky: bool)` | player (teleport), HUD, audio |
| `creature_lost_track(seconds: float)` | creature (stop chasing, wander) |
| `creature_gone(seconds: float)` | creature (hide, then reappear at a spawn) |
| `cells_changed(collected: int, needed: int)` | HUD |
| `exit_unlocked` | exit door (turn green), audio |
| `game_over(won: bool, reason: String)` | HUD (end screen), audio |

### Constants (top of game_manager.gd)
`PLAYER_SPEED = 150.0`, `CREATURE_BASE_SPEED = 70.0`, `RESPAWN_WAIT_SECONDS = 3.0`,
`CELLS_TO_EXIT = 3`, `DEATHS_TO_LOSE = 3`, `SPEED_PER_CELL = 15.0`,
`LOST_TRACK_SECONDS = 4.0`, `LURE_OPEN_SECONDS = 5.0`, `CREATURE_GONE_SECONDS = 6.0`,
`DOOR_COOLDOWN_SECONDS = 12.0`, `RISKY_DOOR_RATIO = 4` (1 in 4, at least 1)

## Groups
- `player`: the player body. Monster, doors, cells and exit find it by this group.
- `creature`: the monster body (added by creature.gd). Rooms track it by this group.
- `creature_spawn`: Marker2Ds where the monster reappears (respawn, after falling in).
- `room`: one Area2D per room (`room.gd`). Child `Marker2D` named `Checkpoint` is the
  respawn point and the landing point for trap doors. The area is 16 px smaller than
  the floor on each side, so the player never touches two rooms at once in a doorway.
- `trap_door`: every trap door. GameManager picks the risky ones at game start.

## Collision layers
1 player, 2 walls, 3 monster, 4 pickups/doors. Rooms mask 1 + 3.

## Inputs
`move_up/down/left/right` (WASD + arrows), `interact` (E: use door), `lure` (Q: open door).

## Scenes
| Scene | Script | Purpose |
|---|---|---|
| `scenes/main.tscn` | `main.gd` | Station: floors, walls, navigation, rooms, doors, cells, exit, HUD. R restarts |
| `scenes/player.tscn` | `player.gd` | Top-down movement, camera, teleports on respawn/drop |
| `scenes/creature.tscn` | `creature.gd` | Nav chase, kills on touch, lost-track and fell-in states |
| `scenes/room.tscn` | `room.gd` | Room Area2D + Checkpoint marker |
| `scenes/trap_door.tscn` | `trap_door.gd` | (Phase C) E drop, Q lure, cooldown, ready/open/cooldown look |
| `scenes/power_cell.tscn` | `power_cell.gd` | (Phase D) Pickup, calls `collect_cell()` |
| `scenes/exit_door.tscn` | `exit_door.gd` | Locked grey / open green, win on enter |
| (in main.tscn) | `hud.gd` | CanvasLayer built in code: cells, deaths, prompts, end screen |
| (autoload) | `audio_hooks.gd` | Empty sound hooks wired to GameManager signals |
