# Architecture

One autoload, `GameManager` (`scripts/game_manager.gd`), owns all rules and state.
Scenes only call its functions and listen to its signals. It has no visuals.

## GameManager API

### State (read only from outside)
- `cells: int` power cells collected
- `is_over: bool` true after win or game over (player and monster freeze)
- `checkpoint: Vector2` where the player respawns
- `current_room: Node` room the player is in; `creature_room: Node` room the monster is in
- `risky_doors: Array[Node]` trap doors that drop the player into the monster's room (secret)
- `total_deaths: int` all deaths this run (win/lose screen)
- `start_msec`, `end_msec: int` run clock (use `play_time_seconds()`)

### Functions
| Call | Who calls it | What it does |
|---|---|---|
| `start_new_game()` | main.gd on restart, then `get_tree().reload_current_scene()` | Reset all state (clears `risky_doors`) |
| `pick_risky_doors()` | main.gd `_ready` (all doors exist by then) | 1 in `RISKY_DOOR_RATIO` of the `trap_door` group, at least 1, random |
| `enter_room(room)` | room.gd, player entered | Save checkpoint, set `current_room`. Main Corridor (`CORRIDOR_ROOM_NAME`): checkpoint at (x of the room they came from = its doorway, corridor centre y) instead of its Checkpoint marker |
| `creature_entered_room(room)` | room.gd, monster entered | Set `creature_room` |
| `kill_player()` | creature.gd on touch | +1 death in `current_room`; 3 = game over, else respawn |
| `collect_cell()` | power_cell.gd | +1 cell, emits `cells_changed`; at 3 emits `exit_unlocked`. Cells are kept on death, reset only by `start_new_game()` |
| `can_exit() -> bool` | exit_door.gd | True when `cells >= CELLS_TO_EXIT` |
| `player_escaped()` | exit_door.gd | Win if `can_exit()` |
| `drop_player(door)` | trap_door.gd (E, or player walks onto an open door) | Normal: random other room, checkpoint at that room's Checkpoint marker (corridor too), `player_dropped(landing, false)`, `creature_lost_track`. Risky: monster's room, `player_dropped(landing, true)`, no lost track. A risky door with the monster in the player's own room acts as normal (never lands you in the same room) |
| `creature_fell()` | trap_door.gd, monster walked on an open door | Emit `creature_gone(CREATURE_GONE_SECONDS)` |
| `creature_speed_bonus() -> float` | creature.gd (`CREATURE_BASE_SPEED + bonus`) | `cells * CREATURE_SPEED_PER_CELL` |
| `play_time_seconds() -> int` | HUD end screen | Seconds since the run started; frozen once the game ends |
| `deaths_here() -> int` | HUD | Deaths in `current_room` |
| `current_room_name() -> String` | HUD | Name of `current_room`, or "nowhere" |

### Signals
| Signal | Listeners |
|---|---|
| `checkpoint_saved(room_name: String)` | HUD (flash "Checkpoint") |
| `player_died(deaths_here: int)` | HUD, audio |
| `player_respawned(position: Vector2)` | player (teleport), creature (move to a far spawn) |
| `player_dropped(position: Vector2, risky: bool)` | player (teleport), HUD (fade + message), audio |
| `creature_lost_track(seconds: float)` | creature (LOST: walk to a random spawn outside the player's room) |
| `creature_gone(seconds: float)` | creature (GONE: hidden, then reappears at a spawn outside the player's room and rests `CREATURE_RETURN_WAIT_SECONDS`), HUD ("It fell!"), audio |
| `cells_changed(collected: int, needed: int)` | HUD (Cells n/3, "Cell n/3. It's getting faster.") |
| `exit_unlocked` | exit door (turn green and pulse), HUD ("The exit is powered. RUN."), audio |
| `game_over(won: bool, reason: String)` | HUD (end screen with time mm:ss and total deaths), audio |

### Constants (top of game_manager.gd)
`PLAYER_SPEED = 150.0`, `CREATURE_BASE_SPEED = 70.0`, `RESPAWN_WAIT_SECONDS = 3.0`,
`CELLS_TO_EXIT = 3`, `DEATHS_TO_LOSE = 3`, `CREATURE_SPEED_PER_CELL = 15.0`,
`LOST_TRACK_SECONDS = 4.0`, `LURE_OPEN_SECONDS = 5.0`, `CREATURE_GONE_SECONDS = 6.0`,
`CREATURE_RETURN_WAIT_SECONDS = 3.0`, `DOOR_COOLDOWN_SECONDS = 12.0`, `RISKY_DOOR_RATIO = 4` (1 in 4, at least 1)

## Groups
- `player`: the player body. Monster, doors, cells and exit find it by this group.
- `creature`: the monster body (added by creature.gd). Rooms track it by this group.
- `creature_spawn`: Marker2Ds where the monster reappears (respawn, after falling in).
- `room`: one Area2D per room (`room.gd`). Child `Marker2D` named `Checkpoint` is the
  respawn point; child `Marker2D` named `Landing` is where trap doors drop the player
  (inside the room area, away from the room's creature spawn). The area is 16 px smaller
  than the floor on each side, so the player never touches two rooms at once in a doorway.
  The room's node name is its room id (shown in the HUD). The Main Corridor uses the same
  room.tscn with its CollisionShape2D overridden to 1616x88.

## Level layout (main.tscn, "Deck 04")
Two rows of four 400x300 rooms with a 120 px Main Corridor between them (9 rooms total).
- Top, left to right: Crew Quarters, Medical Bay, Security Room, Storage Room.
- Bottom, left to right: Escape Pod, Control Room, Laboratory, Engine Room.
- Each room has one 80 px doorway in the middle of the wall facing the corridor.
- Player starts in Crew Quarters, monster in Laboratory, exit on the Escape Pod's bottom wall.
- One trap door per room (9). One `creature_spawn` per room (centre), plus 2 more at the
  corridor's 1/4 and 3/4 points (11 total).
- Props: StaticBody2D on layer 2 (ColorRect + Label), under `Navigation/Props`.
- `Walls` and `Props` are children of the `Navigation` NavigationRegion2D, so after moving
  any of them: select `Navigation` and press Bake NavigationPolygon (agent_radius 18).
- `power_cell`: every power cell pickup (added by power_cell.gd). One each in Medical Bay, Storage Room and Engine Room.
- `trap_door`: every trap door (added by trap_door.gd). GameManager picks the risky ones
  when main.tscn is ready; the HUD reads them for the hint.

## Trap door (`trap_door.gd`, `class_name TrapDoor`)
States `READY` (dark brown), `OPEN` (black, red edge), `COOLDOWN` (grey). Colours are
constants at the top of the script for Art to swap.
- E while standing on a READY door: `drop_player(self)`, then COOLDOWN.
- Q within 48 px of a READY door: OPEN for `LURE_OPEN_SECONDS`, then COOLDOWN.
- OPEN + monster touches it: `creature_fell()`, COOLDOWN. OPEN + player walks on: drop, COOLDOWN.
- COOLDOWN lasts `DOOR_COOLDOWN_SECONDS`, then READY.
- `player_on()`, `player_near()`, `hint_text()` are used by the HUD.

## Creature states (`creature.gd`)
`CHASE` follow the player · `REST` faded and harmless (after respawn or after a fall) ·
`LOST` walk to a spawn · `GONE` hidden, collisions off.

## Collision layers
1 player, 2 walls, 3 monster, 4 pickups/doors. Rooms and trap doors mask 1 + 3.

## Inputs
`move_up/down/left/right` (WASD + arrows), `interact` (E: use door), `lure` (Q: open door).

## Scenes
| Scene | Script | Purpose |
|---|---|---|
| `scenes/main.tscn` | `main.gd` | Deck 04 (see Level layout): floors, room names, navigation (walls, props), rooms, doors, cells, exit, HUD. R restarts |
| `scenes/player.tscn` | `player.gd` | Top-down movement, camera, teleports on respawn/drop |
| `scenes/creature.tscn` | `creature.gd` | Nav chase, kills on touch, lost-track and fell-in states |
| `scenes/room.tscn` | `room.gd` | Room Area2D + Checkpoint and Landing markers |
| `scenes/trap_door.tscn` | `trap_door.gd` | 32x32 Area2D: E drop, Q lure, cooldown, ready/open/cooldown look. One per room in main.tscn |
| `scenes/power_cell.tscn` | `power_cell.gd` | 20x20 yellow pulsing Area2D. Player touch: `collect_cell()`, pop, free |
| `scenes/exit_door.tscn` | `exit_door.gd` | Locked grey / open green, win on enter |
| (in main.tscn) | `hud.gd` | CanvasLayer built in code: cells, deaths, messages, door hint, drop fade, end screen |
| (autoload) | `audio_hooks.gd` | Empty sound hooks wired to GameManager signals |
