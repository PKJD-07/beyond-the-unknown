# Main Corridor with 8 door frames
corridor.png: 2048 x 162, transparent outside the corridor and door frames.
- The corridor itself (walls + floor) is rows 20-148 (128 px tall), so place the sprite 20 px ABOVE the corridor's top edge.
- Top wall: rows 20-44. Bottom wall: rows 124-148. End walls about 20 px at each side.
- 8 door frames stick out 20 px above (top row) and 14 px below (bottom row) the corridor, overlapping the rooms' walls at their doorways.
- Door openings (walkable, 78 px wide) at x: 216-294, 728-806, 1240-1318, 1752-1830 (= room index * 512 + 216..294), in both the top and bottom wall.
- Rooms sit directly above and below the corridor band, each 512 wide, no gaps.
