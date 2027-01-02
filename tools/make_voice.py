#!/usr/bin/env python3
# SPDX-License-Identifier: AGPL-3.0-or-later
# Arrow Shooter. Developers: Carol and Josh (jhdrummer3).
# Copyright (C) 2026 Carol and Josh (jhdrummer3).
"""Records the game's voice prompts with Piper, an AI voice that runs on this computer.

Writes sounds/voice/*.wav (uncompressed 24-bit, 48,000 Hz stereo) and src/voice_clips.nvgt, the list of
which words are in which file. The game puts sentences together from these pieces, so it needs no Piper
on the player's computer or phone. The voice is Kristin (en_US-kristin-medium), made from public domain
recordings.
    nix-shell -p piper-tts "python3.withPackages(p:[p.numpy p.scipy p.soundfile])" --run "python3 tools/make_voice.py VOICE.onnx"
"""
import os, re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
import numpy as np, soundfile as sf
from scipy.signal import butter, resample_poly, sosfilt

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(HERE, "sounds", "voice")
RATE = 48000
DIRS = ["up", "down", "left", "right", "up and left", "up and right", "down and left", "down and right"]
BUGS = ["beetle", "fly", "wasp", "tank beetle", "swarm queen"]
ITEMS = ["health potion", "rapid quiver", "piercing arrows", "medkit", "arrow bomb crate", "power boost", "helicopter crate"]
VEHICLES = ["ride-on mower", "go-kart"]
NUMBERS = "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen twenty".split()
# (words as the game writes them, how to say them if that is different)
PHRASES = [(b + " " + d, b + ", " + d + "!") for b in BUGS for d in DIRS]
PHRASES += [("dash " + d, "Dash! " + d + "!") for d in DIRS]
PHRASES += [(d, d + ".") for d in DIRS]
PHRASES += [(i + " appeared", i + "!") for i in ITEMS] + [(v + " parked", v + " parked.") for v in VEHICLES]
PHRASES += [("step" + s + " " + d, "step" + s + " " + d + ".") for s in ("", "s") for d in DIRS[:4]]
PHRASES += [(w, w + "!") for w in NUMBERS + "thirty forty fifty sixty seventy eighty ninety hundred thousand".split()]
for v in VEHICLES:
    PHRASES += [("driving the " + v, "Driving the " + v + "!"), ("you got out of the " + v, None), ("the " + v + " ran out of fuel", None), ("the " + v + " broke down", None)]
PHRASES += [(p, None) for p in (
    "right next to you", "press q to find it", "walk onto it to drive", "fence", "out of arrows, reloading", "no arrow bombs left",
    "run over bugs to squash them", "very fast", "ram bugs to bump them away", "press v to get out",
    "mower hit, armor", "kart hit, armor", "of 2", "of 4", "boom", "bugs blasted",
    "no arrow helicopters left", "two helicopters are already flying", "arrow helicopter launched", "seconds", "arrow helicopter flew home",
    "practice arena", "wave", "swarm queen incoming", "cleared", "plus", "bonus", "plus 1 arrow bomb", "points", "swarm queen defeated",
    "ouch", "health left", "healed", "health", "medkit, healed to", "medkit, full health", "bitten by beetle", "bitten by fly", "bitten by wasp",
    "bitten by tank beetle", "bitten by swarm queen", "rapid quiver for 14 seconds", "faster shooting and reloading", "piercing arrows for 14 seconds",
    "arrow bombs, now", "arrow bombs full", "arrow helicopter, now", "press e to launch", "helicopters full",
    "power boost for 15 seconds", "double damage, speed, and score", "voice prompts on")]
COUNT = set(NUMBERS + "thirty forty fifty sixty seventy eighty ninety hundred thousand".split())
SAY = {"ouch": "Ouch!", "boom": "Boom!", "fence": "Fence.", "wave": "Wave", "cleared": "cleared!", "swarm queen incoming": "Swarm Queen incoming!",
       "swarm queen defeated": "Swarm Queen defeated!", "of 2": "of two.", "of 4": "of four."}


def key(text):
    return re.sub(r" +", " ", re.sub(r"[,.!?:]", "", text.lower()).replace("-", " ")).strip()


def record(job):
    name, text, model, tmp = job
    speed = "1.15" if text[:-1] in COUNT else "0.92"   # number words alone are short: say them slower
    raw = os.path.join(tmp, name)
    subprocess.run(["piper", "-m", model, "--length-scale", speed, "--noise-scale", "0.5", "--noise-w-scale", "0.6", "-f", raw], input=text.encode(), check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    x, sr = sf.read(raw)
    g = np.gcd(RATE, sr); x = resample_poly(x, RATE // g, sr // g)
    x = sosfilt(butter(2, 90, "high", fs=RATE, output="sos"), x)
    x = x + 0.45 * sosfilt(butter(2, 2200, "high", fs=RATE, output="sos"), x)   # clearer consonants over the game's sounds
    loud = np.abs(x) > 0.02 * np.abs(x).max(); a, b = np.argmax(loud), len(x) - np.argmax(loud[::-1])
    x = x[max(0, a - int(0.012 * RATE)):b + int(0.05 * RATE)].copy()
    f = int(0.008 * RATE); x[:f] *= np.linspace(0, 1, f); x[-f * 3:] *= np.linspace(1, 0, f * 3)
    w = x[np.abs(x) > 0.05 * np.abs(x).max()]; x *= 0.20 / np.sqrt((w ** 2).mean())   # every clip equally loud
    big = np.abs(x) > 0.7; x[big] = np.sign(x[big]) * (0.7 + 0.25 * np.tanh((np.abs(x[big]) - 0.7) / 0.25))
    sf.write(os.path.join(OUT, name), np.stack([x, x], axis=1), RATE, subtype="PCM_24")


def main():
    model = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
    clips = {}
    for words, spoken in PHRASES: clips.setdefault(key(words), spoken or SAY.get(words, words[0].upper() + words[1:] + "."))
    with tempfile.TemporaryDirectory() as tmp, ThreadPoolExecutor(4) as pool:
        list(pool.map(record, [(k.replace(" ", "_") + ".wav", t, model, tmp) for k, t in clips.items()]))
    for f in os.listdir(OUT):
        if f[:-4].replace("_", " ") not in clips: os.remove(os.path.join(OUT, f))
    with open(os.path.join(HERE, "src", "voice_clips.nvgt"), "w") as f:
        f.write("// Made by tools/make_voice.py: the words in sounds/voice. Each file has the name of its words, with _ for a space.\n")
        f.write("// Developers: Carol and Josh (jhdrummer3). Copyright (C) 2026 Carol and Josh (jhdrummer3).\n\nstring[] voice_clip_words = {\n")
        f.write(",\n".join('\t"%s"' % k for k in clips) + "\n};\n")
    print(len(clips), "clips")


main()
