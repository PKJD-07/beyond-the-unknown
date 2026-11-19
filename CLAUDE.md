# Beyond the Unknown (Godot 4.7.2, GDScript)

2D top-down game for PixelForge 2026 (theme: THE UNKNOWN). 30-hour build, deadline Fri 13:00.
Chase-and-escape: the player is trapped in a station with a monster and must collect
3 power cells to unlock the exit.

## Design (source of truth)
- The monster (`scenes/creature.tscn`) chases the player with navigation and kills on touch.
- Entering a room saves a checkpoint. On death the player respawns at the last checkpoint.
- 3 lives for the whole run. Each catch costs 1 life; 0 lives = game over.
- Trap doors (12 s cooldown after any use):
  - **E** on a ready door: player drops into a random other room; monster loses track for 4 s.
  - **Q** next to a ready door: door opens for 5 s as a lure. If the monster walks on it,
    it falls in and is gone for 6 s.
  - 1 in 4 doors (at least 1) is secretly risky: E drops the player into the monster's room.
- 3 power cells unlock the exit. Monster speed +15 per cell collected.

I am **Dev 2** and I own ALL code, scenes and project.godot. Architecture and API: `docs/CONTRACT.md`.

## Rules
- Typed GDScript, simple code. I must explain every line to judges, so no clever tricks.
  Short comments.
- All balance numbers are constants at the top of `scripts/game_manager.gd`.
- Keep `docs/CONTRACT.md` up to date when the GameManager API, groups or scenes change.
- Never run git commit, git push or any git command that changes history.
  I commit manually (style: `dev2: <what changed>`). You may run git status and git diff.
- Only run git status, git diff and git log. Never run git stash, checkout, reset, restore, commit or push.

## Check your work (run after every change)
`godot` is not on PATH; use the full path:
"C:\Users\pavan\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --quit-after 30 2>&1 | grep -E "ERROR|SCRIPT"
No output = no script errors.
If the Godot MCP is connected, also use it to run the game (`run_project`) and read
errors (`get_debug_output`), then `stop_project`.

## Deadlines
Feature freeze Fri 10:00. Submit Fri 13:00. After freeze: bug fixes only.
