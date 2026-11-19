# Dev 1 <-> Dev 2 contract

`EncounterManager` is an Autoload (set once by Dev 1 in project.godot).

## Dev 1 calls
- `EncounterManager.start_encounter()` when the player touches the creature
- `EncounterManager.player_escaped()` when the player walks through the unlocked exit
- On restart: `EncounterManager.start_new_game()` THEN `get_tree().reload_current_scene()`
- `EncounterManager.can_escape()` returns true when the player has enough fragments for the exit door to open

## Dev 1 listens to
- `encounter_finished(entry)`: move creature to a different room, ignore player for ~3 s
- `escape_unlocked`: open the exit door
- `creature_changed_mind(night)`: flicker the lights
- `game_over(won, reason)`: (shown by encounter screen unless we agree otherwise)

## Freezing the player
```gdscript
if EncounterManager.in_encounter or EncounterManager.is_over:
    velocity = Vector2.ZERO
    return
```

## Shared settings
- Window 1280x720, stretch mode canvas_items
- Inputs: move_up, move_down, move_left, move_right, interact, journal
- Collision layers: 1 player, 2 walls, 3 creature, 4 pickups/doors
