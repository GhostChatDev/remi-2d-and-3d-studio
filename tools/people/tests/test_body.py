"""The body: its bones are those of the kit, its joints sit in them, its licence is the one of the makers."""
import json
import os
import re
import subprocess
import sys
import tempfile
import unittest

import numpy as np

TOOL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, TOOL)

import ppl_body  # noqa: E402
import ppl_data  # noqa: E402

STUDIO = os.path.dirname(os.path.dirname(TOOL))
DATA = os.path.exists(os.path.join(ppl_data.home(), "ready"))
LOOK = {"height": 1.86, "legs": 1.04, "arms": 0.97, "shoulders": 1.1, "hips": 0.93, "hands": 1.05, "neck": 1.0, "hair_long": 0.4, "head": 0.7, "belt_ends": 0.3, "coat": 0.35}
FOLK = {"name": "try", "height": 1.78, "age": 0.1, "targets": {"african-female-young": 0.7, "caucasian-female-young": 0.3, "universal-female-young-maxmuscle-averageweight": 1.0, "stomach-tone-incr": 1.0}}


class Bones(unittest.TestCase):
    def test_bones_are_those_of_the_kit(self):
        script = "extends SceneTree\nfunc _initialize() -> void:\n\tvar b := RigBones.make(%s)\n\tvar out := []\n\tfor p in b.rest: out.append([p.x, p.y, p.z])\n\tfor c in RigTails.plan(%s, b):\n\t\tfor p in c.points: out.append([p.x, p.y, p.z])\n\tprint(\"HERE\", JSON.stringify(out))\n\tquit()\n" % (json.dumps(LOOK), json.dumps(LOOK))
        with tempfile.TemporaryDirectory() as d:
            with open(d + "/bones.gd", "w") as f:
                f.write(script)
            try:
                got = subprocess.run([os.environ.get("GODOT", "godot"), "--headless", "--path", STUDIO + "/proof/arcade", "-s", d + "/bones.gd"], capture_output=True, text=True, timeout=60).stdout
            except OSError:
                self.skipTest("no Godot here")
        if "HERE" not in got:
            self.skipTest("the project is not imported yet: " + got[-200:])
        kit = np.array(json.loads(re.search(r"HERE(.*)", got).group(1)))
        rest = ppl_body.rest_bones(LOOK)
        self.assertLess(np.abs(kit[:27] - rest).max(), 1e-5)
        chain, ends = ppl_body.chains(LOOK, rest)
        mine, last = [], ""
        for name, _, p in chain:
            stem = name.rsplit("_", 1)[0]
            if last and stem != last:
                mine.append(ends[last])
            mine.append(p)
            last = stem
        mine.append(ends[last])
        self.assertLess(np.abs(kit[27:] - np.array(mine)).max(), 1e-5, "loose parts too")


@unittest.skipUnless(DATA, "NOT CHECKED: the body data is not here; python3 tools/people/people.py get")
class Body(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.body = ppl_body.Body(FOLK)

    def test_licence_and_state(self):
        with open(ppl_data.licence()) as f:
            text = f.read()
        self.assertIn("CC0", text)
        head = subprocess.run(["git", "-C", ppl_data.home(), "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
        self.assertEqual(head, ppl_data.COMMIT)

    def test_joints_sit_where_the_kit_wants_them(self):
        b = self.body
        for name, bone in (("upperleg01.L", "thigh_l"), ("lowerleg01.R", "shin_r"), ("upperarm01.L", "uarm_l"), ("lowerarm01.R", "farm_r"), ("wrist.L", "hand_l")):
            i = ppl_body.BONE[bone]
            at = b.A[i] @ b.j(name) + b.T[i]
            self.assertLess(np.linalg.norm(at - b.bones[i]), 0.02, name)
        skin = b.rest[np.unique(b.base.faces["body"])]
        self.assertAlmostEqual(skin[:, 1].min(), 0.0, 3)
        self.assertAlmostEqual(skin[:, 1].max(), FOLK["height"], delta=0.04)


if __name__ == "__main__":
    unittest.main()
