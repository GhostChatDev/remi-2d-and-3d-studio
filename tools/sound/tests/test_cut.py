"""python3 -m unittest discover -s tools/sound/tests       cuts notes that this test makes itself, so it needs no recordings"""
import contextlib
import io
import math
import os
import sys
import tempfile
import unittest

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))
import cut  # noqa: E402

R = cut.RATE


def bowed(midi, seconds, seed=1):
    """A note as a player gives it: silence, a slow begin, vibrato, breath, never quite the same strength."""
    t = np.arange(int(seconds * R)) / R
    hz = 440 * 2 ** ((midi - 69) / 12) * (1 + 0.004 * np.sin(2 * np.pi * 5.3 * t))
    turn = 2 * np.pi * np.cumsum(hz) / R
    s = sum(np.sin(turn * h) / h for h in range(1, 9)) + np.random.default_rng(seed).normal(0, 0.03, len(t))
    strong = np.minimum(t / 0.3, 1) * (1 + 0.25 * np.sin(2 * np.pi * 0.4 * t))
    return np.concatenate([np.zeros(int(0.7 * R)), s * strong * 0.1])


class Cut(unittest.TestCase):
    def test_pitch(self):
        for midi in (40.0, 57.13, 79.8):
            got, sure = cut.pitch(bowed(midi, 3.0)[R:], round(midi))
            self.assertAlmostEqual(got, midi, delta=0.03)
            self.assertTrue(sure)
        self.assertFalse(cut.pitch(bowed(60.0, 3.0)[R:], 61)[1], "a note that is not where its name says is told")

    def test_names(self):
        self.assertEqual([cut.number("A4"), cut.number("C#2"), cut.number("LowE:Gs2")], [69, 37, 44])
        self.assertEqual(cut.number("3", {"tuned": {"3": 49.5}}), 49.5)

    def test_held(self):
        x, facts, sure, like = cut.held(bowed(62.0, 6.0), 62, 3.0)
        self.assertTrue(sure and like > 0.8)
        self.assertAlmostEqual(facts["midi"], 62.0, delta=0.03)
        self.assertTrue(0.03 * R < facts["lead"] < 0.3 * R, "the silence is gone, the begin of the bow is known")
        round_ = np.concatenate([x, x[facts["loop"]:], x[facts["loop"]:]])
        jumps = np.abs(np.diff(round_, 2))
        self.assertLess(jumps[len(x) - 9:len(x) + 9].max(), np.percentile(jumps[facts["loop"]:len(x) - 99], 99.9) * 1.3, "no click where it goes round")
        waves = cut.levels(round_[facts["loop"]:], 100)
        self.assertLess(20 * np.log10(waves.max() / waves.min()), 3.0, "and no swell that comes again and again")

    def test_struck(self):
        t = np.arange(3 * R) / R
        x, facts, _, _ = cut.struck(np.concatenate([np.zeros(9000), np.sin(2 * np.pi * 220 * t) * np.exp(-t * 3)]), 57, 1.0)
        self.assertLess(int(np.argmax(np.abs(x) > 0.05)), 0.004 * R, "a blow begins at once")
        self.assertEqual((abs(x[-1]) < 0.001, len(x)), (True, R), "and dies before the file ends")
        self.assertAlmostEqual(cut.loudness(x), cut.LOUD, delta=0.02)

    def test_item(self):
        """From files to an item: sound, list, licence byte for byte."""
        with tempfile.TemporaryDirectory() as box:
            home = os.path.join(box, "from", "Tiny")
            os.makedirs(home)
            for note, layer in (("C3", 1), ("C3", 2), ("G3", 1)):
                cut.pack(bowed(cut.number(note), 5.0, layer), os.path.join(home, "%s_%d.ogg" % (note, layer)), 6)
            recipe = {"says": "x", "from": "ada/Tiny", "kind": "held", "files": "{note}_{layer}.ogg", "notes": ["C3", "E3", "G3"], "layers": [1, 2], "keep": 2.5}
            with contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(cut.instrument("tiny", recipe, os.path.join(box, "from"), box), [])
            listed = cut.read(os.path.join(box, "tiny.json"))
            self.assertEqual([(round(n["midi"]), n["layer"]) for n in listed["notes"]], [(48, 0), (48, 1), (55, 0)], "a note that nobody recorded is left out")
            x = cut.load(os.path.join(box, "tiny.vorbis"))
            self.assertAlmostEqual(len(x), listed["samples"], delta=2)
            for n in listed["notes"]:
                self.assertAlmostEqual(cut.pitch(x[n["at"] + n["loop"]:n["at"] + n["len"]], round(n["midi"]))[0], n["midi"], delta=0.04)

    def test_recipes(self):
        """What a recipe takes has a licence that comes along, and a source whose licence was read."""
        known = cut.read(os.path.join(cut.SHELF, "sources.json"))["sources"]
        for file in os.listdir(os.path.join(HERE, "../recipes")):
            book = cut.read(os.path.join(HERE, "../recipes", file))
            for name, r in book["parts"].items():
                self.assertIn(r["from"], known, name)
                self.assertIn(r["from"], book["licences"], name)
                self.assertTrue(cut.wanted(r), name)
            for files in book["licences"].values():
                for to in files.values():
                    self.assertTrue(os.path.exists(os.path.join(cut.SHELF, "art/shelf", file[:-5], to)), to)

    def test_shouts(self):
        """Every shout a file, all equally loud, one read faster is higher and shorter."""
        with tempfile.TemporaryDirectory() as home:
            os.makedirs(os.path.join(home, "pack", "ogg"))
            for i, loud in enumerate((0.2, 3.0)):
                cut.pack(np.clip(bowed(60, 0.6, i) * loud, -0.99, 0.99), os.path.join(home, "pack", "ogg", "%d.ogg" % i), 6)
            recipe = {"from": "x/pack", "folder": "ogg/", "to": "mara", "shouts": {"heavy": [["0.ogg", 0, 0.5], ["1.ogg", 5, 0.5]], "die": [["1.ogg", 0, 0.5]]}}
            with contextlib.redirect_stdout(io.StringIO()):
                cut.shouts("mara", recipe, home, home)
            got = {f: cut.load(os.path.join(home, "mara", f)) for f in sorted(os.listdir(os.path.join(home, "mara")))}
            self.assertEqual(list(got), ["die.ogg", "heavy_1.ogg", "heavy_2.ogg"])
            for x in got.values():                                               # one side read as two comes in 3 dB softer
                self.assertAlmostEqual(20 * np.log10(cut.loudness(x) * 2 ** 0.5 / cut.LOUD), 0, delta=1)
            self.assertAlmostEqual(cut.pitch(got["heavy_2.ogg"][4000:], 65)[0], 65, delta=0.15)

    def test_clear(self):
        """A voice that is all rumble is made lighter below 200 Hz, one that is not stays as it was."""
        t = np.arange(cut.RATE) / cut.RATE
        words = 0.1 * np.sin(math.tau * 700 * t) + 0.05 * np.sin(math.tau * 1800 * t)
        dull = words + 0.6 * np.sin(math.tau * 90 * t)
        self.assertLess(cut.above(dull), 0.1)
        self.assertAlmostEqual(cut.above(cut.clear(dull, 0.5)), 0.5, delta=0.02)
        self.assertTrue(np.array_equal(cut.clear(words, 0.5), words))

    def test_shelf(self):
        """What lies on the shelf: every shout and every call within 2 dB of the others, and no larger than told."""
        for item, most in (("band", 5.0e6), ("voices", 1.2e6), ("announcer", 0.6e6)):
            home = os.path.join(cut.SHELF, "art", "shelf", item)
            files = [os.path.join(d, f) for d, _, fs in os.walk(home) for f in fs]
            self.assertLess(sum(map(os.path.getsize, files)), most, item)
            loud = [20 * np.log10(cut.loudness(cut.load(f)) / cut.LOUD) for f in files if f.endswith(".ogg")]
            if loud:
                self.assertLess(max(loud) - min(loud), 2.0, item)
                dull = {os.path.basename(f): round(cut.above(cut.load(f)), 2) for f in files if f.endswith(".ogg") and cut.above(cut.load(f)) < 0.4}
                self.assertEqual(dull, {}, item + ": less than two fifths of it above 200 Hz, so a phone loses the voice")

    def test_refuses(self):
        with contextlib.redirect_stdout(io.StringIO()) as said, self.assertRaises(SystemExit):
            sys.argv = ["cut.py", "nonsense", "--from", "."]
            cut.main()
        self.assertIn("next: take one of: ", said.getvalue())
        self.assertIn("band", said.getvalue())


if __name__ == "__main__":
    unittest.main()
