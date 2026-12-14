# Stats

How character stats work in Weros: two visible attributes, six hidden substats, and the moment the substats are revealed. Design from the owner (2026-12-10); first version built and tried in the Gym. Anything marked **TBD** is still open; ask before deciding it.

## The idea

At the start a character has two stats, **Physical** and **Mental**. Each is really made of three **substats**:

| Attribute | Substats |
|---|---|
| Physical | Strength, Constitution, Dexterity |
| Mental | Intelligence, Will, Faith |

Every item gives a combination of substats, but the player can't see them at first. They only see the attribute total: a dagger that gives +1 Dexterity reads "+1 Physical". To **see** the substats, on the character panel (inventory screen) and on items, the player has to **unlock** them by reaching 100 in that attribute.

### How it plays out (owner's example)

1. A level 1 character finds a dagger: "+1 Physical". Behind the scenes it's +1 Dexterity.
2. Later they find a nice sword: "+2 Physical". Behind the scenes it's +1 Strength and +1 Dexterity, but they don't know.
3. At a higher level their base Physical reaches 100. They open the inventory and suddenly see they have, say, 20 Strength, 60 Dexterity and 20 Constitution. From then on items show their Physical substats too: the sword reads "+1 Strength, +1 Dexterity".

## Rules

### Substats are the real values

- Items and characters store **substats**. Physical and Mental are never stored; they're always the sum of their three substats.
- So the numbers always agree: an item's "+2 Physical" is exactly its Strength + Constitution + Dexterity bonuses, and a character's Physical is exactly the sum of their Physical substats.

### Unlocking

| Rule | Decided |
|---|---|
| What counts toward 100 | **Base stats only.** Gear bonuses don't count, so putting on strong gear can't unlock substats early. (Owner, 2026-12-10) |
| Per attribute | **Yes.** 100 base Physical reveals Strength, Constitution and Dexterity only; Mental's substats stay hidden until base Mental reaches 100. (Owner, 2026-12-10) |
| Permanent | **Yes.** Once unlocked, an attribute's substats stay visible even if its base later drops below 100. (Owner, 2026-12-10) |
| Threshold | 100 (`Stats.UNLOCK_THRESHOLD`) |

### Levelling up (owner, 2026-12-10)

- A new character is **level 1** and starts with **Physical 3, Mental 3**: 1 in every substat.
- Each level gives points, which the player chooses to put into **Physical or Mental**:

  | Levelling up to | Points per level | When |
  |---|---|---|
  | 2–10 | **3** | Before any class |
  | 11–30 | **6**, plus the class's points | After the first class, chosen at level 10 |
  | 31 and up | **9**, plus the class's points | After the second class, chosen at level 30 |

  (Owner, 2026-12-10.) The class's own points per level come from the class (`Classes.md`, `TODO` values). In code: `Stats.LEVEL_POINTS`, `Stats.points_for_level(level)`.
- While that attribute is locked, the points **split evenly** across its substats: 3 Physical = +1 Strength, +1 Constitution, +1 Dexterity.
- Once the attribute is **unlocked**, the player chooses exactly which substat each point goes into instead (for example all of a level's points into Strength rather than an even split).
- Where all points go, the base ones and the class's, is always the player's choice. See `Classes.md`.

A character who puts every point into Physical, without class points, has 30 at level 10 (3 + 9 × 3) and passes 100 at **level 22** (30 + 12 × 6 = 102). Class points make it sooner.

### Grades (owner, 2026-12-10)

A character's **grade** shows how far along they are. It follows their level, and its thresholds are the levels where classes unlock (Classes.md):

| Grade | Levels |
|---|---|
| F | 1–9 |
| D | 10–29 |
| C | 30–59 |
| B | 60–89 |
| A | 90–119 |
| S | 120–149 |
| SS | 150 |
| SSS | Not by level: only through massive quest lines and world-level feats |

- At 150 a character becomes SS, and the only way to get stronger after that is the quest lines and feats that unlock SSS.
- There's no E grade: F goes straight to D (as the owner wrote it).
- Grade is **separate from class rarity**: an F grade character can have a Rare class. Rarity is the scale shared by classes and items (Items.md → "Rarity").
- Where the owner gave "1–10, 10–30…", a grade starts **at** its level (level 10 is D), since that's when the class is chosen.
- In code: `Grade` (`scripts/characters/grade.gd`): `Grade.Tier` (F … SSS), `MIN_LEVEL`, `Grade.for_level(level)` (never returns SSS), `Grade.format(tier)` ("F grade"). Nothing shows it on screen yet: there's no character level until experience is built (Classes.md).

Points per level line up with the first grades: 3 points a level in F, 6 in D, 9 from C on. Whether B, A and S give more is open.

### What the player sees

| | Locked | Unlocked |
|---|---|---|
| Character screen (C) | "Physical 11" | "Physical 101", with Strength, Constitution and Dexterity as indented lines under it in the scrolling stats list. The list gets longer; the window never changes size (Items.md → "Windows never resize") |
| Item tooltip | "+2 Physical" | "+1 Strength", "+1 Dexterity" (one line per substat the item lists) |
| Comparison ("Equipping this instead changes:") | "+1 Physical" | Per substat: "+1 Strength" |

Each attribute is handled on its own: with Physical unlocked and Mental locked, an item shows its Physical substats and its Mental total. An item that lists a substat at 0 still shows a line ("+0 Physical", or "+0 Constitution" once unlocked), like before.

## What stats do so far

- **Dexterity speeds up auto attacks** (owner, 2026-12-13). Seconds between attacks = the weapon's `attack_speed` ÷ (1 + 1 % per point of Dexterity, worn bonuses included). *Placeholder rate* (`Stats.DEXTERITY_ATTACK_SPEED`, 0.01; TODO owner to tune): 100 Dexterity attacks twice as fast. Combat.md.

## In the code

| Piece | Where | What it does |
|---|---|---|
| `Stats` | `scripts/characters/stats.gd` | `Stats.Stat` (PHYSICAL, MENTAL), `Stats.Substat` (STRENGTH, CONSTITUTION, DEXTERITY, INTELLIGENCE, WILL, FAITH), their names, `SUBSTATS` (attribute → its substats), `ATTRIBUTE_OF` (substat → attribute), `UNLOCK_THRESHOLD`, `LEVEL_CAP` (150), `sum_attribute()`, `format_bonus()`, `get_attack_speed_multiplier(dexterity)` and `DEXTERITY_ATTACK_SPEED` |
| `ItemData.substat_bonuses` | `scripts/resources/item_data.gd` | `Dictionary[Stats.Substat, int]`: what wearing it adds. `get_bonus(stat)` is the attribute sum, `get_substat_bonus(substat)` one substat, `lists_bonus(stat)` whether the tooltip shows a line for that attribute |
| `EquipmentComponent` | `scripts/components/inventory/equipment_component.gd` | `get_bonus(stat)` and `get_substat_bonus(substat)`: totals over everything worn |
| `StatsComponent` | `scripts/components/stats/stats_component.gd` | `base` per substat; `get_base` / `get_total` (attribute) and `get_base_substat` / `get_total_substat`; `add_attribute_points(stat, points)` (even split), `add_substat_points(substat, points)` (only once unlocked; returns false before), `can_assign_substat()`; `set_base_substat()` checks the unlock; `is_unlocked(stat)`; `unlocked_attributes` (saved with the character); `get_attack_speed_multiplier()` (from total Dexterity). Signals: `changed`, `unlocked(stat)` (once per attribute) |
| `ItemTooltip`, `ItemTooltipGroup` | `scripts/ui/` | `stats`: the character the card is shown to. Its unlocked attributes are listed as substats. Null shows attributes only |
| `CharacterScreen` | `scripts/ui/character_screen.gd` | Builds the stats list once, substat lines included; each attribute's substat lines show once it's unlocked. They're in a scroll list, so the window never changes size (owner, 2026-12-11). A change only updates text, colour and visibility. Health, Mana and Movement speed sit above the attributes, as placeholders (100, 100, 100%) on `StatsComponent` |

Adding a substat: add it to `Stats.Substat`, `SUBSTAT_NAMES`, `SUBSTATS` and `ATTRIBUTE_OF`. Items, the component, the tooltips and the screen pick it up.

Note on `.tres` files: substats are saved as numbers (`Dictionary[int, int]({0: 1, 2: 1})` is +1 Strength, +1 Dexterity), so only add new substats at the end of the enum, or existing items change meaning. The Inspector shows the names.

### Test values (TODO: real numbers later)

The Gym's player starts like any level 1 character: 1 in every substat (Physical 3, Mental 3). Item substats follow the owner's example (dagger = Dexterity, sword = Strength + Dexterity); the rest are placeholders. The list is in Items.md → "Test items".

### Trying it in the Gym

`Mechanics/StatTraining` (debug only, stands in for levelling up; cheat menu → Stats, Gym.md): **Level up: Physical / Mental** levels up once (the Gym keeps its own level, starting at 1) and puts that level's points (3, 6 or 9, from the table above; no class points) into Physical / Mental, split evenly; **10 levels: Physical / Mental** does ten levels at once, so three clicks unlock Physical. Once it's unlocked, **Level up: Strength … Faith** levels up once and puts the points straight into that substat (they do nothing while it's locked). It works with the character screen (C) open, so you can watch the substats appear. The unlock is permanent, so restart the scene to try it again.

## Open questions (TBD)

- **Levelling UI:** where and how the player spends a level's points (buttons on the character panel, a level-up popup…), and whether unspent points can be saved for later. Only the component methods and the Gym's debug keys exist now.
- **Uneven splits:** if a level ever gives points that aren't a multiple of 3 (classes), where the leftover goes. For now it goes to the first substats in order (Strength, then Constitution).
- **Classes:** how many points each class adds per level. Starting values are decided: 1 per substat.
- **Points in higher grades:** do B, A, S and SS give more than 9 points a level?
- **Grade on screen:** where the grade shows (character panel, name plates) and whether it has its own colours.
- **SSS:** which quest lines and feats unlock it, and what it gives.
- **What each substat does** in play and in combat (damage, health, accuracy, spells…), and whether the hidden substats already have their effect while locked (assumed yes: they're the real values).
- **The reveal moment:** should unlocking get a message or effect ("Your Physical has awakened…"), or just appear next time the inventory opens, as now?
- **Item tooltips for unlocked items:** whether to also show the attribute total ("+2 Physical: +1 Strength, +1 Dexterity") or substats only (current).
- **Other places substats may show:** shops, enemies, other characters' panels.
