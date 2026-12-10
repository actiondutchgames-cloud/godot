# Weros

An indie 2.5D RPG with tactical grid combat — real-time movement and action — built in Godot.

> Premise: _TBD_

## Tech

- Godot 4.7
- GDScript
- 2.5D (2D at heart, with 3D elements and 3D space where useful)

## Getting started

1. Install Godot 4.7.
2. Open Godot, choose **Import**, and select `project.godot` in this folder.

## Project structure

```
scenes/          Scenes (.tscn): npcs/, items/, ...
data/            Data resources (.tres): npcs/, items/, quests/
scripts/         GDScript; scripts/resources/ holds the Resource classes
Documentation/   Design and technical docs
.claude/         Claude settings and skills
CLAUDE.md        Instructions Claude reads at the start of every session
```

Every NPC and item is its own scene, with all of its data in a matching `.tres` file. Quests are data only. See `Documentation/Architecture.md`.

## Working with Claude

`CLAUDE.md` holds the project rules Claude follows. Repeatable workflows are skills in `.claude/skills/`:

| Command | What it does |
|---|---|
| `/create-npc <name>` | Creates `scenes/npcs/<name>.tscn` and `data/npcs/<name>.tres` |
| `/create-item <name>` | Creates `scenes/items/<name>.tscn` and `data/items/<name>.tres` |
| `/create-quest <name>` | Creates `data/quests/<name>.tres` |

To add a skill, create `.claude/skills/<skill-name>/SKILL.md`.

## Documentation

- [Architecture](Documentation/Architecture.md) — folder layout, data pattern, scene structure, autoloads
- [Code Style](Documentation/CodeStyle.md) — GDScript conventions
- [Art Style](Documentation/ArtStyle.md) — overall pixel art style and colour palette
- [Character Art](Documentation/CharacterArt.md) — character sprites, 8 directions, walk/run animation, customization parts, sprite generator
- [Character Controller](Documentation/CharacterController.md) — tile-to-tile 8-direction movement
- [World](Documentation/World.md) — the tile grid and open world-building questions
