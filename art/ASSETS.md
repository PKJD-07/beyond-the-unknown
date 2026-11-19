# Art assets

## art/rooms/ (480x560 each, use texture filter Nearest)
Top row (door at bottom centre): crew_quarters, medical_bay, security_room, storage_room
Bottom row (rotated 180, door at top centre): escape_pod, control_room, laboratory, engine_room

## art/characters/player_sheet.png
Grid of 64x64 frames, transparent background, feet at the bottom of each cell.
- Row 0: idle (4 frames)
- Row 1: run (6 frames), faces right; flip_h for left
- Row 2: hurt (3 frames)
- Row 3: die (5 frames)

Known touch-ups (optional, 2 min in Piskel/LibreSprite): run frame 6 and die frame 4 have a small gap in the visor edge.

Source: team concept art (add the tool/author to CREDITS.md).

## art/characters/monster_sheet.png
Grid of 160x160 frames, transparent background, base of the body at the bottom of each cell.
- Row 0: idle (2 frames, floating blob)
- Row 1: move (3 frames, flying; faces LEFT, flip_h when moving right)
- Row 2: roar (1 frame, red eyes; use when it catches the player)
- Row 3: emerge (1 frame; use when it reappears after resting/falling)
- Row 4: fall / dissolve (4 frames: hit, collapse, crumble, fade; use when it falls into a trap door)
Suggested scale in game: 0.5 (about 80 px on screen).
