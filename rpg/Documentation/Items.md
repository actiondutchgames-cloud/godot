# Items, inventory and equipment

How items work in Weros: the item data, picking items up, the bag, what a character wears, stats from equipment, and the inventory screen. First version (2026-12-10), built and tried out in the Gym. Anything marked **TBD** is still open; ask before deciding it.

## At a glance

| Piece | Where | What it is |
|---|---|---|
| `ItemData` | `scripts/resources/item_data.gd` | One kind of item (a Resource): name, text, icon, where it's worn |
| Item files | `data/items/<id>.tres` | One `ItemData` per item |
| Icons | `assets/sprites/items/<id>.png` | 16×16 placeholders, built by `tools/sprite_gen/build_item_icons.py` |
| `ItemPickup` | `scenes/items/item_pickup.tscn`, `scripts/items/item_pickup.gd` | An item lying on the ground; F picks it up |
| `InventoryComponent` | `scripts/components/inventory/inventory_component.gd` | A character's bag |
| `EquipmentComponent` | `scripts/components/inventory/equipment_component.gd` | What a character wears |
| `CollectibleComponent` | `scripts/components/inventory/collectible_component.gd` | On a pickup: puts its item in a character's bag |
| `StatsComponent` | `scripts/components/stats/stats_component.gd` | A character's stats: base values plus worn equipment's bonuses |
| `Stats` | `scripts/characters/stats.gd` | The stat list (`Stats.Stat`: PHYSICAL, MENTAL) and their names |
| `InventoryScreen` | `scenes/ui/inventory_screen.tscn`, `scripts/ui/inventory_screen.gd` | The popup on I |
| `ItemSlot` | `scripts/ui/item_slot.gd` | One slot on the screen (bag or equipment) |

## Item data

`ItemData` fields:

| Field | Type | Meaning |
|---|---|---|
| `id` | StringName | Same as the file name (`&"iron_sword"` ↔ `iron_sword.tres`) |
| `display_name` | String | The tooltip's title ("Sword") |
| `description` | String (multi-line) | Flavor text, at the bottom of the tooltip |
| `icon` | Texture2D | 16×16 icon, used in the inventory and on the ground |
| `equip_type` | `ItemData.EquipType` | Where it can be worn: `NONE` (can't be), `MAIN_HAND`, `OFF_HAND`, `HEAD`, `CHEST`, `LEGS`, `FEET`, `HANDS`, `ACCESSORY` |
| `category` | `ItemData.Category` | What an item that can't be worn is: `CONSUMABLE`, `QUEST_ITEM`, `JUNK` or `MATERIAL`. Ignored for equippable items |
| `stat_bonuses` | `Dictionary[Stats.Stat, int]` | What wearing it adds to each stat. A stat listed with 0 still shows ("+0 Physical"); a stat left out doesn't |

### Item tooltips

`ItemTooltip` (`scripts/ui/item_tooltip.gd`) shows an item as a card, top to bottom:

1. A small tag, when it's the item being worn ("Equipped").
2. The name, large and light.
3. Its kind: from `equip_type` for things you wear (`MAIN_HAND` "One Handed Weapon", `OFF_HAND` "Off hand", `HEAD` "Head piece", `CHEST` "Chest piece", `LEGS` "Leg piece", `FEET` "Feet piece", `HANDS` "Hand piece", `ACCESSORY` "Accessory") and from `category` otherwise ("Consumable", "Quest Item", "Junk", "Material"). The names are in `ItemData.EQUIP_TYPE_NAMES` and `CATEGORY_NAMES`.
4. One line per stat in `stat_bonuses`: green for a gain, red for a loss, grey for +0.
5. The description, as gold flavor text, under a rule.
6. **Comparison:** when the item would replace one that's worn, "Equipping this instead changes:" and the difference for each stat that changes (green or red), or "No stat changes".
7. A hint, like "F  Pick up" or "Right-click to equip".

`ItemTooltipGroup` (`scripts/ui/item_tooltip_group.gd`) puts the worn item's card (tagged "Equipped") to the left of the hovered item's card, like a side-by-side comparison, and keeps both on screen. It's used in two places, so they always match:

- **On the ground:** the Gym's F prompt over an item in reach (`Mechanics/Interaction`), compared with what the player wears. Doors and gates get a one-line card ("F  Open").
- **In the inventory:** hovering a slot. A bag item that can be worn is compared with what's in the slot it would go to (`EquipmentComponent.find_slot_for()`; with a free accessory slot there's nothing to compare). A worn item shows on its own.

Both are drawn in screen space at real size (a `CanvasLayer`, not inside the zoomed map), so text is sharp. They use Godot's default font for now; a pixel font would suit the art style better (TBD, see open questions). Everything shown comes from the `.tres`: change it and the card follows.

Items are shared: the bag and the equipment hold references to the `.tres`, so never change an `ItemData` at runtime. Per-copy state (durability, enchantments, stack counts) will need its own place when it's added.

### Test items

Twelve placeholder items to exercise the system. Their bonuses are test values (TODO: real numbers later). Rename, change or delete them freely.

| File | Name | Kind | Bonuses / text |
|---|---|---|---|
| `iron_sword` | Sword | One Handed Weapon | +1 Physical |
| `wooden_shield` | Wooden shield | Off hand | +1 Physical |
| `leather_cap` | Cap | Head piece | +0 Physical |
| `padded_tunic` | Padded tunic | Chest piece | +1 Physical |
| `cloth_trousers` | Cloth trousers | Leg piece | +0 Physical |
| `leather_boots` | Leather boots | Feet piece | +0 Physical |
| `leather_gloves` | Leather gloves | Hand piece | +1 Physical |
| `copper_ring` | Copper ring | Accessory | +1 Mental |
| `bone_amulet` | Bone amulet | Accessory | +2 Mental |
| `apple` | Apple | Consumable | "Crunchy." (can't be eaten yet) |
| `book` | Book | Quest Item | "It seems like a book, but I can't read." |
| `rusty_dagger` | Rusty dagger | One Handed Weapon | +2 Physical, -1 Mental (a second weapon, to try the comparison against the Sword) |

### Adding an item

1. Draw a 16×16 icon into `assets/sprites/items/<id>.png`. For a quick placeholder, add a pixel map to `ICONS` in `tools/sprite_gen/build_item_icons.py` and run it from the project folder (`python tools/sprite_gen/build_item_icons.py`, needs Pillow). It adds the navy outline and the right-edge shadow for you.
2. In the editor: **FileSystem → data/items → New Resource → ItemData**, save as `<id>.tres`, fill in the fields.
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

The root connects `Interactable.interacted` to `Collectible.collect(actor)`. The collectible finds the actor's `InventoryComponent` among its children (`InventoryComponent.find_on()`) and adds the item. On `collected` the pickup removes itself; on `collect_failed` (bag full) the prompt says "Bag is full" for a moment (trying again while it shows restarts the moment). The prompt is the action ("Pick up"); what shows it reads the pickup's `item` to show the full tooltip (see "Item tooltips").

Like a character, a pickup's position is its sort point, 14 px (`ground_offset`) above where it lies, so it y-sorts with characters. In the Gym, cell (x, y) → position (x·32 + 16, y·32 + 2). The item is in reach when the character's feet are within the interactor's `reach` (20 px) of a 16×16 square around that ground point.

Pickups only work on the floor for now: one on a raised block wouldn't be drawn higher (no `ElevationView`) and needs its Interactable **Level** set by hand.

## Bag and equipment

Both are components on the character (`Player/Inventory`, `Player/Equipment` in the Gym), so NPCs or enemies can have them too.

- **`InventoryComponent`:** `slot_count` slots (20, a placeholder to workshop), each an `ItemData` or empty. Items don't stack: each takes a slot. `add(item)` uses the first empty slot and returns false when full.
- **`EquipmentComponent`:** nine slots, `Slot.MAIN_HAND`, `OFF_HAND`, `HEAD`, `CHEST`, `LEGS`, `FEET`, `HANDS`, `ACCESSORY_1`, `ACCESSORY_2`. Each takes one `EquipType` (`SLOT_TYPES`); both accessory slots take `ACCESSORY`. `equip(slot, item)` returns what was there before. `find_slot_for(item)` prefers an empty matching slot.

Both emit `changed` when a slot changes; the screen listens to that.

## Stats

`StatsComponent` (`Player/Stats` in the Gym) holds a character's `base` stats (Physical 10, Mental 10: placeholders) and an `equipment` reference. `get_total(stat)` is the base plus the `stat_bonuses` of every worn item; it emits `changed` whenever the equipment changes. Wearing the Sword takes Physical from 10 to 11. The stats don't do anything else yet. The stat list itself is `Stats.Stat` in `scripts/characters/stats.gd`; adding a stat there adds it to items, the component and the screen.

## Inventory screen

In the Gym, **I** opens it (Esc or I closes it) and the Gym pauses while it's open (`Mechanics/Inventory`, `scripts/tests/gym/mechanics/inventory.gd`).

- **Left, the character sheet:** the name on top (placeholder "Adventurer"), then the character (their current idle south frame, at 6×) with the equipment slots around them: head, chest, legs and feet down the left; hands and the two accessories down the right; main hand and off hand underneath. Empty slots show their name.
- **Right:** the bag, 5 columns × 4 rows for 20 slots.
- **Under the bag:** the stats in sections, each with a title band ("Attributes": Physical, Mental). Each line shows the stat's total from the `StatsComponent`, green when equipment raises it above the base, red when it lowers it. Sections are `InventoryScreen.STAT_SECTIONS`.
- **Moving items:** drag an item onto another slot. If that slot holds an item, the two swap, as long as each fits where it lands (an apple can't go on the head; a ring can move between the two accessory slots). Right-click or double-click is the quick action: a bag item is equipped in its slot (swapping out what was there), a worn item goes to the first free bag slot. Hovering shows the item's tooltip, with the comparison (see "Item tooltips").

The screen doesn't know where its data comes from: `show_for(inventory, equipment, stats)`, `set_portrait(texture)` and `set_character_name(name)` are all it needs. Its look is a placeholder in the game's palette (navy panels, Godot's default font); UI art is still TBD (ArtStyle.md).

## Open questions (TBD)

- **Bag size and layout:** 20 slots is a placeholder. Fixed or growing (bags, upgrades)? Weight or other limits?
- **Stacking:** should items like potions stack, and how many per slot?
- **One pickup scene or a scene per item:** CLAUDE.md says each item gets its own scene. For now every item on the ground uses `item_pickup.tscn` with its `.tres` (Claude's working choice). Keep that, or give each item its own scene?
- **Equipped items on the character:** do they change the sprite (new customization layers for helmets, weapons…)? Today nothing shows.
- **Stats:** what Physical and Mental do, real base values and item numbers, whether more stats come, and whether base stats move into a data resource per character.
- **Naming:** the character's name comes later.
- **Pausing:** the Gym pauses while the screen is open. With real-time combat, should the game pause, slow down, or keep going?
- **Two-handed weapons** (does a main-hand item block the off hand?), and whether weapons can go in either hand.
- **Dropping and using items:** no way to drop an item back on the ground, eat the apple (consumables), or sort the bag yet. Quest items can still be dropped or moved like anything else.
- **Font:** a pixel font for the tooltips and screen, to match the pixel art (needs a font chosen and its licence checked).
- **Item quality / rarity** (title colours) isn't in the data yet.
- **Kind names:** every main-hand item is called "One Handed Weapon" for now; two-handed weapons, or a per-item kind name, would need a field.
- **Saving:** where the player's inventory is kept at runtime and in save files (Architecture.md → "Autoloads"). Item ids are there for this.
- **Input:** I and Esc are read as physical keys, like the other Gym keys, until `project.godot` gets input actions.
