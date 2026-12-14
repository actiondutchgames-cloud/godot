# Weather

Weather that comes and goes on its own and sits on top of the day/night look: rain and fog for now.

**First pass (2026-12-11).** Owner's ask: "a weather cycle that overrides the day/night. For now, let's do rain and fog as occasional weather." Choices marked *working choice* were Claude's and are listed at the bottom to confirm.

## Files

| File | What it is |
|---|---|
| `scripts/resources/weather_data.gd` | `WeatherData`: one weather (id, name key, how often, how long, its look) |
| `scripts/resources/weather_settings.gd` | `WeatherSettings`: the list of weathers, the start weather, the fade time |
| `data/world/weather.tres` | The game's weathers: clear, rain, fog. **Tune the weather here** |
| `scripts/world/rain_ripples.gd` | `RainRipples`: rings where raindrops hit the water. In `day_night.tscn` as `RainRipples` |
| `scripts/world/wind.gd` | `Wind`: the wind's speed from the weather; speeds up tree sway and the animated tiles. In `day_night.tscn` as `Wind` |
| `scripts/world/weather_cycle.gd` | `WeatherCycle`: picks the next weather when one runs out and fades over; signals `changed`, `weather_started` |
| `scenes/world/day_night.tscn` | Holds it as `Weather`, next to the clock; its `Grade` (ScreenGrade) draws both |
| `assets/shaders/screen_grade.gdshader` | Draws the fog and rain, then the colour grade |

## How it changes

Each `WeatherData` has a `weight` and a `min_duration`–`max_duration` (seconds). When the current weather's time runs out, `WeatherCycle` picks the next by weight (the same weather can come again, which just makes it last longer) and fades from the look on screen to the new one over `transition_duration` (20 s). With the defaults, clear (weight 6, 3–7 minutes), rain (1.5, 1.5–3 minutes) and fog (1, 1.5–3 minutes), it's clear about three-quarters of the time (*working choice*). The weather's clock is separate from the day/night clock; the Gym runs it at the same speed. `set_weather(id, is_hold)` brings one in on demand (and holds it until `release()`).

## How it looks

Weather sits on top of the day/night grade: each field multiplies or adds to what the time of day gives, so rain at sunset is still a sunset, just a grey one.

| Field | Clear | Rain | Fog | What it does |
|---|---|---|---|---|
| `tint` | white | cool grey-blue (0.74, 0.78, 0.86) | pale grey (0.92, 0.93, 0.95) | Multiplies the day/night tint |
| `saturation` | 1 | 0.7 | 0.75 | Multiplies the day/night saturation |
| `glow_scale` | 1 | 0.25 | 0.5 | Clouds dim the golden and pink glow |
| `shadow_scale` | 1 | 0.15 | 0.3 | Clouds soften the cast shadows |
| `fog_density` | 0 | 0.12 (a light mist) | 0.5 | How thick the fog is |
| `rain_amount` | 0 | 1 | 0 | How many rain streaks |
| `wind_speed` | 1 | 2 | 1 | How fast trees, grass and water move (see "Wind") |
| `gusts` | 0 | 1 | 0 | How much whole trees lean (0: only their leaves rustle) |

- **Fog** is drawn in the screen shader as soft billows of noise (`fog_scale` 64 world px, drifting at `fog_drift`), mixed toward `fog_color`. It's fixed to the world, not the screen, so it doesn't slide with the camera, and it's snapped to world pixels.
- **Rain** is drawn in the same shader: 1 px streaks, 6 px long, leaning a little (`rain_slant`), falling fast (`rain_speed`), at most one per 3-pixel column, in `rain_color`. Also fixed to the world and its pixels. No splashes or puddles yet.
- Both are drawn **before** the grade, so they turn blue at night with everything else.
- The level multiplies its shadow strength by `shadow_scale` (in the Gym, `gym.gd` → `_update_light()`).

## Wind

Owner's asks (2026-12-12): "When it's raining, trees, grass and water animations should be faster as well", and "dont have the whole tree sway unless its in the rainy wind". Each weather has a `wind_speed` (1 normal; rain 2, *working choice*) and `gusts` (0 calm; rain 1), blended during fades like the look. The `Wind` node (`scripts/world/wind.gd`, under `DayNight` next to `Weather`) follows it:
- **Trees** read `Wind.speed` and `Wind.gusts` every frame. In calm weather only their leaves rustle now and then; with gusts the leaves stop and the whole crown sways without stopping, as wide as `gusts` allows. Speed runs it all faster, so in rain they move quicker and more often (WorldArt.md → "Trees").
- **Animated tiles** (swaying grass and water ripples) of the tile sets in its `tile_sets` (`ground_tileset.tres`) play at their own speed times the wind's, changed in memory while the game runs, never saved. A new speed redraws the map's tile layers and makes the animations skip a frame, so during a fade it changes in steps of 0.25 (`TILE_SPEED_STEP`): four steps going from clear to rain.
- The wind doesn't follow the debug clock speed (cheat menu → Time speed): x60 changes the weather faster, not the wind.

## Raindrops on water

Owner's asks (2026-12-12): "the water should have more droplets in it", "a ripple effect when the rain hits water would be a nice touch". While it rains, `RainRipples` (`scripts/world/rain_ripples.gd`, under `DayNight`) lands drops on the water on screen: about 1.2 per 32×32 px of water per second in full rain (`drops_per_cell` × `rain_amount`). Each drop is a 1 px splash, then a small 4-pixel ring, then a wider flat ring that fades, 0.5 s in all (`ripple_time`), in the water's accent colour.
- It finds the water by itself: every `TileMapLayer` in the scene with an atlas source drawn from `tile_water.png` (`water_texture`) gets a drawer child, so rings draw over the water and under bridges, shadows and everything standing.
- A drop lands only where the ring's pixels are open water in the tile's art (bluish), not on the grass lip or earth banks at the edges.
- Only the screen gets drops, and the drawers redraw only while rings are showing. No tile art changed.

## Adding a weather

Add a `WeatherData` to `weathers` in `data/world/weather.tres` with an `id`, a `name_key` (a row in `data/localization/ui.csv`), a weight, durations and its look. Snow or a storm would need new shader parts (flakes, lightning flashes).

## Gym

`Weather` mechanic, cheat menu → Weather → **Next weather** (debug builds, Gym.md → "Cheat menu"; was the J key until 2026-12-14) steps through: changes by itself → hold clear → hold rain → hold fog → by itself again. A line under the clock shows the weather and whether it's held. Weather runs at the day/night clock's speed (the Time speed button).

## Working choices to confirm (TBD)

1. How often: clear about three-quarters of the time; rain and fog last 1.5–3 minutes; 20 s fades.
2. The looks in the table above, and that rain brings a light mist with it.
3. Rain as fine 1 px streaks, leaning slightly right; no splashes yet.
4. Weather keeps going indoors too (the rain shows inside buildings). Hiding it under a roof is **TBD**.
5. The weather names live in `ui.csv` (`weather.clear`, `weather.rain`, `weather.fog`).
6. Wind: rain makes trees, grass and water move twice as fast, and in rain trees sway without stopping and their leaves don't rustle; in clear and fog only the leaves rustle, at normal speed.
7. Raindrops on water: 1.2 drops per cell per second in full rain, as small rings in the water's accent colour, 0.5 s each.

Still open: sounds, splashes on the ground and puddles, wet ground, stronger gusts in storms, snow and storms, seasons, whether weather affects gameplay.
