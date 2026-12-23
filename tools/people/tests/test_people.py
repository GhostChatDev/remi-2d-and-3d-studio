"""The people tool: its bones are those of the kit, its nets stay whole, hands close, and it refuses in plain words.

    python3 -m unittest discover -s tools/people/tests      about 40 seconds; without the body data (people.py get) only the parts that need none
"""
import io
import json
import os
import re
import subprocess
import sys
import tempfile
import unittest
from contextlib import redirect_stdout

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
STUDIO = os.path.dirname(os.path.dirname(TOOL))
sys.path.insert(0, TOOL)

import people  # noqa: E402
import ppl_body  # noqa: E402
import ppl_data  # noqa: E402
import ppl_glb  # noqa: E402
import ppl_net  # noqa: E402
import ppl_thin  # noqa: E402

DATA = os.path.exists(os.path.join(ppl_data.home(), "ready"))
LOOK = {"height": 1.86, "legs": 1.04, "arms": 0.97, "shoulders": 1.1, "hips": 0.93, "hands": 1.05, "neck": 1.0, "hair_long": 0.4, "head": 0.7, "belt_ends": 0.3, "coat": 0.35}


def ball(rings=16, sides=24):
    t, a = np.meshgrid(np.linspace(0.001, np.pi - 0.001, rings), np.linspace(0, 2 * np.pi, sides + 1)[:-1], indexing="ij")
    p = np.stack([np.sin(t) * np.cos(a), np.cos(t), -np.sin(t) * np.sin(a)], -1).reshape(-1, 3)
    tris = [x for i in range(rings - 1) for k in range(sides) for q, r in ((i * sides + k, i * sides + (k + 1) % sides),) for x in ((q, q + sides, r + sides), (q, r + sides, r))]
    return ppl_net.Net(p, tris, np.eye(27)[np.zeros(len(p), int)])


class Parts(unittest.TestCase):
    def test_cut_is_a_clean_line(self):
        b = ball()
        exact = lambda p, w: p[:, 1] - 0.3 - 0.1 * np.sin(4 * p[:, 0])
        half = b.cut(exact(b.p, b.w), exact)
        self.assertGreater(exact(half.p, half.w).min(), -1e-2)
        edge = np.unique(half.edge())
        self.assertGreater(len(edge), 20)
        self.assertLess(np.abs(exact(half.p[edge], None)).max(), 0.012, "the edge lies on the line that was asked for")

    def test_thin_keeps_the_shape(self):
        b = ball(24, 40)
        f, uv = ppl_thin.thin([b.p], b.tris, b.tris, 500)
        self.assertLessEqual(len(f), 500)
        used = b.p[f]
        self.assertGreater(np.linalg.norm(used.mean(1), axis=1).min(), 0.90)
        n = np.cross(used[:, 1] - used[:, 0], used[:, 2] - used[:, 0])
        self.assertGreater(((n * used.mean(1)).sum(1) > 0).mean(), 0.99, "no face turned over")

    def test_glb_is_whole(self):
        b = ball()
        glb = ppl_glb.Glb(ppl_body.NAMES, ppl_body.PARENTS, ppl_body.rest_bones(LOOK))
        b.moves = {"up": np.tile([0, 0.1, 0], (len(b.p), 1))}
        glb.mesh("face", [b.surface("skin")], ["up"])
        with tempfile.TemporaryDirectory() as d:
            glb.write(d + "/a.glb", "a", {"say": "x"})
            raw = open(d + "/a.glb", "rb").read()
        size = int.from_bytes(raw[12:16], "little")
        doc = json.loads(raw[20:20 + size])
        self.assertEqual(len(raw), int.from_bytes(raw[8:12], "little"))
        self.assertEqual([m["name"] for m in doc["meshes"]], ["face", "face_light"])
        self.assertNotIn("extensionsRequired", doc)
        self.assertEqual(doc["meshes"][0]["extras"]["targetNames"], ["up"])

    def test_bones_are_those_of_the_kit(self):
        script = "extends SceneTree\nfunc _initialize() -> void:\n\tvar b := RigBones.make(%s)\n\tvar out := []\n\tfor p in b.rest: out.append([p.x, p.y, p.z])\n\tfor c in RigTails.plan(%s, b):\n\t\tfor p in c.points: out.append([p.x, p.y, p.z])\n\tprint(\"HERE\", JSON.stringify(out))\n\tquit()\n" % (json.dumps(LOOK), json.dumps(LOOK))
        with tempfile.TemporaryDirectory() as d:
            open(d + "/bones.gd", "w").write(script)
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

    def test_licence_and_state(self):
        text = open(ppl_data.licence()).read()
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
        self.assertAlmostEqual(skin[:, 1].max(), self.folk["height"], delta=0.04)

    def test_a_fist_is_closed(self):
        import ppl_hand
        fist = ppl_hand.shapes(self.body)["fist"]
        tips = {}
        for S, s in ((".L", "_l"), (".R", "_r")):
            palm, n = self.palm(fist, S)
            for f in (2, 3, 4, 5):
                i, w = self.body.base.weights["finger%d-3%s" % (f, S)]
                tips[f, S] = np.linalg.norm(fist[i[w > 0.6]][:, None] - palm[None], axis=2).min()
        self.assertLess(max(tips.values()), 0.02, "every finger tip is within 2 cm of the palm: %s" % tips)

    def palm(self, p, S):
        i = np.concatenate([self.body.base.weights["metacarpal%d%s" % (k, S)][0][self.body.base.weights["metacarpal%d%s" % (k, S)][1] > 0.5] for k in (1, 2, 3, 4)])
        return p[i], None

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
        import ppl_make
        import ppl_atlas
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
