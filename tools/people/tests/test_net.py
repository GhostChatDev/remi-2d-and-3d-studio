"""Nets: a cut is a clean line, thinning keeps the shape, and a fist made on the body is closed."""
import os
import sys
import unittest

import numpy as np

TOOL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, TOOL)

import ppl_body  # noqa: E402
import ppl_data  # noqa: E402
import ppl_hand  # noqa: E402
import ppl_net  # noqa: E402
import ppl_thin  # noqa: E402

DATA = os.path.exists(os.path.join(ppl_data.home(), "ready"))
FOLK = {"name": "try", "height": 1.78, "age": 0.1, "targets": {"african-female-young": 0.7, "caucasian-female-young": 0.3, "universal-female-young-maxmuscle-averageweight": 1.0, "stomach-tone-incr": 1.0}}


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
        edge = edge[half.p[edge, 1] < 0.9]               # the poles of the ball are open too
        self.assertGreater(len(edge), 20)
        self.assertLess(np.abs(exact(half.p[edge], None)).max(), 0.012, "the edge lies on the line that was asked for")

    def test_finer_splits_only_near_the_line(self):
        b = ball(8, 10)
        line = lambda p, w: p[:, 1] - 0.3
        fine = b.finer(line, 0.05, 0.15)
        self.assertGreater(len(fine.tris), len(b.tris) * 1.2)
        self.assertEqual(len(fine.edge()), len(b.edge()), "it is as closed as before")
        self.assertIn(b.p[-1].tolist(), fine.p.tolist())
        used = np.linalg.norm(np.cross(fine.p[fine.tris][:, 1] - fine.p[fine.tris][:, 0], fine.p[fine.tris][:, 2] - fine.p[fine.tris][:, 0]), axis=1).sum()
        plain = np.linalg.norm(np.cross(b.p[b.tris][:, 1] - b.p[b.tris][:, 0], b.p[b.tris][:, 2] - b.p[b.tris][:, 0]), axis=1).sum()
        self.assertAlmostEqual(used, plain, 6, "and covers the same")

    def test_thin_keeps_the_shape(self):
        b = ball(24, 40)
        f, uv = ppl_thin.thin([b.p], b.tris, b.tris, 500)
        self.assertLessEqual(len(f), 500)
        used = b.p[f]
        self.assertGreater(np.linalg.norm(used.mean(1), axis=1).min(), 0.90)
        n = np.cross(used[:, 1] - used[:, 0], used[:, 2] - used[:, 0])
        self.assertGreater(((n * used.mean(1)).sum(1) > 0).mean(), 0.99, "no face turned over")


@unittest.skipUnless(DATA, "NOT CHECKED: the body data is not here; python3 tools/people/people.py get")
class Hands(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.body = ppl_body.Body(FOLK)

    def test_a_fist_is_closed(self):
        fist = ppl_hand.shapes(self.body)["fist"]
        tips = {}
        for S, s in ((".L", "_l"), (".R", "_r")):
            palm = self.palm(fist, S)
            for f in (2, 3, 4, 5):
                i, w = self.body.base.weights["finger%d-3%s" % (f, S)]
                tips[f, S] = np.linalg.norm(fist[i[w > 0.6]][:, None] - palm[None], axis=2).min()
        self.assertLess(max(tips.values()), 0.02, "every finger tip is within 2 cm of the palm: %s" % tips)

    def palm(self, p, S):
        i = np.concatenate([self.body.base.weights["metacarpal%d%s" % (k, S)][0][self.body.base.weights["metacarpal%d%s" % (k, S)][1] > 0.5] for k in (1, 2, 3, 4)])
        return p[i]


if __name__ == "__main__":
    unittest.main()
