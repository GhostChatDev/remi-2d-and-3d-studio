"""The outside data: the human body of the MakeHuman project, released as CC0 1.0. Data only, never a line of its program.

    ppl_data.get()                     reads the files of ONE commit into a cache of its own (git checks every byte)
    b = ppl_data.base()                points, faces by group, joints, weights
    ppl_data.target("nose-hump-incr")  -> (indices, moves)
"""
import json
import os
import subprocess
import sys

import numpy as np

REPO = "https://github.com/makehumancommunity/makehuman"
COMMIT = "a8bc2d54ff0ac92e78ff71431b1023eda42bf482"
ROOT = "/makehuman/data/"
## What is taken: the body, its shapes, its skeleton, the licence. Children, babies and private parts stay out.
WANTED = [ROOT + "3dobjs/base.obj", ROOT + "rigs/default.mhskel", ROOT + "rigs/default_weights.mhw", ROOT + "targets/**/*.target",
          "!*child*", "!*baby*", "!" + ROOT + "targets/genitals/", "!" + ROOT + "targets/pelvis/", "/LICENSE.md", "/LICENSE.ASSETS.md"]


class Refused(Exception):
    """A person has to do something; the text says what."""


def home():
    base = os.environ.get("PEOPLE_DATA") or os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")), "studio-people")
    return os.path.join(base, COMMIT[:12])


def get():
    """Fetches the files once. Git names every file by the sum of its bytes, so a changed file cannot slip in."""
    to = home()
    if os.path.exists(to + "/ready"):
        return to
    os.makedirs(to, exist_ok=True)

    def git(*words):
        try:
            subprocess.run(["git", "-C", to] + list(words), check=True, capture_output=True, text=True)
        except (OSError, subprocess.CalledProcessError) as e:
            raise Refused("the body data could not be read (%s). It needs git and a way to github.com; then run this again.\nnext: python3 tools/people/people.py get" % (getattr(e, "stderr", "") or e).strip()[-300:])
    git("init", "-q")
    git("config", "remote.origin.url", REPO)
    git("config", "remote.origin.promisor", "true")
    git("config", "remote.origin.partialclonefilter", "blob:none")
    git("sparse-checkout", "set", "--no-cone", *WANTED)
    git("fetch", "-q", "--depth", "1", "--filter=blob:none", "origin", COMMIT)
    git("checkout", "-q", "FETCH_HEAD")
    with open(to + "/ready", "w") as f:
        f.write(COMMIT + "\n")
    return to


def read(name):
    with open(path(name)) as f:
        return f.read()


def path(rest):
    p = home() + ROOT + rest
    if not os.path.exists(p):
        raise Refused("%s is not here.\nnext: python3 tools/people/people.py get" % rest)
    return p


class Base:
    """points (dm, y up, looks to +z), uv, faces {group: [n, 4] points}, face_uv {group: [n, 4]}, joints {bone: (head, tail) indices}, weights {bone: (indices, values)}"""


_base = None
_names = None


def base():
    global _base
    if _base:
        return _base
    points, uv, faces, face_uv, group = [], [], {}, {}, ""
    for line in read("3dobjs/base.obj").splitlines():
        w = line.split()
        if not w or w[0] == "#":
            continue
        if w[0] == "v":
            points.append([float(x) for x in w[1:4]])
        elif w[0] == "vt":
            uv.append([float(x) for x in w[1:3]])
        elif w[0] == "g":
            group = w[1]
        elif w[0] == "f":
            c = [x.split("/") for x in w[1:]]
            c = c + [c[-1]] if len(c) == 3 else c
            faces.setdefault(group, []).append([int(x[0]) - 1 for x in c])
            face_uv.setdefault(group, []).append([int(x[1]) - 1 for x in c])
    b = Base()
    b.points, b.uv = np.array(points), np.array(uv)
    b.faces = {k: np.array(v) for k, v in faces.items()}
    b.face_uv = {k: np.array(v) for k, v in face_uv.items()}
    s = json.loads(read("rigs/default.mhskel"))
    b.joints = {n: (s["joints"][x["head"]], s["joints"][x["tail"]]) for n, x in s["bones"].items()}
    w = json.loads(read("rigs/default_weights.mhw"))["weights"]
    b.weights = {n: (np.array([i for i, _ in v], int), np.array([x for _, x in v], float)) for n, v in w.items()}
    _base = b
    return b


def names():
    """Short name of a shape -> its files. A face move is there for three origins: "asian/mouth-open"."""
    global _names
    if _names is None:
        _names = {}
        root = path("targets")
        for at, _, files in os.walk(root):
            for f in files:
                if f.endswith(".target"):
                    short = f[:-7]
                    folder = os.path.basename(at)
                    _names.setdefault(short if "expression" not in at else folder + "/" + short, os.path.join(at, f))
    return _names


_targets = {}


def target(name):
    if name not in _targets:
        if name not in names():
            import difflib
            near = difflib.get_close_matches(name, names(), 3, 0.5)
            raise Refused('no shape is called "%s".%s' % (name, " Did you mean %s?" % ", ".join(near) if near else ""))
        with open(names()[name]) as f:
            rows = [line.split() for line in f if line[0] != "#" and line.strip()]
        a = np.array(rows, float) if rows else np.zeros((0, 4))
        _targets[name] = (a[:, 0].astype(int), a[:, 1:4])
    return _targets[name]


def licence():
    return home() + "/LICENSE.ASSETS.md"


if __name__ == "__main__":
    print(get())
    print(len(names()), "shapes", base().points.shape, file=sys.stderr)
