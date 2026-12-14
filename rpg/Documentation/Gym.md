# Gym

The Gym is the sandbox room for trying out mechanics. It grows over time: each new mechanic is added as its own small piece, so it can be tested on its own and switched off without touching the rest.

- **Scene:** `scenes/tests/gym.tscn`
- **Scripts:** `scripts/tests/gym/` (mechanics in `scripts/tests/gym/mechanics/`)
- It replaces `scenes/tests/grid_movement_test.tscn`, which can be deleted once the Gym is confirmed working.

## What's in it

| Part | Script | What it does |
|---|---|---|
| Gym (root) | `gym.gd` | Reads movement input, follows the player with the camera, shows the status line and help panel, and sets up every mechanic |
| Map | `gym_map.gd` (`GymMap`) | The room: a grid read from a text layout, with ground (grass, dirt paths, dark grass, water) and trees (World.md → "Ground and trees"), height levels: raised blocks, stacked walls, ramps and one-way ledges (World.md → "Height levels"), plus buildings, fences, doors and gates (World.md → "Buildings, doors and fences"). Everything is y-sorted by the feet. Split in three: `gym_layout.gd` (`GymLayout`) reads the layout and holds the rules (heights, ramps, ledges, buildings, `can_enter`), with no nodes; `gym_block_builder.gd` (`GymBlockBuilder`) builds the wall tops, faces, ramps and lintels; `GymMap` builds the rest (the ground layer, floors, fences, doors, gates, trees, roofs) and is what the player and mechanics talk to. Roofs (`gym_roof.gd`) and fence cells (`gym_fence.gd`, which also gives its own solids) are small drawing nodes it creates. |
| Trees | `scenes/world/tree.tscn` (`TreeProp`) | Placed by the map on `T` and `Y` cells (Map → Tree Scene). Solid trunk, walk behind the crown (WorldArt.md → "Trees") |
| Doors and gates | `scenes/world/door.tscn`, `gate.tscn` | Placed by the map on `D` and `G` cells (Map → Door Scene / Gate Scene). Built from components (Architecture.md → "Components") |
| Player | `scripts/characters/grid_character.gd` | Free movement (CharacterController.md). In a networked game it's renamed `Player<id>` and gets netfox nodes (Multiplayer.md) |
| Player/Dodge | `scripts/components/movement/dodge_component.gd` (`DodgeComponent`) | Component: the dodge roll (Space) |
| Player/Elevation | `scripts/characters/elevation_view.gd` (`ElevationView`) | Component: draws the player at its height (raise, size, hop) |
| Player/Shadow, Player/Dust | `scripts/characters/ground_shadow.gd`, `dust_puffs.gd` (`GroundShadow`, `DustPuffs`) | Components: the shadow under the player and the dust when running or landing a hop (CharacterController.md → "Shadow and dust") |
| Player/Combat | `scripts/components/combat/combat_component.gd` (`CombatComponent`) | Component: engages when the player walks up to a target (the training dummy), disengages when they back away (Combat.md) |
| Player/AutoAttack | `scripts/components/combat/auto_attack_component.gd` (`AutoAttackComponent`) | Component: locks onto a right-clicked target and auto attacks it with the main-hand weapon (Combat.md) |
| Player/Look | `scripts/characters/equipment_look.gd` (`EquipmentLook`) | Component: draws what the player wears on them, and takes the weapon and shield out while engaged (CharacterArt.md → "Equipment on the character") |
| Player/QuestLog | `scripts/components/quests/quest_log_component.gd` (`QuestLogComponent`) | Component: the quests the player has taken (no quest screen yet) |
| Player/Interactor | `scripts/components/interaction/interactor_component.gd` (`InteractorComponent`) | Component: finds the door, gate, item or other interactable in reach |
| Player/Skills, Player/Hotbar | `scripts/components/progression/skills_component.gd`, `scripts/components/combat/hotbar_component.gd` | Components: the player's learned skills (starts with Kick) and which skill sits in each hotbar slot (Skills.md) |
| Player/Inventory, Player/Equipment, Player/Stats | `scripts/components/inventory/`, `scripts/components/stats/` | Components: the player's bag (20 slots), what they're wearing, and their stats with equipment bonuses (Items.md) |
| Pickup_* (under Map) | `scenes/items/item_pickup.tscn` | Fourteen test items lying in a row south of the training yard (row 9, cells 6–19): one for each equipment slot type, two accessories, an apple (consumable), a book (quest item, now across the river for the test quest), a rusty dagger (a second weapon, to try comparisons) and two leather pouches (containers, +5 bag slots each; there's one container slot, so the second is for trying a swap). Walk up to one to see its tooltip; F picks it up. A second row, north of the first (row 7, cells 6–22), holds 17 of the 2026-12-12 items (Items.md → "Item set"): wizard hat, warrior helmet, archer cloak, wizard robe, platebody, chainmail, robe skirt, platelegs, greatsword, longsword, bow, staff, spear, mace, shield, spellbook and off-hand dagger, to try every slot, two-handed weapons greying out the off hand, and the off-hand weapons. The bag holds 20 (25 with a pouch) and items can't be dropped yet, so not everything can be carried at once |
| OldMan, QuestGiver (under Map) | `scenes/npcs/old_man.tscn`, `quest_giver.tscn` (`Npc`, data in `data/npcs/`) | Test NPCs. The old man stands at cell (20, 14), four cells left of the player's start: F talks, he turns to you, and his four pages show one by one in a bubble over his head ("F  Next page...", then "F  End"; F on the last page closes it). The quest giver (a placeholder, TODO name) stands at (18, 12): her second page uses rich-text colours and ends with Accept / Deny buttons (click them); accepting adds the test quest `data/quests/lost_book.tres` to Player/QuestLog. The quest's book lies across the river: cross the bridge at the end of the dirt path, pick it up (F), and talk to her again with it in your bag or pouch to hand the quest in for 1 gold (the book is taken; the gold shows in the inventory, I). Walking away ends a conversation. Any `Npc` scene placed under the Map is hooked up by the Gym (`_set_up_npcs()`): snapped to the middle of its cell and made solid (`GymMap.add_standing_character()`) |
| TrainingDummy (under Map) | `scenes/world/training_dummy.tscn` (`TrainingDummy`) | A straw dummy in the training yard at the north of the room, cell (24, 4). Snapped to its cell, solid and shadowed by the Gym (`_set_up_props()`); the Combat mechanic makes it a combat target. Walk up to it with a weapon or shield equipped to see them come out; right-click it to auto attack it. It has 50 health (a bar shows over it), flashes and rocks when hit, and fills up again when emptied (Combat.md) |
| DayNight | `scenes/world/day_night.tscn` (`DayNightCycle`, `WeatherCycle`, `ScreenGrade`) | The day/night clock, the weather (Weather.md) and the screen's colour grade. The Gym passes its light to the map's shadows (DayNight.md). Starts at sunrise |
| Network, Network/LanBeacon, Network/Replicator, Network/Sky, Network/World, Network/Combat | `scripts/network/` (`NetworkSession`, `LanBeacon`, `PlayerReplicator`, `SkyReplicator`, `WorldReplicator`, `CombatReplicator`) | Networked play (Multiplayer.md): hosting and joining from the pause menu, announcing a hosted game on the local network, showing other players, and the host's time, weather, doors, items on the ground, NPCs, target locks and attacks for everyone. In a networked game the time and weather keys change the host's sky (a client asks the host). Their characters (`scenes/characters/remote_player.tscn`) are added under the Map as `Player<id>` and hooked up by the Gym like the player (`_set_up_character()`); they don't collide with anyone |
| Mechanics | `gym_mechanic.gd` (`GymMechanic`) | Base for each optional mechanic |

### Controls

| Key | What it does | From |
|---|---|---|
| Arrows / WASD / left stick | Move | core |
| Shift | Run | core |
| Space / pad B | Dodge roll: 80 px in the direction you steer (or face), hits miss for its first 0.2 s (the player flickers), then a short cooldown. Plays the roll animation (CharacterController.md → `DodgeComponent`) | core (`DodgeComponent`) |
| ` (backtick / tilde, the key left of 1) | Editor and debug builds: slide the cheat menu out from the right, or back in (see "Cheat menu" below). Input action `toggle_cheat_menu`. In a release build there's no cheat menu and the key hides or shows the help panel | core (`CheatMenu`, scripts/ui/cheat_menu.gd) |
| Esc | Pause menu: Resume, Multiplayer (host, join, leave; Multiplayer.md), Settings (language: English / Français, switches live and is remembered), Quit. In a networked game the game keeps running behind it. With the inventory or character screen open, Esc closes those first. While the menu is open the Gym's other keys do nothing | `PauseMenu` (scenes/ui/pause_menu.tscn, last child of the Gym) |
| — | Camera lifts with the player's height (no key) | `LevelCamera` |
| F | Interact with what's in reach: open or close a door or gate, pick up an item, or talk to an NPC (F again for the next page; quest offers are answered by clicking Accept or Deny). Over an item, its full tooltip shows (compared with what you wear). A prompt ("F  Open") floats over it while it's in reach. Gates swing away from you; doors swing outward. Panels pass through you while swinging, and if one stops on you, you're moved a bit to one side; a door that shuts while you're in the doorway moves you out of it | `Interaction` |
| I or B | Open or close the inventory: bag, search, Sort, container slot, gold. Esc closes both screens. The Gym is dimmed and paused while either is open. Drag items between slots, also from one screen to the other; right-click or double-click equips a bag item or takes off a worn one. Hover over an item to see its tooltip, side by side with what you wear in that slot | `Inventory` |
| K | Open or close the skill book: the learned skills (Kick for now), 12 to a page. Hover for a skill's card; drag a skill onto the hotbar. Esc closes it; the Gym is dimmed and paused while it's open (Skills.md) | `Inventory` |
| — | The player frame (top left: portrait, name, health and mana; the portrait follows what they wear) and the hotbar (bottom middle: click a slot or press its key, 1–9, 0, -, =, to use its skill, which plays its sound; drag to swap, drag off to clear). The help panel sits below the player frame (Skills.md) | `Hud` |
| C or Tab | Open or close the character screen: name, equipment and the scrolling stats list. The eyes next to head, chest and legs hide or show those items on the character. Can be open next to the inventory | `Inventory` |
| — | Walk up to the training dummy (within 48 px) to engage: the equipped weapon and shield are taken out. Back away (beyond 80 px) to put them away (no key) | `Combat` |
| Right-click | On the training dummy: lock onto it (a yellow ring under it, a health bar over it) and auto attack it with the main-hand weapon (unarmed without one); the player keeps facing it while moving and the weapons stay out. Anywhere else: unlock and stop | `Combat` |
| — | Walking into a building hides its roof and its south wall's top, and darkens everything outside it, and the camera eases out a little; walking out brings them back and zooms back in (no key). In the doorway the player disappears into the dark opening | `InteriorView` |

The help panel in the top-left lists the controls of every mechanic that is switched on, in the chosen language (Localization.md).

### Cheat menu

Owner, 2026-12-14: debug actions are buttons in a cheat menu, not keys. Press ` (the key left of 1) to slide it out from the right edge; press it again to slide it back. It plays `ui_cheat_open` / `ui_cheat_close`, and it works while a window (inventory, skill book) is open. The game keeps running behind it.

**Never shipped.** The Gym makes the menu only when `CheatMenu.is_allowed()` (`OS.is_debug_build()`: true in the editor and in debug exports, false in release exports), and the menu frees itself in a release build as a second guard. Nothing needed to play goes in it.

| Section | Buttons | From |
|---|---|---|
| Gym | Help panel (switch) | core |
| Look | Random look, Reset look | `LookRandomizer` |
| Animations | Play jump / hit animation, Crouch (hold the button), Play die animation / get up, Play climb animation / stop. The player can't walk while one plays (CharacterController.md → "Actions") | `ActionPreview` |
| View | Grid overlay (cell lines and the player's cell), See-through circle (walls in front of the player, and higher than where they stand, fade in a small soft circle around them; off in buildings). Switches | `GridOverlay`, `SeeThroughCircle` |
| Stats (level up) | Level up: Physical / Mental (the level's points, 3 up to level 10, 6 to 30, 9 after, split evenly across its substats), 10 levels: Physical / Mental, Level up: Strength … Faith (straight into that substat, once its attribute is unlocked at 100). Works with the character screen open (Stats.md) | `StatTraining` |
| Time of day | Time speed (x1, x10, x60, stopped), Hold: time backward, Hold: time forward. A clock top right shows day or night, how far through and the speed. In a networked game this changes the host's clock for everyone | `TimeOfDay` |
| Weather | Next weather: changes by itself → hold clear → hold rain → hold fog. A line under the clock shows it. In a networked game this changes the host's weather | `Weather` |

**Adding a cheat:** in the mechanic, override `add_cheats(menu: CheatMenu)` and call `menu.add_button(section_key, text_key, callable)`, `menu.add_toggle(section_key, text_key, is_on, callable)` (a switch, `callable(is_on)`) or `menu.add_hold_button(section_key, text_key, on_down, on_up)`. Text keys go in `gym.csv` (`gym.cheat.*`; sections `gym.cheat.section.*`, shared by name). The menu panel never resizes; its list scrolls.

## Changing the room

Select the **Map** node and edit **Layout** in the Inspector. One character per cell:

| Character | Meaning |
|---|---|
| `#` | Wall: a block of height 1 |
| `1`–`9` | A block of that height (`2` is a wall stacked on a wall) |
| `^` `v` `<` `>` | Ramp going up toward that direction (north, south, west, east). Its low end must be next to the cell it starts from, its high end next to a cell one level higher. |
| `n` `s` `w` `e` | Ledge you can drop off toward north, south, west or east. Its height is one more than the cell it drops onto. |
| `B` | Building wall: a block `building_wall_height` levels high (default 2), half-timbered (WorldArt.md → "Houses") |
| `H` | Bridge: water underneath, walkable, at floor height. East-west only for now (World.md → "Water") |
| `,` | Indoor floor. Each connected patch of `,` plus the `B` walls and `D` doors around it is one building, with a roof over its outline |
| `D` | Door (a `door.tscn`), in a wall. Blocked while closed. The wall above it (lintel) is as high as the walls beside it |
| `=` | Fence: blocks movement, drawn as a low post-and-rail fence that links to neighbouring fences and gates |
| `G` | Gate (a `gate.tscn`), in a fence. Blocked while closed |
| `:` | Dirt path (floor). Edges toward other ground are drawn by themselves |
| `;` | Dark grass (floor) |
| `~` | Water: drawn a little below the ground with a ripple, can't be walked into (World.md → "Water") |
| `T` / `Y` | Leafy tree / pine, on a floor cell. Its trunk is solid; characters walk behind its crown |
| `P` | Player start (floor) |
| anything else (`.`) | Floor (grass) |

Without a `P`, the player starts on the first floor cell and a warning is printed.

The default room (52×23) has: a training yard along the north (added 2026-12-12: rows 1–7, open to the rest of the room) with the training dummy at (24, 4) on a dirt patch, a dirt path to it from the west and a few trees; the player start in the middle (cell 24, 14, between the platform and the house, so everything is close by); a level-1 platform reached by the `^` stairs, whose front row is south ledges (grass edge); a `>` stair on the platform leading up to a level-2 area; free-standing stacked walls (`222`, a `2` and a `3` pillar) to show height; a house (6×4 indoor floor, door in the middle of its south wall) on the right; a fenced field below it with a gate in its north fence, dark grass beds and a path down the middle; a dirt path from the top-left corner past the stairs to the door and the gate; a patch of dark grass bottom left; a small level-1 mound bottom right with stairs on three sides (`v`, `<`, `^`); fifteen trees (nine leafy, six pines) to walk behind; and, on the east side, a 3×3 pond and a small river running from the north wall to the south wall, with the dirt path leading up to its bank. The river cuts off a strip of grass along the east wall (there's no bridge yet).

Buildings are found from the indoor floor, so a building needs at least one `,` cell. Doors and gates work in walls and fences running either way: one in an east–west wall is seen from the front, one in a north–south wall edge-on.

### Art

| Node | Setting | Default | Effect |
|---|---|---|---|
| Map | `tree_scene` | `scenes/world/tree.tscn` | Scene placed on `T` / `Y` cells |
| Map → Art | `ground_tileset` | `assets/sprites/tiles/ground_tileset.tres` | Ground tiles. Empty: the old placeholder checkerboard |
| Map → Art | `cliff_texture`, `stairs_texture` | `tile_cliff.png`, `tile_stairs.png` | Block faces and stairs. Empty: placeholder colours. Block tops are grass when `ground_tileset` is set |
| Map → Art | `house_texture`, `fence_texture` | `prop_house.png`, `prop_fence.png` | Building walls, floors and roofs; fences. Empty: placeholder colours. Doors and gates take theirs from `art` on their scene's `View` node |

How often flowers and strands show is set in the tile set (WorldArt.md → "Decorations").

### Tuning height

| Node | Setting | Default | Effect |
|---|---|---|---|
| Map | `level_height` | 16 px | How tall one level is on screen (wall segment height, how far tops and characters are raised) |
| Player/Elevation | `scale_per_level` | 0.05 | Character size change per level |
| Player/Elevation | `drop_duration`, `hop_height` | 0.22 s, 6 px | The hop off a ledge |
| Mechanics/LevelCamera | `lift_scale` | 1.0 | How much of the player's rise the camera follows (1 keeps the player centred, 0 = off) |
| Mechanics/LevelCamera | `follow_speed` | 8 | How quickly the camera catches up |
| Mechanics/SeeThroughCircle | `radius`, `softness` | 20 px, 10 px | Size of the circle and its soft edge (map pixels, ×5 on screen) |
| Mechanics/SeeThroughCircle | `see_through_alpha` | 0.2 | How visible walls stay in the middle of the circle (0 = fully clear) |

### Tuning the inventory

| Node | Setting | Default | Effect |
|---|---|---|---|
| Player/Inventory | `base_slot_count` | 20 | Bag size without containers (placeholder) |
| — | `GymContext.character_name_key` | `&"gym.character_name"` ("Adventurer") | Placeholder name on the character screen and the player frame (localization key; was an export on Mechanics/Inventory) |
| Player/Skills | `starting_skills` | Kick | Skills the player knows from the start (Skills.md) |
| Player/Hotbar | `slot_count` | 12 | Hotbar slots (placeholder) |
| Mechanics/Inventory | `level` | 1 | Placeholder level, shown as "Level 1" on the character screen |
| Player/Inventory | `currency` | 0 | Gold shown at the bottom of the inventory (placeholder) |
| Player/Stats | `base` | 1 in each substat | The player's substats before equipment (level 1: Physical 3, Mental 3) |
| Player/Stats | `unlocked_attributes` | none | Tick an attribute to start with its substats visible |
| Pickup_* | `item` | — | Which item lies there (any `.tres` in `data/items/`) |

To add an item to the room, instance `scenes/items/item_pickup.tscn` under **Map**, set its **Item**, and place it at a cell's centre minus 14 px in y (cell (x, y) → position (x·32 + 16, y·32 + 2)). Floor only for now.

### Tuning the day and night

| Node | Setting | Default | Effect |
|---|---|---|---|
| DayNight | `settings` | `data/world/day_night.tres` | Day and night lengths (600 s, 180 s), the sun's path, shadow colour and the colour grade keys (DayNight.md) |
| DayNight | `start_time` | 0 (sunrise) | Seconds after sunrise the Gym starts at (300 = midday, 600 = sunset) |
| DayNight | `speed` | 1 | How fast time runs. The `TimeOfDay` mechanic sets it with N |
| Mechanics/TimeOfDay | `scrub_speed` | 60 | Seconds of the cycle per real second while , or . is held |
| DayNight/Weather | `settings` | `data/world/weather.tres` | The weathers, how often and how long, their looks (Weather.md) |

The Gym's UI is canvas layer 2, above the grade (layer 1), so the help text isn't tinted.

### Tuning buildings and interaction

| Node | Setting | Default | Effect |
|---|---|---|---|
| Map | `building_wall_height` | 2 | Height of `B` walls, in levels |
| Map | `door_height` | 26 px | Height of a door's opening; the wall above it is the lintel |
| Player/Interactor | `reach` | 20 px | How close the feet must be to a door or gate's cell to use it (from the middle of the next cell is 16 px; diagonal cells are out of reach) |
| Door / Gate scene → Openable | `open_duration` | 0.25 s | How long opening and closing take |
| Door / Gate scene (root) | `open_angle_degrees` | 80° | How far the panel turns when fully open |
| Door / Gate scene (root) | `hinge_inset` | 2 px door, 3 px gate | Gap between the side of the opening and the panel (the frame or post) |
| Door / Gate scene → Openable | `is_open_at_start` | off | Start open |
| Door / Gate scene (root) | `open_prompt`, `close_prompt` | `&"ui.prompt.open"`/`close`, `&"ui.prompt.open_gate"`/`close_gate` | Prompt text (localization keys) |
| Mechanics/Interaction | `prompt_height` | 28 px | How high over the bottom of the door's cell or item the prompt points (map pixels). The prompt and item tooltips are drawn at screen size on their own layer |
| Npc scene (root) | `talk_area_margin` | 8 px | How far past an NPC's footprint you can talk to it: from the middle of a neighbouring cell, not a diagonal one |
| Npc scene (root) | `leave_distance` | 40 px | Walking this far from an NPC ends the conversation |
| Npc scene → Interactable | `prompt_lift` | 12 px | Lifts "F  Talk" above the head |
| Npc scene → SpeechBubble | `height_above_sprite` | 18 px | How far above the sprite's centre the bubble's tail points (map pixels) |
| Mechanics/InteriorView | `outside_shade` | dark blue-grey (0.25, 0.25, 0.35) | Tint for everything outside the building while inside |
| Mechanics/InteriorView | `inside_zoom` | 0.9 | Camera zoom inside a building, as a share of the Camera's own zoom (3⅓×). Lower zooms out further; 1 turns it off. 0.8 keeps pixels even at 1920×1080 (4×) |
| Mechanics/InteriorView | `fade_duration` | 0.3 s | How long the roof, the dark and the zoom take to change (eased in and out) |

A closed door's cell is blocked from the moment it starts closing until it's fully open. Fences and gates don't block whole cells: their posts and rails are thin solids (`GymMap.get_solids()`). Door and gate panels are solid at rest (fully open or fully shut) and have no collision while they swing. If one comes to rest on you, you're moved a little to one side of it. Doors swing outward. Standing in the doorway counts as outside: the roof comes back there.

A gate panel swung toward the camera sorts by its front end, so a character beside it draws behind it. While the player is inside, the building's south corners show an edge on their inner side, so the side walls keep their edge down to the bottom.

"Darkens outside" is a tint (`GymMap.shade_outside()` sets `modulate` on every map node that isn't part of the building), not 2D lights. It can be swapped for `CanvasModulate` + `PointLight2D` later if real lighting is wanted.

The see-through circle is a shader on the wall shapes (`GymMap.set_wall_materials()`, one material per block height). It only fades walls that sort in front of the player and are higher than the ground they stand on, so the floor or platform under the player never fades. The grid overlay's player cell is an outline drawn over everything.

New symbols (for example enemy spawns or hazards) should be added to `GymLayout` (and built in `GymMap` if they need a node) together with the mechanic that uses them, and listed here.

## Adding a mechanic

1. Write a script in `scripts/tests/gym/mechanics/` that `extends GymMechanic` (no `class_name` needed).
2. Override `setup(new_context)`, call `super(new_context)` first, then connect signals and create any nodes it needs. `context` gives you the player, the map and the player's look (`GymContext`). If a mechanic needs something more, add a field to `GymContext`.
3. Debug actions (anything a player won't do in the game) go in the cheat menu: override `add_cheats(menu)` (see "Cheat menu" above). No debug keys.
4. Gameplay controls only: override `get_help()` to return them in the player's language (a row in `data/localization/gym.csv`, e.g. `gym.help.fire_aoe`, "F: fire AoE", returned with `LocalizationDB.localize()`; Localization.md), and handle the keys in `_unhandled_input` with `_get_pressed_key(event)`, which returns the key of a fresh press (`KEY_NONE` for anything else, and before `setup()`).
5. Add a `Node` under **Mechanics** in `gym.tscn` with the script attached.
6. Add it to the Controls table (or the cheat menu table) above.
7. Give it a sound if it adds something the player sees or does (Audio.md → Rules).

To switch a mechanic off, set its node's **Process Mode** to **Disabled**, or remove the node. A disabled mechanic is skipped completely: it isn't set up and its controls aren't listed in the help panel.

Keys are read with `Input.is_physical_key_pressed` / key events; the only input action so far is `toggle_cheat_menu` (added as `toggle_help` 2026-12-12, renamed by the owner 2026-12-14), which the cheat menu reads in debug builds and `HelpLabel` in release builds. Moving the other keys to input actions is still open (CharacterController.md → open questions). Movement keys and the stick are read by `MoveInput` (`scripts/utils/move_input.gd`), shared with the old movement test.

## Open questions (TBD)

- Make the Gym the project's main scene (needs a `project.godot` change; currently the character creator test).
- Whether mechanics that prove out move from `scripts/tests/gym/` into real game folders, and when. Height levels are a candidate: the rules (`GymLayout`) and drawing (`GymBlockBuilder`) would move into the real level format once it's chosen.
- Whether interiors stay in the same map (as now) or become their own scenes behind a door (scene change), for bigger buildings.
- Whether going in should darken or use real lights (see above), and whether NPCs outside should still be visible.
