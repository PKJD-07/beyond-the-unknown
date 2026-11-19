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

## How to use (creature + exit door)
1. Add your player to group `"player"` (Node > Groups, or `add_to_group("player")`).
2. Put a few `Marker2D`s in each room, all in group `"creature_spawn"`.
   After an encounter the creature teleports to a random one that is NOT the nearest to the player.
3. Drop in `scenes/creature.tscn`. It chases the player, slides along walls (layer 2),
   and calls `start_encounter()` on touch. Tune `base_speed` / `speed_per_night` in the Inspector
   (speed = base + (night - 1) * per_night; keep it below the player's speed).
   Art: replace the texture on its `Sprite2D` child.
   Add a `NavigationRegion2D` covering the floors so it paths around walls through doorways
   (see `scenes/main.tscn`). Without one it walks straight at the player.
4. Drop in `scenes/exit_door.tscn` where the exit is. Grey = locked, green = open.
   It calls `player_escaped()` itself, so no extra code is needed.
5. Example: `dev2_test/test_world.gd`.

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
