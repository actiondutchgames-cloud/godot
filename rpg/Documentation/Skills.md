# Skills, the skill book and the hotbar

How the player's skills are stored and shown: the skill book (K), the hotbar at the bottom of the screen and the player frame in the top left. What a skill *does* is not designed yet (see "Open questions"). How skills are earned is in Classes.md → "Skills".

## At a glance

| Piece | Script / scene | What it does |
|---|---|---|
| `SkillData` | `scripts/resources/skill_data.gd`, one `.tres` per skill in `data/skills/` | A skill's data: `id`, `name_key` and `description_key` (localization keys, `skills.csv`), `icon` (16×16), `tags`, `use_sound` (Sounds id played at the character when used). `get_display_name()`, `get_description()` |
| `SkillsComponent` | `scripts/components/progression/skills_component.gd` | On a character: the learned skills, in the order learned. `learn(skill, source_key)` (false if already known), `has()`, `get_count()`, `get_skill(index)`, `get_source_key(skill)`; signal `learned`. `starting_skills` (export) are learned in `_ready()` with the source "Starting skill" (`skill_source.starting`) |
| `HotbarComponent` | `scripts/components/combat/hotbar_component.gd` | On a character: which skill sits in each hotbar slot (`slot_count`, 12). Only learned skills can be placed (`can_hold`). `set_slot()`, `swap()`, `use(index)`; signals `changed(index)`, `used(skill)` |
| Skill book | `scenes/ui/skill_screen.tscn` (`SkillScreen`) | The window K opens: the learned skills in two columns, 12 to a page, each an icon, its name and where it came from; page arrows and "Page 1 of 1" at the bottom |
| Hotbar | `scenes/ui/hotbar.tscn` (`Hotbar`) | The row of slots at the bottom middle of the screen, drawn from a `HotbarComponent` |
| Player frame | `scenes/ui/player_frame.tscn` (`PlayerFrame`) | Top left: a portrait (the character's head, with what they wear), their name, a health bar and a mana bar |
| `SkillSlot` | `scripts/ui/skill_slot.gd` | One square slot holding a skill icon, used by the book (`Kind.BOOK`) and the hotbar (`Kind.HOTBAR`). Drag source and drop target, click and hover signals, `flash()` when used |
| `SkillEntry` | `scripts/ui/skill_entry.gd` | One row of the book: slot + name + source |
| `SkillTooltip` | `scripts/ui/skill_tooltip.gd` | The skill's card: name, source, description and a hint line. Same look and width as the item tooltip (`ItemTooltip.make_style()`) |
| `StatBar` | `scripts/ui/stat_bar.gd` | A bar with "current / max" on it, for health and mana |

`GameWindow` (`scripts/ui/game_window.gd`) is the base of every window the player can open and drag: the skill book and both item screens (`ItemScreen` extends it). It plays the open and close sounds, moves the window by its title area, keeps it on screen, and calls `_update_text()` when the language changes. Slot drawing (frame, icon, drag preview) is shared in `UiStyle`, so item slots and skill slots look the same.

## Using them

- **K** opens or closes the skill book (Gym, `Mechanics/Inventory`). Esc closes it with the other windows; the Gym is dimmed and paused while it's open, like the inventory.
- Hover over a skill to see its card beside the book. Drag a skill from the book onto the hotbar to place it.
- On the hotbar: click a slot or press its key (1–9, 0, -, =) to use the skill (it flashes and the skill's sound plays at the player; nothing else happens yet), drag a skill to another slot to swap, drag it off the bar to clear the slot (letting go on its own slot keeps it there).
- The player frame's portrait is the character's south-facing head (`CharacterSheet.get_portrait()` and `HEAD_REGION`), rebaked whenever their look changes (`EquipmentLook.look_changed`), so a new helmet shows straight away.

## Test skill

| Skill | File | Icon | Notes |
|---|---|---|---|
| Kick | `data/skills/kick.tres` | `assets/sprites/skills/skill_kick.png` (`build_skill_icons.py`) | The Gym player starts with it (`Player/Skills.starting_skills`). Using it plays `sfx_skill_kick` (leg whoosh and boot thud) and does nothing else yet. Description text is a placeholder (TODO) |

### Adding a skill

1. Add `skill.<id>.name` and `skill.<id>.description` to `data/localization/skills.csv` (every language column).
2. Draw its 16×16 icon: add it to `tools/sprite_gen/build_skill_icons.py` (saved as `assets/sprites/skills/skill_<id>.png`), or have an artist draw it. List it in ArtAssets.md.
3. Give it a sound: add `sfx_skill_<id>` to `tools/sound_gen/build_sounds.py` and `Sounds.SOUNDS`, list it in Audio.md (every feature gets a sound).
4. Make `data/skills/<id>.tres` (`SkillData`), with the keys, the icon and `use_sound`.
5. To try it in the Gym, add it to `Player/Skills` → `starting_skills`.

## Working choices (to confirm)

These were Claude's choices while building the first version (2026-12-14). Change any of them freely.

- The hotbar has **12 slots**, used with **1–9, 0, - and =** (owner, 2026-12-14: debug keys moved to the cheat menu, freeing the number row). Physical keys, so the same row on any layout; each slot shows its key as printed in the player's layout. The Gym's `Hud` mechanic reads them (`Hud.HOTBAR_KEYS`); real input actions are still open.
- **Kick's description** ("A quick kick at the enemy in front of you.") is a placeholder.
- **Health and mana in the player frame:** health follows a `HealthComponent` when the player has one (the Gym's player doesn't yet), otherwise it shows full health from `StatsComponent.max_health`. Mana is always full from `max_mana`, as nothing spends mana yet.
- The book has **no side tabs** (one per class or school, as in the reference) until there's more than one kind of skill.
- Sounds (owner, 2026-12-14: every feature gets its own): the book opens and closes with `ui_skillbook_open` / `_close`, turns pages with `ui_page_turn`, placing a skill on the hotbar plays `ui_skill_place`, and Kick plays `sfx_skill_kick` at the player when used (`SkillData.use_sound`). Audio.md.
- The player's name in the frame is the Gym's placeholder (`gym.character_name`, "Adventurer"), shared with the character screen through `GymContext.character_name_key`.

## Open questions (TBD)

- What using a skill does: cost (mana, cooldown), range, targeting, animation, and how it goes over the network (Combat.md, Netcode.md).
- Hotbar keys as input actions (rebindable), slot count, more than one bar.
- Whether the hotbar layout and learned skills are saved, and where.
- Whether the book gets tabs (per class, per weapon) and ranks, like the reference.
- The player's real health and mana (Combat.md → open questions).
