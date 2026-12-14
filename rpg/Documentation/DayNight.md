# Day and Night

The day/night cycle: the clock, the sun's path, the screen colour grade and the shadows that move with the sun.

**First pass (2026-12-11).** Owner's ask: a day/night cycle with data-driven lengths (10 minutes of day, 3 of night for now); the light and shadows follow the sun as it arcs from the left of the screen to the right; shadows move, except the ones under the player and NPCs; the look goes golden glow → warm yellow → summer day → pinkish-yellow sunset → blueish night, as a screen-space shader. Choices marked *working choice* were Claude's and are listed at the bottom to confirm.

## Files

| File | What it is |
|---|---|
| `scripts/resources/day_night_settings.gd` | `DayNightSettings`: day and night lengths, the sun's path, the shadow colour, the grade keys |
| `scripts/resources/time_of_day_grade.gd` | `TimeOfDayGrade`: one grade key (tint, glow, saturation, shadow strength at a moment) |
| `data/world/day_night.tres` | The game's settings and keys. **Tune the cycle here** |
| `scripts/world/day_night_cycle.gd` | `DayNightCycle`: the clock; works out the sun and the current grade; signal `changed` |
| `scripts/world/screen_grade.gd`, `assets/shaders/screen_grade.gdshader` | `ScreenGrade`: the full-screen colour grade, a `CanvasLayer` (layer 1) |
| `scenes/world/day_night.tscn` | `DayNight` (`DayNightCycle`, settings set) with its `Grade` child. Drop it into a level |
| `scripts/world/shadow_layer.gd`, `assets/shaders/world_shadow.gdshader`, `shadow_contact.gdshader` | `ShadowLayer`: draws every cast shadow as one, for the current light |
| `scripts/world/shadows/` | `ShadowCaster` (base), `BoxShadowCaster` (blocks, buildings), `SpriteShadowCaster` (trees) |

## The clock

Time is seconds since sunrise, round a cycle of `day_duration` + `night_duration` (600 + 180 s). `DayNightCycle.speed` scales it (1 = real time, 0 stops it); `set_time()` jumps. It emits `changed` every frame it runs. `is_day()`, `get_phase_time()`, `get_phase_duration()` and `get_phase_progress()` (0 to 1 through the current day or night) tell where it is. `start_time` on the node is where a scene starts (0: sunrise, so the Gym opens on the golden glow).

## The sun's path

Over a day the sun rises on the **left** of the screen, climbs in an arc over the **back** of the scene (north, the top of the screen) and sets on the **right** (*working choice*: over the back rather than over the camera, so midday shadows fall toward the camera, matching the art's light from the top left). At night the moon takes the same path.

- **Height:** `low_elevation_degrees` (18°) at the ends of the arc, `high_elevation_degrees` (60°) at its top.
- **Shadow length** is height ÷ tan(elevation), capped at `max_shadow_length` (2.5× the height). Toward or away from the camera it's shortened by `shadow_depth_scale` (0.6), because the ground is seen at an angle.
- So shadows point right and long in the morning, short and toward the camera at midday, left and long in the evening. `get_shadow_offset()` gives where a shadow falls per pixel of height; `get_shadow_across()` the direction square to it; `get_sun_direction()` where on screen the light comes from.

## Colour grade

`ScreenGrade` puts a full-screen `ColorRect` with `screen_grade.gdshader` on canvas layer 1. Per pixel: saturation, then multiplied by the tint, then the glow is screen-blended on (it lifts darks the most, so dawn and sunset get a haze rather than just a colour cast). The glow is strongest on the sun's side of the screen and 60% weaker on the far side (`glow_falloff` in the shader). Everything under layer 1 is graded: the world. UI must be on layer 2 or higher (the Gym's UI is 2, prompts 5, inventory 10, pause menu 20).

**Keys.** `day_grades` (progress 0 = sunrise, 1 = sunset) and `night_grades` (0 = sunset, 1 = sunrise), each a `TimeOfDayGrade` with `progress`, `tint`, `glow`, `saturation` and `shadow_strength`. The cycle blends the two keys around the time, eased, and runs on round the clock (after the last night key comes the first day key), so a key only needs to say what the look is at its own moment. Keep each list in order of progress. Because keys are fractions of the day or night, changing the lengths keeps the look.

| Key | Progress | Look |
|---|---|---|
| Dawn | day 0.00 | Golden: warm tint, strong gold glow, no shadows yet |
| Golden morning | day 0.06 | Still golden, shadows in |
| Warm morning | day 0.18 | Warm yellow |
| Summer day | day 0.35 – 0.70 | Close to the art as drawn, slightly richer colour |
| Warm evening | day 0.84 | Warm yellow again |
| Sunset | day 0.93 | Pinkish yellow: pink-gold glow, rosy tint |
| Dusk | day 1.00 | Mauve, shadows gone |
| Night | night 0.12 – 0.85 | Blue, washed out (saturation 0.65), faint moon shadows |
| Pre-dawn | night 0.96 | Grey-violet, shadows gone, then into dawn |

Shadows fade to nothing at sunset and sunrise, which hides the jump from the sun's direction to the moon's.

## Shadows

`ShadowLayer` (a `CanvasGroup`) sits on the floor (in the Gym, `GymMap.SHADOW_Z_INDEX`, between the ground and everything that stands). Each thing that casts a shadow gives it a `ShadowCaster`; the layer draws them all into the group and the group's shader shows the result as one shape, in the shadow colour at the key's `shadow_strength`. So overlapping shadows don't get darker, and the shapes' own colours don't matter. It only redraws the shapes when the light has moved enough to matter (`REDRAW_STEP`), so a slow sun doesn't redraw every frame; the strength is a shader value and changes for free.

| Caster | Used for | Shape |
|---|---|---|
| `BoxShadowCaster` | Every outdoor raised block (cliffs, stacked walls, ledges; one per cell, as tall as the cell), every building (one box for the whole house, up to halfway up the roof) | The footprint swept along the light as far as the top reaches. A block's own footprint is shaded too, so the strip of ground its art doesn't cover (below a cliff's grassy foot) is in shadow; a house's isn't, since inside it is the indoor floor |
| `SpriteShadowCaster` | Trees (`TreeProp.get_shadow_caster()`) | The tree's own silhouette laid on the ground from the trunk base: each row is as high as it is above the base, and the crown's width lies across the shadow, so it stays as wide as the crown whichever way it falls |

**Cliff feet.** A cliff's grassy foot is part of its face art, so it draws over the floor's shadows and would stay lit while the ground beside it is shaded (owner's feedback, 2026-12-11). The bottom 5 rows of every face standing on the floor get an overlay with `ShadowLayer.get_contact_material()` (`assets/shaders/shadow_contact.gdshader`), which darkens like the ground in shadow and follows the same strength. The sun always arcs over the back, so a face's foot is always on its shadow side.

What doesn't cast one (yet): ramps and stairs (the block they lead to does), fences, gates and doors, items. Character shadows (`GroundShadow`) stay as they are, under the feet, as asked.

**Limits:** shadows land on floor level only. One cast onto a raised top (a 2-high block onto the level-1 platform beside it) is hidden under that top. The sunken water's bank shading (2 px, baked into `tile_water.png`) and the art's own shading (lit from the left) don't move.

## Using it in a level

1. Instance `scenes/world/day_night.tscn` in the level.
2. Give the level a `ShadowLayer` on the floor and add a caster for each thing that should cast one (`GymMap` does this when it builds).
3. Connect `DayNightCycle.changed` and pass `get_shadow_offset()`, `get_shadow_across()`, `get_grade().shadow_strength` and `settings.shadow_color` to `ShadowLayer.set_light()` (the Gym does this in `gym.gd`).
4. Keep UI on canvas layer 2 or higher.

## Gym controls

`TimeOfDay` mechanic, in the cheat menu → Time of day (debug builds, Gym.md → "Cheat menu"; were the N , . keys until 2026-12-14): **Time speed** steps x1 → x10 → x60 → stopped; hold **Hold: time backward** / **Hold: time forward** to scrub time (`scrub_speed`, 60 s of cycle per second). A clock in the top-right corner shows "Day 3:12 / 10:00   x10" (Gym.md).

## Working choices to confirm (TBD)

1. The sun arcs over the back of the scene (north), so midday shadows fall toward the camera, short; morning shadows point right, evening ones left.
2. At night the moon takes the sun's path and casts faint shadows (strength 0.10).
3. The grade colours and timings in the table above, and that midday is close to the art as drawn.
4. The glow is stronger on the sun's side of the screen.
5. The tree's old navy oval is gone: its shadow is now its own silhouette. `assets/sprites/world/prop_tree_shadow.png` is unused (still made by `build_tiles.py`); delete both once confirmed.
6. The cliffs' fixed 5 px strip on their right is gone; every raised block casts a full shadow as tall as it is, and so does each house.
7. Shadow strength: 0.35 at its darkest (midday), in the navy `#23233d`.
8. Grading and shadows apply inside buildings too (the InteriorView darkening sits on top).

Weather (rain, fog) sits on top of this grade and dims the shadows: [Weather.md](Weather.md).

Still open: lights at night (windows, lanterns, torches) and whether characters get a night-time light; time of day for gameplay (shops, NPC schedules); weather; whether the clock should become an autoload or save with the game; stars or moon art.
