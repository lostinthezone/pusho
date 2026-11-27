# Bubble Spirit — Game Design Document

Nov 27, 2026 · @Developer

## Overview

You play Wisp, a small wind spirit girl who carries a fragile bubble up a mountain by blowing on it. The bubble holds a Lumen Seed, and each level ends when Wisp delivers it, unpopped, to the Sky Pool at the top of the screen. Working title: **Bubble Spirit**.

| Item | Decision |
| --- | --- |
| Genre | Top-down 2.5D puzzle-action escort |
| View | Portrait, Y-sorted tiles, no depth scaling, levels climb up the screen |
| Engine | Godot 4.7.2, Compatibility renderer |
| Platforms | Web (HTML5, desktop and mobile browsers), Android, iOS |
| Session | Levels of 2 to 4 minutes, playable one-handed or two-thumbed |
| Audience | Casual and cozy players aged 8 and up; skill ceiling for star-chasers |

**Design pillars**

1. **Steer by standing.** Where Wisp stands decides where the bubble goes. Positioning is the skill, not button timing.
2. **Fragile, not frustrating.** One touch from a hazard pops the bubble, but checkpoints are close and restarts take under a second.
3. **Gentle air, readable danger.** Every hazard is visible a full screen ahead and telegraphs before it strikes.
4. **Always climbing.** Every level scrolls upward on its own, so progress is felt as height and pace.

## Wisp and the bubble

Wisp never dies; only the bubble can fail. That keeps all tension on the escort and lets Wisp be bold.

### Wisp's verbs

| Verb | Behaviour | Starting values (tune in playtest) |
| --- | --- | --- |
| Move | Free 8-way analog movement on the tile grid, not grid-locked | 3.5 tiles/s, 0.08 s accel |
| Blow | Hold to push the bubble directly away from Wisp. Force falls off linearly with distance | Range 3 tiles, cone 70° around facing |
| Jump | Hop with fake height (Z). Clears 1-tile gaps, low hazards and water channels | 0.45 s airtime, peak 28 px |
| Jump-blow | Blowing while airborne also lifts the bubble to high float | Lift lasts 1.2 s |

**Steer by standing.** While Blow is held, Wisp auto-faces the bubble if it is in range. The push vector is always Wisp → bubble, so the player steers by walking around the bubble, not by aiming. This is the core skill and works cleanly on touch.

**Breath meter.** Blowing drains breath: 3 s of continuous blow from full, refilling in 1.5 s when not blowing. The meter creates a rhythm of push, coast, reposition. It sits as a small ring around Wisp, not in a corner HUD.

**Falling.** Walking into a pit or deep water drops Wisp back to the last safe tile after 0.5 s. The bubble keeps drifting meanwhile, which is the real penalty.

### The bubble

- **Motion.** Custom kinematic body with velocity, linear damping 1.2/s, max speed 4 tiles/s and a faint ambient wobble. It never sits perfectly still.
- **Walls.** Solid non-hazard tiles bounce it softly, keeping 60% of speed.
- **Float height.** Low float (12 px) by default. A jump-blow raises it to high float (36 px) for 1.2 s, clearing height-1 obstacles such as fences and thorn hedges. Height-2 tiles block both floats.
- **Overhangs.** Branches and arches block only high float, so some routes need a ground blow. That makes the jump a real choice.
- **Close-blow strain.** Blowing from closer than 0.5 tile makes the film ripple, and 0.6 s of continuous close blow pops it. This stops players from pinning the bubble.
- **Contents.** Each bubble carries a Lumen Seed. Dew motes floating in the level stick to the bubble when it passes through them.

### Pop rules

| Cause | Result |
| --- | --- |
| Touch a hazard tile or creature | Instant pop |
| Close-blow strain | Pop after warning ripple |
| Fall below camera bottom edge | Pop (lost in the mist) |
| Wisp touching the bubble | Soft nudge only, never a pop |

A pop plays a 0.6 s burst, then a new bubble rises from the last checkpoint shrine with Wisp beside it. No lives and no fail screen.

## Core loop

The core loop is one beat of 10 to 20 seconds: read the next hazard, stand where the push should come from, blow, and steer the bubble through. A pop sends the player back only to the last shrine, so failure costs one beat, never the level.

&#91;embedded content: core loop · one beat, with the inner steering loop and the pop path\]

The inner loop between Position and Bubble drifts is where most play time goes: small pushes, coasting, walking around the bubble to change its direction, all limited by breath.

| Loop | Length | What the player does | Reward |
| --- | --- | --- | --- |
| Push | 1–3 s | Blow, coast, reposition | Bubble moves where intended |
| Beat | 10–20 s | Clear one hazard idea | Dew motes, safe passage |
| Level | 2–4 min | Chain 6 to 12 beats to the Sky Pool | Seed planted, up to 3 stars |

## Meta loop

The meta loop turns each delivered seed into visible growth: stars open new parts of the mountain, and seeds plus motes grow and decorate the Garden hub. Progression is horizontal (new verbs, new looks), never stat upgrades, so every puzzle stays balanced.

&#91;embedded content: meta loop · level rewards feed the Garden and the star gates\]

Stars gate content and motes buy cosmetics; the two currencies never mix, so a player who skips cosmetics loses nothing.

| Element | Source | Sink or effect |
| --- | --- | --- |
| Stars (3 per level, 180 total) | Deliver, all motes, no pops | Star gates for worlds 2 to 6 at 15, 35, 60, 90, 120 stars (tune in playtest) |
| Lumen Seeds (1 per level) | Every delivery | Planted in the Garden; each world's 10 seeds grow one themed grove |
| Dew motes | Collected in levels and the Daily Breeze | Wisp outfits, bubble skins, breath-trail colours, Garden decorations |
| New verbs | Reaching a new world | Opens new puzzle types and replay routes in old levels |

**Garden hub.** A small vertical scene between worlds where Wisp walks among the plants grown from her seeds. It is the level-select screen, the shop and the trophy shelf in one place. A fully grown grove triggers a short story beat about the mountain's spirits.

**Daily Breeze.** One level a day, remixed from finished beats with a shared seed so every player gets the same layout. It pays bonus motes and has no streak penalty for missed days.

**Long-term goals.** All 180 stars opens 6 secret summit levels. A complete Garden unlocks the ending and a free-play bubble sandbox.

## Level design

Levels are vertical strips 9 tiles wide and 60 to 150 tiles tall, built from 40 × 40 logical-pixel tiles. The camera auto-scrolls upward in every level at a speed set per beat, so the player must keep the bubble ahead of the bottom edge.

### Structure of a level

1. **Start shrine** at the bottom: the bubble forms, a one-line hint may appear.
2. **Beats** of 8 to 15 tiles, each built around one idea (a thorn corridor, a wind vent, a moving bee).
3. **Checkpoint shrine** every 2 to 3 beats, roughly every 25 s of play.
4. **Remix beat** before the goal: two of the level's ideas combined.
5. **Sky Pool** at the top: the bubble drifts in, the seed is planted, stars are tallied.

Each level has 3 stars: **deliver** the seed, **collect all dew motes**, and **finish with zero pops**. There is no speed goal, because the scroll sets the pace.

### Tile properties

Every tile in the TileSet carries custom data so level logic never hard-codes tile IDs.

| Custom data | Values | Used for |
| --- | --- | --- |
| `height` | 0, 1, 2 | Which floats and jumps it blocks |
| `hazard` | none, pop | Bubble pop on contact |
| `surface` | ground, pit, water, ice, current | Wisp footing and fall-back |
| `wind` | Vector2 (tiles/s) | Vents and drafts that push the bubble |
| `overhang` | bool | Blocks high float only |

### Hazards and helpers

| Element | Kind | Behaviour |
| --- | --- | --- |
| Thorn hedge | Hazard, height 1 | Static; jump-blow over it or route around |
| Wind vent | Helper | Constant push in one direction; can help or ruin |
| Bees | Hazard, creature | Patrol a loop; telegraph with a buzz trail |
| Frog | Hazard, creature | Tongue lashes in a line after a 0.8 s puff-up |
| Lily current | Helper, surface | Water tile that carries the bubble along a path |
| Ember vent | Hazard, timed | Erupts on a beat; heat rises and lifts the bubble near it |
| Icicle | Hazard, triggered | Falls when the bubble passes under; shadow marks the drop |
| Storm cloud | Hazard, timed | Lightning column with a 1 s flicker warning |
| Pressure flower | Switch | Wisp stands on it to open gates or stop vents |

### Worlds

Six worlds of 10 levels each, climbing one mountain. Each world adds one hazard family and, from world 2, one new Wisp verb.

| World | Theme | New hazards | New verb |
| --- | --- | --- | --- |
| 1 Meadow Foot | Grass, flowers | Thorns, wind vents | Move, blow, jump |
| 2 Lily Marsh | Ponds, reeds | Frogs, currents | Inhale: pull the bubble toward Wisp |
| 3 Bramble Wood | Dense forest | Bees, moving thorns, overhangs | Dash hop: a short double-jump |
| 4 Ember Caves | Glowing rock | Ember vents, updrafts | Big Breath: charged burst |
| 5 Frost Peak | Ice, snow | Icicles, ice floors for Wisp | Warm breath: thaws ice walls |
| 6 Sky Garden | Clouds, ruins | Storm clouds, gusts | All verbs, combined |

World 1 doubles as the tutorial: no text beyond three icon prompts in levels 1 to 3.

## Controls and UX

The game needs only three inputs: move, blow and jump. Touch is the primary design target; keyboard and gamepad map onto the same actions.

| Action | Touch | Keyboard | Gamepad |
| --- | --- | --- | --- |
| Move | Floating stick, left half of screen | WASD or arrows | Left stick |
| Blow (hold) | Hold anywhere on right half | J, Shift, or left mouse | A / Cross held, or RT |
| Jump | Tap button, bottom right | Space or K | B / Circle |
| Pause | Top-left button | Esc or P | Start |

- **Jump-blow on touch.** Holding blow and tapping jump with the same thumb is awkward, so jump has a 0.15 s input buffer and blow keeps applying while the jump button is down.
- **One-handed mode.** Optional setting: tap to walk toward a point, hold on Wisp to blow, swipe up to jump.
- **Safe areas.** All touch controls and HUD respect device safe-area insets (notches, home bars).
- **HUD.** Breath ring around Wisp, mote counter and pause top-left, nothing else. Off-screen hazards about to enter show an edge arrow.
- **Restart.** Checkpoint restart is automatic; full level restart lives in the pause menu.
- **Accessibility.** Slower game speed option (75%), colourblind-safe hazard outlines, reduced screen shake, and an assist mode that gives the bubble 1 extra hit per checkpoint (stars still count, flagged on the level card).
- **Web specifics.** First tap or keypress on the title screen unlocks audio. The game pauses on tab blur and on mobile visibility change.

## Art direction and camera

The look is a soft, hand-painted 3/4 top-down view: objects show their front face and top, sorted by their base Y, and nothing scales with distance. Height is shown only by vertical offset and shadows.

- **Projection.** 3/4 oblique ("Zelda-style"), not isometric. Tiles are square on the ground plane; tall objects extend upward in screen space.
- **No depth scaling.** A sprite is the same size at the bottom and top of the screen. Distance up the screen means further up the mountain, not further away.
- **Y-sort rule.** Everything is sorted by its ground contact point. Wisp's and the bubble's node origins sit at their shadows; their sprites are offset upward by their Z height.
- **Height cues.** Every airborne thing has a ground shadow that never moves vertically with Z. Shadow size shrinks slightly with height (shadow only, never the sprite) so jumps read clearly.
- **Bubble readability.** Thin white rim, soft iridescent fill, the glowing seed inside. It must stay readable over every world palette, so each palette is tested with the bubble on top.
- **Hazard language.** Anything that pops is spiky, darker and outlined; anything safe is round and soft.
- **Palette per world.** Meadow greens and creams, marsh teals, bramble purples, cave oranges, frost blues, sky golds.
- **Resolution.** Base viewport 360 × 640 portrait, tiles 40 px. Art authored at 2× (80 px tiles) for crisp high-DPI phones.

**Camera.** The Camera2D auto-scrolls upward on Y only (levels fit the width). Scrolling starts when the first blow lands, runs at each beat's set speed (default 0.6 tiles/s), and eases to a stop at checkpoint shrines. If the bubble nears the top edge the scroll speeds up briefly so it never leaves the frame. The camera never scrolls down. If the bubble drops below the bottom edge it pops; if Wisp does, she blinks back to the nearest safe tile in view with no other penalty.

## Technical design (Godot 4.7.2)

One codebase targets web and mobile using the Compatibility renderer, 2D only, with fake Z for jumps and bubble float. Physics runs on the ground plane; height is game logic, not physics.

### Project settings

| Setting | Value | Why |
| --- | --- | --- |
| Renderer | Compatibility (OpenGL ES 3 / WebGL 2) | Required for web; widest mobile device support |
| Viewport | 360 × 640, portrait | Matches the tile grid of 9 columns |
| Stretch | mode `canvas_items`, aspect `expand` | Tall phones show more mountain above, never stretched art |
| Physics tick | 60 Hz, interpolation on | Smooth bubble motion on 90 and 120 Hz screens |
| Web threads | Off (single-threaded export) | Avoids needing COOP/COEP headers, so it runs on itch.io and web portals |
| Texture import | VRAM compression for mobile; atlases per world | Keeps memory and web download small |

### Scene tree

```
Level (Node2D)
├─ Ground (TileMapLayer, no y-sort)          floor, water, pits
├─ World (Node2D, y_sort_enabled)
│  ├─ Props (TileMapLayer, y_sort_enabled)   hedges, rocks, trees; per-tile y_sort_origin at the base
│  ├─ Wisp (CharacterBody2D)                  origin = shadow; Sprite offset.y = -z
│  ├─ Bubble (Node2D + Area2D)                custom kinematic motion, same origin rule
│  └─ Hazards / Pickups (scenes)              bees, frogs, motes, shrines
├─ Overhead (TileMapLayer, z_index above)     branches, arches drawn over everything
├─ Camera2D
└─ HUD (CanvasLayer)                          touch controls, mote counter, pause
```

### Key systems

- **Fake Z.** Wisp and Bubble each hold `z: float` and `z_velocity`. Collision checks against a tile's `height` custom data compare that value with the current float level. Sprites move by `offset.y = -z`; the node position (and so the Y-sort) does not.
- **Blow.** Each physics tick while Blow is held: if the bubble is within range and cone, add `accel × (1 - d / range)` along Wisp → bubble. Close-blow strain accumulates when `d < 0.5` tiles.
- **Tile queries.** A `TileQuery` helper reads custom data at a world position (`local_to_map` then `get_cell_tile_data`). Hazards, wind and surfaces all go through it.
- **Level data.** Levels are scenes built in the TileMap editor. Moving hazards are placed as scenes with exported paths and timings. A `LevelInfo` resource stores ID, world, mote count and per-beat scroll speeds.
- **Save.** One JSON file in `user://` (IndexedDB on web): stars, motes, unlocks, settings. Written on level end and on settings change.
- **Input.** Godot InputMap actions `move`, `blow`, `jump`, `pause`. Touch controls emit the same actions, so gameplay code never branches by platform.
- **Audio.** Two buses (music, SFX). Web audio is started from the first user gesture on the title screen.

### Performance budget

| Target | Budget |
| --- | --- |
| Frame rate | 60 fps on a 2020 mid-range Android phone and in mobile Safari |
| Initial web download | Under 20 MB compressed, engine included |
| Draw calls per frame | Under 100, using world atlases |
| Live particles | Under 300 |

Profile on real devices from the first playable build; desktop browsers hide mobile GPU limits.

## Audio, business and scope

### Audio

- Soft acoustic score per world (music box, flute, light strings), with a layer that adds as the bubble climbs higher in a level.
- Blow is a breathy loop pitched by breath remaining; the bubble has a faint glassy hum that wobbles when strained.
- Every hazard has a distinct warning sound that plays before it strikes, so the game is playable by ear.

### Business model

The recommended model is **free on web, premium on mobile**. Web uses one optional rewarded ad ("skip a checkpoint") and no forced ads. Mobile is a one-time purchase with no ads; cosmetics are earned, never sold. This keeps the cozy tone and avoids pressure loops in a game aimed partly at children.

### Scope and milestones

| Milestone | Contents | Exit criteria |
| --- | --- | --- |
| 1 Prototype | Grey-box Wisp, bubble, blow, jump, 3 test levels | Steering by standing feels good on a phone |
| 2 Vertical slice | World 1 at final art, 5 levels, Garden hub stub, web build | 5 outside testers finish without help |
| 3 Content alpha | Worlds 1–3, 30 levels, full meta loop | Star and mote economy balanced |
| 4 Beta | All 6 worlds, 60 levels, mobile builds | 60 fps on target devices |
| 5 Launch | Store pages, web portals, localisation (EN first) | Release |

### Open questions

- Does the bubble pop on any hazard touch, or does it get a short grace wobble first?
- What default scroll speed keeps World 1 relaxed for new players?
- Is the Wisp → bubble push vector intuitive to first-time players, or does an aim indicator need to be shown?
