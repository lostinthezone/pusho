# Meadow MVP level

Run `Level.tscn` (the project's main scene) in Godot 4.7.2.
Escort the seed bubble into the Sky Pool. Touch shrine clearings with the bubble
to save checkpoints; collect five dew motes for a second star and avoid all pops
for a third. Best stars are saved locally on delivery.

Move with WASD/arrows or the left touch stick. Hold J/Shift/left mouse or the
Blow touch button. Wisp hovers freely over all tiles; there is no jump action.
The touch stick starts wherever you press the left side below the HUD, uses a
small dead zone, and keeps its center fixed until you release that touch.
Escape/P or the top-right pause button opens resume/restart controls.
The camera starts on the first successful blow, scrolls slowly, and catches up
near the upper edge. Wisp remains inside the visible viewport.

Ground and props use TileMapLayer and a shared SVG atlas with TileSet custom
data (`height`, `hazard`, `surface`, `wind`, `overhang`). Query and rendering share
the same cells. Bees patrol the marked lanes and only pop the bubble.
All actors sort at their ground origins; Wisp's body uses a looping bone/keyframe
hover animation with no feet. Only the bubble collides with rocks and thorns.

This is one playable MVP level, not the full multi-level campaign or Garden hub.

Run the regression checks with:
`D:\apps\godot472\Godot_v4.7.2-stable_win64.exe --headless --path src --script res://Tests/meadow_tests.gd`
They exercise simultaneous touch input, phone resizing, viewport bounds, tile
collisions, enemies, checkpoint recovery, restart, delivery, and a viable route.
