# CLAUDE.md — Weros

Instructions for Claude when working in this repository. Read this first, every session.

## Project at a glance

- **Game:** Weros — an indie RPG (passion project). Premise: _TBD — add a one-line pitch here._
- **Engine:** Godot 4.7
- **Language:** GDScript only (no C#).
- **Dimension:** 2.5D — 2D sprite characters in a 2.5D world, built with 2D nodes to start; layers for depth and 3D elements (such as particles) added later where they help. Details in `Documentation/Architecture.md` → "2.5D approach".
- **Movement:** free movement in any direction; sprites face the nearest of 8 directions. The grid stays for spawning, pathfinding and AoE.
- **Combat:** Tactical grid with real-time movement and action.

## Golden rule: ask, don't assume

This is a long-running creative project and the owner wants to make the design calls.
- If a design, lore, balance, or architecture decision is not written down in this file or in `Documentation/`, **ask before deciding**. Offer 2–4 concrete options when useful.
- When the owner answers a question that will come up again, offer to record the answer in the right doc in `Documentation/` so it never has to be asked twice.
- Never invent lore, character names, stats, or numbers silently. Placeholders are fine if clearly marked `TODO`.

## Documentation (read on demand)

Don't load everything up front. Read the relevant doc when the task touches it:

| Doc | Read when… |
|---|---|
| `Documentation/Architecture.md` | Creating files/folders, scenes, autoloads, Resource classes, components (behaviour on NPCs, enemies, items, doors), or wiring systems together |
| `Documentation/CodeStyle.md` | Writing or reviewing any GDScript (includes the reuse / no-duplication and performance rules) |
| `Documentation/ArtStyle.md` | Making or editing any art: overall style, palette, colour rules |
| `Documentation/ArtAssets.md` | Adding, naming, renaming or replacing any art file: the naming pattern, every file's size and layout, the hand-made lock |
| `Documentation/WorldArt.md` | Changing ground tiles (grass, paths, dark grass, water), stairs, cliffs or trees, the tile generator `tools/sprite_gen/build_tiles.py`, or `TerrainPainter` / `TreeProp` |
| `Documentation/DayNight.md` | The day/night cycle: its lengths and colour grade (`data/world/day_night.tres`), the sun's path, cast shadows that move with the sun (`ShadowLayer`, shadow casters) |
| `Documentation/Weather.md` | Weather (rain, fog): how often it comes (`data/world/weather.tres`), how it looks over the day/night grade, `WeatherCycle` |
| `Documentation/CharacterArt.md` | Changing character sprites, animation, customization parts, equipment shown on the character (standing rules for gear art), or the sprite generator in `tools/sprite_gen/` |
| `Documentation/CharacterController.md` | Character movement (free movement, 8-direction sprites, walk/run, the dodge roll, `GridCharacter`, `DodgeComponent`) |
| `Documentation/World.md` | The tile grid, levels, terrain, blocking, height levels (ramps, ledges, stacked walls), buildings, doors, gates, fences |
| `Documentation/Gym.md` | The Gym test scene: trying out or adding a mechanic, changing the test room |
| `Documentation/Combat.md` | Combat: engaging and disengaging (`CombatComponent`), weapons coming out, the training dummy |
| `Documentation/Items.md` | Items, the inventory and equipment: `ItemData`, pickups, the inventory and character screens, the "windows never resize" rule, adding an item |
| `Documentation/Stats.md` | Stats: Physical/Mental, the hidden substats, unlocking them at 100, `StatsComponent` |
| `Documentation/Localization.md` | Any player-facing text (all of it goes through `LocalizationDB` keys), the localization tables, rich-text colour tags in dialogue (`RichText`), the pause menu and settings, adding a language |
| `Documentation/Multiplayer.md` | Networked play: hosting and joining (`NetworkSession`), transports (ENet now, Steam later), server lists (LAN now), the rule that the host decides and clients predict, syncing players (`PlayerReplicator`, netfox movement, `RemoteCharacterComponent`), the shared world (`SkyReplicator`, `WorldReplicator`), testing with two windows, port forwarding, rules for network code |
| `Documentation/Netcode.md` | How networked movement and combat work and why: netfox rollback (host decides, clients predict and replay), the generous dodge rule, melee and spells over the network, effects as events, tick rate and bandwidth, netfox versus GD-Sync |
| `Documentation/Audio.md` | Any sound: adding, naming or replacing a sound file, the generator `tools/sound_gen/build_sounds.py` and its hand-made lock, the buses, `Sounds`, `AmbiencePlayer`, footsteps (`MovementSounds`), what plays when |
| `Documentation/Classes.md` | Experience, levels and the XP curve, classes (unlocks, offers, rarity), activity tracking, how skills are earned |

New docs go in `Documentation/` and should be added to this table.

## Folder layout (by type)

```
res://
  scenes/            # .tscn files, grouped by kind
    npcs/            # npc.tscn (the base every NPC inherits) + one scene per NPC (old_man.tscn, quest_giver.tscn)
    items/           # item_pickup.tscn (one scene for every item on the ground)
    ui/              # screens and popups (inventory_screen.tscn, character_screen.tscn, pause_menu.tscn, settings_panel.tscn, multiplayer_panel.tscn)
    characters/      # character scenes that aren't NPCs (remote_player.tscn: another player's character, networked play)
    world/           # world entities (door.tscn, gate.tscn, tree.tscn, training_dummy.tscn, day_night.tscn)
    tests/           # test scenes (gym.tscn is the main sandbox)
  data/              # .tres data resources, grouped by kind
    characters/      # player customization options + default look
    npcs/            # one NpcData .tres per NPC (old_man.tres, quest_giver.tres)
    items/           # one ItemData .tres per item
    localization/    # the localization database: ui.csv, items.csv, gym.csv (key, en, fr…)
    world/           # world settings: day_night.tres (day/night lengths and colour grade), weather.tres
    quests/          # one QuestData .tres per quest (lost_book.tres, the Gym's test quest)
  scripts/
    resources/       # Resource class definitions (NpcData, ItemData, QuestData…)
    characters/      # Character systems (CharacterSheet, CharacterSpriteBaker, GridCharacter, ElevationView, GroundShadow, DustPuffs, HeldUmbrella, EquipmentLook, MovementSounds, FootfallTracker, Stats, Grade)
    components/      # Components shared across entities (CharacterComponent base; interaction/: Interactable, Interactor, Openable;
                     #   inventory/: Inventory, Equipment, Collectible; stats/: Stats; dialogue/: Dialogue, SpeechBubble; quests/: QuestLog, QuestSounds; combat/: Combat;
                     #   movement/: Dodge; network/: RemoteCharacter, PlayerNetInput, RollbackMovement)
    network/         # Networked play (NetworkSession, NetworkTransport, EnetTransport, PlayerReplicator, SkyReplicator, WorldReplicator, ServerList, LanServerList, LanBeacon, ServerInfo)
    npcs/            # NPC entities' scripts (Npc: one root script for every NPC)
    items/           # Item entities' scripts (ItemPickup)
    ui/              # Screen scripts (ItemScreen base, InventoryScreen, CharacterScreen, ItemSlot, ItemTooltip, ItemTooltipGroup,
                     #   PauseMenu, SettingsPanel, MultiplayerPanel, LocalizedLabel, LocalizedButton, EyeToggle, HelpLabel) + UiStyle, SafeArea
    audio/           # Sound (Sounds: static, plays a sound by id; AmbiencePlayer)
    utils/           # Static helper classes shared by many scripts (ShapeUtils, NodeUtils, MoveInput, Rarity, LocalizationDB, GameSettings, RichText)
    world/           # World entities' scripts (Door, Gate and their views, TreeProp, TrainingDummy), TerrainPainter, and the
                     #   day/night cycle and weather (DayNightCycle, WeatherCycle, Wind, RainRipples, ScreenGrade, ShadowLayer; shadows/: shadow casters)
    tests/           # Scripts for test scenes; gym/ holds the Gym and its mechanics
  assets/
    sprites/
      characters/    # Character sprites (char_base.png is the template)
        parts/       # Layered player customization parts: 44×5 animation sheets (grey palette keys)
        held/        # Things characters hold, drawn over them (the rain umbrella, tools/sprite_gen/build_umbrella.py)
        gear/        # Equipment on the character: one part-grid sheet per wearable item + draw sheets for weapons (tools/sprite_gen/build_gear.py)
      effects/       # Ground shadow and dust puff (tools/sprite_gen/build_effects.py)
      items/         # 16×16 item icons (placeholders from tools/sprite_gen/build_item_icons.py)
      tiles/         # Ground, water and swaying grass tiles + ground_tileset.tres, stairs, cliffs (tools/sprite_gen/build_tiles.py)
      world/         # World props: trees, houses, fences (same script), training dummy (build_training_dummy.py)
    shaders/         # .gdshader files (screen_grade, world_shadow)
    audio/           # Sounds: sfx/, ui/, ambience/ (tools/sound_gen/build_sounds.py; Audio.md)
  Documentation/     # Design + technical docs (markdown)
  addons/            # Third-party plugins: netfox, netfox.internals, netfox.extras (rollback netcode, v1.49.12, MIT; Netcode.md). Don't edit; update by replacing the folders
  tools/             # Not game content (.gdignore). sprite_gen/ = sprite generators (characters, items, tiles); sound_gen/ = sound generator
  .claude/           # Claude settings and skills (gitignored)
```
Full details and rationale live in `Documentation/Architecture.md`.

**Claude files and outputs stay out of git.** `Claude outputs/`, `.claude/` and `CLAUDE.local.md` are gitignored. Previews, comparisons and other scratch output go in `Claude outputs/`. Any art Claude makes that the game actually uses is a real asset: put it under `assets/` in the matching folder (e.g. `assets/sprites/characters/parts/<slot>/`), never in `Claude outputs/`.

## Art files: named so an artist can replace them (owner, 2026-12-12)

Applies to every sprite sheet and art file, now and later. Details in `Documentation/ArtAssets.md`.
- **Name:** `<type>_<subject>[_<variant>].png`, snake_case, with the type prefix `char_`, `fx_`, `item_`, `tile_` or `prop_` (e.g. `char_hair_spiky.png`, `item_iron_sword.png`). A new kind of art needs a new prefix: ask, then add it to ArtAssets.md.
- **Never rename or resize a file the game uses.** Code reads frames by position; changing a sheet's size or grid is a code change (ask first).
- **List every new art file** in ArtAssets.md → "Every art file" (size, layout, generator).
- **Generators save through `tools/sprite_gen/art_lock.py`** (`art_lock.save(image, path)`), never `image.save()`, so files listed in `tools/sprite_gen/hand_made.txt` (an artist's work) are never overwritten. Never paint over or regenerate a file listed there.

## Sound files: named so they can be replaced (owner, 2026-12-13)

Details in `Documentation/Audio.md`.
- **Name:** `<type>_<subject>[_<variant>]_<NN>.wav` in `assets/audio/<folder>/`, type prefix `sfx_` (world, `sfx/`), `ui_` (interface, `ui/`) or `amb_` (ambience, `ambience/`). Code plays a sound by its id (the name without `_NN`) and picks a numbered variant at random, so adding `_05` adds a variant.
- **List every sound** in Audio.md → "Every sound".
- **The generator saves through `tools/sound_gen/sound_lock.py`**, so files listed in `tools/sound_gen/hand_made.txt` are never overwritten.
- Sounds are never sent over the network: each game plays them from what it already knows.

## Core data pattern

- **NPCs and items:** each one is its **own scene** (`scenes/<kind>/<name>.tscn`), and **all of its data lives in a `.tres` resource** (`data/<kind>/<name>.tres`). The scene references the `.tres`; it does not hard-code stats, names, or text.
  - Exception so far (Claude's working choice, to confirm): items on the ground all use one scene, `scenes/items/item_pickup.tscn`, with the item's `.tres` set on it. An item gets its own scene only once it needs its own look or behaviour. See `Documentation/Items.md`.
- **Quests:** data only — a `.tres` in `data/quests/`, no scene.
- Resource classes are typed GDScript classes with `class_name` in `scripts/resources/`.
- File names are `snake_case`; the same base name is used for an entity's scene and its data (`blacksmith.tscn` ↔ `blacksmith.tres`).

## Skills (slash commands)

Defined in `.claude/skills/<name>/SKILL.md`:
- `/create-npc` — new NPC scene + NpcData `.tres`
- `/create-item` — new item scene + ItemData `.tres`
- `/create-quest` — new QuestData `.tres`

When adding a new repeatable workflow, create a new skill folder rather than growing this file.

## Code principles (always)

Owner's rules for every change (details in `Documentation/CodeStyle.md` §9–10):
- **Reuse.** If two classes need the same function, share it: a base class, an interface (a base whose methods are overridden), or a static helper in `scripts/utils/`. Check for an existing helper before writing a new one.
- **No duplicated code within a class.** Code used more than once becomes a function; repeated values become constants.
- **Performance and scalability.** Don't do per-frame work that only changes now and then; cache it. Per-frame lookups only look nearby, not at every object in the level. Build nodes once and update them.
- **All player-facing text is localized** (owner, 2026-12-11). Never write words a player sees into a script, scene or `.tres`: add a key to `data/localization/*.csv` and show it with `LocalizationDB.localize()` (or a `LocalizedLabel`). Details in `Documentation/Localization.md`.
- **Windows never resize** (owner, 2026-12-11, in their words): "THE CHARACTER WINDOW SHOULD NEVER RESIZE. IF WE NEED MORE ROOM, WE SCALE IT UP AND TEST - BUT ANY NEW INFORMATION THAT POPUPS UP SHOULD BE ADDED IN ADDITIONAL BOXES OUTSIDE - OR HAVE SPOTS ALREADY AVAILABLE INSIDE." Applies to every UI window. Details in `Documentation/Items.md` → "Windows never resize".
- Follow the coding standards in `Documentation/CodeStyle.md`.

## Godot-specific rules

- **Never touch `.godot/`** — it's the editor's cache and is regenerated.
- **Don't edit `*.import` or `*.uid` files** — Godot manages them. When hand-writing `.tscn`/`.tres`, reference resources by `path=` and omit `uid=` attributes; Godot will assign UIDs when it next opens the project.
- **Don't edit `project.godot` by hand** without asking. Settings like input maps and autoloads should be changed through the editor or with explicit approval.
- Hand-written `.tscn`/`.tres` files must use text format `format=3`.
- **2D vs 3D nodes:** the game is built with 2D nodes (`Node2D`, `AnimatedSprite2D`, `Camera2D`, 2D grid). Ask before adding any 3D node or 3D physics, and record where 3D is used in `Documentation/Architecture.md` → "2.5D approach".
- After creating scenes/resources, remind the owner to open/refresh the Godot editor so it imports them, and to report any load errors.

## Known open questions

- How 3D elements get added later and the camera angle are still open — see `Documentation/Architecture.md` → "2.5D approach". Height levels exist for movement (`Documentation/World.md` → "Height levels"); whether height matters in combat is open.
- `project.godot` uses the Forward+ renderer and Jolt 3D physics (project defaults). Confirm and record the choice before relying on them. Don't change `project.godot` without asking.
- Combat beyond engaging (attacks, damage, health, enemies) isn't designed yet — see `Documentation/Combat.md` → "Open questions".
- Game premise and autoload list are not decided yet. The movement test uses 32 px tiles on a 2D grid; the tile size and grid format for real levels are still open.
