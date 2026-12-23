#!/usr/bin/env python3
"""Cuts recordings of real instruments and voices into small sound files that a game can carry.

    python3 tools/sound/cut.py get band --from ~/samples        fetches only the files that the recipe names, at the commit whose licence was read
    python3 tools/sound/cut.py band --from ~/samples            shelf/art/shelf/band/: one packed file and one list for each instrument
    python3 tools/sound/cut.py voices --from ~/samples          shelf/art/shelf/voices/, announcer the same: one small file for each shout

Recipes: recipes/<item>.json beside this file. Needs python3 with numpy, git and ffmpeg (only here: a game needs none of them).
What happens to a note: one microphone, 32,000 samples a second, the silence before it goes, its pitch is measured (the list says 57.02, not "A3"),
all notes come to the same loudness, and a held note gets a loop that nobody hears."""
import argparse
import json
import math
import os
import re
import shutil
import subprocess
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
SHELF = os.path.normpath(os.path.join(HERE, "../../shelf"))
RATE = 32000
GAP = 1600            # samples of silence between two notes in a file: the packer smears a little
AFTER = 32            # samples behind a loop that are its beginning once more, for whoever reads between two samples
LOUD = 0.2            # what every note is brought to, measured as SndChip.loudness does it
STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def fail(why, then):
    print("REFUSED: %s\nnext: %s" % (why, then))
    sys.exit(1)


def read(path):
    with open(path) as f:
        return json.load(f)


def load(path, rate=RATE):
    """One microphone of a recording, the louder one: two added up wipe each other out in part."""
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "2", "-ar", str(rate), "-f", "f32le", "-"], capture_output=True)
    if r.returncode:
        raise ValueError("%s cannot be read: %s" % (path, r.stderr.decode().strip()))
    both = np.frombuffer(r.stdout, "<f4").reshape(-1, 2).astype(float)
    return both[:, int(np.argmax((both ** 2).sum(0)))]


def levels(x, ms=5.0, rate=RATE):
    k = int(rate * ms / 1000)
    n = max(len(x) // k, 1)
    return np.sqrt((np.resize(x[:n * k], (n, k)) ** 2).mean(1) + 1e-20)


def ear(x, rate=RATE):
    """The lows count less, as in SndChip.loudness."""
    k = 1 - math.exp(-math.tau * 180 / rate)
    n = np.arange(int(rate / 180 * 3))
    h = k * (1 - k) ** n
    size = 1 << (len(x) + len(h)).bit_length()
    return x - 0.8 * np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(h, size), size)[:len(x)]


def loudness(x, held=False):
    e = levels(ear(x), 50)
    return float(np.median(e) if held else e.max())


def pitch(x, near, rate=RATE):
    """The midi number of a note, to a hundredth, looked for within half a step of `near`."""
    n = min(len(x), int(rate * 3))
    size = 1 << 19
    power = np.abs(np.fft.rfft(x[:n] * np.hanning(n), size))
    cents = np.arange(-60, 60.5, 0.5)
    sums = np.zeros(len(cents))
    for h in range(1, 9):
        at = 440 * 2 ** ((near + cents / 100 - 69) / 12) * h * size / rate
        if at[-1] < len(power) - 1:
            sums += power[at.astype(int)] / math.sqrt(h)
    best = int(sums.argmax())
    middle = near + cents[best] / 100
    for again in range(4):                                                 # a note that trembles is heard at the middle of its tremble, not at one end
        off, strong = 0.0, 1e-30
        for h in range(1, 9):
            at = 440 * 2 ** ((middle - 69) / 12) * h * size / rate
            bins = np.arange(int(at / 1.023), min(int(at * 1.023) + 2, len(power)))
            energy = power[bins] ** 2
            if len(bins) and energy.sum() > 0:
                off += 12 * math.log2((bins * energy).sum() / energy.sum() / at) * energy.sum()
                strong += energy.sum()
        middle += off / strong
    return middle, 0 < best < len(cents) - 1


def trim(x, before=0.004):
    """Takes the silence away. -> samples, and how many of them pass before the note is there (half its strength): a bow needs time."""
    e = levels(x, 2)
    top = np.percentile(e, 99)
    on = int(np.argmax(e > top * 0.03)) * int(RATE * 0.002)
    x = x[max(0, on - int(RATE * before)):].copy()
    slow = levels(x, 10)
    there = np.median(slow[: max(4, int(len(slow) * 0.7))]) * 0.5
    lead = int(np.argmax(slow > min(there, slow.max() * 0.5))) * int(RATE * 0.01)
    edge = min(int(RATE * 0.002), len(x))
    x[:edge] *= np.linspace(0, 1, edge)
    return x, lead


def even(x, begin):
    """Takes the slow swelling out of the part that will go round, or one hears it breathe."""
    e = levels(x[begin:], 100)
    if len(e) < 4:
        return x
    smooth = np.convolve(np.pad(e, 2, "edge"), np.ones(5) / 5, "valid")
    at = begin + (np.arange(len(smooth)) + 0.5) * RATE * 0.1
    gain = np.interp(np.arange(len(x)), at, np.clip(np.median(e) / smooth, 0.4, 2.5))
    ease = np.clip((np.arange(len(x)) - begin * 0.4) / (begin * 0.6 + 1), 0, 1)
    return x * (1 + (gain - 1) * ease)


def loop(x, begin, fade=0.22):
    """Finds the place from which the end of the note goes on best, and melts the two together. -> samples (to the end of the loop), its start"""
    f = int(RATE * fade)
    end = len(x)
    tail = x[end - f:]
    first, last = begin + f, end - int(RATE * 0.9)
    if last <= first:
        raise ValueError("too short for a loop: %.2f s" % (len(x) / RATE))
    span = x[first - f:last]
    size = 1 << (len(span) + f).bit_length()
    run = np.fft.irfft(np.fft.rfft(span, size) * np.conj(np.fft.rfft(tail, size)), size)[: len(span) - f]
    power = np.cumsum(np.concatenate([[0.0], span ** 2]))
    like = run / np.sqrt((power[f:f + len(run)] - power[: len(run)] + 1e-12) * (tail ** 2).sum())
    at = int(like.argmax())
    start = first + at
    k = np.linspace(0, 1, f, endpoint=False)
    c = float(np.clip(like[at], 0, 1))                                    # alike: a straight blend; strangers: one of equal power
    into, away = k * c + np.sin(k * math.pi / 2) * (1 - c), (1 - k) * c + np.cos(k * math.pi / 2) * (1 - c)
    out = x.copy()
    out[end - f:] = tail * away + x[start - f:start] * into
    return out, start, c


def held(x, near, keep):
    x, lead = trim(x)
    x = x[: int(keep * RATE)]
    begin = max(int(RATE * 0.45), lead + int(RATE * 0.3))
    x, start, like = loop(even(x, begin), begin)
    midi, sure = pitch(np.concatenate([x[begin:]] + [x[start:]] * 9)[: RATE * 3], near)      # as it is heard, going round
    x = x * (LOUD / loudness(x[begin:], True))
    return x, {"midi": round(midi, 2), "lead": lead, "loop": start}, sure, like


def squeeze(x, top=0.92):
    """Rounds off the few peaks that stand out, so that a voice can be as loud as the others."""
    for _ in range(6):
        x = np.tanh(x / top * 0.9) / math.tanh(0.9) * top if np.abs(x).max() > top else x
        x = x * (LOUD / loudness(x))
    return x


def above(x, hz=200, rate=RATE):
    """The share of a sound that the small loudspeaker of a phone can give, 0..1."""
    power = np.abs(np.fft.rfft(x)) ** 2
    return float(power[int(hz * len(x) / rate):].sum() / (power.sum() + 1e-20))


def clear(x, share, lift=0.0, rate=RATE):
    """A deep voice that is mostly rumble: less below 200 Hz, by no more than 20 dB, until `share` of it lies above; its hiss above 6,500 Hz
    less too, until it is an eighth. lift: dB more for what makes words, 1,400 to 5,000 Hz."""
    n = len(x) + rate // 8
    octave = np.log2(np.maximum(np.fft.rfftfreq(n, 1 / rate), 1))
    lows = np.clip(math.log2(400) - octave, 0, 1)                                         # all of it below 200, nothing from 400 on
    highs = np.clip((octave - math.log2(5200)) * 3, 0, 1)
    words = np.clip(np.minimum(octave - math.log2(1000), math.log2(7000) - octave) * 2, 0, 1)
    turned = lambda s, db, where: np.fft.irfft(np.fft.rfft(s, n) * 10 ** (db * where / 20), n)[:len(x)]

    def until(s, where, good):
        less, more = 0.0, 20.0
        if good(s):
            return s
        for _ in range(12):
            db = (less + more) / 2
            less, more = (less, db) if good(turned(s, -db, where)) else (db, more)
        return turned(s, -more, where)

    x = turned(x, lift, words) if lift else x
    for _ in range(3 if above(x) < share else 1):                                         # one moves the other
        x = until(x, highs, lambda s: above(s, 6500) <= 0.12)
        x = until(x, lows, lambda s: above(s) >= share)
    return x


def struck(x, near, keep, tuned=False, fade=0.5):
    x, lead = trim(x, 0.001)
    e = levels(x, 20)
    quiet = np.nonzero(e > e.max() * 0.002)[0][-1] + 1
    x = x[: int(min(keep * RATE, quiet * RATE * 0.02))]
    fade = min(int(len(x) * 0.3), int(RATE * fade))
    x[len(x) - fade:] *= np.cos(np.linspace(0, math.pi / 2, fade)) ** 2
    midi, sure = (near or 0.0, True) if near is None or tuned else pitch(x[int(RATE * 0.03):], near)
    x = x * (LOUD / loudness(x))
    if near is None and np.abs(x).max() > 0.97:                            # a shout may be pressed a little, a note may not
        x = squeeze(x) if tuned is None else x
    return x, {"midi": round(midi, 2), "lead": 0}, sure, 1.0


def number(note, recipe={}):
    """"StringA:Cs2" -> 37. What stands before the colon says from which string."""
    if note in recipe.get("tuned", {}):
        return recipe["tuned"][note]
    m = re.fullmatch(r"(?:.*:)?([A-G])([#s]?)(\d)", note)
    return STEPS[m[1]] + len(m[2]) + 12 * (int(m[3]) + 1)


def names(recipe, note, layer, take):
    """The files that may hold a note; "3|1" as a layer means: 3, or 1 where there is no 3."""
    where, _, tone = note.rpartition(":")
    return [recipe["files"].replace("{string}", where).replace("{note}", tone).replace("{layer}", l).replace("{take}", str(take)) for l in str(layer).split("|")]


def notes(name, recipe, folder):
    """Every note of a recipe: (where it belongs, samples of its microphones mixed, midi)."""
    home = os.path.join(folder, recipe["from"].split("/")[-1])
    if "hits" in recipe:
        for letter, hit in recipe["hits"].items():
            for layer, files in enumerate(hit["layers"]):
                for take, file in enumerate(files):
                    parts = [load(os.path.join(home, hit.get("folder", "") + file.replace("{mic}", mic))) * v for mic, v in hit.get("mics", {"": 1.0}).items()]
                    n = min(len(p) for p in parts)
                    yield {"hit": letter, "layer": layer, "take": take}, sum(p[:n] for p in parts), None, hit
        return
    had = {}
    for note in recipe["notes"]:
        for layer, l in enumerate(recipe["layers"]):
            for t in recipe.get("takes", [""]):
                file = next((f for f in names(recipe, note, l, t) if os.path.exists(os.path.join(home, f))), None)
                if file and file not in had:
                    midi = number(note, recipe) + recipe.get("up", 0)
                    had[file] = (midi, layer)
                    yield {"layer": layer, "take": list(had.values()).count((midi, layer)) - 1}, load(os.path.join(home, file)), midi, recipe


def instrument(name, recipe, folder, to):
    out, listed, told = [], [], []
    at = GAP
    for where, x, near, how in notes(name, recipe, folder):
        ring = recipe["kind"] == "held"
        s, facts, sure, like = held(x, near, how.get("keep", 3.0)) if ring else struck(x, near, how.get("keep", 3.0), "tuned" in how)
        if not sure:
            told.append("%s %s: its pitch is more than half a step off" % (name, where))
        if ring and like < 0.3:
            told.append("%s %.0f layer %d: the loop fits badly (%.2f)" % (name, facts["midi"], where["layer"], like))
        if how.get("swells"):
            facts["lead"] = int(levels(s, 50).argmax()) * int(RATE * 0.05)    # it leads to a beat: the player starts it so much earlier
        peak = np.abs(s).max()
        gain = min(1.0, 0.95 / peak)                                      # what is too sharp for the file is turned up again by the player
        facts["db"] = round(-20 * math.log10(gain), 1)
        listed.append({**where, **facts, "at": at, "len": len(s)})
        tail = s[facts["loop"]: facts["loop"] + AFTER] if ring else np.zeros(AFTER)
        out += [np.concatenate([s, tail]) * gain, np.zeros(GAP - AFTER)]
        at += len(s) + GAP
    if not listed:
        fail("no file of %s was found in %s" % (name, folder), "python3 tools/sound/cut.py get band --from %s" % folder)
    sound = np.concatenate([np.zeros(GAP)] + out)
    pack(sound, os.path.join(to, name + ".vorbis"), recipe.get("quality", 4))
    with open(os.path.join(to, name + ".json"), "w") as f:
        head = {"says": recipe["says"], "kind": recipe["kind"], "rate": RATE, "samples": len(sound)}
        f.write(json.dumps(head)[:-1] + ', "notes": [\n' + ",\n".join(json.dumps(n) for n in listed) + "\n]}\n")
    print("%-10s %3d notes %5.1f s %4d KB" % (name, len(listed), len(sound) / RATE, os.path.getsize(os.path.join(to, name + ".vorbis")) // 1000))
    return told


def shouts(name, recipe, folder, to):
    """Voices: every shout a file of its own, all equally loud. A shout is [file, half notes higher, seconds at most].
    "clear": 0.5 in a recipe: so much of the voice lies above 200 Hz, where a phone still gives it; "lift": see clear."""
    home, count, size = os.path.join(folder, recipe["from"].split("/")[-1], recipe["folder"]), 0, 0
    os.makedirs(os.path.join(to, recipe["to"]), exist_ok=True)
    for kind, takes in recipe["shouts"].items():
        for i, (file, up, keep) in enumerate(takes):
            x = load(os.path.join(home, file), round(RATE / 2 ** (up / 12)))            # read at another speed, played at the usual one: higher
            x, _, _, _ = struck(x, None, keep, None, 0.08)
            if recipe.get("clear"):                                                      # loud again, with what is left
                y = clear(x, recipe["clear"], recipe.get("lift", 0.0))
                x = squeeze(y * (LOUD / loudness(y)))
            path = os.path.join(to, recipe["to"], kind + ("_%d" % (i + 1) if len(takes) > 1 else "") + ".ogg")
            pack(x * min(1.0, 0.97 / np.abs(x).max()), path, recipe.get("quality", 3))
            count, size = count + 1, size + os.path.getsize(path)
    print("%-10s %3d files %4d KB" % (name, count, size // 1000))
    return []


def pack(x, path, quality, rate=RATE):
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(rate), "-ac", "1", "-i", "-", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
        "-c:a", "libvorbis", "-q:a", str(quality), "-f", "ogg", path], input=np.clip(x, -1, 1).astype("<f4").tobytes(), check=True)


def wanted(recipe):
    """Every file of a source that a recipe may ask for, as patterns for git."""
    if "shouts" in recipe:
        return [recipe["folder"] + s[0] for takes in recipe["shouts"].values() for s in takes]
    if "hits" in recipe:
        return [h.get("folder", "") + f.replace("{mic}", m) for h in recipe["hits"].values() for l in h["layers"] for f in l for m in h.get("mics", {"": 1})]
    return [f for n in recipe["notes"] for l in recipe["layers"] for t in recipe.get("takes", [""]) for f in names(recipe, n, l, t)]


def get(book, folder):
    """Fetches single files, not libraries: VSCO 2 alone is 3 GB."""
    known = read(os.path.join(SHELF, "sources.json"))["sources"]
    for source in sorted({r["from"] for r in book["parts"].values()}):
        home = os.path.join(folder, source.split("/")[-1])
        if not os.path.isdir(home):
            subprocess.run(["git", "clone", "-q", "--filter=blob:none", "--no-checkout", "https://github.com/" + source, home], check=True)
        there = set(subprocess.run(["git", "-C", home, "ls-tree", "-rz", "--name-only", known[source]["commit"]], capture_output=True, text=True, check=True).stdout.split("\0"))
        files = {f for r in book["parts"].values() if r["from"] == source for f in wanted(r)} | {f for f, _ in book["licences"].get(source, {}).items()}
        files = sorted(f for f in files & there if not os.path.exists(os.path.join(home, f)))
        for i in range(0, len(files), 200):
            subprocess.run(["git", "--literal-pathspecs", "-C", home, "checkout", "-q", known[source]["commit"], "--"] + files[i:i + 200], check=True)
        print("%s: %d files" % (source, len(files)))


def main():
    ask = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument("words", nargs="+", help="get <item>, or an item of recipes/, then names of its instruments if not all")
    ask.add_argument("--from", dest="folder", required=True, help="where the sources lie, one folder each")
    ask.add_argument("--to", help="left out: shelf/art/shelf/<item>")
    said = ask.parse_args()
    words = said.words[1:] if said.words[0] == "get" else said.words
    path = os.path.join(HERE, "recipes", (words or ["?"])[0] + ".json")
    if not os.path.exists(path):
        fail("there is no recipe %s" % path, "take one of: " + ", ".join(sorted(f[:-5] for f in os.listdir(os.path.dirname(path)))))
    book = read(path)
    if said.words[0] == "get":
        get(book, said.folder)
        print("next: python3 tools/sound/cut.py %s --from %s" % (words[0], said.folder))
        return
    to = said.to or os.path.join(SHELF, "art/shelf", words[0])
    os.makedirs(to, exist_ok=True)
    told = []
    for name, recipe in book["parts"].items():
        if len(words) == 1 or name in words[1:]:
            told += (shouts if "shouts" in recipe else instrument)(name, recipe, said.folder, to)
    for source, files in book["licences"].items():
        for file, name in files.items():
            shutil.copyfile(os.path.join(said.folder, source.split("/")[-1], file), os.path.join(to, name))
    print("\n".join(told + ["next: godot --headless --path shelf -s tools/tables.gd, then listen: kit/sound/tools/hear_band.gd"]))


if __name__ == "__main__":
    main()
