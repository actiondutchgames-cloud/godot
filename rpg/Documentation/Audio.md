# Audio

Sound effects, interface sounds and ambience: where the files are, how they're named and replaced, how the game plays them, and what plays when.

**First pass (2026-12-13).** Built on the owner's request: footsteps per ground (dirt, grass, stone stairs, wood floors and the bridge), weather ambience (breeze and gusts, birds, crickets, rain, muffled rain indoors), the dodge roll, picking items up, weapons coming out per weapon type, doors and gates sounding different, NPCs babbling as they talk, umbrellas, jumping off a ledge, equipping and moving items, opening the inventory and character screens, a quest-complete jingle and a hum around quest items. Every sound is a **placeholder** synthesised by a generator, meant to be replaced one file at a time. Choices marked *working choice* were Claude's; confirm or change them.

## Rules

- **No MIDI, no music yet.** Sounds are WAV files. The placeholders are synthesised (sfxr-style: oscillators, noise, envelopes, pitch sweeps, filters) by `tools/sound_gen/build_sounds.py` (owner agreed, 2026-12-13).
- **Named so they can be replaced** (owner, 2026-12-13: "make sure the naming is clear for each sound so that we can replace them later").
- **Never sent over the network.** Each game plays sounds from what it already knows: a character's animation, a door opening, the weather (Netcode.md → "Effects and sounds: send events, not visuals"). Another player's footsteps, dodge rolls and weapons come from their replicated movement and pose; doors, gates, items taken and umbrellas from the host's answers that already reach every game. What was already so before this game saw it is shown silently: the world a joining player is sent (open doors: `Door.set_open(..., is_silent)`) and another player's first pose (weapons already out: `EquipmentLook.set_armed(..., is_instant)`).
- **Interface sounds are local** to the player who caused them (opening screens, moving items, quest jingles).

## Files and names

```
assets/audio/
  sfx/        world sounds, heard from where they happen   sfx_<subject>[_<variant>]_NN.wav
  ui/         interface sounds                              ui_<subject>[_<variant>]_NN.wav
  ambience/   weather and nature                            amb_<subject>[_<variant>]_NN.wav
```

- A sound's **id** is its file name without `_NN.wav`: `sfx_footstep_grass` is `sfx/sfx_footstep_grass_01.wav` to `_04.wav`. Code always uses ids.
- **Variants:** the game loads `_01`, `_02`… until a number is missing, and picks one at random each time (with a little random pitch, `Sounds.SOUNDS`). **To add a variant, add the next number.** To use fewer, delete from the end.
- **To replace a sound,** save over its file (any length, mono or stereo, 16-bit WAV; Godot re-imports it), then add its path to `tools/sound_gen/hand_made.txt` so the generator never overwrites it. Same rule as art (ArtAssets.md → the hand-made lock).
- **Loops** (`_loop` in the name) must loop seamlessly. The generator writes a WAV loop marker that Godot's importer reads (Loop Mode "Detect From WAV", the default). A replacement needs either its own loop marker or Loop Mode set to Forward in Godot's Import dock.
- A new kind of sound needs a new prefix: ask, then add it here.

## The generator

`tools/sound_gen/` (needs Python 3.10+ and numpy: `pip install numpy`):

| File | What it does |
|---|---|
| `build_sounds.py` | Builds every sound into `assets/audio/`. `python tools/sound_gen/build_sounds.py` rebuilds all; `python tools/sound_gen/build_sounds.py footstep amb_rain` only the files whose names contain one of those words. Each sound is a small function; the list at the bottom (`SOUNDS`) names every file, its variant count and whether it loops. Fixed seeds: rebuilding gives the same files |
| `synth.py` | The building blocks: oscillators, noise, envelopes, filters, plucked strings, metal and wood, bird chirps, notes, the WAV writer |
| `sound_lock.py` | Saves files, skipping any listed in `hand_made.txt` |
| `hand_made.txt` | Sounds made or recorded by hand: never overwritten |

## How the game plays sounds

### Buses (`default_bus_layout.tres`)

| Bus | Sends to | What goes there |
|---|---|---|
| Master | | Everything |
| SFX | Master | World sounds (`Sounds.play_at()`) |
| UI | Master | Interface sounds (`Sounds.play_ui()`) |
| Ambience | Master | Ambience heard indoors (muffled rain) |
| Outdoors | Ambience | Outdoor ambience: rain, breezes, gusts, birds, crickets. Has a low-pass filter that `AmbiencePlayer` closes indoors |

Volume sliders in the settings are a later step (see "Open questions"); the buses are ready for them.

### `Sounds` (`scripts/audio/sounds.gd`)

A static service like `LocalizationDB` (no autoload): `Sounds.play_at(id, global_position, volume_db = 0, pitch = 1)` and `Sounds.play_ui(id)`. World sounds are heard from the camera (Godot's 2D listener), quieter further away (gone at `MAX_DISTANCE`, 420 px; the Gym shows about 384 px across) and panned. Each sound's volume and pitch variation is in `Sounds.SOUNDS` (*placeholder mix, tune by ear*). Players come from a pool made once under the tree's root (24 world, 6 UI), so they keep playing while the game is paused and across scene changes; when all are busy the oldest is cut. `make_player()` / `make_world_player()` give a ready player for loops that belong to something (ambience, a quest item).

### What plays when

| When | Sound id(s) | Played by |
|---|---|---|
| A foot lands, walking or running | `sfx_footstep_grass` / `_dirt` / `_stone` / `_wood` (4 variants each), running 3 dB louder | `MovementSounds` (player, other players), on the walk/run step frames (`FootfallTracker`, shared with `DustPuffs`) |
| Which ground | grass; dirt on paths; stone on stairs (ramps); wood in buildings (floors, doorways) and on bridges; grass on block tops | The level: `MovementSounds.surface_at`, the Gym passes `GymMap.surface_at()` |
| Dodge roll starts | `sfx_dodge_roll` | `MovementSounds` (the gait turning to the roll) |
| Stepping off a ledge / landing the hop | `sfx_jump_off` / `sfx_land` + a footstep | `MovementSounds`, from `ElevationView.dropped` / `landed`. A jump action's landing thuds too |
| Item picked up / bag full | `sfx_item_pickup` / `sfx_item_bag_full` | `ItemPickup` |
| A quest item lying on the ground | `sfx_quest_item_shimmer_loop` (soft hum and twinkle, heard close by) | `ItemPickup`, for `ItemData.is_quest_item()` |
| Weapons come out / go away (engaging) | each held item's `ItemData.draw_sound` / `stow_sound` | `EquipmentLook.set_armed()` |
| Door opens / closes | `sfx_door_open` (latch, deep creak) / `sfx_door_close` (creak, heavy thud) | `Door` (`open_sound`, `close_sound`) |
| Gate opens / closes | `sfx_gate_open` (metal latch, light rattle) / `sfx_gate_close` (knock, latch clack) | `Door`, set in `gate.tscn` |
| Umbrella out / away | `sfx_umbrella_open` / `sfx_umbrella_close` | `HeldUmbrella` |
| An NPC shows a page | `sfx_npc_voice` (a babble, not words) at the NPC's `voice_pitch` | `SpeechBubbleComponent`; pitch from `NpcData.voice_pitch` (*working choice:* old man 0.8, quest giver 1.15) |
| Quest taken / handed in | `ui_quest_accept` / `ui_quest_complete` (the jingle) | `QuestSoundsComponent` on the player |
| Inventory opens / closes | `ui_inventory_open` / `ui_inventory_close` (bag and buckle) | `ItemScreen` (`open_sound`, `close_sound`, set in the screen's scene) |
| Character screen opens / closes | `ui_character_open` / `ui_character_close` (page flip, book shut) | same |
| Item picked up to drag / placed | `ui_item_lift` / `ui_item_place` | `ItemSlot` / `ItemScreen` |
| Gear put on / taken off (drag or right-click) | `ui_equip` / `ui_unequip` | `ItemScreen` |
| Any button | `ui_click` | `LocalizedButton` (pause menu, dialogue choices) |
| Pause menu opens / closes | `ui_menu_open` / `ui_menu_close` | `PauseMenu` |

Weapon sounds by kind (*working choice*): swords `sfx_weapon_draw_sword` (unsheathing shing), daggers `sfx_weapon_draw_dagger` (short, high); both put away with `sfx_weapon_sheathe_sword`. Bow `sfx_weapon_draw_bow` (wood creak and string twang). Clubs and maces `sfx_weapon_draw_blunt`, spears, polearm and staff `sfx_weapon_draw_spear`, wands and spellbook `sfx_weapon_draw_magic`, shields `sfx_weapon_draw_shield`; all but blades are put away with `sfx_weapon_stow`. Set per item in its `.tres`.

### Ambience (`AmbiencePlayer`, `scripts/audio/ambience_player.gd`)

One node per level (the Gym's `Ambience`), given the `DayNightCycle` and `WeatherCycle`. The level calls `set_indoors()` (the Gym: when the player's cell is inside a building).

No constant wind or cricket loop: the owner (2026-12-13) wanted the light wind as one-shots now and then in clear weather, and birds and crickets heard more rarely. Every one-shot waits a random time, plays if allowed, and waits again (`AmbiencePlayer._Occasional`).

| Layer | Sound | When |
|---|---|---|
| Breeze | `amb_breeze` (3, one-shots) | Clear, calm weather: every 10–25 s |
| Gusts | `amb_wind_gust` (3) | Gusty weather only (the weather's `gusts` above 0.05, so rain): every 8–20 s, up to 2× as often at full gusts, louder the gustier |
| Birds | `amb_birds` (5 songs) | By day when it isn't raining, every 15–40 s, from a random spot around the camera |
| Crickets | `amb_crickets` (3, one-shots) | At night when it isn't raining, every 12–35 s, from a random spot around the camera |
| Rain | `amb_rain_loop` | With the weather's `rain_amount` |
| Rain indoors | `amb_rain_muffled_loop` | Indoors, in place of the rain |

Rain above `quiet_rain` (0.2) silences breezes, birds and crickets. Indoors the Outdoors bus fades (0.6 s) to a 600 Hz low-pass and −8 dB, so birds and wind sound like they're through the walls. The rain loops fade over 3 s and pause while silent. Every number is an `@export` (*working choice*, tune by ear).

**Beach:** `amb_beach_loop` is the old breeze loop, which the owner heard as a beach (2026-12-13). Nothing plays it yet; it's kept for a beach. The generator keeps its old seed (`SEED_NAMES`), so it comes out exactly as heard.

## Every sound

All from `tools/sound_gen/build_sounds.py`, 44.1 kHz 16-bit mono.

| Id | Files | What it is |
|---|---|---|
| `sfx_footstep_grass` | 4 | Soft crunchy rustle |
| `sfx_footstep_dirt` | 4 | Dull thud with grit |
| `sfx_footstep_stone` | 4 | Hard tap with a little ring |
| `sfx_footstep_wood` | 4 | Hollow knock |
| `sfx_land` | 2 | Heavy low thud |
| `sfx_jump_off` | 2 | Quick whoosh and cloth flap |
| `sfx_dodge_roll` | 3 | Fast whoosh, cloth tumbling, soft bump |
| `sfx_item_pickup` | 1 | Bright rising two-note pluck with sparkle |
| `sfx_item_bag_full` | 1 | Two dull low bonks |
| `sfx_quest_item_shimmer_loop` | 1 | 4 s loop: soft hum and twinkles |
| `sfx_weapon_draw_sword` | 2 | Rising steel scrape into a ringing shing |
| `sfx_weapon_sheathe_sword` | 2 | Falling scrape and hilt click |
| `sfx_weapon_draw_dagger` | 2 | Short, high shing |
| `sfx_weapon_draw_bow` | 1 | Wood creak and string twang |
| `sfx_weapon_draw_blunt` | 2 | Strap slap, swing, wooden thump |
| `sfx_weapon_draw_spear` | 1 | Long whoosh and wooden rattle |
| `sfx_weapon_draw_magic` | 1 | Rising shimmer of bell tones |
| `sfx_weapon_draw_shield` | 1 | Strap creak and hollow clunk |
| `sfx_weapon_stow` | 2 | Leather rustle and light thump |
| `sfx_door_open` | 2 | Latch click and deep hinge creak |
| `sfx_door_close` | 2 | Short creak and heavy wooden thud |
| `sfx_gate_open` | 2 | Metal latch clink, light creak, panel rattle |
| `sfx_gate_close` | 2 | Swing, wooden knock, latch clack |
| `sfx_umbrella_open` | 2 | Fabric swish and canopy fwump |
| `sfx_umbrella_close` | 2 | Fabric folding and a snap |
| `sfx_npc_voice` | 5 | 3–6 babbled syllables |
| `ui_click` | 1 | Tiny soft tick |
| `ui_menu_open` / `ui_menu_close` | 1 each | Two soft notes, rising / falling |
| `ui_inventory_open` / `_close` | 1 each | Leather rustle and buckle |
| `ui_character_open` / `_close` | 1 each | Page flip / book closing |
| `ui_item_lift` / `ui_item_place` | 1 each | Light pluck / soft tap |
| `ui_equip` | 2 | Rustle and buckle clink |
| `ui_unequip` | 1 | Buckle click and rustle |
| `ui_quest_accept` | 1 | Three rising bell notes |
| `ui_quest_complete` | 1 | 2 s jingle: a run up to a held chord with sparkle |
| `amb_rain_loop` | 1 | 16 s loop: rain hiss and drops |
| `amb_rain_muffled_loop` | 1 | 16 s loop: dull roar and roof patter |
| `amb_beach_loop` | 1 | 24 s loop: rushing air that swells and falls, like surf (not used yet) |
| `amb_breeze` | 3 | 4–7 s light breezes passing |
| `amb_wind_gust` | 3 | 3–4.6 s gusts |
| `amb_birds` | 5 | Tweets, a two-note whistle, a trill, falling notes, a warble |
| `amb_crickets` | 3 | 2–3.6 s: a cricket or two chirping |

## Open questions

- **Volume settings:** sliders for Master, SFX, UI and Ambience in the settings panel (saved with `GameSettings`)? Not built yet.
- **Music:** none yet; a Music bus is easy to add when it's wanted.
- **NPC footsteps:** NPCs stand still, so they have no `MovementSounds` yet; add it to `npc.tscn` once they walk.
- **More surfaces:** water (wading), sand, metal? Add a surface constant in `MovementSounds`, a footstep set, and the level's rule.
- **Equip sounds by material** (cloth, leather, metal armour) instead of one `ui_equip`?
- The whole mix (`Sounds.SOUNDS` volumes, ambience timings) is a placeholder: tune by ear.
