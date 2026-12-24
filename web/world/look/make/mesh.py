"""A small builder of still meshes: flat faces with colour, two sets of picture places and a place on the light picture.
   Metres, Y up, -Z ahead, corners against the clock seen from outside (glTF). Faces of one chunk and one material become one mesh."""
import json, math, struct, numpy as np
WALL = dict(red=0, tan=1, dark=2, brown=3, stone=4, plaster=5, metal=6, shutter=7, planks=8, bark=9, block=13, cloth=14)
PER = {0: 3.0, 1: 2.4, 2: 1.9, 3: 4.0, 4: 2.7, 5: 2.4, 6: 1.5, 7: 2.0, 8: 2.0, 9: 1.0, 10: 4.0, 11: 3.0, 12: 2.7, 13: 3.0, 14: .6}
def hexa(h): return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
def mul(c, k): return tuple(min(v * (k[i] if isinstance(k, (tuple, list)) else k), 1) for i, v in enumerate(c[:3]))
def mix(a, b, t): return tuple(a[i] * (1 - t) + b[i] * t for i in range(3))
class Frame:
    """A place and a turn round Y. turn 0 looks to +Z; x is to the right for somebody who looks at the front."""
    def __init__(s, at=(0, 0, 0), turn=0.0): s.at = at; s.turn = turn; s.c = math.cos(turn); s.s = math.sin(turn)
    def __call__(s, x, y, z): return (s.at[0] + x * s.c + z * s.s, s.at[1] + y, s.at[2] - x * s.s + z * s.c)
    def sub(s, x, y, z, turn=0.0): return Frame(s(x, y, z), s.turn + turn)
class Town:
    def __init__(s): s.parts = {}; s.charts = []; s.chunk = "town"; s.fine = 6.0; s.meta = {}; s.blocks = {}
    def chart(s, w, h, fine=None):      # a piece of the light picture for a face of w x h metres
        f = fine or s.fine; s.charts.append((max(1, min(round(w * f), 900)), max(1, min(round(h * f), 900)))); return len(s.charts) - 1
    def face(s, mat, p, col, layer=5, uv=None, light=None, uv2=None, n=None, grade=None):
        """p: 3 or 4 corners. light: (chart, [(s, t) ...]) or None for an own one; uv2 instead: no light picture. grade: colours of the corners."""
        a = np.asarray(p, float); m = np.cross(a[1] - a[0], a[-1] - a[0]); l = np.linalg.norm(m)
        if l < 1e-9: return
        m /= l; per = PER.get(layer, 1.0)
        if uv is None:
            if abs(m[1]) > .8: uv = [(q[0] / per, q[2] / per) for q in a]
            else:
                r = np.array([m[2], 0, -m[0]]); r /= np.linalg.norm(r); uv = [(q @ r / per, -q[1] / per) for q in a]
        if light is None and uv2 is None:
            c = s.chart(np.linalg.norm(a[1] - a[0]), np.linalg.norm(a[-1] - a[0])); light = (c, [(0, 0), (1, 0), (1, 1), (0, 1)] if len(p) == 4 else [(0, 0), (1, 0), (0, 1)])
        s.parts.setdefault((s.chunk, mat), []).append((a, m if n is None else n, uv, light, uv2, grade or [col] * len(p), layer))
    def box(s, mat, f, mid, size, col, layer=5, faces="fbudlr", cut=0.0):
        """cut: the front's edges are cut off by so many metres, that catches the light."""
        x, y, z = mid; a, b, c = size[0] / 2, size[1] / 2, size[2] / 2; F = lambda *q: s.face(mat, [f(x + i, y + j, z + k) for i, j, k in q], col, layer)
        if cut:
            k = cut; F((-a + k, -b + k, c), (a - k, -b + k, c), (a - k, b - k, c), (-a + k, b - k, c)); F((-a + k, b - k, c), (a - k, b - k, c), (a, b, c - k), (-a, b, c - k)); F((-a, -b, c - k), (a, -b, c - k), (a - k, -b + k, c), (-a + k, -b + k, c))
            F((a - k, -b + k, c), (a, -b, c - k), (a, b, c - k), (a - k, b - k, c)); F((-a, -b, c - k), (-a + k, -b + k, c), (-a + k, b - k, c), (-a, b, c - k)); c0, c = c, c - k; faces = faces.replace("f", "")
        else: c0 = c
        d = size[2] / 2
        if "f" in faces: F((-a, -b, c), (a, -b, c), (a, b, c), (-a, b, c))
        if "b" in faces: F((a, -b, -d), (-a, -b, -d), (-a, b, -d), (a, b, -d))
        if "u" in faces: F((-a, b, c), (a, b, c), (a, b, -d), (-a, b, -d))
        if "d" in faces: F((-a, -b, -d), (a, -b, -d), (a, -b, c), (-a, -b, c))
        if "l" in faces: F((-a, -b, -d), (-a, -b, c), (-a, b, c), (-a, b, -d))
        if "r" in faces: F((a, -b, c), (a, -b, -d), (a, b, -d), (a, b, c))
    def tube(s, mat, a, z, r, col, layer=6, sides=6, r2=None, ends=False):
        a = np.asarray(a, float); z = np.asarray(z, float); w = z - a; l = np.linalg.norm(w); w /= l; u = np.cross(w, (0, 1, 0) if abs(w[1]) < .9 else (1, 0, 0)); u /= np.linalg.norm(u); v = np.cross(w, u); r2 = r if r2 is None else r2; per = PER.get(layer, 1)
        d = [u * math.cos(i * math.tau / sides) + v * math.sin(i * math.tau / sides) for i in range(sides)]; c = s.chart(1 / s.fine * sides, l, min(s.fine, 4)); round_ = r * math.tau
        for i in range(sides):
            j = (i + 1) % sides; p = [a + d[i] * r, a + d[j] * r, z + d[j] * r2, z + d[i] * r2]; nn = [d[i], d[j], d[j], d[i]]
            s.face(mat, p, col, layer, uv=[(i / sides * round_ / per, 0), ((i + 1) / sides * round_ / per, 0), ((i + 1) / sides * round_ / per, -l / per), (i / sides * round_ / per, -l / per)], light=(c, [(i / sides, 0), ((i + 1) / sides, 0), ((i + 1) / sides, 1), (i / sides, 1)]), n=np.array(nn))
        if ends:
            for q, o, rr in ((z, 1, r2), (a, -1, r)):
                for i in range(1, sides - 1): t = [q + d[0] * rr, q + d[i] * rr, q + d[i + 1] * rr]; s.face(mat, t if o > 0 else t[::-1], col, layer)
    def lathe(s, mat, f, rows, col, layer=6, sides=10):
        """rows: (height, radius) from the foot up."""
        for (y0, r0), (y1, r1) in zip(rows, rows[1:]):
            if abs(r0) + abs(r1) < 1e-6: continue
            n = np.array([y1 - y0, r0 - r1]); n = n / np.linalg.norm(n); c = s.chart(.8, abs(y1 - y0) + abs(r1 - r0), 6)
            for i in range(sides):
                q = [i * math.tau / sides, (i + 1) * math.tau / sides]; k = [(math.sin(t), math.cos(t)) for t in q]
                p = [f(k[0][0] * r0, y0, k[0][1] * r0), f(k[1][0] * r0, y0, k[1][1] * r0), f(k[1][0] * r1, y1, k[1][1] * r1), f(k[0][0] * r1, y1, k[0][1] * r1)]; o = f(0, 0, 0)
                nn = np.array([np.subtract(f(k[j][0] * n[0], n[1], k[j][1] * n[0]), o) for j in (0, 1, 1, 0)]); st = [(i / sides, 0), ((i + 1) / sides, 0), ((i + 1) / sides, 1), (i / sides, 1)]
                if r0 < 1e-6: p, nn, st = p[1:], nn[1:], st[1:]
                elif r1 < 1e-6: p, nn, st = p[:3], nn[:3], st[:3]
                s.face(mat, p, col, layer, light=(c, st), n=nn)
    def probe(s, p, size=.08):
        """A small level face that is only baked, never drawn: what light arrives at this place? Gives its piece of the light picture."""
        x, y, z = p; h = size / 2; s.charts.append((2, 2)); k = len(s.charts) - 1; was = s.chunk; s.chunk = "probe"; s.face("probe", [(x - h, y, z + h), (x + h, y, z + h), (x + h, y, z - h), (x - h, y, z - h)], (1, 1, 1), 5, light=(k, [(0, 0), (1, 0), (1, 1), (0, 1)])); s.chunk = was; return k
    def shape(s, mat, a, f, col=(1, 1, 1), k=1.0, probe=None):
        """A finished shape (P, N, U, I) at the frame f; it takes its soft light from one probe."""
        P = np.asarray(a["P"]) * k; c, q = f.c, f.s; T = lambda v: np.c_[v[:, 0] * c + v[:, 2] * q, v[:, 1], -v[:, 0] * q + v[:, 2] * c]; top = f(0, float(P[:, 1].max()) + .06, 0)
        s.blocks.setdefault((s.chunk, mat), []).append((T(P) + np.array(f.at), T(np.asarray(a["N"])), a["U"], a["I"], col, s.probe(top) if probe is None else probe))
    def pack(s, size):
        """Shelves of pieces, highest first; each has one spare point round it."""
        k = 1.0
        while s._pack(size, k) > size: k *= .96
        print("light picture: scale", round(k, 2)); return s.used
    def _pack(s, size, k):
        full = s.charts; s.charts = [(max(1, round(w * k)), max(1, round(h * k))) for w, h in full]
        order = sorted(range(len(s.charts)), key=lambda i: (-s.charts[i][1], -s.charts[i][0])); x = y = row = 0; s.spots = [None] * len(order); s.size = size
        for i in order:
            w, h = s.charts[i]; w += 2; h += 2
            if x + w > size: x = 0; y += row; row = 0
            s.spots[i] = (x + 1, y + 1, w - 2, h - 2); x += w; row = max(row, h)
        s.used = y + row; s.charts = full; return s.used
    def arrays(s):
        """{(chunk, material): dict of arrays}"""
        out = {}
        for key in s.blocks: s.parts.setdefault(key, [])
        for key, faces in s.parts.items():
            P, N, U, V, C, T, I = [], [], [], [], [], [], []; k = 0
            for a, n, uv, light, uv2, cols, layer in faces:
                m = len(a); P.extend(a); N.extend(np.broadcast_to(n, (m, 3))); U.extend(uv); C.extend([(*c[:3], (c[3] if len(c) > 3 else (layer + .5) / 16)) for c in cols])
                if light:
                    x, y, w, h = s.spots[light[0]]; V.extend([((x + q[0] * w) / s.size, (y + q[1] * h) / s.size) for q in light[1]])
                else: V.extend(uv2)
                du = [uv[1][0] - uv[0][0], uv[1][1] - uv[0][1]]; dv = [uv[-1][0] - uv[0][0], uv[-1][1] - uv[0][1]]; e1 = a[1] - a[0]; e2 = a[-1] - a[0]; det = du[0] * dv[1] - du[1] * dv[0]
                t = (e1 * dv[1] - e2 * du[1]) / det if abs(det) > 1e-12 else e1; b = (e2 * du[0] - e1 * dv[0]) / det if abs(det) > 1e-12 else e2; t = t / (np.linalg.norm(t) + 1e-12); g = np.cross(a[1] - a[0], a[-1] - a[0]); T.extend([(*t, 1.0 if np.dot(np.cross(g, t), b) > 0 else -1.0)] * m)
                I.extend([k, k + 1, k + 2] + ([k, k + 2, k + 3] if m == 4 else [])); k += m
            for p, n, u, i, col, pr in s.blocks.get(key, []):
                m = len(p); x, y, w, h = s.spots[pr]; P.extend(p); N.extend(n); U.extend(u); V.extend([((x + w / 2) / s.size, (y + h / 2) / s.size)] * m); C.extend([(*col, 1)] * m); T.extend([(1, 0, 0, 1)] * m); I.extend((np.asarray(i) + k).ravel()); k += m
            out[key] = dict(P=np.array(P, "f4"), N=np.array(N, "f4"), U=np.array(U, "f4"), V=np.array(V, "f4"), C=np.array(C, "f4"), T=np.array(T, "f4"), I=np.array(I, "u4"))
            if key in s.blocks: del out[key]["T"]            # the importer works out the slant of the relief
        return out
def write_glb(path, arrays, places=None):
    """One mesh for each chunk, one surface for each material."""
    blob = bytearray(); views = []; acc = []; mats = []; meshes = {}
    def put(a, kind, target, extra=False, norm=False):
        while len(blob) % 4: blob.append(0)
        views.append(dict(buffer=0, byteOffset=len(blob), byteLength=a.nbytes, target=target)); blob.extend(a.tobytes()); d = dict(bufferView=len(views) - 1, componentType={"f": 5126, "u4": 5125, "u1": 5121}[a.dtype.str[1:] if a.dtype.kind == "u" else "f"], count=len(a), type=kind)
        if extra: d.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        if norm: d["normalized"] = True
        acc.append(d); return len(acc) - 1
    for (chunk, mat), a in arrays.items():
        if mat not in mats: mats.append(mat)
        at = dict(POSITION=put(a["P"], "VEC3", 34962, True), NORMAL=put(a["N"], "VEC3", 34962), TEXCOORD_0=put(a["U"], "VEC2", 34962), COLOR_0=put((np.clip(a["C"], 0, 1) * 255 + .5).astype("u1"), "VEC4", 34962, norm=True))
        if "V" in a: at["TEXCOORD_1"] = put(a["V"], "VEC2", 34962)
        if "T" in a: at["TANGENT"] = put(a["T"], "VEC4", 34962)
        meshes.setdefault(chunk, []).append(dict(attributes=at, indices=put(a["I"].reshape(-1), "SCALAR", 34963), material=mats.index(mat)))
    j = dict(asset=dict(version="2.0", generator="look trial"), scene=0, scenes=[dict(nodes=list(range(len(meshes))))], nodes=[dict(name=n, mesh=i) for i, n in enumerate(meshes)], meshes=[dict(name=n, primitives=p) for n, p in meshes.items()], materials=[dict(name=m) for m in mats], accessors=acc, bufferViews=views, buffers=[dict(byteLength=len(blob))])
    t = json.dumps(j, separators=(",", ":")).encode(); t += b" " * (-len(t) % 4); blob.extend(b"\0" * (-len(blob) % 4))
    with open(path, "wb") as f: f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(t) + len(blob)) + struct.pack("<I4s", len(t), b"JSON") + t + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
