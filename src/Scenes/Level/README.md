# Meadow MVP level

Run `Level.tscn` (the project's main scene) in Godot 4.7.2.
Escort the seed bubble into the Sky Pool. Touch shrine clearings with the bubble
to save checkpoints; collect five dew motes for a second star and avoid all pops
for a third. Best stars are saved locally on delivery.
Dew sprites are enlarged for visibility, with shadows matching the diamond's
width rather than its glow; pickup range is unchanged.
The bubble's seed and glow are 60% larger; the revealed delivery seed matches.
When the bubble pops, its shadow disappears; pop sparkles and the delivery seed
do not create replacement shadows over the pool.
The bubble has a gentle AnimationPlayer loop: floating shell wobble, drifting
rim highlights and seed/glow sway. Loop, strain and one-shot pulse transforms
are separate, so collisions and pickups cannot overwrite the animation.
The loop freezes off-screen, on pause and during delivery, resets on recovery,
and stays in its neutral pose with reduced motion. Physics and size are unchanged.

Move with WASD/arrows or the left touch stick. Hold J/Shift/left mouse or the
Blow touch button. Wisp hovers freely over all tiles; there is no jump action.
The touch stick starts wherever you press the left side below the HUD, uses a
small dead zone, and keeps its center fixed until you release that touch.
Escape/P or the top-right pause button opens resume/restart controls.
The camera starts on the first successful blow, scrolls slowly, and catches up
near the upper edge. Wisp remains inside the visible viewport.
A centered READY message appears on start/restart and fades over 0.35 seconds
when Blow is pressed, even outside bubble range. It does not block movement
and is hidden while paused.

Ground and props use TileMapLayer and a shared SVG atlas with TileSet custom
data (`height`, `hazard`, `surface`, `wind`, `overhang`). Query and rendering share
the same cells. Bees patrol the marked lanes and only pop the bubble.
All actors sort at their ground origins; Wisp's body uses a looping bone/keyframe
hover animation with no feet. Only the bubble collides with rocks and thorns.
Wisp uses an eight-pose sprite atlas (front, back, side and diagonal views),
always facing the bubble rather than its movement direction. The breath stream
is wider with faster, larger opaque sparkles; its gameplay force is unchanged.
Animated visual refreshes are limited to the viewport plus a 90-pixel margin.
Collected gems are skipped, and shrines redraw only on initial display or state
changes. Enemy positions and collision checks remain active off-screen.
Actors, shadows, touch controls, patrol lines, and magic effects use imported
texture sprites; the breath meter uses a radial TextureProgressBar. The level
has no custom `_draw()` callbacks or `queue_redraw()` calls. SVG atlases are
rasterized at import, not drawn as vector geometry each frame.
Pool delivery centers the bubble above the water, pops it, drops the seed,
and triggers opaque gravity-driven droplets launched at 100-150 pixels/second,
lasting 1.4 seconds so the higher splash can fall back. The pool has no yellow ring;
eight opaque magic sparkles rise straight upward from its water, with no
sideways spread or gravity. Emission is skipped off-screen and frozen on pause.
Results appear two seconds after landing; collecting dew briefly pulses the bubble.

Cozy feedback adds movement/blow lean, a low-breath warning, refill sparkles,
directional bubble squash, shrine rings, pickup sparkles and a tiny camera nudge.
Cosmetic transforms do not change collision or scrolling. The finale keeps its
1.2-second centering, 0.4-second anticipation, one-second drop and two-second wait,
then reveals only the earned stars in gold.
Nine original soft SFX are generated once at startup, with four audio voices and
retrigger limits; sound starts only after input. Pause-menu toggles for reduced
motion and SFX mute persist separately in `user://presentation_settings.json`.
Reduced motion disables lean, squash and camera nudges and limits new bursts to
four sparkles. Across sparkle, pop, breath and water effects, the decorative
particle budget is capped at 64. Particles stay opaque; rings can fade.
Pause/backgrounding freezes effects and audio; recovery/restart clear accents.
The bubble leaves small ground flowers at random 18-42 pixel travel intervals,
spread across its 44-pixel width. Pink daisies, golden star flowers, lavender
tulips and blue blossoms are randomly mixed. A pool of 12
opaque sprites blooms behind it, disappears after roughly five seconds, and
clears on recovery/restart. Stationary bubbles create no flowers. Trail growth
uses tweens, freezes with the world, and is suppressed by reduced motion.
Each flower and its sprite shadow share a ground-origin group, Y-sorted with
actors and props; the shadow blooms and disappears with its flower.
The 64-sprite/particle budget includes the flower trail.
No custom drawing, full-screen glow, shaders or permanent trails were added.
Compare performance on the same Android device/build; PC results do not establish
the phone's frame rate.

This is one playable MVP level, not the full multi-level campaign or Garden hub.

Run the regression checks with:
`D:\apps\godot472\Godot_v4.7.2-stable_win64.exe --headless --path src --script res://Tests/meadow_tests.gd`
They exercise simultaneous touch input, phone resizing, viewport bounds, tile
collisions, enemies, checkpoint recovery, restart, delivery, and a viable route.
They also cover particle limits/opacity, audio unlock/mute, effect lifecycle,
preferences, portrait menu sizing, camera isolation and earned-star presentation.
