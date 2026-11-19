# The Unknown Entity

PixelForge 2026 · Theme: **THE UNKNOWN** · DSATM, Bengaluru

You are trapped in an abandoned research station with a creature whose mind you cannot see.
Each encounter you choose **Offer, Hide or Attack**. The creature secretly plays one of three
strategies (Mirror = Tit-for-Tat, Grudge = Grim Trigger, Chaos = random) and changes its mind
each night. Collect fragments, read the journal, and escape.

## Run it
1. Install **Godot 4.7** (standard version, not .NET).
2. Clone this repo, open Godot, click **Import**, select `project.godot`.
3. Press **F5**.

## Controls
WASD move · E interact · J journal · F9 (demo) force the Mirror mind

## Team and ownership
| Role | Owns |
|---|---|
| Dev 1 | Player, rooms, doors, creature in the map, menus, scene flow, `project.godot`, web export |
| Dev 2 | `scripts/creature_brain.gd`, `scripts/encounter_manager.gd`, encounter UI logic, balance |
| Art + UI | `art/`, `fonts/`, UI theme and layouts |
| Design + Audio | `audio/`, `docs/`, story text, credits |

See `docs/CONTRACT.md` for how the map and encounter system connect.

## Credits
See `CREDITS.md`.
