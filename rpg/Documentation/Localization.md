# Localization

How player-facing text works in Weros. **Rule (owner, 2026-12-11): every piece of player-facing text is a key in the localization database.** Data and scripts store keys, never words; the text is looked up in the player's language when it's shown. English is the default; French is the first other language (a proof of concept).

## The pieces

| Piece | Where | What it does |
|---|---|---|
| Tables | `data/localization/*.csv` | The database. One row per key, one column per language (`keys,en,fr`). |
| `LocalizationDB` | `scripts/utils/localization_db.gd` | `localize(key)` and `localize_format(key, values)`. Loads the tables, picks and saves the language. Static, no autoload. |
| `GameSettings` | `scripts/utils/game_settings.gd` | Saves settings in `user://settings.cfg` (only `language` so far). |
| `LocalizedLabel`, `LocalizedButton` | `scripts/ui/` | A `Label` / `Button` with a `key` (and `tooltip_key`) that updates itself when the language changes. Use them for fixed text in scenes. |
| `UiStyle.make_localized_label()` | `scripts/ui/ui_style.gd` | Builds a styled `LocalizedLabel` from code. |
| Pause menu | `scenes/ui/pause_menu.tscn` (`PauseMenu`), `scenes/ui/settings_panel.tscn` (`SettingsPanel`) | Esc: Resume / Settings / Quit. Settings has the language dropdown. |

The tables are Godot CSV translations: the editor imports each one into a `.translation` file per language (`ui.en.translation`, `ui.fr.translation`…) next to the CSV. `LocalizationDB` loads those into Godot's `TranslationServer` the first time it's used, so **open the project in the editor after changing a CSV** so it re-imports. Nothing is registered in `project.godot`. The `.translation` files are generated, so they're in `.gitignore`; commit the CSVs (and their `.csv.import` files).

## Using it

```gdscript
# Plain text. (The user's example `LocalizationDB.Localize(itemData.name)`, in GDScript style.)
var title := LocalizationDB.localize(&"ui.inventory.title")
var item_name := item.get_display_name()          # = LocalizationDB.localize(item.name_key)

# Text with numbers or names in it: {placeholders}, so each language can order the words.
LocalizationDB.localize_format(&"ui.character.level_line", {"level": 3})   # "Level 3" / "Niveau 3"
```

- **Keys** are `StringName` literals (`&"..."`), lowercase, dot-separated by area: `ui.<screen>.<thing>`, `stat.<name>`, `rarity.<tier>`, `equip_slot.<slot>`, `item_type.<type>`, `item_category.<category>`, `item.<id>.name` / `item.<id>.description`, `gym.<thing>`.
- **Data holds keys.** `ItemData.name_key` / `description_key` (`&"item.iron_sword.name"`); `InteractableComponent.prompt`, `Door.open_prompt` / `close_prompt` are keys; the name tables (`Stats.NAMES`, `Rarity.NAMES`, `EquipmentComponent.SLOT_NAMES`, `ItemData.EQUIP_TYPE_NAMES`…) map to keys. Whatever **shows** the text localizes it.
- **Placeholders, not concatenation.** Never build a sentence with `"%s %s"` or `+`: word order differs between languages (English "Uncommon One Handed Weapon", French "Arme à une main (Peu commun)"). Put the whole line in the table with `{name}` placeholders.
- **Not localized:** key names shown in prompts ("F"), grade letters (F…SSS), numbers, and each language's own name in the dropdown (read from the `language.name` key of that language, so it always shows "Français", never "French").
- **Missing key:** `localize()` returns the key itself and warns once, so it's visible on screen.
- **Missing translation:** a key with no French text falls back to English (Godot's fallback locale, `en`). An empty cell is still text, so copy the English into a cell you haven't translated rather than leaving it blank.

## Changing language

`LocalizationDB.set_language(&"fr")` switches `TranslationServer`'s locale and saves the choice; the game starts in the saved language next time (English on a first run, whatever the OS language). Godot then sends every node `NOTIFICATION_TRANSLATION_CHANGED`, and that is how open UI updates:

- `LocalizedLabel` / `LocalizedButton` / `ItemSlot` update their own text.
- `ItemScreen` (inventory and character screens) re-runs `_refresh()` and the open tooltip; `InventoryScreen` also resets the search placeholder.
- The Gym rebuilds its help panel and status line; the Interaction mechanic redraws its prompt; the Inventory mechanic re-sets the character name and level line.

A script that sets text from code must do the same: handle `NOTIFICATION_TRANSLATION_CHANGED` and set its text again. The notification also arrives when a node enters the tree, before `_ready()`, so guard with `is_node_ready()` when the handler uses `@onready` nodes. Text built fresh each time it's shown (tooltips) needs nothing extra.

## Windows never resize, in any language

Translations are often longer (French ~20–30%). Following the windows-never-resize rule (Items.md), text inside a fixed window must not widen it:
- Stat names and section titles on the character screen clip (with "…") instead of growing the row.
- The pause menu and settings boxes have a fixed size (320×220) and their buttons and labels clip.
- Pick translations that fit small spots: empty equipment slot labels are drawn at 9 px in a 48 px slot, so French uses short words ("Main dr.", "Bijou").

Tested 2026-12-11 in Godot 4.7: the inventory and character windows keep the same size in English and French.

## Adding things

- **New text:** add a row to the right table (`ui.csv` for UI, `items.csv` for item text, `skills.csv` for skill names, descriptions and sources, `gym.csv` for the Gym), fill every language column, and use the key in code or in a `LocalizedLabel`.
- **New item:** its `.tres` sets `name_key = &"item.<id>.name"` and `description_key = &"item.<id>.description"`, with both rows in `items.csv`.
- **New skill:** its `.tres` sets `name_key = &"skill.<id>.name"` and `description_key = &"skill.<id>.description"`, with both rows in `skills.csv` (Skills.md).
- **New table:** add the CSV in `data/localization/` and its name to `LocalizationDB.TABLES`.
- **New language:** add a column to every table (header = locale code, e.g. `de`), fill `language.name` with the language's own name, and add the code to `LocalizationDB.LANGUAGES`. It then shows in the settings dropdown.

## Rich text

Dialogue lines can colour important words with short tags, turned into BBCode by `RichText.to_bbcode()` (`scripts/utils/rich_text.gd`) and shown in a `RichTextLabel` (the NPC speech bubble does this):

| Tag | Colour | For |
|---|---|---|
| `[quest]...[/quest]` | gold (`UiStyle.COLOR_GOLD`) | a quest's name |
| `[item]...[/item]` | pale blue | an item |
| `[place]...[/place]` | green | a place |

Godot's own BBCode (`[b]`, `[i]`, `[color=#hex]`) works too. Translators keep the tags around the matching words. A line with a comma needs quotes in the CSV. Adding a tag: one entry in `RichText.TAG_COLORS`, and a row here.

## Open questions

- **Translation workflow:** who translates, and whether to add a context/notes column for translators (Godot skips columns whose header starts with `_`; not tried yet).
- **Fonts:** Godot's default font covers French accents. Languages with other scripts (Cyrillic, CJK) will need a font with those glyphs.
- **Plurals and gender:** "+1 bag slots" and French adjective agreement aren't handled; the French kind line puts rarity in brackets to avoid agreement. Decide when a language needs it (Godot supports plural forms through PO files, not CSV).
- **Not converted yet:** the character customization option names in `character_options.tres` (generated by `tools/sprite_gen/build_options.py`) and the two developer test scenes (`character_creator_test`, the superseded `grid_movement_test`). They aren't shown to players yet; convert them when the real character creator is built.
