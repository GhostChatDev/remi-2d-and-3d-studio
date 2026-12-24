"""Weapons with a long shaft and the hat of the toll keeper: pnt_pole.py. The painted look is judged from sheets, not here."""
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import pnt_make as K          # noqa: E402

FIGURE = """name: Tilly
body: man, lean
age: 60
skin: #c98a62
hair: short, #403030
coat: #5f8499, lining #a85a3a
trousers: #405060
boots: #503020, high 0.3
%s
picture: 256
"""


def make(more):
    with tempfile.TemporaryDirectory() as t:
        text = os.path.join(t, "figure.txt")
        with open(text, "w") as f:
            f.write(FIGURE % more)
        assert K.main([text]) == 0
        return json.load(open(os.path.join(t, "figure.json")))


class Pole(unittest.TestCase):
    def test_pole_and_roof(self):
        j = make("weapon: pole, #cfa365\nhat: roof, #c0693f, second #7a4030\nmask: slot, #6a5040")
        names = [b["name"] for b in j["bones"]]
        self.assertIn("weapon", names)
        for lamp in ("lamp_a_1", "lamp_b_1"):          # the lamps of life hang on bones of their own
            self.assertIn(lamp, names)

    def test_stick(self):
        j = make("weapon: stick, #7a5a3a")
        self.assertIn("weapon", [b["name"] for b in j["bones"]])


if __name__ == "__main__":
    unittest.main()
