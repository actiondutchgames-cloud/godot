# Sound generator

Builds every placeholder sound in the game into `assets/audio/` (guide: `Documentation/Audio.md`).

**Needs:** Python 3.10+ and numpy (`pip install numpy`).

Run from the project folder:

```
python tools/sound_gen/build_sounds.py              # every sound
python tools/sound_gen/build_sounds.py footstep     # only files whose names contain "footstep"
```

Files listed in `hand_made.txt` (sounds a person made or recorded) are never overwritten.
