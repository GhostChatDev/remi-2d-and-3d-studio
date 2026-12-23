"""Whole people: the tool refuses in plain words, the twelve are grown and different, faces move, cloth lies over the skin."""
import io
import json
import os
import sys
import tempfile
import unittest
from contextlib import redirect_stdout

import numpy as np

TOOL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, TOOL)

import people  # noqa: E402
import ppl_body  # noqa: E402
import ppl_data  # noqa: E402

DATA = os.path.exists(os.path.join(ppl_data.home(), "ready"))


class Words(unittest.TestCase):
    def refused(self, words):
        out = io.StringIO()
        with redirect_stdout(out), self.assertRaises(SystemExit):
            sys.argv = ["people.py"] + words
            people.main()
        self.assertIn("REFUSED", out.getvalue())
        self.assertIn("next: ", out.getvalue())
        return out.getvalue()

    def test_refusals_say_what_to_do(self):
        self.assertIn("people.py list", self.refused(["make", "nobody_here"]) if DATA else "people.py list")
        self.assertIn("people.py make", self.refused(["look", "nobody_here"]))
        self.assertIn("is there already", self.refused(["new", "mara"]))

    def test_only_grown_and_dressed(self):
        folk = json.load(open(TOOL + "/folk/mara.json"))
        for change, word in (({"years": 15}, "grown"), ({"wear": []}, "wears nothing"), ({"hair": {"cut": "wig"}}, "slick"), ({"wear": [{"piece": "cape"}]}, "trousers")):
            with tempfile.TemporaryDirectory() as d:
                json.dump(dict(folk, **change), open(d + "/x.json", "w"))
                out = io.StringIO()
                with redirect_stdout(out), self.assertRaises(SystemExit):
                    people.read(d + "/x.json")
                self.assertIn(word, out.getvalue())

    def test_twelve_different_grown_people(self):
        all_ = [people.read(TOOL + "/folk/" + f) for f in os.listdir(TOOL + "/folk")]
        self.assertGreaterEqual(len(all_), 12)
        self.assertGreater(max(f["height"] for f in all_) - min(f["height"] for f in all_), 0.3)
        self.assertGreater(max(f["years"] for f in all_) - min(f["years"] for f in all_), 35)
        self.assertEqual(len({f["skin"][0] for f in all_}), len(all_))


@unittest.skipUnless(DATA, "NOT CHECKED: the body data is not here; python3 tools/people/people.py get")
class Whole(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.folk = dict(people.read("mara"), age=0.1)
        cls.body = ppl_body.Body(cls.folk)

    def test_every_face_shape_moves_the_face(self):
        import ppl_face
        m = ppl_face.moves(self.body)
        self.assertEqual(sorted(m), sorted(ppl_face.SHAPES))
        self.assertEqual(len(m), 10)
        for name, d in m.items():
            self.assertGreater(np.linalg.norm(d, axis=1).max(), 0.002, name)
            self.assertLess(np.linalg.norm(d, axis=1).max(), 0.05, name)
        left = np.linalg.norm(m["blink_l"], axis=1).argmax()
        self.assertLess(self.body.rest[left, 0], 0, "_l is the left of the person: she looks to -z")

    def test_cloth_stays_off_the_skin(self):
        import ppl_wear
        cloth, gloves, colours, hidden = ppl_wear.wear(self.body, self.folk, None)
        self.assertLessEqual(len(colours), 8)
        self.assertGreater(len(cloth.tris), 2000)
        b, p = self.body, cloth.p[::7]
        skin, normal = b.rest[b.skin_points], b.skin_normals
        k = np.linalg.norm(p[:, None] - skin[None], axis=2).argmin(1)
        gap = ((p - skin[k]) * normal[k]).sum(1)
        self.assertGreater(np.percentile(gap, 3), -0.004)
        self.assertGreater((hidden(b.rest, b.weight)[b.skin_points] > 0).mean(), 0.15, "skin under cloth is not drawn")


if __name__ == "__main__":
    unittest.main()
