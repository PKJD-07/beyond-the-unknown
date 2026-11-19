# The Unknown Entity

PixelForge 2026 · Theme: **THE UNKNOWN** · DSATM, Bengaluru

You are trapped in an abandoned research station with a monster that hunts you room by room.
Collect **3 power cells** to unlock the exit and escape. Every cell makes the monster faster.

- **Checkpoints:** entering a room saves your checkpoint. If the monster catches you, you
  respawn there. Get caught **3 times in the same room** and it's game over.
- **Trap doors:** every room has one. Stand on a ready door and press **E** to drop into a
  random other room; the monster loses track of you for a few seconds. Or press **Q** next to
  it to open it as a lure: if the monster walks onto it, it falls in and is gone for a while.
  (If you walk onto an open door yourself, you drop too.) A used door needs 12 s to cool down.
- **The unknown:** some doors are secretly risky. You won't know which until you drop...
  right into the monster's lair.

Door colours: dark brown = ready · black with a red edge = open · grey = cooling down.

## Run it
1. Install **Godot 4.7** (standard version, not .NET).
2. Clone this repo, open Godot, click **Import**, select `project.godot`.
3. Press **F5**.

## Controls
| Key | Action |
|---|---|
| WASD / arrows | Move |
| E | Drop through the trap door you're standing on |
| Q | Open a nearby trap door as a lure |
| R | Restart |

## Team and ownership
| Role | Owns |
|---|---|
| Dev 1 | Player, rooms, doors, creature in the map, menus, scene flow, `project.godot`, web export |
| Dev 2 | `scripts/creature_brain.gd`, `scripts/encounter_manager.gd`, encounter UI logic, balance |
| Art + UI | `art/`, `fonts/`, UI theme and layouts |
| Design + Audio | `audio/`, `docs/`, story text, credits |

See `docs/CONTRACT.md` for the architecture (GameManager API, groups, scenes).

## Credits
See `CREDITS.md`.
