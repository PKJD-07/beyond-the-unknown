# The Unknown Entity (Godot 4.7, GDScript)
 
2D top-down game for PixelForge 2026 (theme: THE UNKNOWN). 30-hour build, deadline Fri 13:00.
Player is trapped in a station with a creature. Each encounter: Offer / Hide / Attack.
The creature secretly plays a strategy (Mirror = Tit-for-Tat, Grudge = Grim Trigger, Chaos = random).
I am **Dev 2**: I own the encounter system.
 
## My files (edit these)
- scripts/creature_brain.gd, scripts/encounter_manager.gd (autoload `EncounterManager`),
  scripts/encounter_screen.gd, scripts/debug_runner.gd, docs/CONTRACT.md
## Do NOT edit without asking
- project.godot (Dev 1 owns it), scenes by others, art/, audio/
## Rules
- Keep the public API in docs/CONTRACT.md stable (signals + start_encounter/player_escaped/start_new_game).
- Typed GDScript, simple code. I must explain every line to judges, so no clever tricks. Short comments.
- Balance numbers are constants at the top of encounter_manager.gd.
- Small commits: `dev2: <what changed>`. `git pull --rebase` before push.
- Never run git commit, git push or any git command that changes history. The user commits manually. You may run git status and git diff.
## Check your work (run after every change)
godot --headless --path . --quit-after 30 2>&1 | grep -E "ERROR|SCRIPT"
No output = no script errors. `godot` is not on PATH; use the full path:
"C:\Users\pavan\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --quit-after 30 2>&1 | grep -E "ERROR|SCRIPT"
For balance, write a temporary headless script that simulates many games, report win rates, then delete it.
 
## Deadlines
Feature freeze Fri 10:00. Submit Fri 13:00. After freeze: bug fixes only.
 