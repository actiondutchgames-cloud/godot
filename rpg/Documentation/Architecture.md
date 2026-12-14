# Architecture

How Weros is put together. Sections marked **TBD** are open decisions — fill them in as they're made (Claude will ask rather than guess).

## Engine & project settings

| Setting | Value | Notes |
|---|---|---|
| Godot version | 4.7 | |
| Language | GDScript | No C# |
| Dimension | 2.5D | 2D at heart, with 3D elements / 3D space where useful. See "2.5D approach". |
| Renderer | **TBD** | Currently Forward+ (project default). With a 2D-first game, Compatibility or Mobile would be lighter, but Forward+ keeps the most options open for 3D particles later. |
| Physics | **TBD** | Gameplay is 2D, so Godot Physics 2D applies if physics is used. Jolt (3D) is set but not needed for now. |
| Base resolution / stretch | **1280×720** (owner, 2026-12-11; was 1152×648, then 1920×1080 for a few hours) | The game opens windowed at 1280×720 for testing. Stretch mode `canvas_items`, aspect `expand`: a 1920×1080 window shows the same layout scaled up 1.5×, sharp because it's drawn at the window's real size; a wider or taller window shows more at the edges. **Safe zone:** HUD anchored to screen edges goes under a `SafeArea` (`scripts/ui/safe_area.gd`), which keeps it in the centred 1280×720 area (the Gym's status and help panel do). UI is laid out in 1280×720 units: item slots 48×48 with 2× icons. The Gym camera is at 3⅓× zoom (owner, 2026-12-11: 20% further out than the earlier 4×), so pixels are even at 1920×1080 (5×) and slightly uneven at 1280×720; inside a building it eases out a little more (Gym.md → InteriorView) |

## 2.5D approach

**Decided (2026-12-10):** 2D sprite characters in a 2.5D world, **built in 2D to start**. Characters, the world and the grid use 2D nodes (`Node2D`, `AnimatedSprite2D`, `Camera2D`). Depth comes from layering (draw order, parallax or overlay layers for things like roofs and tree tops), with room to add 3D elements later, such as 3D particles or effects rendered in where they help.

Still open:
- **How 3D pieces get in** when the first one is needed (for example a `SubViewport`, or 3D particles), and which systems use them.
- **Camera:** fixed top-down or angled view, and whether it ever rotates. The Gym uses a plain `Camera2D` at 3⅓× zoom (5× on screen at 1920×1080), eased out to 0.9 of that inside buildings.
- **Elevation:** height levels exist for movement and drawing (World.md → "Height levels", built in the Gym). Whether height matters for tactics or line of sight is still open.
- **Physics and collision:** characters currently collide with blocked grid cells through `GridCharacter` itself, not physics bodies. Whether to move to `CharacterBody2D` + physics later is open.

| System / element | 2D or 3D | Notes |
|---|---|---|
| World / levels | 2D | Layered for depth; 3D elements may be added later |
| Characters (NPCs, player) | 2D | `AnimatedSprite2D` with baked `SpriteFrames`; free movement (see CharacterController.md) |
| Items (world pickups) | 2D (assumed) | Follows the world; scene template still TBD |
| Combat grid | 2D | 32 px tiles in the movement test; final tile size for levels still open |
| Effects / particles | 2D for now | 3D particles allowed later where they help |
| UI / menus | 2D | Godot UI (`Control`) is always 2D |

## Folder layout (by type)

```
res://
  scenes/
    npcs/            one .tscn per NPC
    items/           item_pickup.tscn: the one scene for any item on the ground (see Items.md)
    ui/              screens and popups: inventory_screen.tscn, skill_screen.tscn, hotbar.tscn, player_frame.tscn, cheat_menu.tscn (debug builds only), pause_menu.tscn, settings_panel.tscn, multiplayer_panel.tscn
    characters/      character scenes that aren't NPCs: remote_player.tscn (another player's character in a networked game, Multiplayer.md)
  data/
    characters/      character_options.tres, default_appearance.tres
    npcs/            one .tres per NPC (NpcData)
    items/           one .tres per item (ItemData)
    localization/    the localization tables (CSV: key, en, fr…), see Localization.md
    quests/          one .tres per quest (QuestData)
    skills/          one .tres per skill (SkillData, Skills.md)
  scenes/world/      world entities: door.tscn, gate.tscn, tree.tscn
  scenes/tests/      test scenes: gym.tscn (the sandbox, see Gym.md), character_creator_test.tscn, grid_movement_test.tscn (superseded by the Gym)
  scripts/
    resources/       Resource class definitions
    audio/           sound (Audio.md): Sounds (static: plays a sound by id, in the world or the UI), AmbiencePlayer (weather, day/night and indoor ambience)
    characters/      character systems (CharacterSheet, CharacterSpriteBaker, GridCharacter, ElevationView, GroundShadow, DustPuffs, HeldUmbrella, EquipmentLook, MovementSounds, FootfallTracker)
    components/      components shared by many entities, one subfolder per kind;
                     character_component.gd (CharacterComponent) is the base for components that act on a GridCharacter
      interaction/   InteractableComponent, InteractorComponent, OpenableComponent
      inventory/     InventoryComponent, EquipmentComponent, CollectibleComponent
      stats/         StatsComponent
      dialogue/      DialogueComponent, SpeechBubbleComponent
      quests/        QuestLogComponent, QuestSoundsComponent
      combat/        CombatComponent (engaged or not; Combat.md), HotbarComponent (Skills.md)
      progression/   SkillsComponent (learned skills; Skills.md, Classes.md)
      movement/      DodgeComponent (the dodge roll; CharacterController.md)
      network/       PlayerNetInput, RollbackMovementComponent (netfox movement), RemoteCharacterComponent (another player's actions and weapons)
    network/         networked play (Multiplayer.md): NetworkSession, NetworkTransport + EnetTransport, PlayerReplicator,
                     ServerList + LanServerList, LanBeacon, ServerInfo
    npcs/            NPC entities' scripts (Npc)
    items/           item entities' scripts (ItemPickup)
    ui/              screen scripts (CheatMenu (debug builds only), GameWindow base of every window, ItemScreen base, SkillScreen, Hotbar, PlayerFrame, SkillSlot, SkillEntry, SkillTooltip, StatBar, InventoryScreen, CharacterScreen, ItemSlot, ItemTooltip, ItemTooltipGroup, EyeToggle, HelpLabel, PauseMenu, SettingsPanel, MultiplayerPanel) and UiStyle (shared UI colours and labels)
    utils/           static helper classes shared by many scripts (ShapeUtils, NodeUtils, MoveInput); see "Shared code"
    world/           world entities' root and view scripts (Door, Gate, PassageView, DoorView, GateView, TreeProp, TrainingDummy), TerrainPainter (picks ground tiles from a TileSet's terrains), and the day/night cycle: DayNightCycle, ScreenGrade, ShadowLayer, shadows/ (shadow casters); see DayNight.md
    tests/           scripts for test scenes; gym/ = the Gym (GymLayout, GymBlockBuilder, GymMap…) and gym/mechanics/ = one script per mechanic
  assets/
    sprites/
      characters/    character sprites; char_base.png is the template
        parts/       layered customization parts (animation sheets): body/ hair/ eyes/ tops/ bottoms/ footwear/
        gear/        equipment on the character (built by tools/sprite_gen/build_gear.py, see CharacterArt.md)
      effects/       ground shadow and dust puff (built by tools/sprite_gen/build_effects.py)
      items/         16×16 item icons (placeholders, built by tools/sprite_gen/build_item_icons.py)
      skills/        16×16 skill icons (placeholders, built by tools/sprite_gen/build_skill_icons.py)
      tiles/         ground tiles (tile_ground.png + ground_tileset.tres), tile_stairs.png, tile_cliff.png (built by tools/sprite_gen/build_tiles.py, see WorldArt.md)
      world/         world props: prop_trees.png, prop_house.png, prop_fence.png (same script); prop_tree_shadow.png is unused since the day/night shadows (DayNight.md)
    shaders/         .gdshader files: screen_grade (day/night colour grade), world_shadow (cast shadows)
    audio/           sounds (built by tools/sound_gen/build_sounds.py, see Audio.md): sfx/ (world), ui/ (interface), ambience/ (weather, birds, crickets)
                     (other asset folders, e.g. fonts/: TBD)
  Documentation/
  tools/             not game content; has a .gdignore so Godot skips it
    sprite_gen/      Python generators: character part sheets (CharacterArt.md), item icons, world tiles and trees (WorldArt.md)
    sound_gen/       Python sound generator: every placeholder sound (Audio.md)
```

Rules:
- Scene and data share a base name: `scenes/npcs/blacksmith.tscn` ↔ `data/npcs/blacksmith.tres`.
- All names are `snake_case`.
- New top-level folders need a decision recorded here.

## Data pattern

**NPCs and items** = scene + data resource.
- The scene contains nodes, visuals, collision, and behaviour.
- The `.tres` contains every piece of data: names, text, stats, prices, IDs, references to other data.
- The scene's root script exposes `@export var data: <Type>Data` and reads everything from it.

**Quests** = data resource only (`data/quests/*.tres`). Which quests a character has taken is kept by its `QuestLogComponent` (on the player; Claude's working choice, 2026-12-12, instead of an autoload). Progress and completion are **TBD**, not stored in the `.tres`.

### Resource classes

| Class | Script | Fields |
|---|---|---|
| `NpcData` | `scripts/resources/npc_data.gd` | id, name_key (localization key, not shown yet), appearance (`CharacterAppearance`, same parts as the player), lines (one page each, rich text allowed), voice_pitch (its babble's pitch, Audio.md); Quest group: quest (`QuestData`, offered after lines), accept_lines, deny_lines, quest_taken_lines, turn_in_lines, quest_done_lines. First version 2026-12-12; grows when real dialogue is designed |
| `ItemData` | `scripts/resources/item_data.gd` | id, name_key, description_key (localization keys, Localization.md), icon, equip_type (enum `EquipType`: NONE, MAIN_HAND, OFF_HAND, HEAD, CHEST, LEGS, FEET, HANDS, ACCESSORY), category (enum `Category`: CONSUMABLE, QUEST_ITEM, JUNK, MATERIAL; for items that can't be worn), rarity (`Rarity.Tier`), substat_bonuses (`Dictionary[Stats.Substat, int]`; Physical/Mental are their sums), draw_sound / stow_sound (weapons and shields, Audio.md). See Items.md, Stats.md |
| `QuestData` | `scripts/resources/quest_data.gd` | id, title_key, description_key (not shown yet), required_item (`ItemData` to bring back), reward_currency. First version 2026-12-12 for the Gym's quest; other objectives, rewards and progress **TBD** |
| `SpritePalette` | `scripts/resources/sprite_palette.gd` | id, display_name, base, shadow, accent, detail |
| `AppearancePart` | `scripts/resources/appearance_part.gd` | id, display_name, slot (enum), texture, draw_order, uses_palette |
| `CharacterOptions` | `scripts/resources/character_options.gd` | body; hair_styles, eye_styles, tops, bottoms, footwear; hair_colors, skin_tones, cloth_colors, leather_colors |
| `CharacterAppearance` | `scripts/resources/character_appearance.gd` | option ids: hair, hair_color, eyes, skin, top, top_color, bottoms, bottoms_color, footwear, footwear_color |

Once fields are agreed, list them here so future skill runs stay consistent.

### Scene templates

| Kind | Root node type | Root script | Children |
|---|---|---|---|
| NPC | `Node2D` with `Npc` (`scripts/npcs/npc.gd`, extends `GridCharacter`), `data: NpcData`, `options: CharacterOptions` | `Npc` | `Sprite` (AnimatedSprite2D, baked from `data.appearance`), `Elevation`, `Shadow`, `Interactable`, `Dialogue`, `SpeechBubble`. All in the base scene `scenes/npcs/npc.tscn`; each NPC's scene inherits it and only sets `data` (`old_man.tscn`, `quest_giver.tscn`) |
| Item (on the ground) | `Node2D` | `ItemPickup` (`scripts/items/item_pickup.gd`), `item: ItemData` | `Icon` (Sprite2D), `Interactable`, `Collectible`. One shared scene, `scenes/items/item_pickup.tscn` (Items.md) |

Items have two forms: on the ground they're an `ItemPickup` scene; in the inventory and equipment they're just their `ItemData` (no node). How equipped items show on the character is still open (Items.md).

## Components (composition over inheritance)

**Decided (2026-12-10):** behaviour is split into small, swappable **components** so each one does one job and can be reused across entities. An NPC, enemy, item or door is assembled from components rather than written as one large script or a deep inheritance chain.

### What "ECS" means here

The owner's direction is "use ECS as much as possible to isolate behaviours and systems". Godot isn't a strict ECS engine: in a true ECS, entities are bare IDs, components are plain data, and separate systems loop over all matching components. Godot's model is a **scene tree of nodes**, and the natural fit is **node composition**:

- **Entity** = a scene whose root is the thing in the world (`GridCharacter` for characters, a 2D node for items and doors).
- **Component** = a child node with its own script that adds one behaviour (moving, attacking, being collected, being locked). Components can hold logic, not just data.
- **Data** = still lives in `.tres` resources (see "Data pattern"). A component reads its settings from an `@export` resource or exports, never hard-coded values.
- **Systems** = where many entities must be handled together (quest tracking, inventory, turn order), use a manager node or autoload. Don't force a separate system loop onto behaviour that fits naturally inside a component.

So we take the goals of ECS (isolated, swappable, reusable behaviour) without fighting the engine to get a literal ECS.

### Rules

- **One behaviour per component.** If a component needs "and" to describe it, split it.
- **Swap behaviour by swapping the component**, not by adding flags to one script. A patrolling guard and a wandering villager differ by which movement component they have.
- **Variants share a base class.** A base component class (`class_name MovementComponent`) defines the interface; variants extend it (`PatrolMovement`, `IdleMovement`, `WanderMovement`). Anything that talks to "the movement component" uses the base type.
- **Components talk outward with signals** (`collected`, `opened`, `target_spotted`) and are found by type, not by node path, where possible.
- **The entity is supplied, not searched for.** A component that acts on its entity has an `@export` reference to it (for example `@export var character: GridCharacter`), set in the scene. This is the one deliberate exception to "call down, signal up" (CodeStyle.md §6): the dependency is explicit and visible in the Inspector instead of a hidden `get_parent()`.
- **Components don't reach into each other.** If two components must coordinate, connect a signal from one to the other in the entity's root script, or let the root script call down into both.
- **Node names** are the component's role in PascalCase (`Movement`, `EnemyAi`, `Collectible`, `Lock`), so the scene tree reads like a list of abilities.

### Planned components (examples from the owner)

These are the intended shapes, not built yet. Names and fields are **TBD** until each one is first made.

| Component | Variants / role | Used on |
|---|---|---|
| `MovementComponent` | `IdleMovement` (stands still), `PatrolMovement` (walks a set route), `WanderMovement` (walks randomly inside an area) | NPCs, enemies |
| `EnemyAiComponent` | Decides what an enemy does in combat; different variants for different enemy styles | Enemies |
| Custom boss behaviour | A boss gets its own component (or an `EnemyAiComponent` subclass) for its unique phases and moves, instead of special cases in shared code | Bosses |
| `LockComponent` | Whether a door is locked or unlocked, and what unlocks it (key item, switch, quest state…) | Doors, chests |
| `OpenableComponent` | How the door opens once allowed (swing, slide, fade, scene change…) | Doors, chests |

### Built components

The list of every built component is in `Components.md`. Read it before writing a new component, to reuse one.

## Shared code (reuse)

**Decided (2026-12-10, owner):** make as much code reusable as possible, with no duplicated code between classes or within one. The rules are in CodeStyle.md → "Reuse" and "Performance and scalability". Where shared code lives:

| Kind | Where | Examples |
|---|---|---|
| Base classes (variants of one kind of thing) | Next to the variants | `GameWindow` (every draggable window: skill book, inventory, character screen), `CharacterComponent`, `PassageView`, `Door` (base of `Gate`), `GymMechanic`, `OpenableComponent` (base for later slide/fade variants) |
| Static helper classes (small functions used by unrelated scripts) | `scripts/utils/` | `ShapeUtils` (rect corners, line boxes, point-to-rect distance, keeping a box inside the screen for tooltips, pop-outs and draggable windows), `NodeUtils` (find a child component by type, free children, parent-to-global transform), `MoveInput` (movement keys and stick, Shift to run) |
| Static services (state kept in static variables, no autoload) | `scripts/utils/` (or with their topic) | `LocalizationDB` (player-facing text, Localization.md), `GameSettings` (`user://settings.cfg`), `Sounds` (`scripts/audio/`: plays sounds by id from a pool of players it adds under the tree's root, Audio.md) |
| Topic helpers | With their topic | `UiStyle` (`scripts/ui/`): UI colours, labels, gain/loss colours, slot frames and icons, drag previews (item and skill slots). `CharacterSheet` (`scripts/characters/`): sheet layout and animation names |
| Methods on the owner of the data | The resource or component | `EquipmentComponent.get_replaced_by()` / `get_bonus()`, `CharacterOptions.randomize_appearance()`, `CharacterSpriteBaker.apply_to()` |

Helpers are `class_name` scripts that extend `RefCounted` and hold only `static func` and constants. A new helper goes in `scripts/utils/` unless it clearly belongs to one topic folder.

### Open questions

- **Folder:** the interaction components went into the proposed `scripts/components/interaction/`, and door/gate scenes into `scenes/world/` with their scripts in `scripts/world/` (Claude's working choice, 2026-12-10: confirm or move). `ElevationView` still sits next to `GridCharacter` in `scripts/characters/`; move it to `scripts/components/` if this layout is confirmed.
- **How `GridCharacter` hands control to a movement component.** Today the player drives it from input; NPC movement components need a public way to set direction and speed.
- **Player input** as a component too (`PlayerInputComponent`), so the player is just a `GridCharacter` with a different controller? **TBD**.
- Whether components get their settings from their own Resource classes (e.g. `PatrolRoute`) or from the entity's `NpcData` / `ItemData`.

## Character customization (player)

For the **player**. NPCs can use the same parts too: an `NpcData` holds a `CharacterAppearance` (the Gym's old man does, 2026-12-12). Whether NPCs also get hand-made sprites later is open.

- **Options:** `data/characters/character_options.tres` (`CharacterOptions`) lists every part and palette. Parts and palettes are sub-resources inside that one file.
- **A player's look:** a `CharacterAppearance` holding option **ids** (e.g. `hair = &"long"`). Ids keep save files small and survive reordering the option lists. Starting look: `data/characters/default_appearance.tres`.
- **Rendering:** `CharacterSpriteBaker` recolours each part (grey keys → palette) and stacks them by `draw_order`. Bake once when the look changes (a full sheet takes about 20 ms):
  - `bake_sprite_frames(appearance, options)` → `SpriteFrames` with 64 animations named `<anim>_<dir>`: `idle`, `walk`, `run`, `jump`, `hit`, `crouch`, `climb`, `die` × `s, se, e, ne, n, nw, w, sw` (e.g. `run_nw`). Works on an `AnimatedSprite2D` or `AnimatedSprite3D`, so it fits either 2.5D approach.
  - `bake_sheet_image()` → the full 8-row sheet as an `Image` (the parts hold all 8 rows).
  - `bake()` / `bake_image()` → one idle, south-facing frame (portraits, the creator).
- **Sheet layout:** `CharacterSheet` (`scripts/characters/character_sheet.gd`) holds the frame size, columns, direction order and animation speeds. Art rules and the sprite generator: `Documentation/CharacterArt.md`.
- **Test scene:** `scenes/tests/character_creator_test.tscn`: cycle through options and see the result. Not the final creator UI.
- **Colour pickers follow the part:** if the chosen part has `uses_palette = false` (e.g. no trousers), its colour picker is disabled. The chosen colour is kept, so it comes back when the player picks a part that uses colour again. The real creator screen must follow the same rule.
- Art rules for parts and how to change them: `Documentation/CharacterArt.md`. `character_options.tres` is generated by `tools/sprite_gen/build_options.py`; don't hand-edit it.

**TBD:**
- The real player-facing character creator screen.
- Where the player's `CharacterAppearance` is stored at runtime and in save files.
- More animations (attack, talk…): add columns to the sheet layout for every part (jump, hit, crouch, climb and die are in; CharacterArt.md → "Actions").

## IDs and references

- **TBD:** Do entities get a stable string `id` (e.g. `"npc_blacksmith"`) in their data, or are they referenced by resource path? Quests need to point at NPCs and items, so pick one approach.

## Networking

**Decided (owner, 2026-12-12):** host/client multiplayer; one player hosts, others join by address, a password is optional; Steam and a public server list come later. Built with Godot's high-level multiplayer (`SceneMultiplayer`, ENet). Everything is in Multiplayer.md; the shape in short:

- `NetworkSession` (a node in the level, not an autoload) owns the connection and the join check (version and password).
- How players reach each other is a `NetworkTransport` subclass (`EnetTransport` now, `SteamTransport` later); where games are listed is a `ServerList` subclass (`LanServerList` now, a master server or Steam lobbies later). The rest of the game never talks to ENet or Steam directly.
- **The rule (owner, 2026-12-12, standing direction):** game logic and the state behind it live on the server (the host); clients send what they want to do and the host checks it, decides and tells everyone. Things that must feel smooth (movement) are predicted on the client and confirmed or corrected by the host. Any new networked system follows this; Multiplayer.md → "The rule" lists where each thing stands, and Netcode.md is the plan for movement and combat.
- **Movement is netfox rollback (owner, 2026-12-12: "lets use netfox").** The netfox addon (`addons/netfox`, `netfox.internals`, `netfox.extras`, v1.49.12, MIT) is enabled and adds its autoloads (`NetworkTime`, `NetworkRollback`, `NetworkEvents` and the rest). In a game `PlayerReplicator` gives every player's character netfox nodes: clients send inputs, the host steps everyone on a fixed 30 Hz tick and sends the state, each player's own game predicts and replays. Netcode.md is the design, Multiplayer.md the details. `GridCharacter.step()` is the one movement step, used every frame offline and on netfox's ticks online.
- `PlayerReplicator` also sends this player's pose (action, weapons out) and look. Other players are puppet scenes (`remote_player.tscn`).
- `SkyReplicator` shares the host's time of day and weather; `WorldReplicator` its doors and gates, items on the ground and NPCs. Shared entities have an "is_remote" switch (`InteractableComponent`, `Npc`, `HeldUmbrella`, `WeatherCycle`): on a client they stop deciding for themselves and ask the host instead.
- Anything from the network is checked before use (Multiplayer.md → "Rules for network code").

## Autoloads (singletons)

**TBD.** Likely candidates to discuss: game state / save system, quest tracker, inventory, event bus, scene transitions.

None so far. `NetworkSession` is a node in the Gym, not an autoload (Claude's working choice, 2026-12-12, so `project.godot` doesn't change); it should become one when there are several levels, so a networked game survives a scene change. `LocalizationDB` and `GameSettings` are static classes that load themselves on first use instead (Claude's working choice, 2026-12-11, to avoid changing `project.godot`); the pause menu is a scene the level instances (the Gym has it as its last child, so it sees keys first). Either could become an autoload if that's decided.

| Name | Script | Purpose |
|---|---|---|
| | | |

## Grid movement and the world

- Movement (`GridCharacter`: free movement in any direction, 8-direction sprites, walk/run, the movement test scene): `Documentation/CharacterController.md`.
- The grid is kept even though movement is free: it's used for spawning, pathfinding and AoE abilities.
- The tile grid, its conventions and the open world questions: `Documentation/World.md`.

## Combat: tactical grid, real-time

**TBD.** Open questions:
- Grid representation for real levels (TileMapLayer? custom grid class?). Tile size is 32 px in the movement test.
- Movement is free outside the grid; is combat movement free too, or does it snap to cells?
- How AoE abilities pick cells (shapes, size, whether a character counts as in a cell by its centre or its whole box).
- How actions/abilities are defined (probably their own Resource class)
- Turn order vs. cooldowns vs. action timers

## Decision log

Moved to `DecisionLog.md` (read it only when you need the history behind a choice; add new decisions there).

