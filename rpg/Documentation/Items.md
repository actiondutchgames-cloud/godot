# Items, inventory and equipment

How items work in Weros: the item data, picking items up, the bag, what a character wears, stats from equipment, and the inventory screen. First version (2026-12-10), built and tried out in the Gym. Anything marked **TBD** is still open; ask before deciding it.

## At a glance

| Piece | Where | What it is |
|---|---|---|
| `ItemData` | `scripts/resources/item_data.gd` | One kind of item (a Resource): name, text, icon, where it's worn |
| Item files | `data/items/<id>.tres` | One `ItemData` per item |
| Icons | `assets/sprites/items/item_<id>.png` | 16×16 placeholders, built by `tools/sprite_gen/build_item_icons.py` |
| `ItemPickup` | `scenes/items/item_pickup.tscn`, `scripts/items/item_pickup.gd` | An item lying on the ground; F picks it up |
| `InventoryComponent` | `scripts/components/inventory/inventory_component.gd` | A character's bag |
| `EquipmentComponent` | `scripts/components/inventory/equipment_component.gd` | What a character wears |
| `CollectibleComponent` | `scripts/components/inventory/collectible_component.gd` | On a pickup: puts its item in a character's bag |
| `StatsComponent` | `scripts/components/stats/stats_component.gd` | A character's stats: base substats plus worn equipment's bonuses, and which attributes are unlocked |
| `Rarity` | `scripts/utils/rarity.gd` | The rarity scale (Common to Mythic) and its colours, shared with classes |
| `Stats` | `scripts/characters/stats.gd` | The stat lists (`Stats.Stat`: PHYSICAL, MENTAL; `Stats.Substat`: the six substats) and their names. See Stats.md |
| `ItemScreen` | `scripts/ui/item_screen.gd` | Base for the two screens below: slots, tooltips, moving items |
| `InventoryScreen` | `scenes/ui/inventory_screen.tscn`, `scripts/ui/inventory_screen.gd` | The bag, on I |
| `CharacterScreen` | `scenes/ui/character_screen.tscn`, `scripts/ui/character_screen.gd` | Name, equipment and stats, on C |
| `ItemSlot` | `scripts/ui/item_slot.gd` | One slot on a screen (bag, equipment or container) |

## Item data

`ItemData` fields:

| Field | Type | Meaning |
|---|---|---|
| `id` | StringName | Same as the file name (`&"iron_sword"` ↔ `iron_sword.tres`) |
| `name_key` | StringName | Localization key of the name, `&"item.<id>.name"` ("Sword"); shown with `get_display_name()`. Localization.md |
| `description_key` | StringName | Localization key of the flavor text, `&"item.<id>.description"`, at the bottom of the tooltip (`get_description()`) |
| `icon` | Texture2D | 16×16 icon, used in the inventory and on the ground |
| `equip_type` | `ItemData.EquipType` | Where it can be worn: `NONE` (can't be), `MAIN_HAND`, `OFF_HAND`, `HEAD`, `CHEST`, `LEGS`, `FEET`, `HANDS`, `ACCESSORY` |
| `category` | `ItemData.Category` | What an item that can't be worn is: `CONSUMABLE`, `QUEST_ITEM`, `JUNK`, `MATERIAL` or `CONTAINER`. Ignored for equippable items |
| `bag_slots` | int | Containers only: how many bag slots it adds while it's in a container slot (see "Containers") |
| `damage` | int | Weapons: the damage it deals (owner, 2026-12-11). The tooltip shows "4 Damage"; the character screen shows the main-hand weapon's. 0 for everything else. What damage does in combat is TBD |
| `armor` | int | Armor pieces and shields: their armor rating (owner, 2026-12-11). The character screen adds up everything worn. 0 for everything else. What armor does in combat is TBD |
| `rarity` | `Rarity.Tier` | `COMMON` (default), `UNCOMMON`, `RARE`, `EPIC`, `LEGENDARY` or `MYTHIC`. Colours the name; see "Rarity" |
| `substat_bonuses` | `Dictionary[Stats.Substat, int]` | What wearing it adds to each substat (Stats.md). The tooltip shows Physical and Mental as the sums of these until the player unlocks the substats. A substat listed with 0 still shows ("+0 Physical"); one left out doesn't |

### Rarity

Items and classes share one rarity scale (owner, 2026-12-10). Rarity is separate from a character's grade (Stats.md → "Grades").

| Rarity | Colour | Value in code |
|---|---|---|
| Common | White | `#f4f1ea` |
| Uncommon | Green | `#6fd16f` |
| Rare | Blue | `#5b9cf0` |
| Epic | Purple | `#b67be8` |
| Legendary | Gold | `#eac45c` |
| Mythic | Red | `#e8504a` |

The hues are the owner's; the exact values are placeholders picked to read on the navy UI (TODO: confirm with UI art). Scale, names and colours live in `Rarity` (`scripts/utils/rarity.gd`): `Rarity.Tier`, `Rarity.NAMES`, `Rarity.COLORS`. Tiers are saved as numbers, so new ones only go at the end.

### Item tooltips

`ItemTooltip` (`scripts/ui/item_tooltip.gd`) shows an item as a card, top to bottom:

1. A small tag, when it's the item being worn ("Equipped").
2. The name, large, in its rarity's colour.
3. Its rarity and kind, e.g. "Uncommon One Handed Weapon". The kind is from `equip_type` for things you wear (`MAIN_HAND` "One Handed Weapon", `OFF_HAND` "Off hand", `HEAD` "Head piece", `CHEST` "Chest piece", `LEGS` "Leg piece", `FEET` "Feet piece", `HANDS` "Hand piece", `ACCESSORY` "Accessory") and from `category` otherwise ("Consumable", "Quest Item", "Junk", "Material"). The names are in `ItemData.EQUIP_TYPE_NAMES` and `CATEGORY_NAMES`.
4. Its damage (weapons) or armor (armor pieces): "4 Damage", "3 Armor".
5. One line per attribute the item gives ("+2 Physical"), or, once the player has unlocked that attribute, one line per substat ("+1 Strength", "+1 Dexterity"). Green for a gain, red for a loss, grey for +0. See Stats.md → "What the player sees".
6. The description, as gold flavor text, under a rule.
7. **Comparison:** when the item would replace one that's worn, "Equipping this instead changes:" and the difference for each stat that changes, damage and armor included (green or red; per substat once unlocked), or "No stat changes".
8. A hint, like "F  Pick up" or "Right-click to equip".

`ItemTooltipGroup` (`scripts/ui/item_tooltip_group.gd`) puts the worn item's card (tagged "Equipped") to the left of the hovered item's card, like a side-by-side comparison, and keeps both on screen. It's used in two places, so they always match:

- **On the ground:** the Gym's F prompt over an item in reach (`Mechanics/Interaction`), compared with what the player wears. Doors and gates get a one-line card ("F  Open").
- **On the inventory and character screens:** hovering a slot. A bag item that can be worn is compared with what's in the slot it would go to (`EquipmentComponent.find_slot_for()`; with a free accessory slot there's nothing to compare). A worn item shows on its own.

Both are drawn in screen space at real size (a `CanvasLayer`, not inside the zoomed map), so text is sharp. They use Godot's default font for now; a pixel font would suit the art style better (TBD, see open questions). Everything shown comes from the `.tres`: change it and the card follows.

Items are shared: the bag and the equipment hold references to the `.tres`, so never change an `ItemData` at runtime. Per-copy state (durability, enchantments, stack counts) will need its own place when it's added.

### Test items

Thirteen placeholder items to exercise the system. Their substats and rarities are test values (five items cover Uncommon to Mythic so every colour can be seen; the rest are Common) (TODO: real numbers later). Rename, change or delete them freely.

| File | Name | Kind | Damage / armor | Shows (locked) | Substats |
|---|---|---|---|---|---|
| `iron_sword` | Sword | Uncommon One Handed Weapon | 4 Damage | +2 Physical | +1 Strength, +1 Dexterity (owner's example) |
| `wooden_shield` | Wooden shield | Epic Off hand | 3 Armor | +1 Physical | +1 Constitution |
| `leather_cap` | Cap | Head piece | 1 Armor | +0 Physical | +0 Constitution |
| `padded_tunic` | Padded tunic | Chest piece | 3 Armor | +1 Physical | +1 Constitution |
| `cloth_trousers` | Cloth trousers | Leg piece | 2 Armor | +0 Physical | +0 Constitution |
| `leather_boots` | Leather boots | Feet piece | 1 Armor | +0 Physical | +0 Dexterity |
| `leather_gloves` | Leather gloves | Legendary Hand piece | 1 Armor | +1 Physical | +1 Dexterity |
| `copper_ring` | Copper ring | Rare Accessory | | +1 Mental | +1 Will |
| `bone_amulet` | Bone amulet | Mythic Accessory | | +2 Mental | +1 Intelligence, +1 Faith |
| `apple` | Apple | Consumable | | "Crunchy." (can't be eaten yet) | |
| `book` | Book | Quest Item | | "It seems like a book, but I can't read." | |
| `leather_pouch` | Leather pouch | Common Container | | +5 bag slots | (Two lie in the Gym, to try swapping one for the other) |
| `rusty_dagger` | Rusty dagger | One Handed Weapon | 3 Damage | +1 Physical | +1 Dexterity (owner's example; a second weapon, to try the comparison against the Sword) |

### Adding an item

1. Draw a 16×16 icon into `assets/sprites/items/item_<id>.png`. For a quick placeholder, add a pixel map to `ICONS` in `tools/sprite_gen/build_item_icons.py` and run it from the project folder (`python tools/sprite_gen/build_item_icons.py`, needs Pillow). It adds the navy outline and the right-edge shadow for you.
2. In the editor: **FileSystem → data/items → New Resource → ItemData**, save as `<id>.tres`, fill in the fields. Name and description are localization keys: set `name_key = &"item.<id>.name"` and `description_key = &"item.<id>.description"`, and add both rows (every language column) to `data/localization/items.csv` (Localization.md).
3. To put it in a level, instance `scenes/items/item_pickup.tscn` and set its **Item**.

The `/create-item` skill named in CLAUDE.md doesn't exist yet; when it's written it should follow these steps.

## Picking items up

`item_pickup.tscn` is one scene for every item on the ground:

```
ItemPickup (Node2D, item_pickup.gd)     # root: item, wiring, shadow
  Icon (Sprite2D)                       # the item's icon
  Interactable (InteractableComponent)  # prompt "Pick up"
  Collectible (CollectibleComponent)    # puts the item in the actor's bag
```

The root connects `Interactable.interacted` to `Collectible.collect(actor)`. The collectible finds the actor's `InventoryComponent` among its children (`InventoryComponent.find_on()`) and adds the item. On `collected` the icon flies into the character who took it, shrinking and fading over `collect_seconds` (0.25 s), and then the pickup removes itself. On `collect_failed` (bag full) the icon shakes from side to side, `shake_distance` (3) px each way, `shake_count` (4) times over `shake_seconds` (0.35 s), dying down, and the prompt says "Inventory full" for a moment (trying again while it shows restarts both). These are in the root's **Feedback** group. The prompt is the action ("Pick up"); what shows it reads the pickup's `item` to show the full tooltip (see "Item tooltips").

Like a character, a pickup's position is its sort point, 14 px (`ground_offset`) above where it lies, so it y-sorts with characters. In the Gym, cell (x, y) → position (x·32 + 16, y·32 + 2). The item is in reach when the character's feet are within the interactor's `reach` (20 px) of a 16×16 square around that ground point.

The icon bobs gently, `bounce_height` (2) px up and back down every `bounce_seconds` (1.2 s), while the shadow shrinks a little at the top. Each pickup starts at a random point in the bounce and gets its own period, up to `bounce_variation` (15%) faster or slower, so items lying together don't bob in step. All three are in the root's **Bounce** group; a height of 0 turns it off.

Pickups only work on the floor for now: one on a raised block wouldn't be drawn higher (no `ElevationView`) and needs its Interactable **Level** set by hand.

## Containers

Pouches, bags and the like (owner, 2026-12-11). The bag has **one container slot** (owner, 2026-12-11; it had four before); a container in it adds its `bag_slots` to the bag. Out of a container slot, a container is an ordinary item in the bag.

- **Item:** `category = CONTAINER`, `equip_type = NONE`, `bag_slots` > 0. The tooltip shows "+5 bag slots". Test item: `leather_pouch` (+5, one row of the bag).
- **Slot order:** the 20 base slots first, then the container's slots. On screen the container's slots are in their own box, outside the inventory window (see "Inventory screen").
- **Rules** (Claude's working choices, to confirm):
  - A container can only be taken out, or swapped for a smaller one, when the slots it would take away are empty. Otherwise the move is refused.
  - A container can't trade places with an item stored in its own slots.
  - Swapping two container slots moves their slots, and what's in them, along with them.
- **Code:** `InventoryComponent.CONTAINER_SLOT_COUNT` (1; the code still handles more), `get_container()`, `swap_with_container(bag_index, container_index)`, `swap_containers()`, `take_out_container()`, `can_swap_with_container()`. Any of these emits `layout_changed`, after which slot indices may have moved, so the screen re-reads every slot.
- **On screen:** the container slot ("Bag" when empty) is at the bottom left of the inventory window. Drag a container onto it, or right-click it in the bag; right-click the container slot to take it out. Its slots appear in a box that pops out to the right of the window, titled with the container's name in its rarity colour; the box's top row of slots lines up with the bag's top row. That box grows with the container; the window never does.

## Bag and equipment

Both are components on the character (`Player/Inventory`, `Player/Equipment` in the Gym), so NPCs or enemies can have them too.

- **`InventoryComponent`:** `base_slot_count` slots (20, a placeholder to workshop), plus the slots of its containers (see "Containers"), each an `ItemData` or empty. Items don't stack: each takes a slot. `add(item)` uses the first empty slot and returns false when full. `get_slot_count()` is the size now.
- **`EquipmentComponent`:** nine slots, `Slot.MAIN_HAND`, `OFF_HAND`, `HEAD`, `CHEST`, `LEGS`, `FEET`, `HANDS`, `ACCESSORY_1`, `ACCESSORY_2`. Each takes one `EquipType` (`SLOT_TYPES`); both accessory slots take `ACCESSORY`. `equip(slot, item)` returns what was there before. `find_slot_for(item)` prefers an empty matching slot.

Both emit `changed` when a slot changes; the screen listens to that.

## Stats

`StatsComponent` (`Player/Stats` in the Gym) holds a character's `base` substats (1 each at level 1: Physical 3, Mental 3) and an `equipment` reference. `get_total(stat)` is the base plus the bonuses of every worn item; it emits `changed` whenever the equipment changes. Wearing the Sword takes Physical from 3 to 5. Physical and Mental are made of hidden substats that the player unlocks at 100 base: the whole design is in **Stats.md**. The stats don't do anything else yet.

## Windows never resize

Standing rule (owner, 2026-12-11, in their words): "THE CHARACTER WINDOW SHOULD NEVER RESIZE. IF WE NEED MORE ROOM, WE SCALE IT UP AND TEST - BUT ANY NEW INFORMATION THAT POPUPS UP SHOULD BE ADDED IN ADDITIONAL BOXES OUTSIDE - OR HAVE SPOTS ALREADY AVAILABLE INSIDE." This holds for every window: the inventory, the character screen and any later one. New information goes in a box outside the window (like the container box), or in room already there inside it (like the character screen's scrolling stats list). If a window is too small, make it bigger in the scene and test it.

## Inventory screen

In the Gym, **I** or **B** opens and closes it, Esc closes it (`Mechanics/Inventory`, `scripts/tests/gym/mechanics/inventory.gd`). It sits just right of the screen's centre, so it and the character screen can be open side by side. The Gym is dimmed and paused while either is open.

- **Top:** the title, a **search** box and a **Sort** button. Typing in the search greys out every item whose name doesn't contain the text (any case); clearing it brings them back. Sort packs the bag from the first slot, grouped: worn items in equipment order (weapons, off hand, head, chest, legs, feet, hands, accessories), then containers, consumables, materials, quest items and junk. Inside a group, rarer items come first, then by name (`ItemData.sort_before`, `InventoryComponent.sort_items()`). Sort only touches the bag's 20 slots and the container's slots, not the container slot itself.
- **Middle:** the bag, 5 columns × 4 rows for 20 slots.
- **Bottom:** the container slot on the left, the currency on the right ("0 gold"; `InventoryComponent.currency`, signal `currency_changed`). Handing in a quest pays into it (the Gym's test quest gives 1 gold).
- **Right of the window:** the container's box, only while a container is in the slot (see "Containers").

## Character screen

In the Gym, **C** or **Tab** opens and closes it, Esc closes it. It sits just left of the screen's centre.

- **Top:** the name (placeholder "Adventurer"), and under it the level and class line (placeholder "Level 1"; no classes yet).
- **Left:** the character (their idle south frame) with the equipment slots around them: head, chest, legs and feet down the left; hands and the two accessories down the right; main hand and off hand underneath. Empty slots show their name.
- **Right:** a scrolling stats list, in sections with a title band:
  - **General:** Health, Mana, Movement speed. Placeholders (100, 100, 100%) on `StatsComponent` until those systems exist.
  - **Attributes:** Physical and Mental, green when equipment raises them above the base, red when it lowers them. Once an attribute is unlocked, its substats appear as indented lines under it. The list gets longer and scrolls; the window stays the same size (Stats.md).
  - **Offense:** Damage, the main-hand weapon's.
  - **Defense:** Armor, the sum of everything worn. Resistances come later.

  Sections and rows are `CharacterScreen.PLAIN_ROWS` and the attribute rows.

## Moving items

The inventory and character windows can be dragged around the screen by their frame, title or empty space (not by a slot, which drags its item). A window stays fully on screen, and the one you grab comes to the front. Where you leave them is kept while the Gym runs. The inventory's container box moves with its window.

Drag an item onto another slot, in the same screen or the other one (from the bag straight onto the character's head, for example). If that slot holds an item, the two swap, as long as each fits where it lands (an apple can't go on the head; a ring can move between the two accessory slots). Right-click or double-click is the quick action: a bag item is equipped in its slot (swapping out what was there), a container goes into the container slot, a worn item or the container goes back to the first free bag slot. Hovering shows the item's tooltip, with the comparison (see "Item tooltips").

Both screens extend `ItemScreen` and don't know where their data comes from: `show_for(inventory, equipment, stats)` is all they need, plus `set_portrait()`, `set_character_name()` and `set_level_line()` on the character screen. Their look is a placeholder in the game's palette (navy panels, Godot's default font); UI art is still TBD (ArtStyle.md).

## Open questions (TBD)

- **Bag size and layout:** 20 slots is a placeholder. Fixed or growing (bags, upgrades)? Weight or other limits?
- **Stacking:** should items like potions stack, and how many per slot?
- **Containers:** sizes of real containers; whether a very big container's box should scroll; whether containers can hold only some kinds of items (quivers, herb pouches).
- **One pickup scene or a scene per item:** CLAUDE.md says each item gets its own scene. For now every item on the ground uses `item_pickup.tscn` with its `.tres` (Claude's working choice). Keep that, or give each item its own scene?
- **Equipped items on the character:** do they change the sprite (new customization layers for helmets, weapons…)? Today nothing shows.
- **Stats:** see Stats.md → "Open questions". Also whether base stats move into a data resource per character.
- **Naming:** the character's name comes later.
- **Pausing:** the Gym pauses while the screen is open. With real-time combat, should the game pause, slow down, or keep going?
- **Two-handed weapons** (does a main-hand item block the off hand?), and whether weapons can go in either hand.
- **Dropping and using items:** no way to drop an item back on the ground or eat the apple (consumables) yet. Quest items can still be dropped or moved like anything else.
- **Font:** a pixel font for the tooltips and screen, to match the pixel art (needs a font chosen and its licence checked).
- **Currency:** one currency or several (gold, silver, copper), and where it comes from.
- **Sort:** whether the grouping order above is right, and whether the player can lock slots so Sort leaves them alone.
- **Rarity elsewhere:** should a slot's border or the item on the ground glow in its rarity's colour too? Today only the tooltip shows it.
- **Kind names:** every main-hand item is called "One Handed Weapon" for now; two-handed weapons, or a per-item kind name, would need a field.
- **Saving:** where the player's inventory is kept at runtime and in save files (Architecture.md → "Autoloads"). Item ids are there for this.
- **Input:** I and Esc are read as physical keys, like the other Gym keys, until `project.godot` gets input actions.
