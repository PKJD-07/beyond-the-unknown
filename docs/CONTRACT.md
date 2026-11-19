# Architecture

One autoload, `GameManager` (`scripts/game_manager.gd`), owns all rules and state.
Scenes only call its functions and listen to its signals. It has no visuals.

## GameManager API

### State (read only from outside)
- `cells: int` power cells collected
- `is_over: bool` true after win or game over (player and monster freeze)
- `checkpoint: Vector2` where the player respawns
- `current_room: Node` room the player is in (each monster keeps its own `room`, set by room.gd)
- `risky_doors: Array[Node]` trap doors that drop the player into the nearest monster's room (secret)
- `lives: int` lives left, starts at `STARTING_LIVES` (HUD skulls); 0 = game over
- `total_deaths: int` all deaths this run (win/lose screen)
- Session state, never reset by `start_new_game()` / `start_run()`: `run_count: int` (runs started, `start_run` adds 1),
  `tutorial_seen: bool`, `cell_hint_seen: bool` (tutorial.gd sets them when it shows each one)
- `tutorial_open: bool` trap door tutorial panel on screen (pause menu ignores Esc); reset by `start_new_game()`
- `play_time: float` seconds played this run; `_process` adds delta while not `is_over`, so it stops on pause and at the end (use `play_time_seconds()`)

### Functions
| Call | Who calls it | What it does |
|---|---|---|
| `start_new_game()` | `start_run()` | Reset all state (clears `risky_doors`) |
| `start_run()` | title Start, Restart, Play again, pause Restart, R (main.gd) | Unpause, `run_count += 1`, `start_new_game()`, change scene to `MAIN_SCENE` |
| `is_first_run() -> bool` | tutorial.gd | `run_count <= 1` (0 = main.tscn started from the editor) |
| `go_to_title()` | end screens and pause menu Title | Unpause, change scene to `TITLE_SCENE` |
| `pick_risky_doors()` | main.gd `_ready` (all doors exist by then) | 1 in `RISKY_DOOR_RATIO` of the `trap_door` group, at least 1, random |
| `enter_room(room)` | room.gd, player entered | Save checkpoint, set `current_room`. Main Corridor (`CORRIDOR_ROOM_NAME`): checkpoint at (x of the room they came from = its doorway, corridor centre y) instead of its Checkpoint marker |
| `kill_player()` | creature.gd (any monster), `CREATURE_ROAR_SECONDS` after touch | `lives -= 1`, `total_deaths += 1`, emits `player_died(lives)`; 0 lives = game over ("It caught you 3 times."), else respawn at `checkpoint` |
| `collect_cell()` | power_cell.gd | +1 cell, emits `cells_changed`; at `SECOND_CREATURE_AT_CELLS` emits `second_creature_woke`; at 3 emits `exit_unlocked`. Cells are kept on death, reset only by `start_new_game()` |
| `can_exit() -> bool` | exit_door.gd | True when `cells >= CELLS_TO_EXIT` |
| `player_escaped()` | exit_door.gd | Win if `can_exit()` |
| `drop_player(door)` | trap_door.gd (E, or player walks onto an open door) | Normal: random other room, checkpoint at that room's Checkpoint marker (corridor too), `player_dropped(landing, false)`, `creature_lost_track` (every monster). Risky: room of the monster nearest to the player (`nearest_creature`), `player_dropped(landing, true)`, no lost track. A risky door with that monster in the player's own room acts as normal (never lands you in the same room) |
| `creature_fell(creature)` | trap_door.gd, a monster walked on an open door | Emit `creature_gone(creature, CREATURE_GONE_SECONDS)`; only that monster falls |
| `nearest_creature(point) -> Creature` | drop_player (risky), AudioHooks heartbeat | Closest monster in group `creature` that `is_active()` (not GONE), or null |
| `creature_speed_bonus() -> float` | creature.gd (`CREATURE_BASE_SPEED + bonus`) | `cells * CREATURE_SPEED_PER_CELL` |
| `play_time_seconds() -> int` | `play_time_text()` | Whole seconds of `play_time` |
| `play_time_text() -> String` | HUD timer, game over / win screens | Run time as "mm:ss" |
| `current_room_name() -> String` | HUD | Name of `current_room`, or "nowhere" |

### Signals
| Signal | Listeners |
|---|---|
| `checkpoint_saved(room_name: String)` | HUD (flash "Checkpoint") |
| `player_died(lives_left: int)` | HUD (red flash "IT FOUND YOU", "Lives left: n"), player (die animation), audio |
| `player_respawned(position: Vector2)` | player (teleport after the die animation), every creature (move to a spawn outside the player's room, away from other monsters, rest `RESPAWN_WAIT_SECONDS`) |
| `player_dropped(position: Vector2, risky: bool)` | player (teleport), HUD (fade + message), audio |
| `creature_lost_track(seconds: float)` | every creature (LOST: walk to a random spawn outside the player's room) |
| `creature_gone(creature: Creature, seconds: float)` | that creature only (GONE: hidden, then reappears at a spawn outside the player's room and rests `CREATURE_RETURN_WAIT_SECONDS`), HUD ("It fell!"), minimap (1 s red dot), audio (stops that creature's growl) |
| `cells_changed(collected: int, needed: int)` | HUD (Cells n/3, "Cell n/3. It's getting faster."), audio (cell_pickup; collected 0 = restart, music starts again) |
| `second_creature_woke` | main.gd (deferred: spawns a second creature.tscn in `Actors` at the `creature_spawn` farthest from the player, `speed_factor = SECOND_CREATURE_SPEED_FACTOR`, `wake(SECOND_CREATURE_WAIT_SECONDS)`), HUD ("Something else is awake...") |
| `exit_unlocked` | exit door (turn green and pulse), HUD ("The exit is powered. RUN."), audio |
| `game_over(won: bool, reason: String)` | game_over_screen (lost) or win_screen (won), HUD (clears the message), audio |

### Constants (top of game_manager.gd)
`PLAYER_SPEED = 150.0`, `CREATURE_BASE_SPEED = 70.0`, `RESPAWN_WAIT_SECONDS = 3.0`,
`CELLS_TO_EXIT = 3`, `STARTING_LIVES = 3`, `CREATURE_SPEED_PER_CELL = 15.0`,
`LOST_TRACK_SECONDS = 4.0`, `LURE_OPEN_SECONDS = 5.0`, `CREATURE_GONE_SECONDS = 6.0`,
`CREATURE_RETURN_WAIT_SECONDS = 3.0`, `DOOR_COOLDOWN_SECONDS = 12.0`, `RISKY_DOOR_RATIO = 4` (1 in 4, at least 1),
`TUTORIAL_DELAY_SECONDS = 1.0`, `CELL_HINT_SECONDS = 3.0`,
`SECOND_CREATURE_AT_CELLS = 2`, `SECOND_CREATURE_SPEED_FACTOR = 0.9`, `SECOND_CREATURE_WAIT_SECONDS = 3.0`,
`CREATURE_SEPARATION_DISTANCE = 64.0`, `CREATURE_SEPARATION_PUSH = 0.6`, `CREATURE_SPAWN_APART = 200.0`.
Debug: `DEMO_MODE = true` enables debug keys (F7, F8). Set it to false before submitting.
Scenes: `TITLE_SCENE = "res://scenes/title.tscn"`, `MAIN_SCENE = "res://scenes/main.tscn"`.

## Groups
- `player`: the player body. Monster, doors, cells and exit find it by this group.
- `creature`: every monster body (added by creature.gd, `class_name Creature`). One in main.tscn, a second one spawned by main.gd
  at `SECOND_CREATURE_AT_CELLS`. Restart reloads main.tscn, so the second one is gone. All code works with any number of monsters.
- `creature_spawn`: Marker2Ds where the monster reappears (respawn, after falling in).
- `room`: one Area2D per room (`room.gd`). Child `Marker2D` named `Checkpoint` is the
  respawn point; child `Marker2D` named `Landing` is where trap doors drop the player
  (inside the room area, away from the room's creature spawn). The area is 16 px smaller
  than the floor on each side, so the player never touches two rooms at once in a doorway.
  The room's node name is its room id (shown in the HUD). The Main Corridor uses the same
  room.tscn with its CollisionShape2D overridden to 2016x96.

## Level layout (main.tscn, "Deck 04")
Room art v2 (art/rooms/ROOMS.md, rooms.json), used 1:1 with Nearest filtering.
- Top row (512x256, door at the bottom), left to right: Crew Quarters, Medical Bay, Security Room, Storage Room.
- Bottom row (door at the top): Escape Pod (512x256), Control Room, Laboratory, Engine Room (512x320).
- Main Corridor: 128 px band (y -64..64), full width x -1024..1024; its own walls are inside the band,
  so the walkable corridor is y -40..40, x -1004..1004. Rooms sit side by side, walls touching (no gap).
  Room x: -1024, -512, 0, 512. Camera limits: x -1024..1024, y -320..384.
- `Backdrop` is solid black and fills everything outside the rooms and corridor (e.g. below the Escape Pod).
- Every doorway is x 216-294 of its image (78 px), opening straight onto the corridor.
- `Backgrounds`: one Sprite2D per room. `Backdrop` is a black ColorRect (also the project clear colour).
  `Corridor` is one Sprite2D with `corridor.png` (2048x162, art/rooms/CORRIDOR.md), Nearest,
  `centered = false`, at (-1024, -84): 20 px above the band, because its 8 door frames stick out
  20 px above and 14 px below and overlap the room walls. It comes after `Backgrounds` (draws over
  the rooms) and before trap doors, cells and `Actors` (draws under them).
- `Navigation/Walls`: 24 px colliders on each room's outer walls. Door-side room walls (drawn in the
  room images, y ±64..88) are `RoomWallAbove/Below1-5`, open at each doorway.
  Corridor walls (band rows 0-24 / 104-128): `CorridorTop1-5` (y -64..-40) and `CorridorBottom1-5`
  (y 40..64), open at each doorway; `CorridorEndWest/East` (20x128, x ±1014) close the ends.
  `FramePostTop/Bottom<1-4><L/R>`: 10 px posts each side of every opening, matching the drawn frames
  (top y -84..-40, bottom y 40..78). The 78 px openings themselves have no collider.
  Doorways (world x): -808..-730, -296..-218, 216..294, 728..806.
- `Navigation/Props`: rectangle StaticBody2D (layer 2), named `<Room><Object>`, a bit smaller than the
  drawn object (mostly its bottom part) so you can walk close.
- Markers (trap door, cell, Landing, Checkpoint, creature_spawn) are on open floor: at least 40 px from
  any prop collider, 48 px from the doorway, 40 px from walls.
- Room Area2D: each room overrides its shape to the walkable floor minus 16 px per side; the room node
  sits at the floor centre.
- `Actors` (y_sort_enabled) holds Player and Creature, so they sort by feet position; it comes after
  trap doors, cells and the exit, so both draw above floor items (HUD is a CanvasLayer on top).
- Player starts in Crew Quarters, monster at the Laboratory spawn, exit on the Escape Pod hatch
  (the hatch's lower half is a collider). Cells: Medical Bay, Storage Room, Engine Room.
- One trap door per room (9). One `creature_spawn` per room, plus 3 in the corridor (11 total).
- Landing and respawn go through the player's free-spot ring search (`FREE_SPOT_STEP`,
  `FREE_SPOT_RINGS`), so the player never lands inside a collider.
- `Walls` and `Props` are children of the `Navigation` NavigationRegion2D. Its outlines are every room
  image plus the corridor; after moving any collider, select `Navigation` and Bake (agent_radius 18).
- `power_cell`: every power cell pickup (added by power_cell.gd, `class_name PowerCell`, `is_taken()` true once picked up). One each in Medical Bay, Storage Room and Engine Room.
- `exit_door`: the exit hatch (added by exit_door.gd). The minimap finds it by this group.
- `trap_door`: every trap door (added by trap_door.gd). GameManager picks the risky ones
  when main.tscn is ready; the HUD reads them for the hint.

## Trap door (`trap_door.gd`, `class_name TrapDoor`)
States `READY` (trapdoor_ready.png), `OPEN` (trapdoor_open.png), `COOLDOWN` (trapdoor_cooldown.png).
Sprite2D `Look` swaps texture by state; textures are constants at the top of the script.
- E while standing on a READY door: `drop_player(self)`, then COOLDOWN.
- Q within 48 px of a READY door: OPEN for `LURE_OPEN_SECONDS`, then COOLDOWN.
- OPEN + monster touches it: `creature_fell()`, COOLDOWN. OPEN + player walks on: drop, COOLDOWN.
- COOLDOWN lasts `DOOR_COOLDOWN_SECONDS`, then READY.
- `player_on()`, `player_near()`, `hint_text()` are used by the HUD. `hint_text()`: READY "[E] Drop   [Q] Lure" (the HUD shows key images instead),
  COOLDOWN "Cooling down... n" (whole seconds left), OPEN "" (no hint).

## Creature states (`creature.gd`, `class_name Creature`)
Per monster: `room: Node` (room.gd sets it), `speed_factor: float` (1.0; 0.9 on the second), `is_active()` (false while GONE),
`wake(seconds)` (REST + emerge; used for the second monster), `current_speed()` = (base + cell bonus) x `speed_factor`.
Separation: a monster within `CREATURE_SEPARATION_DISTANCE` of another active one adds a push away from it
(x `CREATURE_SEPARATION_PUSH`) to its walk direction, so two monsters don't stack on one path.
`CHASE` follow the player · `REST` faded and harmless (after respawn or after a fall) ·
`LOST` walk to a spawn · `GONE` hidden, collisions off (fall animation plays, then the sprite hides) ·
`CATCH` touched the player: stands still and roars `CREATURE_ROAR_SECONDS`, then `kill_player()`.
If the player drops through a door or the monster falls in during the roar, there is no kill.
Sprite: AnimatedSprite2D `Sprite` (monster_sheet.png, scale 1.3: idle frame about 96 px), anchored at the base of the body
(position y 18, offset y -76) so it grows from the feet. Body collider: circle radius 18 (= nav agent_radius).
CHASE/LOST: `idle` at 4 fps with a 4 px bob (1.5 Hz) and a 4 % scale pulse; `move` instead once 2+ cells are collected;
`roar` when the player is within 90 px. Faces the player (roar frame faces right, the others left).
REST: `idle` at 3 fps, faded. CATCH: `roar`. `emerge` for 0.4 s when REST ends and when it returns from GONE, `fall` on GONE.
`Shadow` (black 50 % oval, 70x18) stays on the floor; `Sprite/Eyes` is a soft red PointLight2D at the head.

## Collision layers
1 player, 2 walls, 3 monster, 4 pickups/doors. Rooms and trap doors mask 1 + 3.

## Inputs
`move_up/down/left/right` (WASD + arrows), `interact` (E: use door), `lure` (Q: open door), `pause` (Esc).
Raw keys in main.gd: R restarts; F7 gives all power cells via `collect_cell()` (exit unlocks, second monster wakes); F8 toggles the darkness (both only if `GameManager.DEMO_MODE` and `OS.is_debug_build()`, so never in a release export).

## Lighting (phase F3)
- `main.tscn/Darkness` (CanvasModulate) darkens the world. Its colour comes from `main.gd`'s
  `@export darkness_strength` (0..1, default 0.75 = about 25 % brightness, a bit blue). HUD and screens are
  CanvasLayers, so they are not darkened.
- Player: `Flashlight` PointLight2D (soft circle, 220 px radius) + `Beam` PointLight2D (360x110 oval, offset 160 px
  ahead), rotated toward the walk direction (`BEAM_TURN`), keeps the last direction when standing still.
- Trap door `Glow` (green READY, red OPEN, orange COOLDOWN; colours are constants in trap_door.gd), power cell `Light`
  (yellow), exit `Glow` (red locked, green unlocked), monster `Sprite/Eyes` (red). All are PointLight2Ds with radial
  gradient textures.
Menu buttons use Godot's built-in `ui_accept` (Enter/Space) on the focused button; each screen focuses its first button when shown.
The win screen also takes any key as Play again (after 0.6 s, `KEY_DELAY_SECONDS` in win_screen.gd).

## Scenes
| Scene | Script | Purpose |
|---|---|---|
| `scenes/title.tscn` | `title.gd` | **Main scene.** Background title_bg.png (logo in the image), Start / Quit under the logo, controls + goal text. Calls `AudioHooks.ensure_music()` |
| `scenes/main.tscn` | `main.gd` | Deck 04 (see Level layout): floors, room names, navigation (walls, props), rooms, doors, cells, exit, HUD, GameOverScreen, WinScreen, PauseMenu. R restarts |
| `scenes/game_over_screen.tscn` | `game_over_screen.gd` | CanvasLayer 15, hidden until `game_over(false)`: background game_over_bg.png ("IT FOUND YOU", press R). Bottom panel: reason, time, total deaths, Restart / Title. R restarts (main.gd) |
| `scenes/win_screen.tscn` | `win_screen.gd` | CanvasLayer 15, hidden until `game_over(true)`: background win_bg.png ("YOU ESCAPED!"). Bottom panel below the subtitle (from y 632): time, total deaths, cells, Play again / Title, then a "Press any key to play again" line. Any key = Play again |
| `scenes/pause_menu.tscn` | `pause_menu.gd` | CanvasLayer 20, process_mode Always. Esc sets `get_tree().paused` (not after game over, not while `tutorial_open`): Resume / Restart / Title |
| (in main.tscn) `Tutorial` | `tutorial.gd` | CanvasLayer 25, process_mode Always, built in code, ui_theme.tres. First run only (`is_first_run()`). `TUTORIAL_DELAY_SECONDS` after the scene starts (SceneTreeTimer that stops while paused), if not `tutorial_seen`: pause, panel "TRAP DOORS" with key_e / key_q rows, "Got it" (Enter, Esc also close), unpause. Closes on `player_died` / `game_over`. First power cell inside the camera view and not `cell_hint_seen`: top-centre hint "Power cell - collect all 3 to power the Escape Pod." for `CELL_HINT_SECONDS`, no pause |
| `scenes/player.tscn` | `player.gd` | Top-down movement, camera, AnimatedSprite2D `Sprite` (idle/run, flip_h left). On `player_died` plays `die` frozen, then teleports to the respawn/drop target |
| `scenes/creature.tscn` | `creature.gd` | Nav chase, kills on touch, lost-track and fell-in states. `Growl` AudioStreamPlayer2D (loop, max_distance 600, SFX bus), stopped while GONE |
| `scenes/room.tscn` | `room.gd` | Room Area2D + Checkpoint and Landing markers |
| `scenes/trap_door.tscn` | `trap_door.gd` | 64x62 Area2D + 64x64 Sprite2D `Look`: E drop, Q lure, cooldown, texture per state. One per room in main.tscn |
| `scenes/power_cell.tscn` | `power_cell.gd` | 20x20 Area2D, `Look` = radial yellow `Glow` + `Sprite` (power_cell.png), pulses. Player touch: `collect_cell()`, pop, free |
| `scenes/exit_door.tscn` | `exit_door.gd` | 96x48 Area2D on the escape pod hatch (-817, 260). Sprite2D `Look`: exit_locked.png, then exit_unlocked.png + pulse. Win on enter |
| (in main.tscn) | `hud.gd` | CanvasLayer 10 built in code, every text on a dark 55 % panel. Top-left: minimap (below). Right of it: cell icon + "n/3", 3 skulls (lives left: bright = life left, faded = lost), room name. Top-right: timer mm:ss. Bottom centre: door hint (only near a door): READY = key_e.png "Drop" key_q.png "Lure", COOLDOWN = `hint_text()`. Bottom centre, 130 px up (above the door hint, never overlapping it): messages queued one at a time, 2 s each (0.3 fade in, 1.4 hold, 0.3 fade out), at most 2 waiting. Drop fade, death flash with centred text (0.15 s in, 0.6 s out) |

Minimap (`minimap.gd`, `class_name Minimap`, a Control the HUD adds first so the drop fade and death flash cover it; hidden on `game_over`):
schematic, not a render. Room floors (each `room` area + 16 px per side) are read once in `_ready`, scaled to `MAP_WIDTH` 220 px
(about 236x86 with padding), drawn with `_draw` on the ui_theme.tres panel style; `_process` only calls `queue_redraw()`.
Doorways (room centre x -40, 78 px wide) bridge the wall gap to the corridor. Fog: unvisited rooms dark, visited lighter
(tracked from `GameManager.current_room`), current room thin white outline. Markers: player white dot, untaken cells yellow,
exit red/green (`can_exit()`), trap doors grey squares (orange in COOLDOWN). Monsters are never shown, except a 1 s fading
red dot where one fell (`creature_gone`).

HUD icons: `CELL_ICON` = `art/objects/power_cell.png`, `SKULL_ICON` = `art/ui/skull.png`, `KEY_E_ICON` / `KEY_Q_ICON` =
`art/ui/key_e.png` / `key_q.png` (door hint, `KEY_ICON_SIZE` 28 px). Cell and skull icons are drawn at `ICON_SIZE` (24 px) whatever the image size. Font: Godot default (no pixel font in `fonts/`).

Screen art: every screen scene has one `TextureRect` named `Background` (stretch "keep aspect covered"). Title, game over and
win use `art/ui/title_bg.png`, `game_over_bg.png`, `win_bg.png`; pause has none yet. Behind it: `Placeholder` (title, solid colour) or `Dim` (overlays, black).
Theme: `scenes/ui_theme.tres` (buttons dark with a red border, PanelContainer dark with a thin red border), set on the title root, the pause menu `Center` and the
`Screen` Control of the game over and win screens.
| (autoload) | `audio_hooks.gd` | All sounds: music, footsteps, heartbeat, one-shots on GameManager signals (see Audio) |

## Audio (`audio_hooks.gd`, autoload `AudioHooks`)
- Buses in `default_bus_layout.tres`: Master, Music (-8 dB), SFX.
- Loops (import `loop=true`): bgm (Music bus, fades out on game over / win), footstep (while player velocity != 0,
  random pitch 0.95-1.05 per start), heartbeat (by nearest monster distance: silent > 400 px, loudest < 100 px), growl (on the creature).
  One-shot .wavs import with loop disabled.
- `ensure_music()`: title screen; starts bgm if stopped or fading out, otherwise leaves it playing.
  Note: `start_new_game()` emits `cells_changed(0)`, so Start restarts bgm from the beginning.
- AudioHooks is pausable, so all sounds pause with the pause menu.
- `play_sfx(name)`: play a one-shot by name. trap_door.gd calls `play_sfx("denied")` on E/Q while COOLDOWN.
- `creature_returned(creature)`: creature.gd `_emerge()` calls it; plays monster_return and turns that creature's growl back on.
- Heartbeat uses `GameManager.nearest_creature()` (monsters that fell in don't count).
- land (+ risky_sting if risky) plays `LAND_DELAY_SECONDS` (0.4 s) after `player_dropped`, when the HUD fade is over.
