"""Guns of our own for a first person, and the gloved hands that hold them. Two sets: lanterns of brass, steel and light (spark, rattle, bloom, comet), and those of a
modern squad (wren, hornet, bramble, kestrel, heron, knife). x: where it shoots, y up, z to the right; 0 is the palm of the right hand. In metres.
  python3 tools/sculpt/make.py guns:kestrel size=1024 out=art/kestrel.glb          guns:kestrel-bare: without hands, for one who is seen from outside"""
import numpy as np
from clay import *
from sheet import Path, Piece, norm
from stuff import *

NAME, BONES = "Gun", None
STEEL, DARK, BRASS, WOOD, GLOVE, SLEEVE, CUFF = "#aab4c2", "#59616e", "#c8913c", "#6a3d20", "#3a2418", "#2c4c86", "#7d4c26"
ARM = {"glove": GLOVE, "sleeve": SLEEVE, "cuff": CUFF, "quilt": True}      # what the hands wear; a set of guns may change it
LIGHT = {"spark": "#58d8ff", "rattle": "#ffc24a", "bloom": "#ff7a4a", "comet": "#b48cff"}


def turned(d, at, tilt=0.0):
    """The same clay somewhere else, tilted by so many degrees in the plane of the gun."""
    a = np.radians(tilt)
    m = np.array([[np.cos(a), np.sin(a), 0], [-np.sin(a), np.cos(a), 0], [0, 0, 1]], np.float32)
    return lambda p: d((p - V(*at)) @ m.T)


def rod(name, a, b, r, stuff="metal", paint=None, net=(16, 4), fine=hammered, r2=None, dense=1.0, more=None, shut=True):
    r2 = r if r2 is None else r2
    d = lambda p: bone(p, a, b, r, r2) if more is None else more(p, bone(p, a, b, r, r2))
    return Piece(name, stuff, d, Path([a, b], front=(0, 1, 0) if abs(a[0] - b[0]) > 0.004 else (1, 0, 0)), max(r, r2) * 1.5, net, fine=fine, paint=paint or (lambda at: metal(at, STEEL, 0.24)), round0=shut, round1=shut, dense=dense)


def ring(name, x, y, r, wide=0.006, colour=BRASS):
    """A band round a barrel, with an edge one can see the light on."""
    d = lambda p: np.maximum(np.hypot(p[..., 1] - y, p[..., 2]) - r, np.abs(p[..., 0] - x) - wide) - 0.0012
    return Piece(name, "metal", d, Path([(x - 0.0005, y, 0), (x + 0.0005, y, 0)], front=(0, 1, 0)), r * 1.7, (18, 6), fine=lambda at: hammered(at) * 0.5, paint=lambda at: metal(at, colour, 0.24), round0=True, round1=True, dense=0.8)


def block(name, at, half, r, colour=DARK, tilt=0.0, stuff="metal", net=(20, 12), fine=None, paint=None, grooves=0):
    """A body with soft edges; its panels are only in the picture."""
    d = turned(lambda p: box(p, (0, 0, 0), half, r), at, tilt)
    a = np.radians(tilt)
    way_ = np.array([np.cos(a), np.sin(a), 0]) * max(half[0] - half[1] * 0.9, 0.001)
    def shape(at_):
        q = at_.p - V(*at)
        x = q[..., 0] * np.cos(a) + q[..., 1] * np.sin(a)
        y = -q[..., 0] * np.sin(a) + q[..., 1] * np.cos(a)
        side = soft(half[2] * 0.75, half[2] * 0.95, np.abs(q[..., 2]))
        edge = np.maximum(np.abs(x) - half[0] * 0.80, np.abs(y) - half[1] * 0.62)
        at_.panel = np.exp(-(edge / 0.0011) ** 2) * side
        screws = np.zeros_like(x)
        for sx in (-1, 1):
            for sy in (-1, 1):
                k = np.hypot(x - sx * half[0] * 0.90, y - sy * half[1] * 0.80)
                screws = np.maximum(screws, soft(0.0032, 0.0024, k))
        at_.screw = screws * side
        cut = np.sin(x * grooves) * soft(-0.2, 0.2, np.sin(x * grooves)) * side * soft(half[1] * 0.5, half[1] * 0.35, np.abs(y)) if grooves else 0
        return -0.0012 * at_.panel + 0.0009 * at_.screw - 0.0014 * cut + hammered(at_) * 0.6
    return Piece(name, stuff, d, Path([V(*at) - way_, V(*at) + way_], front=(0, 1, 0)), float(np.linalg.norm(half[1:])) * 1.25, net, fine=fine or shape, paint=paint or (lambda at_: both(metal(at_, colour, 0.30), metal(at_, BRASS if colour in (DARK, BRASS) else "#6a6f78", 0.26), at_.screw if hasattr(at_, "screw") else 0 * at_.u)), round0=True, round1=True)


def glass(name, a, b, r, colour):
    def paint(at):
        c = full(tone(colour), at)
        flow = 0.5 + 0.5 * clouds(at.p * V(0.4, 1, 1), 0.012, 9)
        return mix(c * 0.10, c * 0.42 + 0.02, flow), 0.08, 0.0
    return Piece(name, "glow", lambda p: bone(p, a, b, r), Path([a, b], front=(0, 1, 0)), r * 1.5, (12, 6), paint=paint, round0=True, round1=True, dense=0.6)


def grip(at=(0, 0, 0), tilt=-14, high=0.052, colour=WOOD):
    a = np.radians(tilt)
    d = turned(lambda p: box(p, (0, -high * 0.55, 0), (0.0195, high, 0.0150), 0.013) - 0.002 * np.sin(p[..., 1] * 260) * soft(0.0, 0.012, p[..., 0]), at, tilt)
    low = V(*at) + V(np.sin(a), -np.cos(a), 0) * high * 1.25
    return Piece("grip", "cloth", d, Path([V(*at) + V(0, 0.018, 0), low], front=(1, 0, 0)), 0.038, (14, 10), fine=lambda at_: 0.0007 * np.sin(at_.p[..., 1] * 1500) * np.sin(at_.p[..., 0] * 1500) + leather_fine(at_), paint=lambda at_: leather(at_, colour, 0.12), round0=True, round1=True)


def loop(points, r, name="guard", colour=BRASS):
    return Piece(name, "metal", lambda p: way(p, points, [r] * len(points)), Path(points, front=(0, 0, 1)), r * 1.8, (8, 14), fine=hammered, paint=lambda at: metal(at, colour, 0.28), round0=True, round1=True, dense=0.7)


def hand(at, axis, side=1, elbow=(-0.30, -0.16, 0.05), name="r", spread=0.0205, first=0.0, reach=300):
    """A gloved fist round a rod through `at` that runs along `axis`; side 1: the fingers close from the right. The arm goes to the elbow, out of the picture."""
    at, axis = V(*at), norm(V(*axis))
    to = V(*elbow) - at
    back = norm(to - axis * (to @ axis))                                # from the rod to the wrist
    out = norm(np.cross(axis, back)) * side
    wrist = at + back * 0.040 + norm(to) * 0.030
    glove = dict(fine=leather_fine, paint=lambda at_: leather(at_, ARM["glove"], 0.05), round0=True, round1=True, dense=0.7)
    made = []
    palm = lambda p: melt(way(p, [at + back * 0.026 + axis * 0.026, at + back * 0.026 - axis * 0.028], [0.0165, 0.0165]), bone(p, at + back * 0.030, wrist, 0.024, 0.027), 0.02)
    made.append(Piece(name + "_palm", "cloth", palm, Path([at + back * 0.026, wrist + norm(to) * 0.01], front=axis), 0.062, (14, 10), **glove))
    for i in range(4):
        a = np.radians(np.linspace(20, 20 + reach * (0.80 if i == 3 else 0.86), 7))
        r = 0.0265 - 0.001 * i
        pts = [at + axis * (0.032 - i * spread + first * (i == 0)) + back * r * np.cos(t) + out * r * np.sin(t) for t in a]
        thick = [0.0108, 0.0112, 0.0108, 0.0106, 0.0104, 0.0100, 0.0092]
        made.append(Piece("%s_finger_%d" % (name, i), "cloth", (lambda p, pts=pts, thick=thick: way(p, pts, thick)), Path(pts, front=axis), 0.017, (8, 12), **glove))
    pts = [at + back * 0.028 - out * 0.018 + axis * 0.012, at + back * 0.008 - out * 0.027 + axis * 0.026, at - back * 0.014 - out * 0.024 + axis * 0.036]
    made.append(Piece(name + "_thumb", "cloth", lambda p: way(p, pts, [0.0155, 0.0125, 0.0105]), Path(pts, front=axis), 0.022, (8, 10), **glove))
    far = V(*elbow)
    along = norm(far - wrist)
    arm = lambda more: (lambda p: bone(p, wrist, far, 0.031 + more, 0.047 + more))
    def stitched(at_):
        e = np.minimum(at_.y, at_.long - at_.y)
        at_.thread = seam(at_, e - 0.007)
        return leather_fine(at_) + 0.0012 * soft(0, 0.003, e) + at_.thread * 0.0006
    def strap(at_):
        c, r, m = leather(at_, ARM["cuff"], 0.06)
        return mix(c, tone("#d9b06a"), at_.thread * 0.9), r, m
    long = float(np.linalg.norm(far - wrist))
    made.append(Piece(name + "_bracer", "cloth", arm(0.008), Path([wrist + along * 0.012, wrist + along * long * 0.62], front=axis), 0.09, (20, 5), fine=stitched, paint=strap, hem=0.005))
    for k, s in enumerate((0.16, 0.46)):
        made.append(Piece("%s_tie_%d" % (name, k), "cloth", arm(0.013), Path([wrist + along * long * s, wrist + along * (long * s + 0.018)], front=axis), 0.10, (20, 1), fine=stitched, paint=lambda at_: leather(at_, ARM["glove"], 0.05), hem=0.005, dense=0.7))
    def quilted(at_):
        puff = np.sqrt(np.abs(np.sin(np.pi * (at_.u * 8 + at_.y / 0.034)) * np.sin(np.pi * (at_.u * 8 - at_.y / 0.034))) + 1e-4)
        return 0.0034 * puff + cloth_fine(at_) if ARM["quilt"] else 0.0040 * clouds(at_.p * V(0.5, 1, 1), 0.030, 6) + cloth_fine(at_, 0.0014)
    made.append(Piece(name + "_sleeve", "cloth", lambda p: arm(0.004)(p) - 0.004 * clouds(p, 0.05, 6), Path([wrist + along * long * 0.55, far + along * 0.05], front=axis), 0.10, (18, 5), fine=quilted, paint=lambda at_: cloth(at_, ARM["sleeve"], "#3f6aa8" if ARM["quilt"] else None), hem=0.004, dense=0.8))
    return made


BLACK, POLY, TAN, OLIVE = "#33363c", "#26282b", "#a08258", "#4d5138"


def modern(kind, bare):
    """The set of a squad: dark steel, polymer and sand."""
    ARM.update({"glove": "#24262a", "sleeve": "#7d6d50", "cuff": "#3a3b36", "quilt": False})
    steel, dark = (lambda at: metal(at, "#5a5f68", 0.30)), (lambda at: metal(at, BLACK, 0.34))
    poly = lambda c: dict(stuff="cloth", fine=lambda at: 0.0002 * noise(at.p, 0.0012, 3) + leather_fine(at) * 0.15, paint=lambda at: plastic(at, c))
    lines = lambda c, step, much=0.0012: dict(stuff="cloth", fine=lambda at: much * soft(-0.3, 0.3, np.sin(at.p[..., 0] * step)), paint=lambda at: plastic(at, c))
    bore = lambda x, y, r: (lambda p, d: carve(np.maximum(d, p[..., 0] - x - 0.002), bone(p, (x - 0.02, y, 0), (x + 0.05, y, 0), r, r), 0.001))
    hold = lambda c: Piece("grip", "cloth", *grip_shape(), fine=lambda at: 0.0007 * np.sin(at.p[..., 1] * 1300) * np.sin(at.p[..., 0] * 1300), paint=lambda at: plastic(at, c), round0=True, round1=True)
    bow = lambda y: [loop([(0.020, y + 0.022, 0), (0.028, y - 0.004, 0), (0.052, y - 0.010, 0), (0.070, y + 0.004, 0), (0.073, y + 0.022, 0)], 0.0028, colour=BLACK), loop([(0.040, y + 0.022, 0), (0.044, y + 0.010, 0), (0.039, y - 0.001, 0)], 0.0028, "trigger", BLACK)]
    right = hand((0.004, -0.022, 0), (0.242, 0.970, 0), 1, (-0.27, -0.13, 0.055), first=0.012)
    left = lambda at, axis=(1, 0, 0), elbow=(-0.02, -0.18, -0.15): hand(at, axis, -1, elbow, "l")
    if kind == "wren":                                                   # the pistol
        out = [block("slide", (0.076, 0.058, 0), (0.100, 0.0155, 0.0130), 0.004, "#4a4e56", fine=lambda at: hammered(at) * 0.5 - 0.0012 * soft(0, 0.4, np.sin(at.p[..., 0] * 1300)) * soft(0.012, 0.002, at.p[..., 0]) * soft(0.009, 0.011, np.abs(at.p[..., 2]))), block("frame", (0.074, 0.034, 0), (0.092, 0.0105, 0.0120), 0.004, **poly(POLY)),
               rod("barrel", (0.12, 0.060, 0), (0.183, 0.060, 0), 0.0078, paint=steel, more=bore(0.183, 0.060, 0.0048), net=(14, 6)), rod("front", (0.166, 0.071, 0), (0.166, 0.0770, 0), 0.0024, paint=dark, net=(8, 5)), block("rear", (-0.012, 0.0755, 0), (0.0045, 0.0045, 0.0095), 0.0012, BLACK, net=(10, 6)),
               rod("hammer", (-0.024, 0.055, 0), (-0.028, 0.062, 0), 0.0048, paint=dark, net=(8, 5)), hold(POLY)] + bow(0.006)
        return out + ([] if bare else right + left((0.010, -0.034, 0.0), (0.242, 0.970, 0), (-0.20, -0.17, -0.12)))
    if kind == "hornet":                                                 # small and quick
        out = [block("body", (0.080, 0.052, 0), (0.120, 0.0245, 0.0190), 0.006, "#4a4e56", grooves=0), block("lower", (0.040, 0.022, 0), (0.060, 0.012, 0.0150), 0.004, **poly(POLY)), rod("barrel", (0.19, 0.056, 0), (0.275, 0.056, 0), 0.0085, paint=dark, more=bore(0.275, 0.056, 0.0052), net=(14, 6)),
               rod("can", (0.235, 0.056, 0), (0.262, 0.056, 0), 0.0130, paint=steel, fine=lambda at: -0.0024 * soft(0.2, 0.6, np.sin(at.u * 5 * 2 * np.pi)) * soft(0.2, 0.6, np.sin(at.y * 300)), net=(16, 6)), block("mag", (0.112, -0.028, 0), (0.0165, 0.066, 0.0110), 0.003, "#3a3d42", -6, net=(14, 8)),
               block("fore", (0.170, 0.036, 0), (0.042, 0.016, 0.0180), 0.007, **lines(POLY, 360)), block("rail", (0.080, 0.0795, 0), (0.095, 0.0045, 0.0095), 0.001, BLACK, fine=lambda at: 0.0016 * soft(-0.2, 0.2, np.sin(at.p[..., 0] * 560))), rod("stock_a", (-0.045, 0.060, 0.012), (-0.170, 0.054, 0.012), 0.0042, paint=dark), rod("stock_b", (-0.045, 0.060, -0.012), (-0.170, 0.054, -0.012), 0.0042, paint=dark),
               block("butt", (-0.176, 0.036, 0), (0.0075, 0.036, 0.0165), 0.005, **poly(POLY)), hollow("sight", 0.045, 0.0965, 0.0120, 0.006), hollow("sight_2", 0.150, 0.0965, 0.0100, 0.004), hold(POLY)] + bow(0.004)
        return out + ([] if bare else right + left((0.172, 0.036, 0)))
    if kind == "bramble":                                                # the one for corners
        out = [block("body", (0.060, 0.048, 0), (0.100, 0.0265, 0.0190), 0.008, "#4a4e56"), rod("barrel", (0.14, 0.060, 0), (0.520, 0.060, 0), 0.0120, paint=dark, more=bore(0.520, 0.060, 0.0090), net=(16, 10)), rod("tube", (0.14, 0.032, 0), (0.440, 0.032, 0), 0.0115, paint=dark, net=(16, 8)),
               ring("band", 0.430, 0.047, 0.0290, 0.006, BLACK), rod("bead", (0.508, 0.070, 0), (0.508, 0.0775, 0), 0.0022, paint=lambda at: metal(at, BRASS, 0.2), net=(8, 5)), block("pump", (0.268, 0.032, 0), (0.068, 0.0185, 0.0215), 0.012, **lines(TAN, 330, 0.0020)),
               block("stock", (-0.120, 0.022, 0), (0.105, 0.0255, 0.0165), 0.011, tilt=9, **poly(TAN)), block("pad", (-0.226, 0.005, 0), (0.008, 0.031, 0.0170), 0.006, tilt=9, **poly("#1c1c1e")), hold(TAN)] + [rod("shell_%d" % i, (0.018 + i * 0.026, 0.036, 0.0245), (0.018 + i * 0.026, 0.062, 0.0245), 0.0085, "cloth", lambda at: plastic(at, "#a83224"), net=(10, 5), fine=None, dense=0.7) for i in range(4)] + bow(0.002)
        return out + ([] if bare else right + left((0.268, 0.030, 0)))
    if kind == "kestrel":                                                # the rifle
        curve = [(0.118, 0.012, 0), (0.128, -0.036, 0), (0.146, -0.082, 0), (0.170, -0.122, 0)]
        mag_ = lambda p: np.maximum(way(p, curve, [0.0185, 0.0185, 0.018, 0.0175]), np.abs(p[..., 2]) - 0.0110)
        out = [block("body", (0.070, 0.054, 0), (0.125, 0.0245, 0.0180), 0.006, "#4a4e56"), block("lower", (0.060, 0.022, 0), (0.090, 0.0125, 0.0145), 0.004, BLACK), block("fore", (0.292, 0.056, 0), (0.100, 0.0225, 0.0210), 0.010, stuff="cloth", fine=lambda at: -0.0030 * soft(0.1, 0.5, np.sin(at.p[..., 0] * 175)) * soft(0.016, 0.019, np.abs(at.p[..., 2])) * soft(0.013, 0.010, np.abs(at.p[..., 1] - 0.056)), paint=lambda at: plastic(at, TAN)),
               rod("barrel", (0.38, 0.056, 0), (0.545, 0.056, 0), 0.0082, paint=dark, more=bore(0.545, 0.056, 0.0050), net=(14, 8)), rod("brake", (0.500, 0.056, 0), (0.538, 0.056, 0), 0.0122, paint=steel, fine=lambda at: -0.0026 * soft(0.2, 0.6, np.abs(np.sin(at.u * 2 * np.pi))) * soft(0.1, 0.5, np.sin(at.y * 330)), net=(16, 6)),
               Piece("mag", "metal", mag_, Path(curve, front=(1, 0, 0)), 0.034, (16, 12), fine=lambda at: hammered(at) - 0.0016 * np.exp(-((np.abs(at.x) - 0.018) / 0.003) ** 2), paint=lambda at: metal(at, "#3c3a34", 0.36), round0=True, round1=True),
               block("rail", (0.110, 0.0815, 0), (0.150, 0.0045, 0.0095), 0.001, BLACK, fine=lambda at: 0.0016 * soft(-0.2, 0.2, np.sin(at.p[..., 0] * 560))), hollow("optic", 0.075, 0.1045, 0.0165, 0.020), block("optic_foot", (0.075, 0.0870, 0), (0.020, 0.0050, 0.0095), 0.002, BLACK, net=(12, 6)),
               block("stock", (-0.135, 0.040, 0), (0.085, 0.0245, 0.0155), 0.009, tilt=4, **poly(TAN)), block("pad", (-0.222, 0.028, 0), (0.008, 0.033, 0.0165), 0.006, tilt=4, **poly("#1c1c1e")), rod("front", (0.405, 0.064, 0), (0.405, 0.094, 0), 0.0030, paint=dark, net=(8, 5)), hold(POLY)] + bow(0.000)
        return out + ([] if bare else right + left((0.292, 0.050, 0)))
    if kind == "heron":                                                  # one shot, far away
        out = [block("body", (0.060, 0.050, 0), (0.115, 0.0200, 0.0170), 0.007, "#4a4e56"), block("stock", (-0.045, 0.022, 0), (0.215, 0.0215, 0.0190), 0.012, **poly(OLIVE)), block("fore", (0.265, 0.030, 0), (0.105, 0.0175, 0.0190), 0.011, **poly(OLIVE)), block("cheek", (-0.150, 0.054, 0), (0.060, 0.013, 0.0150), 0.008, **poly(OLIVE)), block("pad", (-0.262, 0.020, 0), (0.009, 0.036, 0.0180), 0.006, **poly("#1c1c1e")),
               rod("barrel", (0.17, 0.056, 0), (0.690, 0.056, 0), 0.0105, paint=dark, more=bore(0.690, 0.056, 0.0058), r2=0.0088, net=(16, 10)), rod("brake", (0.640, 0.056, 0), (0.682, 0.056, 0), 0.0150, paint=steel, fine=lambda at: -0.0030 * soft(0.2, 0.6, np.abs(np.sin(at.u * 2 * np.pi))) * soft(0.1, 0.5, np.sin(at.y * 300)), net=(16, 6)),
               rod("scope", (-0.045, 0.1040, 0), (0.175, 0.1040, 0), 0.0135, paint=dark, net=(18, 10)), rod("eye", (-0.080, 0.1040, 0), (-0.045, 0.1040, 0), 0.0185, paint=dark, net=(18, 6)), rod("bell", (0.165, 0.1040, 0), (0.215, 0.1040, 0), 0.0185, r2=0.0245, paint=dark, net=(18, 6)), rod("post_1", (0.005, 0.064, 0), (0.005, 0.092, 0), 0.0075, paint=dark, net=(10, 5)), rod("post_2", (0.112, 0.064, 0), (0.112, 0.092, 0), 0.0075, paint=dark, net=(10, 5)), rod("knob_up", (0.055, 0.112, 0), (0.055, 0.128, 0), 0.0095, paint=steel, net=(14, 6)), rod("knob_side", (0.055, 0.104, -0.012), (0.055, 0.104, -0.026), 0.0090, paint=steel, net=(14, 6)), ring("clamp_1", 0.005, 0.1000, 0.0190, 0.007, BLACK), ring("clamp_2", 0.112, 0.1000, 0.0190, 0.007, BLACK),
               rod("bolt", (0.000, 0.058, 0.014), (-0.012, 0.040, 0.050), 0.0048, paint=steel), rod("bolt_end", (-0.012, 0.039, 0.052), (-0.013, 0.037, 0.055), 0.0100, paint=dark, net=(12, 6)), block("mag", (0.092, 0.006, 0), (0.030, 0.022, 0.0120), 0.004, "#3a3d42", net=(14, 6)), hold(OLIVE)] + bow(-0.004)
        return out + ([] if bare else right + left((0.262, 0.022, 0)))
    if kind == "knife":
        def edge(piece, u, v):
            s = np.clip(v, 0, 1)
            o, t, e, f = piece.path.at(s)
            a = 2 * np.pi * u + np.pi
            c, d = np.cos(a), np.sin(a)
            k = 1 / (np.abs(c) + np.abs(d))
            high = 0.0150 * np.sqrt(np.clip(1 - soft(0.55, 1.0, s) ** 1.4, 0, 1)) + 0.0004
            return (o + e * ((c * k * high) + 0.006 * soft(0.5, 1.0, s))[..., None] + f * (d * k * 0.0028)[..., None]).astype(np.float32)
        a = norm(V(0.60, 0.80, 0.0))
        at_ = lambda t: tuple(V(0, -0.020, 0) + a * t)
        out = [Piece("blade", "metal", None, Path([at_(0.060), at_(0.13), at_(0.255)], front=(-0.8, 0.6, 0)), 0.03, (8, 16), fine=lambda at: hammered(at) * 0.3 - 0.0009 * np.exp(-((np.abs(np.sin(2 * np.pi * at.u)) - 0.85) / 0.08) ** 2) * soft(0.6, 0.5, at.v), paint=lambda at: metal(at, "#8d949e", 0.24), form=edge),
               Piece("handle", "cloth", lambda p: bone(p, at_(-0.055), at_(0.050), 0.0145, 0.0135), Path([at_(-0.055), at_(0.050)], front=(1, 0, 0)), 0.024, (14, 10), fine=lambda at: 0.0016 * soft(-0.3, 0.3, np.sin(at.y * 420)), paint=lambda at: plastic(at, POLY), round0=True, round1=True), rod("cross", tuple(V(*at_(0.057)) - V(-0.8, 0.6, 0) * 0.020), tuple(V(*at_(0.057)) + V(-0.8, 0.6, 0) * 0.024), 0.0052, paint=dark)]
        return out + ([] if bare else hand((0, -0.020, 0), tuple(a), 1, (-0.26, -0.15, 0.055)))
    return None


def hollow(name, x, y, r, wide):
    """A ring one can look through, across the gun."""
    a = np.linspace(0, 2 * np.pi, 25) - np.pi / 2
    def form(piece, u, v):
        o, t, e, f = piece.path.at(v % 1.0)
        b = 2 * np.pi * u
        k = 1 / np.maximum(np.maximum(np.abs(np.cos(b)), np.abs(np.sin(b))), 0.75)
        return (o + e * (np.cos(b) * k * 0.0022)[..., None] + f * (np.sin(b) * k * wide)[..., None]).astype(np.float32)
    return Piece(name, "metal", None, Path(np.stack([np.full(25, x), y + r * np.sin(a), r * np.cos(a)], 1), bend=False, away=(x, y, 0)), wide * 1.4, (8, 20), fine=lambda at: hammered(at) * 0.4, paint=lambda at: metal(at, BLACK, 0.34), form=form, dense=0.7)


def plastic(at, colour):
    c = full(tone(colour), at) * (1 + 0.18 * clouds(at.p, 0.05, 11))[..., None]
    w = worn(at)
    c = mix(c, c * 2.0 + 0.015, w * 0.6)
    c = mix(c, c * 0.35, deep(at) * 0.7)
    return c, np.clip(0.54 - 0.10 * w + 0.12 * deep(at) + 0.08 * clouds(at.p, 0.02, 4), 0.2, 0.9), 0.0


def grip_shape(at=(0, 0, 0), tilt=-14, high=0.052):
    a = np.radians(tilt)
    d = turned(lambda p: box(p, (0, -high * 0.55, 0), (0.0195, high, 0.0140), 0.012), at, tilt)
    low = V(*at) + V(np.sin(a), -np.cos(a), 0) * high * 1.25
    return d, Path([V(*at) + V(0, 0.018, 0), low], front=(1, 0, 0)), 0.038, (14, 10)


def pieces(kind):
    kind, _, bare = kind.partition("-")
    squad = modern(kind, bool(bare))
    if squad:
        return squad
    light = LIGHT[kind]
    steel = lambda at: metal(at, STEEL, 0.22)
    dark = lambda at: metal(at, DARK, 0.30)
    bore = lambda x, y, r: (lambda p, d: carve(np.maximum(d, p[..., 0] - x - 0.002), bone(p, (x - 0.02, y, 0), (x + 0.05, y, 0), r, r), 0.001))
    right = lambda first=0.0: hand((0.004, -0.022, 0), (np.sin(np.radians(-14)) * -1, np.cos(np.radians(-14)), 0), 1, (-0.27, -0.13, 0.055), first=first)
    if kind == "spark":                                                  # a small quick one
        return [block("body", (0.055, 0.050, 0), (0.078, 0.021, 0.0165), 0.007), rod("barrel", (0.10, 0.056, 0), (0.205, 0.056, 0), 0.0112, paint=steel, more=bore(0.205, 0.056, 0.0065), r2=0.0118, net=(16, 8)),
                glass("tube", (0.018, 0.077, 0), (0.108, 0.077, 0), 0.0088, light), ring("r1", 0.012, 0.077, 0.0125), ring("r2", 0.062, 0.077, 0.0112, 0.0035), ring("r3", 0.114, 0.077, 0.0125), ring("r4", 0.150, 0.056, 0.0145), ring("r5", 0.204, 0.056, 0.0150, 0.005),
                rod("sight", (0.200, 0.066, 0), (0.200, 0.0775, 0), 0.0026, paint=lambda at: metal(at, BRASS, 0.2), net=(8, 5)), grip(), loop([(0.022, 0.030, 0), (0.030, 0.004, 0), (0.054, -0.002, 0), (0.074, 0.012, 0), (0.076, 0.030, 0)], 0.0032),
                loop([(0.040, 0.030, 0), (0.044, 0.018, 0), (0.040, 0.007, 0)], 0.0030, "trigger", DARK), rod("pommel", (-0.027, 0.056, 0), (-0.021, 0.056, 0), 0.0135, paint=lambda at: metal(at, BRASS, 0.24), net=(14, 6))] + right(0.012)
    if kind == "rattle":                                                 # the quick one with a drum
        return [block("body", (0.085, 0.052, 0), (0.125, 0.026, 0.0200), 0.008, grooves=260), rod("barrel", (0.18, 0.060, 0), (0.385, 0.060, 0), 0.0100, paint=steel, more=bore(0.385, 0.060, 0.0058), net=(16, 8)),
                rod("jacket", (0.215, 0.060, 0), (0.315, 0.060, 0), 0.0180, paint=dark, net=(18, 8), fine=lambda at: -0.0030 * soft(0.0, 0.5, np.sin(at.u * 6 * 2 * np.pi)) * soft(0.0, 0.5, np.sin(at.y * 230)) + hammered(at)),
                glass("tube_n", (0.030, 0.076, 0.020), (0.175, 0.076, 0.020), 0.0066, light), glass("tube_f", (0.030, 0.076, -0.020), (0.175, 0.076, -0.020), 0.0066, light), ring("r1", 0.202, 0.060, 0.0225), ring("r2", 0.322, 0.060, 0.0205), ring("r3", 0.384, 0.060, 0.0145, 0.007),
                rod("drum", (0.118, 0.006, -0.026), (0.118, 0.006, 0.026), 0.0370, paint=lambda at: both(metal(at, DARK, 0.30), metal(at, BRASS, 0.26), at.rib), net=(24, 10), fine=ribs, more=lambda p, d: np.maximum(d, np.abs(p[..., 2]) - 0.024)),
                block("stock", (-0.085, 0.040, 0), (0.060, 0.021, 0.0140), 0.010, WOOD, 8, "cloth", (16, 10), leather_fine, lambda at: leather(at, WOOD, 0.14)), rod("sight", (0.368, 0.066, 0), (0.368, 0.084, 0), 0.0028, paint=lambda at: metal(at, BRASS, 0.2), net=(8, 5)), block("back_sight", (0.050, 0.083, 0), (0.008, 0.007, 0.010), 0.002, BRASS, net=(10, 6)),
                grip(), loop([(0.022, 0.026, 0), (0.030, 0.000, 0), (0.054, -0.006, 0), (0.070, 0.008, 0), (0.072, 0.026, 0)], 0.0032), loop([(0.040, 0.026, 0), (0.044, 0.014, 0), (0.040, 0.003, 0)], 0.0030, "trigger", DARK)] + right(0.012) + hand((0.262, 0.056, 0), (1, 0.0, 0), -1, (0.02, -0.17, -0.16), "l")
    if kind == "bloom":                                                  # two short wide barrels, a flower at the end
        out = [block("body", (0.060, 0.046, 0), (0.090, 0.027, 0.0230), 0.010, BRASS), grip(), glass("tube", (0.150, 0.070, 0), (0.300, 0.070, 0), 0.0078, light), ring("r2", 0.146, 0.046, 0.0330, 0.007), ring("r3", 0.306, 0.046, 0.0330, 0.007),
               block("fore", (0.222, 0.022, 0), (0.062, 0.015, 0.0200), 0.011, WOOD, 0, "cloth", (16, 10), lambda at: leather_fine(at) + 0.0012 * np.sin(at.p[..., 0] * 420), lambda at: leather(at, WOOD, 0.12)),
               block("stock", (-0.090, 0.034, 0), (0.066, 0.025, 0.0155), 0.012, WOOD, 11, "cloth", (16, 10), leather_fine, lambda at: leather(at, WOOD, 0.14)),
               loop([(0.022, 0.022, 0), (0.030, -0.004, 0), (0.054, -0.010, 0), (0.072, 0.004, 0), (0.074, 0.022, 0)], 0.0034), loop([(0.040, 0.022, 0), (0.044, 0.010, 0), (0.040, -0.001, 0)], 0.0030, "trigger", DARK)]
        for k, z in (("n", 0.0150), ("f", -0.0150)):
            a, b = (0.12, 0.050, z), (0.352, 0.050, z)
            out.append(Piece("barrel_" + k, "metal", lambda p, z=z, a=a, b=b: carve(bone(p, a, b, 0.0142, 0.0142) - 0.005 * soft(0.325, 0.360, p[..., 0]), bone(p, (0.33, 0.050, z), (0.40, 0.050, z), 0.0095, 0.013), 0.001), Path([a, b], front=(0, 1, 0)), 0.026, (16, 12), fine=hammered, paint=steel, round0=True, round1=True))
        return out + right(0.012) + hand((0.222, 0.018, 0), (1, 0.0, 0), -1, (-0.02, -0.19, -0.15), "l")
    if kind == "comet":                                                  # a wide pipe that throws a slow star
        pipe = lambda p: carve(bone(p, (-0.10, 0.075, 0), (0.33, 0.075, 0), 0.040, 0.040) - 0.012 * soft(0.29, 0.35, p[..., 0]), bone(p, (0.26, 0.075, 0), (0.45, 0.075, 0), 0.029, 0.044), 0.002)
        return [Piece("pipe", "metal", pipe, Path([(-0.10, 0.075, 0), (0.33, 0.075, 0)], front=(0, 1, 0)), 0.075, (26, 18), fine=lambda at: hammered(at) * 1.6, paint=dark, round0=True, round1=True), glass("star", (0.285, 0.075, 0), (0.300, 0.075, 0), 0.026, light),
                glass("tube", (0.02, 0.124, 0), (0.17, 0.124, 0), 0.0095, light), ring("r1", 0.012, 0.122, 0.0140), ring("r2", 0.178, 0.122, 0.0140), ring("b1", -0.06, 0.075, 0.0465, 0.008), ring("b2", 0.10, 0.075, 0.0465, 0.008), ring("b3", 0.225, 0.075, 0.0465, 0.008), ring("b4", 0.345, 0.075, 0.0560, 0.006),
                block("under", (0.055, 0.030, 0), (0.060, 0.016, 0.0165), 0.007), grip(), loop([(0.022, 0.018, 0), (0.030, -0.008, 0), (0.054, -0.014, 0), (0.072, 0.000, 0), (0.074, 0.018, 0)], 0.0034), loop([(0.040, 0.018, 0), (0.044, 0.006, 0), (0.040, -0.005, 0)], 0.0030, "trigger", DARK),
                rod("handle", (0.215, 0.026, 0), (0.215, -0.045, 0), 0.0140, "cloth", lambda at: leather(at, WOOD, 0.12), fine=leather_fine)] + right(0.012) + hand((0.215, -0.012, 0), (0.0, 1, 0), -1, (0.00, -0.15, -0.14), "l")
    raise SystemExit("guns: spark, rattle, bloom, comet; wren, hornet, bramble, kestrel, heron, knife")


def ribs(at):
    side = soft(0.75, 0.9, np.abs(at.n[..., 2]))
    r = np.hypot(at.p[..., 0] - 0.118, at.p[..., 1] - 0.006)
    a = np.arctan2(at.p[..., 1] - 0.006, at.p[..., 0] - 0.118)
    at.rib = np.clip(np.exp(-((r - 0.030) / 0.0016) ** 2) * side + soft(0.0085, 0.0070, r) * side + soft(0.55, 0.8, np.cos(a * 12)) * (1 - side) * 0.9, 0, 1)
    return 0.0014 * at.rib - 0.0016 * side * soft(0.0055, 0.0045, np.hypot(r - 0.019, np.sin(a * 3) * 0.012)) + hammered(at) * 0.5
