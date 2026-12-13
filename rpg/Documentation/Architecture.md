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
    ui/              screens and popups: inventory_screen.tscn, pause_menu.tscn, settings_panel.tscn, multiplayer_panel.tscn
    characters/      character scenes that aren't NPCs: remote_player.tscn (another player's character in a networked game, Multiplayer.md)
  data/
    characters/      character_options.tres, default_appearance.tres
    npcs/            one .tres per NPC (NpcData)
    items/           one .tres per item (ItemData)
    localization/    the localization tables (CSV: key, en, fr…), see Localization.md
    quests/          one .tres per quest (QuestData)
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
      combat/        CombatComponent (engaged or not; Combat.md)
      movement/      DodgeComponent (the dodge roll; CharacterController.md)
      network/       PlayerNetInput, RollbackMovementComponent (netfox movement), RemoteCharacterComponent (another player's actions and weapons)
    network/         networked play (Multiplayer.md): NetworkSession, NetworkTransport + EnetTransport, PlayerReplicator,
                     ServerList + LanServerList, LanBeacon, ServerInfo
    npcs/            NPC entities' scripts (Npc)
    items/           item entities' scripts (ItemPickup)
    ui/              screen scripts (ItemScreen base, InventoryScreen, CharacterScreen, ItemSlot, ItemTooltip, ItemTooltipGroup, EyeToggle, HelpLabel, PauseMenu, SettingsPanel, MultiplayerPanel) and UiStyle (shared UI colours and labels)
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

| Component | Script | What it does |
|---|---|---|
| `CharacterComponent` | `scripts/components/character_component.gd` | Base class, not used on its own: a component that acts on a `GridCharacter` (`character` export). Warns and stops processing when no character is set. `ElevationView` and `InteractorComponent` extend it; movement and AI components should too |
| `ElevationView` | `scripts/characters/elevation_view.gd` | Draws a `GridCharacter` at its height (raise, size, hop); signal `landed` when a hop touches down |
| `GroundShadow` | `scripts/characters/ground_shadow.gd` | A soft shadow under a character's feet, on the ground it's drawn on. Optional `elevation_view` export (Inspector-set, like `character`) |
| `HeldUmbrella` | `scripts/characters/held_umbrella.gd` | An umbrella the character pulls out when the `weather` (a `WeatherCycle`) turns rainy, holds, and puts away when it clears, each after a random delay. Two sprites added to the character's sprite (behind and over it); canopy recoloured with `palette`. On NPCs; the level hands it the weather (`Npc.set_weather()`). See CharacterArt.md → "Held umbrella" |
| `MovementSounds` | `scripts/characters/movement_sounds.gd` | Footsteps on the ground under the feet (grass, dirt, stone, wood; the level sets `surface_at`), the dodge roll's whoosh, jumping off a ledge and landing. Shares `FootfallTracker` with `DustPuffs`. Audio.md |
| `QuestSoundsComponent` | `scripts/components/quests/quest_sounds_component.gd` | On the player: a phrase when a quest is taken, a jingle when one is handed in (its `quest_log`'s signals). Audio.md |
| `DustPuffs` | `scripts/characters/dust_puffs.gd` | Dust kicked up where a running foot lands and when landing a hop; a pool of sprites next to the character. Optional `elevation_view` export |
| `InteractableComponent` | `scripts/components/interaction/interactable_component.gd` | Makes its entity usable: has a `prompt` (lifted by `prompt_lift` for tall things like NPCs), a ground `area`, a `level`, `is_enabled`, and emits `interacted(actor)`. Joins the `interactables` group. Doesn't know what using it does |
| `InteractorComponent` | `scripts/components/interaction/interactor_component.gd` | On a character: each frame picks the closest enabled interactable within `reach` (20 px) of its feet, on the same level, as `focus` (`focus_changed`). `interact()` uses it. Input stays outside: the Gym's F key calls it |
| `OpenableComponent` | `scripts/components/interaction/openable_component.gd` | Open/closed state; animates `open_amount` 0→1 over `open_duration`. Signals: `opening_started`, `opened`, `closing_started`, `closed`, `open_amount_changed`. Draws and blocks nothing itself. Base for later variants (slide, fade, scene change) |
| `InventoryComponent` | `scripts/components/inventory/inventory_component.gd` | On a character: a bag of `base_slot_count` (20) slots plus the slots of the container in its container slot (`CONTAINER_SLOT_COUNT`, 1), each one `ItemData` or empty. `add`, `remove`, `swap`, `find(item)` (by id), `get_item`/`set_item`, `get_slot_count`, container methods (Items.md → "Containers"); signals `changed(index)`, `layout_changed`, `currency_changed`. No stacking yet |
| `EquipmentComponent` | `scripts/components/inventory/equipment_component.gd` | On a character: what's worn, one item per `Slot` (main hand, off hand, head, chest, legs, feet, hands, 2 accessories). `equip` checks the item's `equip_type`; signal `changed(slot)`. `get_replaced_by(item)` (what equipping would swap out) and `get_bonus(stat)` (worn items' total) are shared by the stats, the tooltips and the inventory screen. Doesn't change the sprite yet |
| `StatsComponent` | `scripts/components/stats/stats_component.gd` | On a character: `base` substats plus the bonuses of what its `equipment` wears (`get_total(stat)`, `get_total_substat(substat)`), and which attributes' substats are unlocked (`is_unlocked(stat)`, at 100 base); signals `changed`, `unlocked(stat)`. Stat lists: `Stats.Stat`, `Stats.Substat` (`scripts/characters/stats.gd`). See Stats.md |
| `CollectibleComponent` | `scripts/components/inventory/collectible_component.gd` | On an item pickup: `collect(actor)` puts its `item` in the actor's `InventoryComponent`; signals `collected` / `collect_failed` (bag full) |
| `DialogueComponent` | `scripts/components/dialogue/dialogue_component.gd` | Steps through a conversation page by page: `start(lines, choices = [])`, `advance()`, `stop()`, `choose(index)`. Signals `started`, `page_shown(line_key, has_more)`, `choices_offered(choice_keys)` (after the last page when it ends in a choice; `advance()` waits), `chosen(index)`, `finished`. Draws nothing |
| `SpeechBubbleComponent` | `scripts/components/dialogue/speech_bubble_component.gd` | On a character: `show_page(line_key, more)` shows a page in a chat bubble over its head (round corners, a curved tail pointing at the speaker; rich text, `RichText` tags), with a hint at the bottom: "F  Next page..." (bobbing, pulsing) or "F  End"; `show_choices(keys)` swaps the hint for buttons clicked with the mouse (`choice_pressed(index)`); `close()`. Drawn at screen size on its own CanvasLayer (sharp text), follows the sprite, hidden while paused, re-localized on language change; text wraps at 260 px. Sized the moment a page is shown (the label is laid out at its final width first), so it never flashes at the wrong size |
| `QuestLogComponent` | `scripts/components/quests/quest_log_component.gd` | On the player: the quests taken and completed. `add(quest)`, `has(quest)`, `is_completed(quest)`, `can_turn_in(quest, inventory)`, `turn_in(quest, inventory)` (takes the required item from the bag or a container's slots, pays `reward_currency`), `get_quests()`, `find_on(entity)`; signals `added(quest)`, `completed(quest)` |
| `RemoteCharacterComponent` | `scripts/components/network/remote_character_component.gd` | On another player's character (`scenes/characters/remote_player.tscn`) in a networked game: `apply(pose)` shows the action they play and takes the weapons out (`look`, an `EquipmentLook`). `capture(character, look)` makes a pose, `is_pose()` checks one, since it comes from the network. Movement is netfox's (below). Multiplayer.md |
| `DodgeComponent` | `scripts/components/movement/dodge_component.gd` | On a character (`GridCharacter.dodge`): the dodge roll. `request()`, `is_rolling()`, `is_invulnerable()` (hits miss), stepped from `GridCharacter.step()`. CharacterController.md |
| `PlayerNetInput` | `scripts/components/network/player_net_input.gd` | Added in a networked game: a player's netfox input (steering, running, dodge), owned by that player. Multiplayer.md |
| `RollbackMovementComponent` | `scripts/components/network/rollback_movement_component.gd` | Added in a networked game: steps the character on netfox's ticks from its `PlayerNetInput`. Multiplayer.md |

`LockComponent` isn't built yet; a lock would set `InteractableComponent.is_enabled` or stop `Openable` from opening.

NPC scene as built (`scenes/npcs/npc.tscn`, the base; `old_man.tscn` and `quest_giver.tscn` inherit it and set `data`):

```
Npc (Node2D, npc.gd)                    # root (Npc, a GridCharacter): wires the components together
  Sprite (AnimatedSprite2D)             # baked from data.appearance
  Elevation (ElevationView)
  Shadow (GroundShadow)
  Interactable (InteractableComponent)  # F next to it -> interacted ("F  Talk")
  Dialogue (DialogueComponent)          # which page of data.lines is shown, and the quest offer's choice
  SpeechBubble (SpeechBubbleComponent)  # draws the page, its hint, and the Accept / Deny buttons
  Umbrella (HeldUmbrella)               # out in the rain, in data.umbrella_color; the level calls Npc.set_weather()
  # Movement (PatrolMovement)           # later: swap for WanderMovement or IdleMovement
```

The root connects `Interactable.interacted` to: start a conversation (turn toward whoever talked, empty the prompt so "F  Talk" doesn't cover the bubble, `Dialogue.start()`), or `Dialogue.advance()` if one is going on. `Dialogue.page_shown` → `SpeechBubble.show_page`, `choices_offered` → `show_choices`, `SpeechBubble.choice_pressed` → `Dialogue.choose`. With a quest the lines end in Accept / Deny; Accept adds it to the listener's `QuestLogComponent`, then the NPC says `accept_lines` or `deny_lines`; once taken it says `quest_taken_lines`; talking to it with the quest's item hands the quest in (`QuestLogComponent.turn_in()`) and it says `turn_in_lines`, then `quest_done_lines` from then on. Walking further than `leave_distance` (40 px) from it ends the conversation. Its interact area is its footprint plus `talk_area_margin`, set in `place_at()`. It stands still; the world makes it solid (the Gym: `GymMap.add_standing_character()`).

Door scene as built (`scenes/world/door.tscn`; `gate.tscn` is the same with a `Gate` root and a `GateView`):

```
Door (Node2D, door.gd)          # root: wires the components together, nothing else
  View (DoorView)               # draws the door open by open_amount (PassageView base)
  Interactable (InteractableComponent)  # F next to it -> interacted
  Openable (OpenableComponent)  # open/closed state and animation
  # Lock (LockComponent)        # later: locked until the player has the key item
```

The root connects `Interactable.interacted` to `Openable.toggle()`, `Openable.open_amount_changed` to the view, and switches the prompt between `open_prompt` and `close_prompt`. It also owns the panel's swing: the panel turns on a hinge (`hinge_inset` in from the side of the opening) up to `open_angle_degrees` (80°). A door swings outward (`outward_swing`, given by the world in `place()`), on the outer edge of its cell. The panel is solid while at rest, fully open or fully shut (`get_solids()`, a row of small boxes along it), and has no collision while it swings. When it comes to rest (`Openable.opened` / `closed`) on someone, `get_rest_push(actor)` says how far to move them out to one side, at right angles to the panel; the world tries the side their feet are on first, then the other. The world applies all of this (`GridCharacter.get_solids`, `GridCharacter.nudge`); `GymMap` also blocks a door's cell from `closing_started` until `opened`. The panel is drawn on its own child of the view, which sorts by the panel's front end (Door and view are y-sorted, so it sorts among the world).

`Gate` (`scripts/world/gate.gd`) extends `Door`: it swings away from whoever opens it (`_choose_swing()`), its panel stands on the fence line through the middle of the cell, and its two posts are always solid (`_get_fixed_solids()`). The Door works out its panel and solids once each time the panel moves and keeps them, since characters ask for them every frame.

## Shared code (reuse)

**Decided (2026-12-10, owner):** make as much code reusable as possible, with no duplicated code between classes or within one. The rules are in CodeStyle.md → "Reuse" and "Performance and scalability". Where shared code lives:

| Kind | Where | Examples |
|---|---|---|
| Base classes (variants of one kind of thing) | Next to the variants | `CharacterComponent`, `PassageView`, `Door` (base of `Gate`), `GymMechanic`, `OpenableComponent` (base for later slide/fade variants) |
| Static helper classes (small functions used by unrelated scripts) | `scripts/utils/` | `ShapeUtils` (rect corners, line boxes, point-to-rect distance, keeping a box inside the screen for tooltips, pop-outs and draggable windows), `NodeUtils` (find a child component by type, free children, parent-to-global transform), `MoveInput` (movement keys and stick, Shift to run) |
| Static services (state kept in static variables, no autoload) | `scripts/utils/` (or with their topic) | `LocalizationDB` (player-facing text, Localization.md), `GameSettings` (`user://settings.cfg`), `Sounds` (`scripts/audio/`: plays sounds by id from a pool of players it adds under the tree's root, Audio.md) |
| Topic helpers | With their topic | `UiStyle` (`scripts/ui/`): UI colours, labels, gain/loss colours. `CharacterSheet` (`scripts/characters/`): sheet layout and animation names |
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
  - `bake_sheet_image()` → the full 8-row sheet as an `Image` (west-facing rows mirrored).
  - `bake()` / `bake_image()` → one idle, south-facing frame (portraits, the creator).
- **Sheet layout:** `CharacterSheet` (`scripts/characters/character_sheet.gd`) holds the frame size, columns, direction order, mirroring and animation speeds. Art rules and the sprite generator: `Documentation/CharacterArt.md`.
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

| Date | Decision | Why |
|---|---|---|
| 2026-12-09 | GDScript, tactical grid with real-time movement/action | Project kickoff |
| 2026-12-09 | Game is 2.5D: 2D at heart, 3D elements / 3D space where applicable | Owner's choice |
| 2026-12-09 | NPCs/items: one scene each + all data in `.tres`; quests: `.tres` only | Keep data editable in the Inspector, separate from scene logic |
| 2026-12-09 | Folder layout by type (`scenes/`, `data/`, `scripts/`) | Owner's choice |
| 2026-12-09 | Art goes in `assets/sprites/…`; characters in `assets/sprites/characters/` | Owner's choice |
| 2026-12-09 | Character art style locked: 32×32 chunky chibi, navy outline, 2-tone (see ArtStyle.md, CharacterArt.md) | Owner's choice |
| 2026-12-09 | Player customization: one body + layered parts (hair, eyes, skin, top/bottoms/footwear), palette swap via grey keys, baked to one texture | Owner's choice; baking keeps it independent of the 2D/3D decision |
| 2026-12-09 | Customization is for the player only | Owner's choice |
| 2026-12-09 | 8 facing directions: 5 drawn (S, SE, E, NE, N), 3 mirrored | Owner's choice: about 40% less art per part |
| 2026-12-09 | Animations: idle 1 frame, walk 4, run 6; every part is an 11×5 sheet | Owner's choice |
| 2026-12-11 | Character art enhanced: rounder head, cowlick and fringe tips, idle 4 frames (breathing), walk 8 frames with head follow-through, run 6; every part is an 18×5 sheet. Ground shadow and run dust as two components (`GroundShadow`, `DustPuffs`). Torso 2 px narrower and 1 row shorter; the first short hair kept as the "classic" option. Then: run 8 frames (contact, recoil, pass, high) and new actions jump, hit, crouch, climb, die (44×5 sheets), played by `GridCharacter.play_action()`; 32×32 kept | Owner asked to enhance the art and animation, keeping the existing system (reference: Sunnyside devlog on 4/6/8-way movement) |
| 2026-12-09 | Movement test: 2D grid, 32 px tiles, tile-to-tile in 8 directions, hold Shift to run | Owner's choice; the 2.5D approach itself is still open |
| 2026-12-09 | New top-level `tools/` folder; `tools/sprite_gen/` holds the character sprite generator | Owner's choice: keep the generator with the project so parts can be rebuilt |
| 2026-12-09 | Docs split: ArtStyle.md (overall style and palette), CharacterArt.md, CharacterController.md, World.md | Owner's choice |
| 2026-12-13 | Sound: placeholder sounds synthesised by a Python generator (`tools/sound_gen/`, no MIDI), named so each can be replaced; played by id through the static `Sounds` service (no autoload) and `AmbiencePlayer`; buses SFX, UI, Ambience, Outdoors (`default_bus_layout.tres`); sounds never sent over the network, each game plays them from what it already knows | Owner agreed to the approach (2026-12-13); details in Audio.md |
| 2026-12-10 | 2.5D approach: 2D sprite characters in a 2.5D world, built with 2D nodes to start; layers for depth, 3D elements (e.g. particles) later | Owner's choice |
| 2026-12-10 | Player moves freely in any direction (analog), sprite faces the nearest of 8 directions. The grid stays for spawning, pathfinding and AoE | Owner's choice |
| 2026-12-10 | A Gym test scene (`scenes/tests/gym.tscn`) is the sandbox; mechanics are added to it one at a time as `GymMechanic` nodes | Owner asked for a proper Gym to add mechanics to over time |
| 2026-12-10 | Blocked grid cells act as solid walls; characters slide along them. Walk 128 px/s, run 200 px/s (same speeds as before) | Claude's working assumption, stated to the owner; change if wanted |
| 2026-12-10 | Height levels: cells have a height; walls are walkable raised blocks; ramps lead up; ledges are one-way drops; taller blocks are drawn as stacked wall segments; camera lifts and the character grows slightly per level | Owner's request, built in the Gym. Rules and draw layers: World.md → "Height levels" |
| 2026-12-10 | Characters stand on their feet: collision footprint, `cell` and `elevation` use the feet (14 px below the sprite centre), not the centre | Owner's feedback from testing height levels |
| 2026-12-10 | Height draw order: everything y-sorted by feet; a block's top sorts at its back edge, its face at its front edge (replaces an earlier per-level z_index scheme, which drew tall walls over characters in front of them) | Owner's feedback: walls in front cut off the player's head |
| 2026-12-10 | Gym see-through circle: walls in front of the player fade in a small soft circle (shader on wall shapes) | Owner's request, so the player never loses sight of their character |
| 2026-12-10 | Interaction: `InteractableComponent` (on the thing), `InteractorComponent` (on the character that uses it), `OpenableComponent` (doors, gates). Doors and gates are one `Door` scene each, built from these; the world blocks a closed passage's cell | Owner asked for F-to-interact doors and gates; built in the Gym |
| 2026-12-10 | Buildings in the Gym: walking inside hides the roof and darkens everything outside the building (tint, not lights) | Owner's request. How real levels mark buildings and interiors is still open (World.md) |
| 2026-12-10 | Inventory and items, first version: `ItemData` resources; `InventoryComponent` (20 slots, placeholder count), `EquipmentComponent` (9 slots), `CollectibleComponent`; one `ItemPickup` scene for items on the ground; inventory screen on I (equipment around the character, bag, placeholder name and stats). Details in Items.md | Owner asked for an inventory and item system; the open choices are listed in Items.md |
| 2026-12-10 | Items carry stat bonuses as data (`stat_bonuses`); a `StatsComponent` adds worn items' bonuses to the base stats. Stats are Physical and Mental (placeholders). Items that can't be worn have a category: Consumable, Quest Item, Junk or Material. (The one-line item text from this step was replaced the same day by item tooltips, next line) | Owner's request |
| 2026-12-10 | Item tooltips: a multi-line card (name, kind, stats, flavor text) drawn at screen size, with the worn item's card beside it and the stat changes when it would replace it. Same card over items on the ground and in the inventory. Character sheet laid out with weapons under the character and stats in titled sections. Layout inspired by references the owner shared; the look stays the game's own | Owner's request |
| 2026-12-10 | Reuse and performance rules: shared code goes in base classes, interfaces or static helpers (`scripts/utils/`), repeated code within a class becomes a function, and code should scale (cache, look up nearby only, don't rebuild what can be updated). All code so far reviewed and refactored to match; `GymMap` split into `GymLayout` (rules), `GymBlockBuilder` (walls) and `GymMap` (nodes) | Owner's request. Rules: CodeStyle.md §9–10 |
| 2026-12-10 | Hidden substats: Physical = Strength + Constitution + Dexterity, Mental = Intelligence + Will + Faith. Items and characters store substats; the attributes are sums. Substats show (character panel and item tooltips) once that attribute's base reaches 100: base only, per attribute, permanent. Level-up points (3 a level) go into Physical or Mental and split evenly; once unlocked, into any substat. Details in Stats.md | Owner's design; unlock rules chosen by the owner |
| 2026-12-10 | Grades F, D, C, B, A, S, SS (by level: 1, 10, 30, 60, 90, 120, 150) and SSS (quests and feats only), in `Grade`. One rarity scale for items and classes, Common to Mythic (white, green, blue, purple, gold, red), in `Rarity`; items have a `rarity` that colours their name. Details in Stats.md, Items.md | Owner's design |
| 2026-12-11 | Containers (superseded the same day: one slot, see below): four container slots on the bag; a container (`Category.CONTAINER`, `bag_slots`) in one adds bag slots. Shown sticking out of the inventory's right side. Details in Items.md | Owner's request |
| 2026-12-11 | Base resolution 1920×1080 (from 1152×648), stretch `canvas_items` / `expand`, `SafeArea` for edge-anchored HUD, Gym camera 5× | Owner's request |
| 2026-12-11 | Character screen (C) split from the inventory (I). Inventory: bag, search (greys out non-matches), Sort (smart grouping), one container slot whose slots pop out in a box to the right, currency placeholder. Character screen: name, level line, equipment around the character, scrolling stats list (General, Attributes with substat lines once unlocked, Offense, Defense). The substat pop-out is gone. `damage` on weapons, `armor` on armor pieces. Shared base `ItemScreen`, so items drag between the two. Standing rule: windows never resize; new information goes in boxes outside or in room already inside (CLAUDE.md, Items.md) | Owner's request, modelled on a WoW character screen in the game's own look |
| 2026-12-11 | Base resolution back to 1280×720, with 1920×1080 as the same layout scaled up (replaces the 1920×1080 base). UI resized to fit 1280×720 (slots 48, portrait 128); Gym camera 4×. Inventory and character windows can be dragged around the screen | Owner: keep quality while testing at 1280×720; the pop-ups were too small at 1920×1080 |
| 2026-12-11 | World art, first pass: grass, dark grass (flowers, strands), dirt paths as a TileSet with terrains (47-tile edges), stone stairs on ramps, grassy cliffs on outdoor blocks, leafy and pine trees (`TreeProp`, walk behind the crown, solid trunk). The Gym's outdoor floor is now a `TileMapLayer` filled by `TerrainPainter`. Art in `assets/sprites/tiles/` and `assets/sprites/world/`, generated by `tools/sprite_gen/build_tiles.py`. Working choices to confirm in WorldArt.md | Owner asked for grass, paths, stairs, darker grass, grass variants and trees "to add depth" |
| 2026-12-10 | Component-based architecture: behaviour is split into child-node components (movement, enemy AI, collectible, lock/open…) that can be swapped per entity. Node composition, not strict ECS | Owner's choice: isolate behaviours and systems, reuse them across NPCs, enemies, items and doors |
| 2026-12-12 | First NPC: the Gym's old man (`scenes/npcs/old_man.tscn` + `data/npcs/old_man.tres`). Walk up and press F to talk; a speech bubble over his head shows one line for 4 s. Built from components: `Npc` root (extends `GridCharacter`), `InteractableComponent`, new `SpeechBubbleComponent`; `NpcData` first fields (id, name_key, appearance, line_key). His look uses the player's layered parts (silver classic hair, closed eyes, brown tunic, grey trousers, slippers), so no new art. Standing NPCs are solid in the Gym | Owner asked for an old man to talk to with F. Working choices to confirm: NPCs reuse the player's parts; one line per NPC until dialogue is designed; the bubble times out after 4 s and he can't be talked to again until it does |
| 2026-12-12 | Dialogue: NPCs talk in pages (`DialogueComponent`); the bubble shows "F  Next page..." (animated) while there's more and "F  End" on the last page, and F on it closes the bubble (replaces the 4 s timeout). Lines are rich text with colour tags (`RichText`: `[quest]`, `[item]`, `[place]`). NPCs can offer a quest after their lines: Accept / Deny buttons clicked with the mouse; accepted quests go in the player's `QuestLogComponent`. `QuestData` first fields. NPC scenes inherit a base `npc.tscn`. Gym: the old man has four pages; a second NPC (`quest_giver`, placeholder) offers a test quest, "The Lost Book" | Owner asked for multi-page dialogue, rich-text colours and quest offers. Working choices to confirm: walking away ends a conversation; only the mouse picks a choice (F waits); the quest log is a component on the player, not an autoload; the tag names and colours; the quest giver and quest are placeholders (TODO: real names and lore) |
| 2026-12-12 | Quests can be handed in: talking to the quest giver with the quest's item in the bag (or a container's slots) takes the item and pays `reward_currency` into `InventoryComponent.currency` (1 gold for the test quest). A bridge (`H` in the Gym layout, art `prop_bridge.png`) crosses the Gym's river; the quest's book lies on the far side | Owner's request. Working choices to confirm: hand-in happens as soon as you talk to her (no extra button); the item is matched by id |
| 2026-12-12 | Equipment shows on the character (standing rule): worn items are extra layers baked into the character's frames (`ItemData.worn_texture`, `EquipmentLook`); helm, torso and legs can be hidden with eye toggles on the character screen; weapons and shields only show while engaged in combat, taken out with an animation (`draw_texture`). New `CombatComponent` (engage near a target, disengage further away) and a training dummy north in the Gym. Combat.md, CharacterArt.md → "Equipment on the character" | Owner's request. Working choices to confirm: gear in fixed item colours, not recolourable; engage at 48 px, disengage at 80 px |
| 2026-12-12 | First input action, `toggle_help` (` key, physical keycode, so it's the key left of 1 on any layout), added to `project.godot`. `HelpLabel` (`scripts/ui/help_label.gd`) hides or shows the test scenes' help text with it (Gym, grid movement test) | Owner asked to toggle the help text with the tilde key, as an input action. Working choice: the status line stays visible; the help starts shown each run (not remembered) |
| 2026-12-12 | Networked multiplayer, first version: host or join from the pause menu (Esc → Multiplayer) by address, port and optional password; games on the local network are listed (UDP broadcast). Other players' characters show in the Gym with their movement, facing, animation, actions, gear and weapons out. Godot high-level multiplayer over ENet; `NetworkTransport` and `ServerList` base classes are where Steam and a public server list plug in later. New folders `scripts/network/`, `scripts/components/network/`, `scenes/characters/`. Multiplayer.md | Owner asked for host/client multiplayer with friends, passwords and later Steam, starting with two windows that connect over the internet. Working choices to confirm: the menu lives in the pause menu; the game doesn't pause in a networked game; players walk through each other; the world (doors, items, NPCs, time, weather) isn't shared yet; port 24565 and 8 players are placeholders |
| 2026-12-12 | The host runs the shared world: time of day and weather (`SkyReplicator`), doors and gates, items on the ground and NPCs' facing and umbrellas (`WorldReplicator`). Clients ask the host to use a door, pick up an item or change the sky; the host checks (is it there, is their character within 48 px) and tells everyone. The first to ask gets an item; bags stay per player; conversations stay on each player's screen. Other players are now predicted: they walk with the normal movement code between updates and are eased onto each reported position (within 1 to 2 px in testing). A client's pose goes through the host, which refuses moves faster than 1.25 × run speed and puts the player back. Protocol version 2. Multiplayer.md | Owner: "I want the weather, doors, npcs, and items to be server authoritative", and the standing rule (logic on the server, smooth things predicted and confirmed; remote players should walk at the same speed and logic, not ease toward positions). Working choices to confirm: entities are named by node path from the map; any player may change the time and weather (debug keys); the host checks speed but not walls; looks still pass through the server relay; NPC conversations aren't shared; input-based movement on a fixed tick (Netcode.md) is the next step |
| 2026-12-12 | Player movement moved onto netfox (rollback netcode): clients send inputs, the host moves everyone on 30 Hz ticks and sends the state, each player's own game predicts its character and replays from the host's state (Netcode.md, Multiplayer.md). Replaces the pose-and-check. `GridCharacter` split into `step()` (state only) and drawing; new `DodgeComponent`: Space rolls 80 px in 0.3 s, hits miss for the first 0.2 s, 0.4 s cooldown, crouch frames as placeholder art. The Gym's jump preview moved from Space to U. Protocol version 3 | Owner: "lets use netfox then, please set it up. In order to test, add a dodge roll on space bar." Working choices to confirm: roll distance and timing; Space / pad B; jump preview on U; a player who joins starts at the player start |
| 2026-12-12 | Roll animation: 6 new columns (44–49, 20 fps, once) at the end of every part and worn gear sheet (now 50 columns, 1600×160), drawn by `build_parts.py` (a tucked ball tumbling a full turn). Held weapon sheets grew to 53 columns, their taking-out columns moved from 44–46 to 50–52. `CharacterSheet.COLUMNS` 50, new `CharacterSheet.ROLL`; the dodge plays it instead of the crouch frames. Every older frame is unchanged. CharacterArt.md, ArtAssets.md | Owner: "yes add a roll to character sheets" |
