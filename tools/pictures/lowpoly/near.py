"""What paint.py needs from scipy and Pillow, in plain numpy, so that it also runs in Blender's own Python, which has neither."""
import numpy as np


class Near:
    """All points within r of a place. Same answer as scipy's cKDTree.query_ball_point, in another order."""
    def __init__(self, points, cell=.03):
        self.cell = cell; self.lo = points.min(0); at = ((points - self.lo) / cell).astype(np.int64); self.n = at.max(0) + 1
        key = (at[:, 0] * self.n[1] + at[:, 1]) * self.n[2] + at[:, 2]; self.order = np.argsort(key, kind='stable'); self.key = key[self.order]; self.points = points[self.order]

    def query_ball_point(self, p, r):
        a = np.clip(np.floor((p - r - self.lo) / self.cell), 0, self.n - 1).astype(np.int64); b = np.clip(np.floor((p + r - self.lo) / self.cell), 0, self.n - 1).astype(np.int64)
        x, y = np.meshgrid(np.arange(a[0], b[0] + 1), np.arange(a[1], b[1] + 1)); row = ((x * self.n[1] + y) * self.n[2]).ravel()
        first = np.searchsorted(self.key, row + a[2]); last = np.searchsorted(self.key, row + b[2], side='right')
        some = [np.arange(i, j) for i, j in zip(first, last) if j > i]
        if not some: return np.zeros(0, int)
        ids = np.concatenate(some); d = self.points[ids] - p
        return self.order[ids[np.einsum('ij,ij->i', d, d) <= r * r]]


def spread(pic, on, rounds=48):
    """The colours grow outwards over the empty dots, one dot a round; what is still empty then gets the middle colour."""
    pic = pic.copy(); on = on.copy(); middle = pic[on].mean(0)
    for _ in range(rounds):
        if on.all(): break
        total = np.zeros_like(pic); count = np.zeros(on.shape, np.float32)
        for axis, step in ((0, 1), (0, -1), (1, 1), (1, -1)):
            there = np.roll(on, step, axis); total += np.roll(pic, step, axis) * there[..., None]; count += there
        new = ~on & (count > 0); pic[new] = total[new] / count[new][:, None]; on |= new
    pic[~on] = middle
    return pic
