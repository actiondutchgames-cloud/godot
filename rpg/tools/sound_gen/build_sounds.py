"""Builds every placeholder sound in the game: footsteps, doors, weapons, skills, UI, weather ambience.

Run from anywhere:  python tools/sound_gen/build_sounds.py [part_of_a_name ...]
With names, only the sounds whose file name contains one of them are rebuilt
(e.g. `footstep` or `amb_rain`). Writes 16-bit mono WAVs into assets/audio/ (sfx/, ui/,
ambience/), skipping any file listed in tools/sound_gen/hand_made.txt.

Every sound is synthesised (sfxr-style: oscillators, noise, envelopes, pitch sweeps, filters),
from a fixed seed, so rebuilding gives the same files. Loops carry a WAV loop marker that
Godot's importer picks up, and are built to join with no seam.

Names follow <type>_<subject>[_<variant>]_<NN>.wav (Documentation/Audio.md). The game finds
variants by number (_01, _02...) and picks one at random, so adding a _05 file to a set is
all it takes to add a variant. Used in Godot through Sounds (scripts/audio/sounds.gd) and
AmbiencePlayer (scripts/audio/ambience_player.gd).
Needs Python 3.10+ and numpy (pip install numpy).
"""
import sys
from pathlib import Path

import numpy as np

import sound_lock
import synth as s

PROJECT = Path(__file__).resolve().parents[2]
OUT = PROJECT / "assets" / "audio"

# Loudness targets. One-shots are peak-normalized; loops by average loudness. The game sets
# each sound's final volume (Sounds.SOUNDS), so these only keep files in a sane range.
ONE_SHOT_PEAK_DB = -3.0
LOOP_RMS_DB = -22.0


# --- Footsteps ---------------------------------------------------------------------------------
# Each surface has its own character: grass a soft crunchy rustle, dirt a dull thud with grit,
# stone a hard tap with a little ring, wood a hollow knock.

def footstep_grass(r, i):
    n = s.silence(0.22)
    for k in range(r.integers(4, 7)):
        blade = s.white(0.03, r) * s.decay(0.03, 0.006)
        s.place(n, s.one_shot_filter(blade, "band", 2200, 7000), 0.005 + k * r.uniform(0.008, 0.02),
                r.uniform(0.4, 1.0))
    body = s.one_shot_filter(s.white(0.12, r), "low", 700) * s.decay(0.12, 0.02)
    thump = s.sine(s.exp_sweep(110, 60, 0.08)) * s.decay(0.08, 0.02)
    return s.mix(n * 0.8, body * 0.6, thump * 0.35)


def footstep_dirt(r, i):
    thump = s.sine(s.exp_sweep(140 + 15 * i, 55, 0.12)) * s.decay(0.12, 0.025)
    body = s.one_shot_filter(s.white(0.16, r), "low", 500 + 60 * i) * s.decay(0.16, 0.03)
    grit = s.silence(0.18)
    for k in range(r.integers(5, 9)):
        g = s.white(0.004, r)
        s.place(grit, s.one_shot_filter(g, "band", 1500, 5000), r.uniform(0.0, 0.08),
                r.uniform(0.2, 0.5))
    return s.mix(thump * 0.8, body * 0.9, grit * 0.5)


def footstep_stone(r, i):
    click = s.one_shot_filter(s.white(0.01, r), "band", 1800, 9000) * s.decay(0.01, 0.002)
    ring = s.metal([900 + 80 * i, 2300 + 150 * i, 3900], 0.12, [0.012, 0.008, 0.005], r)
    heel = s.sine(s.exp_sweep(180, 90, 0.06)) * s.decay(0.06, 0.012)
    scrape = s.one_shot_filter(s.white(0.08, r), "band", 2500, 8000) * s.swell(0.08, 0.3) * 0.15
    return s.mix(click, ring * 0.6, heel * 0.6, s.place(s.silence(0.12), scrape, 0.015))


def footstep_wood(r, i):
    base = 150 + 18 * i
    hollow = s.knock([base, base * 2.4, base * 4.1], 0.2, 0.03, r, click=0.6)
    creak = s.one_shot_filter(s.white(0.05, r), "peak", 900 + 100 * i, q=4) * s.decay(0.05, 0.015)
    return s.mix(hollow, creak * 0.3)


def land(r, i):
    """Feet hitting the ground after a drop: a heavier, lower thud than a step."""
    thump = s.sine(s.exp_sweep(120, 40, 0.25)) * s.decay(0.25, 0.05)
    body = s.one_shot_filter(s.white(0.25, r), "low", 400) * s.decay(0.25, 0.04)
    scuff = s.one_shot_filter(s.white(0.12, r), "band", 1200, 5000) * s.decay(0.12, 0.03)
    return s.mix(thump, body * 0.8, scuff * 0.25)


# --- Movement ----------------------------------------------------------------------------------

def whoosh(seconds, r, low, high, peak_at=0.5):
    """Air rushing past: noise through a band that slides up then down."""
    noise = s.white(seconds, r)
    rise = s.lowpass_sweep(noise, low, high)
    shaped = s.one_shot_filter(rise, "high", low * 0.5) * s.swell(seconds, peak_at, 1.5)
    return shaped


def jump_off(r, i):
    """Leaping off a ledge: a quick whoosh and a cloth flap."""
    air = whoosh(0.35, r, 400, 3000, 0.35)
    flap = s.one_shot_filter(s.white(0.08, r), "band", 300, 1500) * s.decay(0.08, 0.02)
    return s.mix(air, s.place(s.silence(0.35), flap * 0.5, 0.02))


def dodge_roll(r, i):
    """A dodge roll: a fast whoosh, cloth tumbling, and a soft bump as the roll comes round."""
    air = whoosh(0.36, r, 600 + 150 * i, 4000, 0.3)
    tumble = s.silence(0.4)
    for k in range(3):
        rustle = s.one_shot_filter(s.white(0.07, r), "band", 500, 3000) * s.swell(0.07, 0.3)
        s.place(tumble, rustle, 0.05 + 0.09 * k, 0.5)
    bump = s.sine(s.exp_sweep(110, 55, 0.1)) * s.decay(0.1, 0.02)
    return s.mix(air, tumble, s.place(s.silence(0.4), bump * 0.6, 0.24))


# --- Items -------------------------------------------------------------------------------------

def item_pickup(r, i):
    """Picking an item up: a bright two-note pluck, rising, with a sparkle."""
    a = s.note(81, 0.12, "pluck")
    b = s.note(88, 0.3, "pluck")
    sparkle = s.metal([5200, 6900, 8100], 0.3, [0.05, 0.04, 0.03], r) * 0.25
    grab = s.one_shot_filter(s.white(0.04, r), "band", 600, 3000) * s.decay(0.04, 0.01) * 0.4
    return s.mix(grab, a * 0.6, s.place(s.silence(0.4), b * 0.7, 0.07), s.place(s.silence(0.4), sparkle, 0.07))


def item_bag_full(r, i):
    """The bag is full: two dull, low bonks."""
    out = s.silence(0.3)
    for k, f in enumerate((220, 165)):
        bonk = s.triangle(s.exp_sweep(f, f * 0.8, 0.12)) * s.decay(0.12, 0.03)
        s.place(out, s.one_shot_filter(bonk, "low", 900), k * 0.11)
    return out


def quest_item_shimmer(r, i):
    """Loop: a soft magical hum and twinkle around a quest item on the ground (4 s)."""
    seconds = 4.0
    t = s.times(seconds)
    # Tremolo and drones whose cycles fit the loop exactly, so it joins with no seam.
    hum = sum(np.sin(2 * np.pi * f * t) for f in (440.0, 659.25, 880.0)) / 3
    hum *= 0.6 + 0.4 * np.sin(2 * np.pi * 0.5 * t)
    twinkles = np.zeros_like(t)
    for k in range(10):
        f = r.choice([1760.0, 2093.0, 2637.0, 3136.0])
        tw = np.sin(2 * np.pi * f * s.times(0.4)) * s.decay(0.4, 0.08)
        s.place(twinkles, tw, k * seconds / 10 + r.uniform(0, 0.2), r.uniform(0.2, 0.6), wrap=True)
    return hum * 0.5 + twinkles * 0.5


# --- Weapons coming out and going away ---------------------------------------------------------

def blade_scrape(seconds, r, low, high, rise=True):
    """Steel sliding along a scabbard: bright noise through a moving resonance, plus ring."""
    noise = s.white(seconds, r)
    centre = s.exp_sweep(low, high, seconds) if rise else s.exp_sweep(high, low, seconds)
    out = np.zeros_like(noise)
    pieces = 20
    edges = np.linspace(0, len(noise), pieces + 1).astype(int)
    for k in range(pieces):
        a, b = edges[k], edges[k + 1]
        out[a:b] = s.one_shot_filter(noise[a:b], "peak", float(centre[(a + b) // 2]), q=6, tail=0.01)
    return out


def draw_sword(r, i):
    """Unsheathing a sword: a rising steel scrape ending in a ringing shing."""
    scrape = blade_scrape(0.32, r, 2000, 5500) * s.swell(0.32, 0.8, 1.0)
    ring = s.metal([2350, 3720, 5180, 6900], 0.7, [0.25, 0.18, 0.12, 0.08], r)
    out = s.silence(0.9)
    s.place(out, scrape, 0.0, 0.8)
    s.place(out, ring, 0.28, 0.7)
    return out


def sheathe_sword(r, i):
    """Putting a sword away: a falling scrape and a click as the hilt meets the scabbard."""
    scrape = blade_scrape(0.3, r, 1800, 4800, rise=False) * s.swell(0.3, 0.3, 1.0)
    click = s.knock([900, 2100], 0.1, 0.02, r, click=0.8)
    out = s.silence(0.45)
    s.place(out, scrape, 0.0, 0.8)
    s.place(out, click, 0.29, 0.9)
    return out


def draw_dagger(r, i):
    """A dagger out: a short, high, quick shing."""
    scrape = blade_scrape(0.14, r, 3500, 7000) * s.swell(0.14, 0.8, 1.0)
    ring = s.metal([3900, 5600, 7800], 0.4, [0.12, 0.08, 0.05], r)
    out = s.silence(0.5)
    s.place(out, scrape, 0.0, 0.8)
    s.place(out, ring, 0.12, 0.6)
    return out


def draw_bow(r, i):
    """A bow taken off the back: a wooden creak and a little string twang."""
    creak = s.one_shot_filter(s.saw(s.sweep(90, 70, 0.15) * (1 + 0.1 * s.white(0.15, r))),
                              "band", 400, 2000) * s.swell(0.15, 0.5) * 0.4
    twang = s.pluck(196.0, 0.7, r, brightness=0.7, damping=0.997)
    twang *= s.decay(0.7, 0.18)
    # The string's pitch sags a touch, like it's just been plucked loose.
    out = s.silence(0.8)
    s.place(out, creak, 0.0)
    s.place(out, twang, 0.12, 0.9)
    return out


def draw_blunt(r, i):
    """A club or mace hefted: a leather strap slapping free and a wooden thump in the hand."""
    slap = s.one_shot_filter(s.white(0.05, r), "band", 700, 4000) * s.decay(0.05, 0.01)
    thump = s.knock([110, 240, 410], 0.25, 0.04, r, click=0.3)
    air = whoosh(0.18, r, 300, 1500, 0.6) * 0.4
    out = s.silence(0.4)
    s.place(out, slap, 0.0)
    s.place(out, air, 0.02)
    s.place(out, thump, 0.16)
    return out


def draw_spear(r, i):
    """A spear or staff swung round: a long whoosh and a wooden rattle."""
    air = whoosh(0.35, r, 250, 2000, 0.55)
    rattle = s.knock([180, 430, 780], 0.15, 0.02, r, click=0.5)
    out = s.silence(0.5)
    s.place(out, air, 0.0)
    s.place(out, rattle, 0.3, 0.8)
    return out


def draw_magic(r, i):
    """A wand or spellbook readied: a quick rising shimmer of bell tones."""
    out = s.silence(0.9)
    for k, m in enumerate((76, 81, 85, 88, 93)):
        s.place(out, s.note(m, 0.45, "bell"), k * 0.06, 0.4)
    swish = whoosh(0.3, r, 2000, 9000, 0.6) * 0.2
    return s.mix(out, swish)


def draw_shield(r, i):
    """A shield swung onto the arm: a strap creak and a hollow wooden clunk."""
    strap = s.one_shot_filter(s.white(0.08, r), "peak", 1200, q=3) * s.swell(0.08, 0.5)
    clunk = s.knock([95, 210, 380, 620], 0.3, 0.05, r, click=0.6)
    out = s.silence(0.4)
    s.place(out, strap, 0.0, 0.5)
    s.place(out, clunk, 0.07)
    return out


def stow(r, i):
    """Anything but a sword put away: a soft leather rustle and a light thump on the back."""
    rustle = s.one_shot_filter(s.white(0.18, r), "band", 600, 3500) * s.swell(0.18, 0.4)
    thump = s.sine(s.exp_sweep(160, 80, 0.08)) * s.decay(0.08, 0.02)
    out = s.silence(0.3)
    s.place(out, rustle, 0.0, 0.6)
    s.place(out, thump, 0.15, 0.7)
    return out


# --- Attacks --------------------------------------------------------------------------------

def weapon_swing(r, i):
    """An auto attack: a short, sharp whoosh of a weapon cutting the air."""
    air = whoosh(0.22, r, 500 + 200 * i, 5000 - 500 * i, 0.4)
    out = s.silence(0.3)
    s.place(out, air, 0.0)
    return out


def hit_straw(r, i):
    """A weapon striking a straw training dummy: a dull thump and a dry straw rustle."""
    thump = s.sine(s.exp_sweep(150 - 15 * i, 70, 0.12)) * s.decay(0.12, 0.03)
    body = s.knock([120, 260, 470], 0.18, 0.03, r, click=0.4)
    straw = s.one_shot_filter(s.white(0.16, r), "band", 1500, 6000) * s.decay(0.16, 0.04)
    return s.mix(thump * 0.8, body * 0.6, straw * 0.5)


# --- Skills ------------------------------------------------------------------------------------

def skill_kick(r, i):
    """Kick: a quick leg whoosh, a cloth snap and a solid boot thud at the end."""
    air = whoosh(0.2, r, 500 + 100 * i, 3500, 0.55)
    snap = s.one_shot_filter(s.white(0.05, r), "band", 600, 2500) * s.decay(0.05, 0.01)
    thud = s.sine(s.exp_sweep(170 - 15 * i, 60, 0.14)) * s.decay(0.14, 0.03)
    body = s.knock([150, 330], 0.14, 0.025, r, click=0.7)
    out = s.silence(0.4)
    s.place(out, air, 0.0, 0.8)
    s.place(out, snap, 0.1, 0.4)
    s.place(out, thud, 0.17, 0.9)
    s.place(out, body, 0.17, 0.6)
    return out


# --- Doors and gates ---------------------------------------------------------------------------
# A door: a deep hinge creak and a heavy wooden thud when it shuts. A gate: a metal latch
# clink and the lighter rattle of a fence panel, so the two never sound alike.

def creak(seconds, r, f_start, f_end, roughness=0.25):
    """A hinge creak: a buzzy tone wandering in pitch, through a couple of body resonances."""
    jitter = s.one_shot_filter(s.white(seconds, r), "low", 30) * 8
    f = s.sweep(f_start, f_end, seconds) * (1 + roughness * jitter)
    tone = s.saw(np.maximum(f, 20))
    return s.formants(tone, [(800, 5, 1.0), (1700, 6, 0.6), (3100, 8, 0.3)])


def door_open(r, i):
    latch = s.knock([1300, 2900], 0.08, 0.012, r, click=0.9)
    hinge = creak(0.5, r, 210, 150) * s.swell(0.5, 0.3, 1.0)
    out = s.silence(0.6)
    s.place(out, latch, 0.0, 0.6)
    s.place(out, hinge, 0.04, 0.5)
    return out


def door_close(r, i):
    hinge = creak(0.22, r, 160, 220) * s.swell(0.22, 0.6, 1.0)
    thud = s.knock([75, 160, 290], 0.45, 0.06, r, click=0.7)
    boom = s.one_shot_filter(s.white(0.3, r), "low", 300) * s.decay(0.3, 0.05)
    out = s.silence(0.7)
    s.place(out, hinge, 0.0, 0.4)
    s.place(out, thud, 0.2)
    s.place(out, boom, 0.2, 0.6)
    return out


def gate_open(r, i):
    latch = s.metal([2600, 4100, 5900], 0.25, [0.06, 0.04, 0.03], r)
    lift = s.knock([600, 1400], 0.06, 0.01, r, click=0.8)
    hinge = creak(0.28, r, 420, 340, 0.35) * s.swell(0.28, 0.4, 1.0)
    rattle = s.silence(0.3)
    for k in range(3):
        s.place(rattle, s.knock([350, 820], 0.06, 0.012, r, click=0.4), 0.05 + 0.06 * k, 0.4)
    out = s.silence(0.55)
    s.place(out, lift, 0.0, 0.7)
    s.place(out, latch, 0.01, 0.6)
    s.place(out, hinge, 0.08, 0.35)
    s.place(out, rattle, 0.12)
    return out


def gate_close(r, i):
    hinge = creak(0.2, r, 330, 430, 0.35) * s.swell(0.2, 0.6, 1.0)
    knock = s.knock([300, 720, 1250], 0.15, 0.025, r, click=0.6)
    clack = s.metal([2900, 4400, 6300], 0.3, [0.07, 0.05, 0.03], r)
    out = s.silence(0.55)
    s.place(out, hinge, 0.0, 0.35)
    s.place(out, knock, 0.2)
    s.place(out, clack, 0.22, 0.7)
    return out


# --- Umbrella ----------------------------------------------------------------------------------

def umbrella_open(r, i):
    """Opening an umbrella: a fabric swish and the 'fwump' of the canopy catching air."""
    swish = whoosh(0.22, r, 800, 5000, 0.7) * 0.6
    fwump = s.one_shot_filter(s.white(0.18, r), "low", 350) * s.decay(0.18, 0.04)
    pop = s.sine(s.exp_sweep(180, 70, 0.1)) * s.decay(0.1, 0.02)
    out = s.silence(0.45)
    s.place(out, swish, 0.0)
    s.place(out, fwump, 0.2, 0.9)
    s.place(out, pop, 0.2, 0.5)
    return out


def umbrella_close(r, i):
    """Closing an umbrella: fabric folding in and a little snap of the catch."""
    fold = s.one_shot_filter(s.white(0.25, r), "band", 500, 4000) * s.swell(0.25, 0.3)
    snap = s.knock([1600, 3300], 0.06, 0.008, r, click=1.0)
    out = s.silence(0.4)
    s.place(out, fold, 0.0, 0.7)
    s.place(out, snap, 0.27)
    return out


# --- NPC voices --------------------------------------------------------------------------------
# A soft babble of syllables, not words: buzzy voice pulses through vowel formants with a
# little pitch contour. The game raises or lowers the pitch per character.

VOWELS = [  # (first formant, second formant)
    (730, 1090), (530, 1840), (270, 2290), (570, 840), (300, 870), (660, 1700),
]


def npc_voice(r, i):
    syllables = int(r.integers(3, 7))
    out = s.silence(0.12 * syllables + 0.15)
    at = 0.0
    base = 150.0
    for k in range(syllables):
        length = r.uniform(0.06, 0.11)
        f1, f2 = VOWELS[int(r.integers(len(VOWELS)))]
        pitch = base * r.uniform(0.9, 1.2) * (1.08 if k == 0 else 1.0) * (0.92 if k == syllables - 1 else 1.0)
        f0 = s.sweep(pitch, pitch * r.uniform(0.9, 1.08), length)
        voice = s.saw(f0)
        syllable = s.formants(voice, [(f1, 5, 1.0), (f2, 7, 0.6), (2600, 9, 0.2)])
        syllable *= s.adsr(length, 0.008, 0.02, 0.7, 0.03)
        s.place(out, syllable, at)
        at += length + r.uniform(0.015, 0.04)
    return out


# --- UI ----------------------------------------------------------------------------------------

def ui_click(r, i):
    tick = s.sine(s.exp_sweep(1800, 1200, 0.03)) * s.decay(0.03, 0.006)
    return s.mix(tick, s.one_shot_filter(s.white(0.005, r), "high", 3000) * 0.3)


def ui_menu(r, up):
    first, second = (72, 79) if up else (79, 72)
    out = s.silence(0.35)
    s.place(out, s.note(first, 0.2, "soft"), 0.0, 0.6)
    s.place(out, s.note(second, 0.25, "soft"), 0.08, 0.6)
    return out


def ui_menu_open(r, i):
    return ui_menu(r, True)


def ui_menu_close(r, i):
    return ui_menu(r, False)


def ui_bag(r, opening):
    """The bag: a leather rustle and a buckle click (before when opening, after when closing)."""
    rustle = s.one_shot_filter(s.white(0.22, r), "band", 400, 3000) * s.swell(0.22, 0.4)
    buckle = s.metal([3100, 4700], 0.1, [0.025, 0.018], r)
    out = s.silence(0.32)
    s.place(out, buckle, 0.0 if opening else 0.2, 0.7)
    s.place(out, rustle, 0.03 if opening else 0.0, 0.7)
    return out


def ui_inventory_open(r, i):
    return ui_bag(r, True)


def ui_inventory_close(r, i):
    return ui_bag(r, False)


def ui_book(r, opening):
    """The character screen: a page flip when opening, a book closing when closing."""
    if opening:
        flip = s.one_shot_filter(s.white(0.2, r), "band", 1500, 8000) * s.swell(0.2, 0.25)
        flutter = flip * (0.7 + 0.3 * np.sin(2 * np.pi * 40 * s.times(0.2)))
        return flutter
    pages = s.one_shot_filter(s.white(0.1, r), "band", 1000, 6000) * s.swell(0.1, 0.5) * 0.5
    clap = s.knock([140, 320], 0.15, 0.02, r, click=0.9)
    out = s.silence(0.25)
    s.place(out, pages, 0.0)
    s.place(out, clap, 0.08)
    return out


def ui_character_open(r, i):
    return ui_book(r, True)


def ui_character_close(r, i):
    return ui_book(r, False)


def ui_skillbook(r, opening):
    """The skill book: a heavy tome. Opening: a leather creak, a soft thump of the cover
    landing and a low magical shimmer. Closing: pages falling shut, a deep clap, a fading chime."""
    creak = s.one_shot_filter(s.white(0.18, r), "band", 200, 900) * s.swell(0.18, 0.6) * 0.5
    thump = s.knock([110, 240], 0.2, 0.03, r, click=0.5)
    out = s.silence(0.75)
    if opening:
        s.place(out, creak, 0.0)
        s.place(out, thump, 0.14, 0.8)
        for k, m in enumerate((64, 71, 76)):
            s.place(out, s.note(m, 0.5, "bell"), 0.16 + k * 0.06, 0.18)
        return out
    pages = s.one_shot_filter(s.white(0.14, r), "band", 900, 6000) * s.swell(0.14, 0.6) * 0.5
    s.place(out, pages, 0.0)
    s.place(out, s.knock([90, 200], 0.22, 0.03, r, click=1.0), 0.12)
    for k, m in enumerate((76, 71, 64)):
        s.place(out, s.note(m, 0.45, "bell"), 0.14 + k * 0.06, 0.12)
    return out


def ui_skillbook_open(r, i):
    return ui_skillbook(r, True)


def ui_skillbook_close(r, i):
    return ui_skillbook(r, False)


def ui_page_turn(r, i):
    """One page turned: a quick papery swish that brightens as the page flips over."""
    swish = s.lowpass_sweep(s.white(0.16, r), 1200, 7000)
    swish = s.one_shot_filter(swish, "high", 700) * s.swell(0.16, 0.55, 1.5)
    flick = s.one_shot_filter(s.white(0.02, r), "high", 3000) * s.decay(0.02, 0.004) * 0.4
    return s.mix(swish, s.place(s.silence(0.16), flick, 0.12))


def ui_skill_place(r, i):
    """A skill set on the hotbar: a soft slot click with a little rising chime."""
    tap = s.knock([400, 900], 0.1, 0.015, r, click=0.6)
    out = s.silence(0.3)
    s.place(out, tap, 0.0, 0.7)
    s.place(out, s.note(79, 0.25, "bell"), 0.02, 0.25)
    s.place(out, s.note(84, 0.25, "bell"), 0.07, 0.2)
    return out


def ui_cheat_menu(r, opening):
    """The cheat menu sliding out from the side (or back in): a short airy slide and a tick
    as it stops. A slightly electronic, 'debug' colour so it never sounds like a game menu."""
    slide = whoosh(0.16, r, 800, 5000, 0.6 if opening else 0.3)
    blip = s.square(s.exp_sweep(900 if opening else 1300, 1300 if opening else 900, 0.05), duty=0.3)
    blip = blip * s.decay(0.05, 0.012) * 0.25
    out = s.silence(0.24)
    s.place(out, slide * 0.7, 0.0)
    s.place(out, blip, 0.14 if opening else 0.0)
    return out


def ui_cheat_open(r, i):
    return ui_cheat_menu(r, True)


def ui_cheat_close(r, i):
    return ui_cheat_menu(r, False)


def ui_item_lift(r, i):
    return s.mix(s.note(79, 0.1, "pluck") * 0.6,
                 s.one_shot_filter(s.white(0.04, r), "band", 800, 4000) * s.decay(0.04, 0.008) * 0.4)


def ui_item_place(r, i):
    tap = s.knock([300, 700], 0.1, 0.02, r, click=0.6)
    return s.mix(tap, s.note(72, 0.12, "pluck") * 0.4)


def ui_equip(r, i):
    """Putting gear on: a cloth/leather rustle and a little buckle clink."""
    rustle = s.one_shot_filter(s.white(0.2, r), "band", 500, 3500) * s.swell(0.2, 0.35)
    clink = s.metal([2700, 4300, 6100], 0.18, [0.04, 0.03, 0.02], r)
    out = s.silence(0.3)
    s.place(out, rustle, 0.0, 0.7)
    s.place(out, clink, 0.12, 0.6)
    return out


def ui_unequip(r, i):
    """Taking gear off: a buckle click, then a rustle pulling away."""
    rustle = s.one_shot_filter(s.white(0.18, r), "band", 400, 2500) * s.swell(0.18, 0.7)
    clink = s.metal([2400, 3800], 0.12, [0.03, 0.02], r)
    out = s.silence(0.28)
    s.place(out, clink, 0.0, 0.5)
    s.place(out, rustle, 0.04, 0.7)
    return out


def ui_quest_accept(r, i):
    """A quest taken: a short rising three-note phrase."""
    out = s.silence(0.8)
    for k, m in enumerate((67, 71, 74)):
        s.place(out, s.note(m, 0.45, "bell"), k * 0.11, 0.5)
    return out


def ui_quest_complete(r, i):
    """A quest handed in: a bright jingle running up to a held chord, with sparkle."""
    out = s.silence(2.0)
    run = [(0.0, 72), (0.1, 76), (0.2, 79), (0.3, 84), (0.45, 81), (0.55, 84)]
    for at, m in run:
        s.place(out, s.note(m, 0.4, "bell"), at, 0.45)
    for m in (72, 76, 79, 84, 88):
        s.place(out, s.note(m, 1.3, "bell"), 0.7, 0.3)
    sparkle = np.zeros(s.samples(1.2))
    for k in range(9):
        tw = s.note(int(r.choice([96, 100, 103, 108])), 0.3, "bell")
        s.place(sparkle, tw, 0.08 * k, 0.15)
    s.place(out, sparkle, 0.7)
    return out


# --- Ambience ----------------------------------------------------------------------------------

RAIN_SECONDS = 16.0


def rain_bed(r, seconds):
    """The hiss of rain: shaped noise plus many small drops, placed around the loop."""
    hiss = s.colored(seconds, r, -2.0)
    hiss = s.fft_filter(hiss, "band", 400, 9000)
    drops = np.zeros(s.samples(seconds))
    for _ in range(int(seconds * 60)):
        d = s.white(0.01, r) * s.decay(0.01, 0.0015)
        d = s.one_shot_filter(d, "peak", r.uniform(1500, 6000), q=3, tail=0.0)
        s.place(drops, d, r.uniform(0, seconds), r.uniform(0.1, 0.6), wrap=True)
    return hiss + drops * 0.8


def amb_rain(r, i):
    return rain_bed(r, RAIN_SECONDS)


def amb_rain_muffled(r, i):
    """Rain heard from inside: low, dull roar and soft patter on the roof."""
    roar = s.fft_filter(s.colored(RAIN_SECONDS, r, -4.0), "low", 450, order=3)
    patter = np.zeros(s.samples(RAIN_SECONDS))
    for _ in range(int(RAIN_SECONDS * 25)):
        d = s.sine(s.exp_sweep(r.uniform(200, 400), 120, 0.03)) * s.decay(0.03, 0.006)
        s.place(patter, d, r.uniform(0, RAIN_SECONDS), r.uniform(0.05, 0.3), wrap=True)
    return roar + patter * 0.6


def periodic(seconds, cycles, r):
    """A slow random-looking wobble (0-1) that comes back to where it started at the loop end."""
    t = s.times(seconds) / seconds
    out = np.zeros_like(t)
    for c in cycles:
        out += np.sin(2 * np.pi * c * t + r.uniform(0, 2 * np.pi)) / len(cycles)
    return 0.5 + 0.5 * out


def wind_bed(seconds, r):
    """Soft rushing air: low and high bands of noise. Loops seamlessly."""
    low = s.fft_filter(s.colored(seconds, r, -6.0), "band", 80, 900)
    high = s.fft_filter(s.colored(seconds, r, -3.0), "band", 400, 2500)
    return low, high


def amb_beach(r, i):
    """Loop: surf-like rushing air that swells and falls (24 s). Was the breeze loop; the owner
    heard it as a beach (2026-12-13), so it's kept for a beach."""
    seconds = 24.0
    low, high = wind_bed(seconds, r)
    strength = 0.35 + 0.65 * periodic(seconds, [1, 2, 3], r)
    brightness = periodic(seconds, [2, 3, 5], r)
    return low * strength + high * strength * brightness * 0.5


def amb_breeze(r, i):
    """One light breeze passing by (4-7 s): the soft wind of a clear day, now and then."""
    seconds = 4.0 + 1.5 * i
    low, high = wind_bed(seconds, r)
    brightness = s.swell(seconds, r.uniform(0.4, 0.6), 1.0)
    out = low + high * brightness * 0.6
    return s.fade_edges(out * s.swell(seconds, r.uniform(0.35, 0.6), 2.0), 0.1, 0.3)


def amb_wind_gust(r, i):
    """One gust of wind: a swell of rushing air that brightens as it peaks (3-5 s)."""
    seconds = 3.0 + i * 0.8
    noise = s.colored(seconds, r, -3.0)
    shaped = s.lowpass_sweep(noise, 300, 1800 + 400 * i, steps=16)
    back = s.lowpass_sweep(shaped[::-1], 300, 1800, steps=16)[::-1]
    swell = s.swell(seconds, r.uniform(0.35, 0.55), 1.6)
    return s.fade_edges(s.one_shot_filter(back, "high", 90) * swell, 0.05, 0.2)


def amb_birds(r, i):
    """A bird calling: a few kinds of song, one per variant."""
    out = s.silence(2.2)
    kind = i % 5
    if kind == 0:  # quick tweets
        for k in range(r.integers(3, 6)):
            f = r.uniform(3200, 4200)
            s.place(out, s.chirp(f, f * 1.4, 0.06, r), 0.12 * k, 0.8)
    elif kind == 1:  # a two-note whistle, "fee-bee"
        s.place(out, s.chirp(3000, 3100, 0.22, r), 0.0)
        s.place(out, s.chirp(2500, 2450, 0.3, r), 0.3)
    elif kind == 2:  # a trill
        s.place(out, s.chirp(4200, 3600, 0.6, r, wobble=0.08, wobble_rate=28), 0.0)
    elif kind == 3:  # falling notes
        for k in range(4):
            f = 4400 - 350 * k
            s.place(out, s.chirp(f, f * 0.85, 0.09, r), 0.15 * k, 0.8)
    else:  # warble
        s.place(out, s.chirp(2800, 3600, 0.25, r, wobble=0.05, wobble_rate=18), 0.0)
        s.place(out, s.chirp(3600, 2900, 0.25, r, wobble=0.05, wobble_rate=18), 0.35)
    return s.fade_edges(s.one_shot_filter(out, "high", 1500))


def amb_crickets(r, i):
    """A cricket or two chirping for a moment (2-4 s), heard now and then at night."""
    seconds = 2.0 + i * 0.7
    out = np.zeros(s.samples(seconds + 0.2))
    for c in range(1 + i % 2):
        carrier = r.uniform(4000, 5200)
        pulses = int(r.integers(3, 5))
        gain = 1.0 if c == 0 else r.uniform(0.3, 0.6)
        chirp = np.zeros(s.samples(0.12))
        for p in range(pulses):
            pulse = np.sin(2 * np.pi * carrier * s.times(0.018)) * np.sin(np.linspace(0, np.pi, s.samples(0.018)))
            s.place(chirp, pulse, p * 0.028)
        rate = r.uniform(2.0, 3.5)
        at = r.uniform(0.0, 0.3)
        while at < seconds - 0.15:
            if r.uniform() > 0.12:
                s.place(out, chirp, at, gain)
            at += 1.0 / rate
    return s.fade_edges(s.one_shot_filter(out, "high", 2500), 0.01, 0.1)


# --- The list ----------------------------------------------------------------------------------
# (folder, base name, variants, builder, loop). Files are <base>_<NN>.wav. Keep in step with
# Sounds.SOUNDS (scripts/audio/sounds.gd) and AmbiencePlayer, and Documentation/Audio.md.

SOUNDS = [
    ("sfx", "sfx_footstep_grass", 4, footstep_grass, False),
    ("sfx", "sfx_footstep_dirt", 4, footstep_dirt, False),
    ("sfx", "sfx_footstep_stone", 4, footstep_stone, False),
    ("sfx", "sfx_footstep_wood", 4, footstep_wood, False),
    ("sfx", "sfx_land", 2, land, False),
    ("sfx", "sfx_jump_off", 2, jump_off, False),
    ("sfx", "sfx_dodge_roll", 3, dodge_roll, False),
    ("sfx", "sfx_item_pickup", 1, item_pickup, False),
    ("sfx", "sfx_item_bag_full", 1, item_bag_full, False),
    ("sfx", "sfx_weapon_draw_sword", 2, draw_sword, False),
    ("sfx", "sfx_weapon_sheathe_sword", 2, sheathe_sword, False),
    ("sfx", "sfx_weapon_draw_dagger", 2, draw_dagger, False),
    ("sfx", "sfx_weapon_draw_bow", 1, draw_bow, False),
    ("sfx", "sfx_weapon_draw_blunt", 2, draw_blunt, False),
    ("sfx", "sfx_weapon_draw_spear", 1, draw_spear, False),
    ("sfx", "sfx_weapon_draw_magic", 1, draw_magic, False),
    ("sfx", "sfx_weapon_draw_shield", 1, draw_shield, False),
    ("sfx", "sfx_weapon_stow", 2, stow, False),
    ("sfx", "sfx_weapon_swing", 3, weapon_swing, False),
    ("sfx", "sfx_hit_straw", 3, hit_straw, False),
    ("sfx", "sfx_skill_kick", 2, skill_kick, False),
    ("sfx", "sfx_door_open", 2, door_open, False),
    ("sfx", "sfx_door_close", 2, door_close, False),
    ("sfx", "sfx_gate_open", 2, gate_open, False),
    ("sfx", "sfx_gate_close", 2, gate_close, False),
    ("sfx", "sfx_umbrella_open", 2, umbrella_open, False),
    ("sfx", "sfx_umbrella_close", 2, umbrella_close, False),
    ("sfx", "sfx_npc_voice", 5, npc_voice, False),
    ("sfx", "sfx_quest_item_shimmer_loop", 1, quest_item_shimmer, True),
    ("ui", "ui_click", 1, ui_click, False),
    ("ui", "ui_menu_open", 1, ui_menu_open, False),
    ("ui", "ui_menu_close", 1, ui_menu_close, False),
    ("ui", "ui_inventory_open", 1, ui_inventory_open, False),
    ("ui", "ui_inventory_close", 1, ui_inventory_close, False),
    ("ui", "ui_character_open", 1, ui_character_open, False),
    ("ui", "ui_character_close", 1, ui_character_close, False),
    ("ui", "ui_skillbook_open", 1, ui_skillbook_open, False),
    ("ui", "ui_skillbook_close", 1, ui_skillbook_close, False),
    ("ui", "ui_page_turn", 2, ui_page_turn, False),
    ("ui", "ui_skill_place", 1, ui_skill_place, False),
    ("ui", "ui_cheat_open", 1, ui_cheat_open, False),
    ("ui", "ui_cheat_close", 1, ui_cheat_close, False),
    ("ui", "ui_item_lift", 1, ui_item_lift, False),
    ("ui", "ui_item_place", 1, ui_item_place, False),
    ("ui", "ui_equip", 2, ui_equip, False),
    ("ui", "ui_unequip", 1, ui_unequip, False),
    ("ui", "ui_quest_accept", 1, ui_quest_accept, False),
    ("ui", "ui_quest_complete", 1, ui_quest_complete, False),
    ("ambience", "amb_rain_loop", 1, amb_rain, True),
    ("ambience", "amb_rain_muffled_loop", 1, amb_rain_muffled, True),
    ("ambience", "amb_beach_loop", 1, amb_beach, True),
    ("ambience", "amb_breeze", 3, amb_breeze, False),
    ("ambience", "amb_wind_gust", 3, amb_wind_gust, False),
    ("ambience", "amb_birds", 5, amb_birds, False),
    ("ambience", "amb_crickets", 3, amb_crickets, False),
]


# Sounds renamed after the owner heard them keep the seed of their old name, so they come out
# exactly as heard.
SEED_NAMES = {"amb_beach_loop": "amb_wind_loop"}


def seed_of(name, index):
    """A fixed seed per file, from its name, so each file always comes out the same."""
    name = SEED_NAMES.get(name, name)
    return sum((k + 1) * ord(c) for k, c in enumerate(name)) * 100 + index


def build(filters):
    written = 0
    for folder, base, count, builder, loop in SOUNDS:
        for index in range(count):
            path = OUT / folder / f"{base}_{index + 1:02d}.wav"
            if filters and not any(f in path.name for f in filters):
                continue
            x = builder(s.rng(seed_of(base, index)), index)
            if loop:
                x = s.normalize_rms(x, LOOP_RMS_DB)
            else:
                x = s.normalize(s.fade_edges(x), ONE_SHOT_PEAK_DB)
            if sound_lock.save(x, path, loop):
                written += 1
                print(f"Wrote {sound_lock.relative(path)} ({len(x) / s.RATE:.2f} s{', loop' if loop else ''})")
    print(f"{written} sound(s) written.")


if __name__ == "__main__":
    build(sys.argv[1:])
