"""People as data alone: build, skin, clothes (wardrobe.MAKERS), hair (hairdo.STYLES), colours. No code of the look asks for a name.
The first three, pushed. Shapes of the body are the CC0 shapes of the source; numbers above 1 go farther than nature."""
FOLK = {
    "bohdan": {
        "height": 1.95, "years": 52,
        "targets": {"caucasian-male-young": 0.7, "caucasian-male-old": 0.30, "universal-male-young-maxmuscle-maxweight": 0.62, "universal-male-young-maxmuscle-averageweight": 0.62,
                    "head-square": 0.9, "head-scale-horiz-incr": 0.25, "nose-scale-horiz-incr": 0.9, "nose-hump-incr": 0.9, "nose-volume-incr": 0.9, "nose-scale-vert-incr": 0.35, "chin-width-incr": 1.0, "chin-prominent-incr": 0.5,
                    "both-cheek-bones-incr": 1.0, "eyebrows-trans-forward": 0.45, "eyebrows-trans-down": 0.25, "both-eye-scale-incr": 1.0, "both-eye-height2-incr": 0.7, "forehead-nubian-decr": 0.2, "both-hand-scale-incr": 0.95, "both-hand-fingers-diameter-incr": 0.5, "both-hand-fingers-length-incr": 0.45, "both-foot-scale-incr": 0.8,
                    "both-lowerarm-muscle-incr": 1.0, "both-upperarm-muscle-incr": 0.6, "both-upperarm-shoulder-muscle-incr": 0.8, "torso-muscle-pectoral-incr": 0.6, "torso-muscle-dorsi-incr": 0.6, "torso-vshape-incr": 0.45,
                    "measure-shoulder-dist-incr": 0.6, "measure-neck-circ-incr": 1.0, "torso-scale-depth-incr": 0.4, "both-ear-scale-incr": 0.35, "both-lowerleg-muscle-incr": 0.7, "both-upperleg-muscle-incr": 0.5},
        "push": {"head": 0.08, "farm": (0.20, 0.30, 0.34), "neck": 0.14, "shin": (0.05, 0.3, 0.3), "waist": 0.05},
        "skin": ["d9a084", "7d3a2c"], "eyes": "7fa0b4", "stubble": 0.0, "man": 1, "muscle": 0.62,
        "hair": [{"style": "full_beard", "colour": "8c8379", "tips": "b3a99b"}, {"style": "brows", "colour": "9a9086", "thick": 1.35, "high": 0.030, "stern": 0.8}],
        "wear": [
            {"make": "pants", "to": 2.22, "top": 3.92, "rise": 0.10, "folds": "shorts", "colour": "24564a", "trim": "c9a65a", "loose": [0.008, [[3.7, 3.0, 0.022], [3.0, 2.2, 0.026]]], "least": 0.012, "gather": 1.45, "want": 3200},
            {"make": "bracers", "at": [0.40, 0.93], "colour": "4a2c1c", "strap": "2a1812", "metal": "c79a3e"},
            {"make": "boots", "top": 1.46, "folds": "boots", "colour": "5a3420", "loose": [0.010, [[1.2, 1.6, 0.006], [0.9, 0.4, 0.004]]], "least": 0.008, "cuff": "d8c39a", "strap": "2c1810", "straps": [0.105, 0.195]},
            {"make": "belt", "at": 3.86, "high": 0.105, "colour": "3c2316", "thick": 0.013, "out": 0.002, "dip": 0.012, "buckle": "d0a044"},
        ],
    },
    "tavita": {
        "height": 1.90, "years": 34,
        "targets": {"asian-male-young": 0.50, "african-male-young": 0.50, "universal-male-young-maxmuscle-maxweight": 0.50, "universal-male-young-maxmuscle-averageweight": 0.75,
                    "head-round": 0.35, "head-square": 0.45, "nose-scale-horiz-incr": 0.7, "nose-volume-incr": 0.3, "both-cheek-bones-incr": 0.9, "chin-width-incr": 0.7, "chin-prominent-incr": 0.3, "eyebrows-trans-forward": 0.4, "eyebrows-trans-down": 0.15, "both-eye-scale-incr": 1.0, "both-eye-height2-incr": 0.7,
                    "both-lowerleg-muscle-incr": 1.0, "measure-neck-circ-incr": 1.0, "both-lowerarm-muscle-incr": 1.0, "both-upperarm-muscle-incr": 0.6, "both-upperarm-shoulder-muscle-incr": 0.9, "mouth-scale-horiz-incr": 0.3, "torso-vshape-incr": 0.8, "torso-muscle-pectoral-incr": 0.7,
                    "both-hand-scale-incr": 0.8, "both-hand-fingers-diameter-incr": 0.45, "both-hand-fingers-length-incr": 0.45, "both-foot-scale-incr": 0.9, "mouth-lowerlip-volume-incr": 0.4, "mouth-upperlip-volume-incr": 0.3},
        "push": {"head": 0.08, "farm": (0.18, 0.30, 0.34), "neck": 0.16, "shin": (0.18, 0.3, 0.3), "waist": 0.13},
        "skin": ["b0744a", "5a2c1c"], "eyes": "5a3618", "man": 1, "ink": True, "stubble": 0.18, "shorts": (2.15, 3.86, "6a3a28"),
        "hair": [{"style": "curls", "colour": "2a1813", "tips": "40241a"}, {"style": "brows", "colour": "24130c", "thick": 0.95, "high": 0.022, "stern": 0.6}],
        "wear": [
            {"make": "skirt", "colour": "c9541f", "trim": "ecd9ae"},
            {"make": "belt", "style": "sash", "at": 3.86, "high": 0.125, "colour": "e9d6ab", "thick": 0.016, "out": 0.006, "dip": 0.0},
            {"make": "knot", "colour": "e9d6ab", "trim": "c9541f", "at": 1.05},
            {"make": "wraps", "on": "arm", "at": [0.70, 0.86], "colour": "6b4326"},
            {"make": "wraps", "on": "leg", "at": [0.62, 0.80], "colour": "ecd9ae"},
        ],
    },
    "ramiro": {
        "height": 1.80, "years": 31,
        "targets": {"caucasian-male-young": 0.65, "african-male-young": 0.15, "asian-male-young": 0.20, "universal-male-young-maxmuscle-averageweight": 1.0, "universal-male-young-maxmuscle-minweight": 0.15,
                    "torso-vshape-incr": 1.0, "nose-hump-incr": 0.8, "nose-scale-depth-incr": 0.5, "nose-scale-vert-incr": 0.3, "chin-cleft-incr": 0.8, "chin-width-incr": 0.8, "chin-prominent-incr": 0.7, "both-upperarm-muscle-incr": 0.6, "both-upperarm-shoulder-muscle-incr": 0.8, "both-lowerarm-muscle-incr": 0.9,
                    "head-square": 0.55, "both-cheek-bones-incr": 1.2, "both-cheek-volume-decr": 0.5, "eyebrows-trans-forward": 0.4, "eyebrows-trans-down": 0.1, "both-eye-scale-incr": 1.0, "both-eye-height2-incr": 0.7, "measure-neck-circ-incr": 0.9, "both-hand-scale-incr": 1.0, "both-hand-fingers-diameter-incr": 1.0, "both-foot-scale-incr": 0.8, "torso-muscle-pectoral-incr": 0.5, "torso-muscle-dorsi-incr": 0.6, "measure-shoulder-dist-incr": 0.7},
        "push": {"head": 0.08, "farm": (0.16, 0.30, 0.34), "neck": 0.14, "shin": (0.14, 0.3, 0.3), "waist": 0.12},
        "skin": ["c88c62", "6b3620"], "eyes": "5a3816", "man": 1, "stubble": 0.40,
        "hair": [{"style": "swept", "colour": "1d1518", "tips": "33272b"}, {"style": "handlebar", "colour": "1d1416"}, {"style": "brows", "colour": "1d1416", "thick": 0.95, "high": 0.024, "stern": 0.3}],
        "wear": [
            {"make": "pants", "to": 0.98, "top": 4.02, "folds": "trousers", "colour": "47566e", "loose": [0.006, [[3.9, 3.0, 0.012], [2.6, 1.6, 0.012], [1.6, 1.1, 0.006]]], "least": 0.006, "gather": 1.7, "want": 4200},
            {"make": "vest", "colour": "e8e0d0", "braces": "3a2016"},
            {"make": "belt", "style": "sash", "at": 3.96, "high": 0.05, "colour": "3a2016", "thick": 0.007, "out": 0.001, "dip": 0.0, "hold": {"spine": 0.75, "hips": 0.25}, "studs": [-0.086, 0.086], "stud": "c9a24c"},
            {"make": "gloves", "colour": "b3241c", "cuff": "e8dcc4"},
            {"make": "boots", "top": 1.16, "colour": "4a2a1a", "loose": [0.008, [[0.9, 0.4, 0.002]]], "least": 0.006, "sole": 0.018, "under": 0.03, "want": 1500},
        ],
    },
}
for k, v in FOLK.items():
    v["name"] = k
