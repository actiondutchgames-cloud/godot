# Weather

Weather that comes and goes on its own and sits on top of the day/night look: rain and fog for now.

**First pass (2026-12-11).** Owner's ask: "a weather cycle that overrides the day/night. For now, let's do rain and fog as occasional weather." Choices marked *working choice* were Claude's and are listed at the bottom to confirm.

## Files

| File | What it is |
|---|---|
| `scripts/resources/weather_data.gd` | `WeatherData`: one weather (id, name key, how often, how long, its look) |
| `scripts/resources/weather_settings.gd` | `WeatherSettings`: the list of weathers, the start weather, the fade time |
| `data/world/weather.tres` | The game's weathers: clear, rain, fog. **Tune the weather here** |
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

- **Fog** is drawn in the screen shader as soft billows of noise (`fog_scale` 64 world px, drifting at `fog_drift`), mixed toward `fog_color`. It's fixed to the world, not the screen, so it doesn't slide with the camera, and it's snapped to world pixels.
- **Rain** is drawn in the same shader: 1 px streaks, 6 px long, leaning a little (`rain_slant`), falling fast (`rain_speed`), at most one per 3-pixel column, in `rain_color`. Also fixed to the world and its pixels. No splashes or puddles yet.
- Both are drawn **before** the grade, so they turn blue at night with everything else.
- The level multiplies its shadow strength by `shadow_scale` (in the Gym, `gym.gd` → `_update_light()`).

## Adding a weather

Add a `WeatherData` to `weathers` in `data/world/weather.tres` with an `id`, a `name_key` (a row in `data/localization/ui.csv`), a weight, durations and its look. Snow or a storm would need new shader parts (flakes, lightning flashes).

## Gym

`Weather` mechanic: **J** steps through: changes by itself → hold clear → hold rain → hold fog → by itself again. A line under the clock shows the weather and whether it's held. Weather runs at the day/night clock's speed (N).

## Working choices to confirm (TBD)

1. How often: clear about three-quarters of the time; rain and fog last 1.5–3 minutes; 20 s fades.
2. The looks in the table above, and that rain brings a light mist with it.
3. Rain as fine 1 px streaks, leaning slightly right; no splashes yet.
4. Weather keeps going indoors too (the rain shows inside buildings). Hiding it under a roof is **TBD**.
5. The weather names live in `ui.csv` (`weather.clear`, `weather.rain`, `weather.fog`).

Still open: sounds, splashes and puddles, wet ground, wind on trees and grass, snow and storms, seasons, whether weather affects gameplay.
