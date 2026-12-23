"""The file that comes out is whole and says what is in it."""
import json
import os
import sys
import tempfile
import unittest

import numpy as np

TOOL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, TOOL)
sys.path.insert(0, TOOL + "/tests")

import ppl_body  # noqa: E402
import ppl_glb  # noqa: E402
from test_net import ball  # noqa: E402

LOOK = {"height": 1.86, "legs": 1.04, "arms": 0.97, "shoulders": 1.1, "hips": 0.93, "hands": 1.05, "neck": 1.0, "hair_long": 0.4, "head": 0.7, "belt_ends": 0.3, "coat": 0.35}


class File(unittest.TestCase):
    def test_glb_is_whole(self):
        b = ball()
        glb = ppl_glb.Glb(ppl_body.NAMES, ppl_body.PARENTS, ppl_body.rest_bones(LOOK))
        b.moves = {"up": np.tile([0, 0.1, 0], (len(b.p), 1))}
        glb.mesh("face", [b.surface("skin")], ["up"])
        with tempfile.TemporaryDirectory() as d:
            glb.write(d + "/a.glb", "a", {"say": "x"})
            with open(d + "/a.glb", "rb") as f:
                raw = f.read()
        size = int.from_bytes(raw[12:16], "little")
        doc = json.loads(raw[20:20 + size])
        self.assertEqual(len(raw), int.from_bytes(raw[8:12], "little"))
        self.assertEqual([m["name"] for m in doc["meshes"]], ["face", "face_light"])
        self.assertNotIn("extensionsRequired", doc)
        self.assertEqual(doc["meshes"][0]["extras"]["targetNames"], ["up"])


if __name__ == "__main__":
    unittest.main()
