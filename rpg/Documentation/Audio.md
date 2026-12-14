# Audio

Sound effects, interface sounds and ambience: where the files are, how they're named and replaced, how the game plays them, and what plays when.

**First pass (2026-12-13).** Built on the owner's request: footsteps per ground (dirt, grass, stone stairs, wood floors and the bridge), weather ambience (breeze and gusts, birds, crickets, rain, muffled rain indoors), the dodge roll, picking items up, weapons coming out per weapon type, doors and gates sounding different, NPCs babbling as they talk, umbrellas, jumping off a ledge, equipping and moving items, opening the inventory and character screens, a quest-complete jingle and a hum around quest items. Every sound is a **placeholder** synthesised by a generator, meant to be replaced one file at a time. Choices marked *working choice* were Claude's; confirm or change them.

## Rules

- **No MIDI, no music yet.** Sounds are WAV files. The placeholders are synthesised (sfxr-style: oscillators, noise, envelopes, pitch sweeps, filters) by `tools/sound_gen/build_sounds.py` (owner agreed, 2026-12-13).
- **Named so they can be replaced** (owner, 2026-12-13: "make sure the naming is clear for each sound so that we can replace them later").
- **Never sent over the network.** Each game plays sounds from what it already knows: a character's animation, a door opening, the weather (Netcode.md → "Effects and sounds: send events, not visuals"). Another player's footsteps, dodge rolls and weapons come from their replicated movement and pose; doors, gates, items taken and umbrellas from the host's answers that already reach every game. What was already so before this game saw it is shown silently: the world a joining player is sent (open doors: `Door.set_open(..., is_silent)`) and another player's first pose (weapons already out: `EquipmentLook.set_armed(..., is_instant)`).
- **Every new menu or feature gets its own sound** (owner, 2026-12-14: "Everytime we add a new menu or feature, ensure there is a matching sfx or audio with it"). A new window gets open and close sounds, a new action or skill its own sound, a new button or control at least `ui_click`. Make the placeholder with the generator in the same change, list it in `SoundManifest.md` and under "What plays when", and add it to `Sounds.SOUNDS`. Reusing another feature's sound is not enough.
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
| An auto attack | the weapon's `ItemData.swing_sound` (`sfx_weapon_swing` for every weapon now, and unarmed) | `AttackView`, on `AutoAttackComponent.attack_shown`: in the game that decides when it attacks, in the others from the host's attack event |
| A hit on the training dummy | `sfx_hit_straw` | `TrainingDummy`, from its health's `damaged` signal (every game) |
| Door opens / closes | `sfx_door_open` (latch, deep creak) / `sfx_door_close` (creak, heavy thud) | `Door` (`open_sound`, `close_sound`) |
| Gate opens / closes | `sfx_gate_open` (metal latch, light rattle) / `sfx_gate_close` (knock, latch clack) | `Door`, set in `gate.tscn` |
| Umbrella out / away | `sfx_umbrella_open` / `sfx_umbrella_close` | `HeldUmbrella` |
| An NPC shows a page | `sfx_npc_voice` (a babble, not words) at the NPC's `voice_pitch` | `SpeechBubbleComponent`; pitch from `NpcData.voice_pitch` (*working choice:* old man 0.8, quest giver 1.15) |
| Quest taken / handed in | `ui_quest_accept` / `ui_quest_complete` (the jingle) | `QuestSoundsComponent` on the player |
| Inventory opens / closes | `ui_inventory_open` / `ui_inventory_close` (bag and buckle) | `ItemScreen` (`open_sound`, `close_sound`, set in the screen's scene) |
| Character screen opens / closes | `ui_character_open` / `ui_character_close` (page flip, book shut) | same |
| Item picked up to drag / placed | `ui_item_lift` / `ui_item_place` | `ItemSlot` / `ItemScreen` |
| Gear put on / taken off (drag or right-click) | `ui_equip` / `ui_unequip` | `ItemScreen` |
| Skill book opens / closes, page turned | `ui_skillbook_open` / `ui_skillbook_close` (heavy tome: creak, thump, low chime), `ui_page_turn` | `SkillScreen` (`GameWindow`, `open_sound` / `close_sound` in its scene) |
| Skill placed on the hotbar | `ui_skill_place` | `Hotbar` |
| A skill used (hotbar click or key) | the skill's `SkillData.use_sound`, at the player: Kick `sfx_skill_kick` | the Gym's `Hud` mechanic, on `HotbarComponent.used` |
| Cheat menu slides out / in (debug builds) | `ui_cheat_open` / `ui_cheat_close` (airy slide and a debug-sounding blip); its buttons and switches `ui_click` | `CheatMenu` |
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

The full list is in `SoundManifest.md`. Add every new sound there.

## Open questions

- **Volume settings:** sliders for Master, SFX, UI and Ambience in the settings panel (saved with `GameSettings`)? Not built yet.
- **Music:** none yet; a Music bus is easy to add when it's wanted.
- **NPC footsteps:** NPCs stand still, so they have no `MovementSounds` yet; add it to `npc.tscn` once they walk.
- **More surfaces:** water (wading), sand, metal? Add a surface constant in `MovementSounds`, a footstep set, and the level's rule.
- **Equip sounds by material** (cloth, leather, metal armour) instead of one `ui_equip`?
- The whole mix (`Sounds.SOUNDS` volumes, ambience timings) is a placeholder: tune by ear.
