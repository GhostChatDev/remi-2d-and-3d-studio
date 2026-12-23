"""Measures the light people against the near ones: how far the outline is off, and whether a move tears the skin.

  python3 check_light.py --people <folder> [--light <folder>] [id ...]

Outline: both bodies walk, seen from four sides, as black shapes with 3 mm dots. "from" is the distance in metres at which the worst
twentieth of the outline is off by 1.5 dots of a picture 1080 dots high with a view of 60 degrees.
Slide: how far a foot that stands on the ground wanders during one step of walk and run, in centimetres, at the speed the file asks for.
Stretch: how much the most drawn-out edge between two bones grows in walk, run and talk, against the near body itself."""
import argparse
import json
import os
import sys
import numpy as np
from scipy import ndimage

HERE = os.path.dirname(os.path.realpath(__file__))
sys.path.insert(0, HERE)
import near                                                                                                 # noqa: E402

DOT = 0.003
NEAR_GROUND = 0.02     # metres; with 12 mm the standing foot of lia and mira, rocking from heel to toe, was lost now and then


def body(f, bones, which):
    """[(points, triangles, weights, picture place, picture with holes or None)] of the meshes with these names."""
    out = []
    for m in f.j["meshes"]:
        if m["name"] not in which:
            continue
        for p in m["primitives"]:
            a = p["attributes"]
            mat = f.j["materials"][p["material"]]
            if mat["name"] == "soft":
                continue
            pos = f.values(a["POSITION"]).astype(float)
            w = np.zeros((len(pos), len(bones.names)))
            jo, we = f.values(a["JOINTS_0"]).astype(int), f.values(a["WEIGHTS_0"])
            for i in range(4):
                np.add.at(w, (np.arange(len(pos)), jo[:, i]), we[:, i])
            holes = f.picture(mat["pbrMetallicRoughness"]["baseColorTexture"]["index"]) if mat["name"] == "hair" else None
            out.append((pos, f.values(p["indices"]).reshape(-1, 3).astype(int), w, f.values(a["TEXCOORD_0"]).astype(float), holes))
    return out


def shape(parts, bones, pose, side):
    im = np.zeros((760, 640), bool)
    for pos, tri, w, uv, holes in parts:
        c = bones.bend(pos, w, pose)[tri]
        who, k = near.spread_over(c, DOT * 0.7)
        p = np.einsum("ij,ijk->ik", k, c[who])
        if holes is not None:
            p = p[near.look_up(holes, np.einsum("ij,ijk->ik", k, uv[tri[who]]))[:, 3] > 0.45]
        x = p[:, 0] * np.cos(side) - p[:, 2] * np.sin(side)
        im[np.clip((p[:, 1] / DOT + 60).astype(int), 0, 759), np.clip((x / DOT + 320).astype(int), 0, 639)] = True
    return ndimage.binary_closing(im, iterations=2)


def off(a, b):
    """Distances in mm from every place of the one outline to the other, both ways."""
    ea, eb = a & ~ndimage.binary_erosion(a), b & ~ndimage.binary_erosion(b)
    return np.r_[ndimage.distance_transform_edt(~eb)[ea], ndimage.distance_transform_edt(~ea)[eb]] * DOT * 1000


def stretch(parts, bones, f):
    worst = 0.0
    for pos, tri, w, _, _ in parts:
        e = np.unique(np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), 1), axis=0)
        l0 = np.linalg.norm(pos[e[:, 0]] - pos[e[:, 1]], axis=1)
        e, l0 = e[l0 > 0.012], l0[l0 > 0.012]
        for m, n in (("walk", 8), ("run", 6), ("talk", 3)):
            for i in range(n):
                q = bones.bend(pos, w, bones.pose(m, i / n))
                worst = max(worst, float((np.linalg.norm(q[e[:, 0]] - q[e[:, 1]], axis=1) / l0).max()))
    return worst


def slide(parts, bones, f, moves):
    """For walk and run: the way over the ground of the foot that carries the person, in cm for every step.
    The other foot swings forward a few millimetres above the ground, so at each moment the foot that moves less is the one that carries."""
    out = []
    feet = [[i for i, n in enumerate(bones.names) if n in ("foot" + s, "ball" + s)] for s in ("_l", "_r")]
    for m in ("walk", "run"):
        n, long, way = 48, moves[m]["time"], np.full((2, 48), np.nan)
        for k, foot in enumerate(feet):
            sole = [(pos[at], w[at]) for pos, _, w, _, _ in parts for at in [np.nonzero((w[:, foot].sum(1) > 0.8) & (pos[:, 1] < 0.03))[0]]]
            pos, w = np.concatenate([a for a, _ in sole]), np.concatenate([b for _, b in sole])
            q = np.stack([bones.bend(pos, w, bones.pose(m, i / n)) for i in range(n)])
            q = np.concatenate([q, q[:1]])
            low = q[..., 1].min()
            for i in range(n):
                down = (q[i, :, 1] < low + NEAR_GROUND) & (q[i + 1, :, 1] < low + NEAR_GROUND)
                if down.any():
                    d = q[i + 1, down] - q[i, down]
                    d[:, 2] += moves[m]["speed"] * long / n
                    way[k, i] = np.linalg.norm(d[:, [0, 2]].mean(0))
        some = ~np.isnan(way).all(0)                                    # in a run nobody carries while both feet are in the air
        out.append(np.nanmin(way[:, some], 0).sum() * 100 / 2)
    return out


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--people", required=True)
    a.add_argument("--light", default="")
    a.add_argument("ids", nargs="*")
    args = a.parse_args()
    light = args.light or args.people
    book = json.load(open(os.path.join(light, "light.json")))
    print("%-8s %-7s %6s %8s %8s %7s %8s   %s" % ("who", "size", "tris", "mean mm", "95% mm", "from m", "stretch", "slide walk run"))
    for i in args.ids or sorted(book):
        f, g = near.File(os.path.join(args.people, i + ".glb")), near.File(os.path.join(light, i + "_light.glb"))
        b, c = near.Bones(f), near.Bones(g)
        n = body(f, b, ("head", "body"))
        views = [(at, side) for at in (0.05, 0.3) for side in (0.0, 0.8, 1.57, 2.6)]
        ref = [shape(n, b, b.pose("walk", at), side) for at, side in views]
        print("%-8s %-7s %6d %8s %8s %7s %8.2f   %.1f %.1f" % (i, "near", book[i]["near"], "", "", "", stretch(n, b, f), *slide(n, b, f, book[i]["moves"])), flush=True)
        for s in ("middle", "low", "far"):
            l = body(g, c, (s,))
            d = np.concatenate([off(r, shape(l, c, c.pose("walk", at), side)) for r, (at, side) in zip(ref, views)])
            q = np.percentile(d, 95)
            print("%-8s %-7s %6d %8.1f %8.1f %7.1f %8.2f   %.1f %.1f" % ("", s, book[i][s], d.mean(), q, q / 1.5 / 1.069, stretch(l, c, g), *slide(l, c, g, book[i]["moves"])), flush=True)


if __name__ == "__main__":
    main()
