# Classes, levels and experience

How a character earns experience, levels up, and unlocks classes in Weros. Classes aren't picked at character creation: they grow out of **what the player actually did** while levelling. Design from the owner (2026-12-10); nothing is built yet. Anything marked **TBD** is still open; ask before deciding it. Numbers marked `TODO` are placeholders.

Related: `Stats.md` (Physical/Mental, hidden substats, points per level), `Items.md` (weapons), `Architecture.md` → "Components".

## The idea

1. The player gains **experience (XP)**, for now only by **killing enemies**. Other XP sources may come later.
2. XP fills a **level curve**: each level needs more XP than the last, on an exponential curve set in data.
3. At certain levels (for example **10** and **30**) the player **unlocks a class**.
4. At that moment they're offered **three classes**, each with a **rarity**. Which classes are offered depends on what they did during the **window since the last unlock**: levels 1–10 for the first class, 10–30 for the second, and so on.
5. A class mostly gives **passives**, plus **at least one new skill**. Skills are also earned in other ways (using a weapon a lot, quests).

### What counts (the activity window)

Everything below is recorded while levelling and judged at the unlock:

| Activity | Example of what's recorded |
|---|---|
| Quests completed | Which quests, and their kinds (escort, hunt, delivery…) |
| Weapons used | Which weapon type (sword, bow…) and which specific item |
| Level-up points | How many points went into Physical / Mental, and into which substats once unlocked |
| Skills used | Which skills, how often |
| Professions practised | Which profession, how much (crafts, gathering…) |
| Enemies killed | Which enemies, and their families (goblin, undead, beast…) |

### Owner's example

A player uses the same sword and kills goblins until level 10. At the unlock they're offered:

| Class | Rarity | Why it's offered |
|---|---|---|
| Warrior | Common | Most points went into Physical; fought in melee |
| Swordsman | Uncommon | Almost every attack was made with a sword |
| Goblin Slayer | Rare | Most kills were goblins |

## Decisions so far

| Rule | Decided |
|---|---|
| XP curve | Data-driven. About 10 XP for the first level, about 100,000 for the last (owner, 2026-12-10). Wider gaps between the early levels, easing out toward the end instead of a pure exponential (owner, 2026-12-11) |
| Level cap | **150**, the level of SS grade (owner, 2026-12-10; raised from 100 to match the grades in Stats.md) |
| XP sources | Enemy kills only, for now (owner, 2026-12-10) |
| Unlocks | At set levels; first at 10, second at 30 (owner, 2026-12-10). These are also where a character's **grade** changes (Stats.md → "Grades": F 1–9, D 10, C 30, B 60, A 90, S 120, SS 150). Claude's reading, to confirm: a class unlocks at every grade threshold, so 10, 30, 60, 90, 120 and 150 |
| Grade vs class | Grade is separate from the class's rarity: an F grade character can have a Rare class (owner, 2026-12-10) |
| Choices | Three classes offered, each with a rarity (owner, 2026-12-10). **Reward classes** from a large quest or a secret discovery are added on top, so the player can see more than three (owner, 2026-12-10) |
| Related classes | From the second class on, offers are **related to the current class** (its upgrades). An unrelated class only comes from a large quest or a secret discovery (owner, 2026-12-10) |
| Choosing | **Must choose right away.** The choice can't be skipped. If the player saves and quits or exits, the choice is still waiting when they come back, and they **can't spend any level points** until they pick a class (owner, 2026-12-10) |
| Window | Only activity since the previous unlock counts (owner, 2026-12-10) |
| What a class gives | Mostly passives, at least one skill (owner, 2026-12-10) |
| Skills from elsewhere | Yes: weapon use, quests, and later other sources (owner, 2026-12-10) |
| Class skills | **Always kept**, even after the class is replaced. The old class's passives go (owner, 2026-12-10) |
| Weapon use | Means **killing enemies with that weapon** (owner, 2026-12-10) |
| One class at a time | **Replace (advance)** (owner, 2026-12-10). A character has **one class at a time**; taking a new class replaces the old one. Later classes can require an earlier class and act as its upgrade (Swordsman → Blademaster) |
| Rarity | **Fixed per class** (owner, 2026-12-10): Goblin Slayer is always Rare. Activity decides which classes can be offered; niche play opens the rarer ones |
| Rarity scale | **Common (white), Uncommon (green), Rare (blue), Epic (purple), Legendary (gold), Mythic (red)**, the same scale as items (owner, 2026-12-10). Built: `Rarity` in `scripts/utils/rarity.gd` (Items.md → "Rarity") |

The rest of this doc is a **proposed** structure (Claude, 2026-12-10). It follows the component approach in `Architecture.md`: small components on the character, data in `.tres` resources, and one stateless helper where many classes are compared at once.

## Proposed structure

### Overview

```
Player (GridCharacter)
  Stats (StatsComponent)            # exists: base substats, unlocks (Stats.md)
  Experience (ExperienceComponent)  # XP, level, emits leveled_up
  Activity (ActivityComponent)      # counts what the player does in the current window
  Classes (ClassComponent)          # current class, past classes, its passives; when the next unlock is
  Skills (SkillsComponent)          # learned skills, whatever granted them
```

The flow at a level-up:

```
enemy dies -> Experience.add_xp(reward) -> leveled_up(level)
  -> Stats gets the level's points (Stats.md)
  -> Classes: is this an unlock level?
       yes -> ClassOffers.build(Activity window, catalogue, owned classes) -> 3 offers
           -> class choice screen -> Classes.set_class(choice)   # replaces the current class
           -> Skills.learn(the class's skills)
           -> Activity.start_new_window()
```

Components don't call each other (Architecture.md → "Components"). The player's root script connects the signals, as `Door` does for its components.

### Experience and the level curve

**`ExperienceComponent`** (`scripts/components/progression/experience_component.gd`), on a character:

- `xp` (into the current level), `level`, `curve: LevelCurve`.
- `add_xp(amount)`: adds XP and raises `level` as many times as it fills. Signals `xp_changed`, `leveled_up(level)` (once per level, so a big kill that gives two levels fires twice and each unlock is handled).
- Knows nothing about classes or stats.

**`LevelCurve`** (`scripts/resources/level_curve.gd`, data in `data/progression/level_curve.tres`):

| Field | Meaning |
|---|---|
| `base_xp` | XP needed for level 1 → 2: **10** |
| `power` | How much the level number itself drives the cost: **1.0**. Higher widens the early gaps more |
| `growth` | Extra multiplier per level: **1.0288**, fitted so level 149 → 150 needs 100,000 |
| `max_level` | Level cap: **150** |
| `overrides` | Optional `Dictionary[int, int]`: a hand-set XP value for specific levels, for tuning without changing the curve |

`xp_to_next(level)` returns `overrides[level]` if set, else `round(base_xp * level ^ power * growth ^ (level - 1))`. Work the values out once (a cached array), not per call. Raising the cap later means changing `max_level` and re-fitting `growth` (or adding overrides past the cap).

**Why this shape:** the `level ^ power` part makes each early level cost a lot more than the one before (level 2 → 3 costs twice as much as 1 → 2, then +52%, +38%…), and its effect fades as levels get high. `growth` keeps a steady +3% on top, so late levels still climb, but gently: from about +15% a level around level 10 down to +4% near the cap. A pure exponential did the opposite: +6.4% every level, so the early levels felt flat (10, 11, 12…).

What those numbers give (XP to reach each level, from level 1):

| Level | XP for this level | Total XP |
|---|---|---|
| 2 | 10 | 10 |
| 3 | 21 | 31 |
| 5 | 44 | 107 |
| 10 (D) | 113 | ~530 |
| 20 | 317 | ~2,700 |
| 30 (C) | 643 | ~7,500 |
| 60 (B) | ~3,100 | ~57,000 |
| 90 (A) | ~10,900 | ~248,000 |
| 120 (S) | ~34,000 | ~873,000 |
| 150 (SS) | 100,000 | ~2,750,000 |

About half of all XP is in the last 19 levels. Level 10 (the first class) needs about 530 XP in total. Whether that pace is right depends on enemy XP rewards (`TODO`); it can be tuned with `overrides` or a different curve shape without changing anything that uses it.

**XP from enemies:** each enemy's data gets an `xp_reward` (on the future `EnemyData`/`NpcData`). Whoever lands the killing blow (or the party, **TBD**) gets it. The enemy emits `died(killer)`; the world or combat system passes the reward to the killer's `ExperienceComponent`. Later XP sources (quests, professions) just call `add_xp` too.

### Recording activity

**`ActivityComponent`** (`scripts/components/progression/activity_component.gd`), on the player:

- Keeps counts for the **current window**: `Dictionary[StringName, int]` per `Activity.Kind`.
- `record(kind, key, amount = 1)`: the one way in. Other systems call it through the root script's signal wiring (an enemy's `died`, a quest's `completed`, `StatsComponent` points spent, a skill's `used`).
- `start_new_window()`: moves the counts into `past_windows` (kept for later classes that look at the whole history) and clears them.
- Saved with the character.

**`Activity.Kind`** (enum in `scripts/characters/activity.gd`, like `Stats`): `ENEMY_KILLED`, `WEAPON_USED`, `QUEST_COMPLETED`, `SKILL_USED`, `STAT_POINTS`, `PROFESSION_XP`. New kinds go at the end (saved as numbers, as in Stats.md).

**Keys and tags.** A record is stored under the thing's id **and** each of its tags, so classes can ask about one enemy or a whole family:

| Event | Recorded keys |
|---|---|
| Kill a goblin archer | `ENEMY_KILLED`: `goblin_archer`, `goblin`, `humanoid` |
| Kill an enemy with the rusty dagger | `WEAPON_USED`: `rusty_dagger`, `dagger`, `blade` |
| 3 level points into Physical | `STAT_POINTS`: `physical` +3 (and `strength` etc. once substats are chosen) |
| Finish "Wolves at the Mill" | `QUEST_COMPLETED`: `wolves_at_the_mill`, `hunt` |

This needs `tags: Array[StringName]` on `ItemData`, enemy data, `QuestData` and `SkillData`. It ties into the open "IDs and references" question in Architecture.md: the activity log needs stable string ids.

A weapon counts as "used" when it **kills an enemy** (owner, 2026-12-10): one kill records `ENEMY_KILLED` for the enemy and `WEAPON_USED` for the weapon that landed the killing blow. Hits and time held don't count.

### Class data

**`ClassData`** (`scripts/resources/class_data.gd`, one `.tres` per class in `data/classes/`):

| Field | Meaning |
|---|---|
| `id`, `display_name`, `description`, `icon` | As for items |
| `rarity: Rarity.Tier` | Its tier (fixed per class), from the scale shared with items |
| `conditions: Array[ClassCondition]` | What the player's window must show for this class to be offered, and how well it matches |
| `passives: Array[PassiveEffect]` | What it gives all the time |
| `skills: Array[SkillData]` | Skills learned on taking it. At least one; the editor should warn if empty |
| `bonus_points_per_level` | Extra level-up points on top of the base points (6 a level for levels 11–30, 9 from 31: Stats.md → "Levelling up"). `TODO` values |
| `min_unlock` | Earliest unlock it can appear at (1 = first class, 2 = second…), so advanced classes don't show at level 10 |
| `advances_from: Array[ClassData]` | Classes this one is an upgrade of. From the second unlock on, a class is only offered normally if the current class is in this list. Empty = a first class |
| `reward_only` | Never offered from activity; only granted as a reward (quest, secret). Such a class can ignore `advances_from` |

**Rarity** uses the shared `Rarity.Tier` enum (Common to Mythic, with names and colours in `Rarity`), since the owner fixed the scale and it's the same for items. (This replaces an earlier proposal of a `RarityData` resource per tier.)

**`ClassCatalog`** (`data/classes/class_catalog.tres`): an `Array[ClassData]` of every class. Godot can't reliably list a folder in an exported game, so classes are listed here, the same reason `character_options.tres` lists parts.

### Conditions

**`ClassCondition`** (`scripts/resources/class_conditions/class_condition.gd`) is the base: a `Resource` with `weight`, `required` and one method to override, `evaluate(window) -> float` returning 0 (not met) to 1 (fully met). Variants (CodeStyle.md §9, base class + overrides):

| Variant | Checks | Example |
|---|---|---|
| `ActivityCountCondition` | At least `min_count` of `kind`/`key` | 50 goblin kills |
| `ActivityShareCondition` | `key`'s share of everything of that `kind` is at least `min_share` | 70% of kills were goblins; 80% of kills were made with swords |
| `StatPointsCondition` | Share of level points put into an attribute or substat | 2/3 of points into Physical |
| `PreviousClassCondition` | The current class (or any past class) is one of a list | Blademaster needs Swordsman |
| `QuestCondition` | Completed a specific quest | Raises the score of a related class |

A class's **match score** is the weighted average of its conditions. A class is **eligible** when every `required` condition returns 1 and its score is above a floor (`TODO`). Partial matches matter: a player who killed 40 goblins instead of 50 scores 0.8 on that condition, so niche classes stay in reach without exact thresholds.

The example as data:

```
warrior.tres        rarity Common    conditions: StatPoints(physical, share 0.5, required)
swordsman.tres      rarity Uncommon  conditions: ActivityShare(WEAPON_USED, sword, 0.6, required)
goblin_slayer.tres  rarity Rare      conditions: ActivityShare(ENEMY_KILLED, goblin, 0.6, required),
                                                 ActivityCount(ENEMY_KILLED, goblin, 50, weight 2)
```

### Building the offers

**`ClassOffers`** (`scripts/characters/class_offers.gd`): a static helper (CodeStyle.md §9), `build(window, catalog, current_class, unlock_index, rewards) -> Array[ClassData]`. It holds no state, so it can be tested in the Gym with made-up windows.

Proposed rules (each is a tuning knob, not a decision):

1. Drop the current class, `reward_only` classes, classes whose `min_unlock` is later than this unlock, and (from the second unlock on) classes whose `advances_from` doesn't include the current class.
2. Score the rest; keep the eligible ones.
3. Fill the three slots: the **best match of any rarity**, then the **best match among the rarer half**, then the **best remaining**. This keeps a niche class like Goblin Slayer on the table when the player earned it, instead of being crowded out by broad Common classes.
4. If fewer than three are eligible, top up with **fallback classes**: broad Commons with no required conditions. Every class needs at least three fallback upgrades in its line, so there are always three related choices (`TODO`: content rule to check when classes are written).
5. Ties broken by a random roll; the offer is saved once built (see below), so reloading can't reroll it.
6. **Add the reward classes** on top of the three: any classes the player was granted during the window (see below). With rewards the player sees four or more.

### Reward classes

A large quest or a secret discovery can **grant a class**, which may have nothing to do with the current one (a Swordsman who uncovers a hidden shrine is offered Oracle).

- The quest or secret's data lists `reward_classes: Array[ClassData]`. On completion the root script calls `ClassComponent.add_reward(class_data)`.
- Rewards wait in `ClassComponent.pending_rewards` (saved) until the next unlock, then join the offer as extra options. "Added on if possible": they're extras, never taking one of the three normal slots. If the player picks something else, an unused reward is dropped (**TBD**: or kept for the next unlock?).

### The choice can't be skipped

- When an unlock fires, `ClassComponent` stores the built offer in `pending_offer` (saved with the character) and emits `offer_ready`. The choice screen opens at once.
- Closing, saving and quitting, or exiting doesn't remove it: on load, a waiting `pending_offer` reopens the screen. The offer is the saved one, so quitting can't reroll it.
- While an offer is waiting, **level points can't be spent**. `ClassComponent.has_pending_choice()` is checked by whatever spends points (the levelling UI); the points stay unspent until a class is picked. `StatsComponent` itself doesn't need to know about classes.


**`PassiveEffect`** (`scripts/resources/passives/passive_effect.gd`) is a base `Resource`; variants describe one effect each:

| Variant | Example |
|---|---|
| `SubstatBonusPassive` | +5 Strength |
| `TagDamagePassive` | +15% damage against `goblin` |
| `WeaponTypePassive` | +10% attack speed with `sword` |
| `PointsPerLevelPassive` | +1 level-up point (could replace `bonus_points_per_level`) |

**`ClassComponent`** (`scripts/components/progression/class_component.gd`) holds `current_class: ClassData` and `past_classes: Array[ClassData]` (history, for `PreviousClassCondition` and the UI), `set_class(class_data)` with signal `class_changed(old, new)`, knows the unlock levels (from a `ClassProgression` resource: `unlock_levels: Array[int] = [10, 30, 60, 90, 120, 150]`, the grade thresholds in `Grade.MIN_LEVEL`, to confirm), and answers questions such as `get_substat_bonus(substat)` the way `EquipmentComponent.get_bonus()` does, so `StatsComponent` can add class bonuses the same way it adds gear. Combat-side passives (damage vs tags) wait for the combat system.

### Skills

Skills have their own doc, Skills.md (built 2026-12-14: `SkillData`, `SkillsComponent`, the skill book and the hotbar). What classes need from it:

- **`SkillData`** (`scripts/resources/skill_data.gd`, `data/skills/`): `id`, `name_key` and `description_key` (localized), `icon`, `tags`, and what it does (**TBD** with combat).
- **`SkillsComponent`** (built): the set of learned skills, `learn(skill, source_key)`, signal `learned`. It doesn't care where a skill came from; the source is kept as a localization key for the UI ("Learned from: Swordsman"; for now only "Starting skill").
- **Skill sources**, each its own small data rule calling `learn`:
  - Class: `ClassData.skills`, on taking the class. They're **kept for good**, even after the class is replaced (owner, 2026-12-10).
  - Weapon use: e.g. a `WeaponMasteryData` listing "after N `WEAPON_USED` kills with `sword`, learn Cleave". Uses the activity counts (lifetime, not just the window: **TBD**).
  - Quests: a quest reward lists skills.
- Using a skill records `SKILL_USED` in the activity log, so skills feed back into the next class choice.

### Folders

| What | Where |
|---|---|
| Components | `scripts/components/progression/` (`ExperienceComponent`, `ActivityComponent`, `ClassComponent`, `SkillsComponent`) |
| Resource classes | `scripts/resources/` (`LevelCurve`, `ClassData`, `ClassCatalog`, `ClassProgression`, `SkillData`), with the condition and passive variants in `class_conditions/` and `passives/` subfolders |
| Static helpers and enums | `scripts/characters/` (`Activity`, `ClassOffers`), next to `Stats` |
| Data | `data/progression/`, `data/classes/` (+ `rarities/`), `data/skills/` |
| Class choice screen | `scenes/ui/class_choice_screen.tscn`, `scripts/ui/class_choice_screen.gd` |

### Trying it in the Gym (later)

A `Mechanics/ClassTraining` debug mechanic: buttons to fake kills of a tagged enemy, weapon hits and level points, a key to jump to the next unlock level, and the offer screen showing each class's score so the conditions can be tuned.

## Open questions (TBD)

- **Unlock levels:** confirm a class unlocks at every grade threshold (10, 30, 60, 90, 120, 150).
- **Curve pace:** enemy XP rewards, and whether level 10 at about 530 total XP feels right; hours of play per unlock.
- **More levels while choosing:** can the player keep gaining XP and levels while the choice is waiting (assumed yes, points just bank up)? Can they move or fight at all, or is the game paused on the screen?
- **Unused reward classes:** dropped or kept for the next unlock? What if a reward arrives right after an unlock: does it wait up to 20 levels?
- **"If possible" for rewards:** is there a cap on extra options shown at once?
- **XP sharing:** killing blow only, damage share, or party split.
- **Does the player see why** a class was offered (e.g. "Because you killed 73 goblins"), or is it a surprise? Should rarity be shown before choosing?
- **What counts for professions:** profession XP, items crafted, or actions taken.
- **Window edges:** does a level-10 window count everything up to the unlock moment, and does activity between reaching level 10 and choosing count for the next window?
- **Lifetime history:** can late classes look at all past windows (e.g. "killed 1,000 goblins across your life")?
- **Class points per level:** how many extra points each class gives (Stats.md open question), whether rarer classes give more, and whether points already given by a past class stay (assumed yes: spent points are base stats).
- **Enemy, item and quest ids and tags:** needs the Architecture.md "IDs and references" decision.
- **Respec:** can a class ever be changed outside an unlock?
- **NPCs:** do enemies and NPCs have classes too (data only, no activity log)?
