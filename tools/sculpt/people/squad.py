"""Two sides of a modern squad on the same bones as Tova, faces covered: `squad:warden` (dark blue, helmet, goggles) and `squad:raider` (sand, head scarf, cap).
Light, for eight of them run about.   python3 tools/sculpt/make.py squad:warden size=1024 out=art/warden.glb"""
import numpy as np
from clay import *
from sheet import Path, Piece, norm
from stuff import *
from tova import ELBOW, HIP, KNEE, SHOULDER, WRIST, along_arm, arm, foot, leg, limb, neck, only, shaft, sleeve, sole
from guns import plastic

NAME, BONES = "Soldier", "starters/adventure/art/hero.glb"
LOOKS = {"warden": {"cloth": "#2e3a4e", "second": "#3a4a63", "vest": "#23262b", "pouch": "#2d3138", "boot": "#1e1c1c", "skin": "#c98f6a", "mask": "#1f232a", "hard": "#343c48", "glove": "#202226", "lens": "#d98a2c", "mark": "#4aa3ff"},
    "raider": {"cloth": "#8a7450", "second": "#a48c62", "vest": "#54452f", "pouch": "#6a573a", "boot": "#4a3220", "skin": "#b87f58", "mask": "#7a2f26", "hard": "#5a4a34", "glove": "#4a3826", "lens": "#2a2c30", "mark": "#ff8a3a"}}


def chest(p):
    q = p * V(1, 1, 0) + np.abs(p) * V(0, 0, 1)
    d = ball(p, (-0.004, 1.215, 0), (0.100, 0.150, 0.142))
    d = melt(d, ball(q, (0.030, 1.245, 0.055), (0.060, 0.060, 0.070)), 0.05)
    d = melt(d, ball(p, (-0.002, 1.05, 0), (0.090, 0.13, 0.120)), 0.05)
    d = melt(d, ball(p, (-0.006, 0.945, 0), (0.098, 0.10, 0.130)), 0.06)
    d = melt(d, bone(q, (-0.012, 1.345, 0.02), (-0.010, 1.305, 0.118), 0.040, 0.050), 0.04)
    return d - 0.0035 * clouds(p * V(1, 0.5, 1), 0.07, 91)


def head(p):
    d = ball(p, (-0.012, 1.548, 0), (0.106, 0.110, 0.092))
    d = melt(d, ball(p, (0.026, 1.462, 0), (0.078, 0.080, 0.066)), 0.05)
    d = melt(d, ball(p, (0.092, 1.470, 0), (0.024, 0.030, 0.018)), 0.03)
    return melt(d, bone(p, (-0.020, 1.30, 0), (-0.006, 1.42, 0), 0.054, 0.050), 0.03)


def trousers(p):
    q = p * V(1, 1, 0) + np.abs(p) * V(0, 0, 1)
    d = way(q, [HIP, (0.012, 0.70, 0.077), KNEE, (0.0, 0.32, 0.080)], [0.088, 0.078, 0.063, 0.060])
    d = melt(d, ball(p, (-0.008, 0.93, 0), (0.096, 0.085, 0.130)), 0.05)
    bends = np.exp(-((p[..., 1] - 0.52) / 0.05) ** 2) + 1.1 * np.exp(-((p[..., 1] - 0.35) / 0.04) ** 2)
    d = d - 0.0060 * bends * np.sin(p[..., 1] * 150 + 3 * noise(p, 0.06, 7)) - 0.005 * clouds(p, 0.09, 9)
    return np.maximum(d, -0.003 - p[..., 2])           # a leg must not see the other one: its rays would catch it


def pieces(side):
    c = LOOKS[side]
    spots = lambda at: cloth(at, c["cloth"], c["second"], 0.35)
    fabric = lambda at: cloth_fine(at, 0.0016)
    web = lambda at: 0.0012 * soft(-0.2, 0.2, np.sin(at.p[..., 1] * 190)) + cloth_fine(at, 0.0014)
    gear = lambda colour: dict(fine=web, paint=lambda at: cloth(at, colour, None, 0.25))
    hard = lambda colour: dict(fine=lambda at: 0.0003 * noise(at.p, 0.002, 4), paint=lambda at: plastic(at, colour))
    def carrier(p):
        front = box(p, (0.010, 1.185, 0), (0.118, 0.150, 0.128), 0.045)
        return melt(np.maximum(chest(p) - 0.022, np.abs(p[..., 1] - 1.185) - 0.150), front, 0.012)
    def pouch(name, y, z, wide, high, deep_=0.018, x=0.140):
        d = lambda p: box(p, (x, y, z), (deep_, high, wide), 0.007)
        def flap(at):
            lid = at.p[..., 1] - (y + high * 0.25)
            return web(at) * 0.6 + 0.0022 * soft(0, 0.002, lid) + 0.0016 * soft(0.007, 0.005, np.abs(at.p[..., 2] - z)) * soft(high * 0.6, high * 0.5, np.abs(at.p[..., 1] - y))
        return Piece(name, "cloth", d, Path([(x, y - high * 0.4, z), (x, y + high * 0.4, z)]), 0.075, (12, 6), fine=flap, paint=lambda at: cloth(at, c["pouch"], None, 0.25), bones=only("trunk"), round0=True, round1=True, dense=0.8)
    def knuckles(at):
        return leather_fine(at) + 0.002 * soft(0.3, 0.7, np.sin(at.u * 40))
    fist = lambda p: melt(box(p, (0.004, 0.862, 0.386), (0.040, 0.040, 0.030), 0.024), bone(p, WRIST, (-0.004, 0.87, 0.380), 0.032, 0.032), 0.02)
    out = [
        Piece("head", "cloth", head, Path([(-0.016, 1.32, 0), (-0.004, 1.42, 0), (-0.004, 1.550, 0)]), 0.135, (22, 16), fine=lambda at: fabric(at) + 0.0022 * clouds(at.p * V(1, 2.2, 1), 0.035, 3), paint=lambda at: both(cloth(at, c["mask"]), (np.broadcast_to(tone(c["skin"]), at.p.shape) * (0.7 + 0.3 * at.open[..., None]), 0.55, 0.0), soft(0.0, 0.004, 0.019 - np.abs(at.p[..., 1] - 1.492)) * soft(0.055, 0.065, at.p[..., 0])), bones=neck, round1=True, dense=1.0),
        Piece("goggles", "cloth", lambda p: np.maximum(head(p) - 0.012, np.abs(p[..., 1] - 1.494) - 0.040), Path([(0.0, 1.522, 0), (0.0, 1.466, 0)]), 0.16, (24, 4), fine=lambda at: 0.0002 * noise(at.p, 0.002, 4), bones=only("head"), hem=0.010, dense=1.1,
            paint=lambda at: both(plastic(at, "#1b1c1f"), (np.broadcast_to(tone(c["lens"]) * (0.35 + 0.5 * soft(1.475, 1.515, at.p[..., 1]))[..., None], at.p.shape), 0.07, 0.0), soft(0.064, 0.072, at.p[..., 0]) * soft(0.022, 0.019, np.abs(at.p[..., 1] - 1.494)) * soft(0.004, 0.007, np.abs(at.p[..., 2])))),
        Piece("shirt", "cloth", chest, Path([(-0.010, 1.36, 0), (-0.004, 1.20, 0), (0.0, 0.90, 0)]), 0.22, (24, 14), fine=fabric, paint=spots, bones=only("trunk"), hem=0.004, dense=0.7),
        Piece("carrier", "cloth", carrier, Path([(0.004, 1.342, 0), (0.004, 1.03, 0)]), 0.22, (28, 10), bones=only("trunk"), hem=0.008, dense=0.9, **gear(c["vest"])),
        Piece("belt", "cloth", lambda p: chest(p) - 0.018, Path([(0, 1.005, 0), (0, 0.955, 0)]), 0.20, (24, 2), bones=only("trunk"), hem=0.006, dense=0.8, **gear(c["vest"])),
        pouch("mag_1", 1.085, 0.052, 0.024, 0.052), pouch("mag_2", 1.085, 0.0, 0.024, 0.052), pouch("mag_3", 1.085, -0.052, 0.024, 0.052), pouch("radio", 1.225, 0.072, 0.022, 0.046, 0.016, 0.132), pouch("pack", 1.20, 0.0, 0.085, 0.105, 0.040, -0.138), pouch("side", 0.965, -0.150, 0.026, 0.044, 0.040, 0.020),
        Piece("patch", "cloth", lambda p: box(p, (0.139, 1.245, -0.055), (0.004, 0.020, 0.030), 0.003), Path([(0.139, 1.2445, -0.055), (0.139, 1.2455, -0.055)]), 0.05, (10, 5), paint=lambda at: (np.broadcast_to(tone(c["mark"]), at.p.shape) * (0.75 + 0.25 * at.open[..., None]), 0.7, 0.0), bones=only("trunk"), round0=True, round1=True, dense=0.6),
        Piece("sleeve", "cloth", lambda p: sleeve(p) - 0.010, Path([(-0.008, 1.316, 0.088), SHOULDER, ELBOW, WRIST], front=(1, 0, 0)), 0.095, (14, 14), fine=fabric, paint=spots, bones=arm, mirror=True, hem=0.004, dense=0.8),
        Piece("elbow", "cloth", lambda p: melt(limb(p, 0.017), ball(p, np.add(ELBOW, (-0.012, 0, 0.012)), 0.062), 0.02), Path([along_arm(-0.20), along_arm(0.22)], front=(1, 0, 0)), 0.10, (14, 4), bones=arm, mirror=True, hem=0.005, dense=0.7, **hard(c["hard"])),
        Piece("glove", "cloth", fist, Path([along_arm(0.88), (0.000, 0.852, 0.390)], front=(1, 0, 0)), 0.075, (14, 9), fine=knuckles, paint=lambda at: leather(at, c["glove"]), bones=arm, round1=True, mirror=True, dense=0.7),
        Piece("trousers", "cloth", trousers, Path([(0, 0.985, 0.030), (0.004, 0.86, 0.066), (0.012, 0.70, 0.077), KNEE, (0.0, 0.32, 0.080)]), 0.17, (14, 16), fine=fabric, paint=spots, bones=leg, mirror=True, dense=0.8),
        Piece("knee", "cloth", lambda p: melt(np.maximum(trousers(p) - 0.012, np.abs(p[..., 1] - 0.505) - 0.055), ball(p, (0.050, 0.505, 0.079), (0.036, 0.052, 0.042)), 0.015), Path([(0.012, 0.545, 0.078), (0.008, 0.465, 0.078)]), 0.12, (16, 4), bones=leg, mirror=True, hem=0.006, dense=0.8, **hard(c["hard"])),
        Piece("holster", "cloth", lambda p: box(p, (0.000, 0.80, 0.178), (0.036, 0.070, 0.018), 0.012), Path([(0.0, 0.76, 0.178), (0.0, 0.84, 0.178)]), 0.085, (12, 6), bones=only("thigh_n"), round0=True, round1=True, dense=0.7, **hard(c["vest"])),
        Piece("shaft", "cloth", lambda p: shaft(p) - 0.004 * np.exp(-((p[..., 1] - 0.27) / 0.02) ** 2), Path([(0.000, 0.300, 0.081), (-0.010, 0.13, 0.082), (-0.008, 0.055, 0.082)]), 0.10, (14, 8), fine=lambda at: leather_fine(at) + 0.0030 * soft(0.2, 0.6, np.sin(at.y * 330)) * soft(0.012, 0.008, np.abs(at.x)), paint=lambda at: leather(at, c["boot"]), bones=leg, mirror=True, hem=0.006, dense=0.8),
        Piece("foot", "cloth", lambda p: foot(p) - 0.004, Path([(-0.040, 0.054, 0.081), (0.030, 0.056, 0.083), (0.100, 0.040, 0.086)], front=(0, 1, 0)), 0.095, (12, 9), fine=leather_fine, paint=lambda at: leather(at, c["boot"]), bones=only("foot_n"), round0=True, round1=True, mirror=True, dense=0.8),
        Piece("sole", "cloth", sole, Path([(0.029, 0.0105, 0.084), (0.031, 0.0105, 0.084)], front=(0, 1, 0)), 0.14, (14, 4), paint=lambda at: plastic(at, "#161514"), bones=only("foot_n"), round0=True, round1=True, mirror=True, dense=0.4)]
    if side == "warden":
        def shell(p):
            d = ball(p, (-0.014, 1.560, 0), (0.132, 0.120, 0.116))
            ears = ball(p * V(1, 1, 0) + np.abs(p) * V(0, 0, 1), (-0.020, 1.500, 0.092), (0.046, 0.050, 0.026))
            return melt(d, ears, 0.02)
        edge = np.radians([128, 126, 118, 116, 104, 84, 74, 74, 84, 104, 116, 118, 126, 128])
        out += [Piece("helmet", "cloth", shell, Path([(-0.014, 1.560, 0), (-0.014, 1.570, 0)]), 0.18, (26, 12), bones=only("head"), reach=lambda u: np.interp(u % 1.0, np.linspace(0, 1, len(edge)), edge), hem=0.008, **hard(c["hard"])),
            Piece("mount", "cloth", lambda p: box(p, (0.112, 1.612, 0), (0.014, 0.020, 0.020), 0.004), Path([(0.112, 1.6115, 0), (0.112, 1.6125, 0)]), 0.045, (12, 5), bones=only("head"), round0=True, round1=True, dense=0.6, **hard("#1b1c1f")),
            Piece("rail", "cloth", lambda p: box(p, (-0.020, 1.555, 0.112), (0.060, 0.010, 0.008), 0.003), Path([(-0.060, 1.555, 0.112), (0.020, 1.555, 0.112)], front=(0, 1, 0)), 0.02, (8, 6), bones=only("head"), round0=True, round1=True, mirror=True, dense=0.6, **hard("#1b1c1f"))]
    else:
        def wrap(p):
            d = ball(p, (-0.016, 1.558, 0), (0.122, 0.112, 0.106))
            a = np.arctan2(p[..., 2], p[..., 0])
            return d - 0.0055 * np.sin((p[..., 1] + 0.05 * np.cos(a)) * 190) - 0.004 * clouds(p, 0.05, 5)
        edge = np.radians([122, 122, 118, 112, 98, 84, 78, 78, 84, 98, 112, 118, 122, 122])
        red = dict(fine=fabric, paint=lambda at: cloth(at, c["mask"], "#a8463a"))
        out += [Piece("wrap", "cloth", wrap, Path([(-0.016, 1.558, 0), (-0.016, 1.568, 0)]), 0.17, (26, 12), bones=only("head"), reach=lambda u: np.interp(u % 1.0, np.linspace(0, 1, len(edge)), edge), hem=0.007, **red)
            ]
    red = dict(fine=fabric, paint=lambda at: cloth(at, c["mask"], None if side == "warden" else "#a8463a"))
    out += [Piece("shawl", "cloth", lambda p: melt(bone(p, (-0.012, 1.345, 0), (-0.006, 1.395, 0), 0.098, 0.074), ball(p, (0.050, 1.335, 0), (0.062, 0.050, 0.080)), 0.03) - 0.005 * np.sin(p[..., 1] * 160 + 3 * noise(p, 0.05, 2)), Path([(0.004, 1.405, 0), (0.004, 1.315, 0)]), 0.15, (22, 5), bones=neck, hem=0.007, **red)]
    return out
