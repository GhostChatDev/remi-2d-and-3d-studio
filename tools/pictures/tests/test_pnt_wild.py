import json
import os
import sys
import tempfile
import unittest

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pnt_make as K          # noqa: E402
from test_pnt_make import raw          # noqa: E402

BODIES = {
    "gnasher": ("nibbler", "skin: #7a3d63, second #4a2440\n", ["body", "jaw", "lid_l", "lid_r", "mane_0", "mane_2", "ear_l", "thigh_l", "shin_r", "foot_r"]),
    "gnasher, old 1": ("nibbler", "skin: #5c3450, second #38203a\n", ["jaw", "lamp_0", "lamp_1"]),
    "husk": ("flitter", "shell: #a8483a, second #4a2038\nwings: #dcbb84, second #a0563a\nglow: #ffc860\n", ["body", "petal_0", "petal_4", "wing_l", "wing_l_tip", "low_r", "stalk"]),
    "lampmoth": ("moth", "skin: #f3e6cc\nwings: #f0e2bf, second #2f8c8a\nglow: #ffd170\n", ["head", "lid_l", "brow_r", "mouth", "arm_l", "lamp", "feeler_r", "wing_l", "low_l_tip"]),
}


class Wild(unittest.TestCase):
    def test_each_body(self):
        for body, (family, colours, bones) in BODIES.items():
            with self.subTest(body), tempfile.TemporaryDirectory() as t:
                text = os.path.join(t, "figure.txt")
                with open(text, "w") as f:
                    f.write("name: Try\nbody: %s\n%spicture: 256\n" % (body, colours))
                self.assertEqual(K.main([text]), 0)
                j = json.load(open(os.path.join(t, "figure.json")))
                self.assertEqual(j["is"], family)                # kit paint gives it the room and the glow of that family
                names = [b["name"] for b in j["bones"]]
                self.assertEqual([b for b in bones if b not in names], [])
                y = np.concatenate([raw(p["pos"]).reshape(-1, 3)[:, 1] for p in j["parts"].values()])
                self.assertLess(float(y.max()), 1.6)
                if family == "nibbler":
                    self.assertAlmostEqual(float(y.min()), 0.0, delta=0.03)      # it stands on the floor
                self.assertGreater(j["marks"]["crown"], 0.5)


if __name__ == "__main__":
    unittest.main()
