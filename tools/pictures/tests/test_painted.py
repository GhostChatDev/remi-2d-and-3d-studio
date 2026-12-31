"""A painted body (tools/painted): bones, moves, a skin with the face on it, and nothing torn off."""
import json, os, struct, sys, tempfile, unittest
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'painted'))
import frog, glb


class Painted(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.dir = tempfile.TemporaryDirectory(); cls.skin = os.path.join(cls.dir.name, 'frog.png'); path = os.path.join(cls.dir.name, 'frog.glb')
        cls.body = frog.build(); frog.painted(cls.body, cls.skin); glb.save(path, cls.body, cls.skin, frog.MOVES)
        data = open(path, 'rb').read(); size = struct.unpack('<I', data[12:16])[0]; cls.data = data; cls.doc = json.loads(data[20:20 + size])

    @classmethod
    def tearDownClass(cls): cls.dir.cleanup()

    def part(self, name, how='RGB'):
        im = np.asarray(Image.open(self.skin).convert(how)).astype(int); high, wide = im.shape[:2]; x, y, w, h = self.body.cells[name]
        return im[int(y * high):int((y + h) * high), int(x * wide):int((x + w) * wide)]

    def test_file(self):
        self.assertEqual(struct.unpack('<I', self.data[8:12])[0], len(self.data))
        self.assertEqual({a['name'] for a in self.doc['animations']}, {'idle', 'walk', 'run', 'strike', 'jump', 'dash', 'hurt', 'win'})
        self.assertEqual(len(self.doc['skins'][0]['joints']), 18); self.assertLess(len(self.data), 2_000_000)

    def test_face_is_on_the_skin(self):
        for side in ('eye_l', 'eye_r'):
            part = self.part(side)
            self.assertTrue((part.sum(2) > 660).any(), side + ' has white'); self.assertTrue((part.sum(2) < 150).any(), side + ' has a pupil')

    def test_strokes_are_seen(self):
        self.assertGreater(self.part('belly', 'L').std(), 5)


if __name__ == '__main__':
    unittest.main()
