# What may stand in the text of a person

One file in `folk/` is one person. Copy one (`people.py new nora`), change it, `people.py make nora`, `people.py look nora`.

| Word | What it says |
|---|---|
| `say` | One line: who this is. |
| `height`, `years` | Metres; age, 18 or more. Age greys the skin and deepens the lines. |
| `targets` | Shapes of the body, 0..1. Origin: `african-male-young`, `asian-female-old`, `caucasian-...` (their sum is 1). Build: `universal-male-young-maxmuscle-averageweight` (`averagemuscle`, `minmuscle`; `minweight`, `maxweight`). The rest bends one part: `people.py list nose` shows all with that word. `both-` before a word takes left and right. |
| `lean` | How deep the grooves between the muscles are, 0..1. Without it: by the build. |
| `skin` | Two colours: in light, and where blood shines through (lips, ears, knuckles). |
| `eyes`, `brows`, `lashes`, `freckles`, `stubble`, `marks` | Colour; `{"thick", "colour", "arch", "tilt"}`; 0..1; 0..1; 0..1; any of `scar_brow scar_cheek scar_lip scar_nose ink_arm ink_chest`. |
| `hair` | `cut`: `slick swept part bob messy crop knot rows buzz coils bald`; `colour`, `tips`, `tail` (`braid`, `loose`), `two` (two tails), `back` (how far the hairline has gone back), `sides` (shaved up to there), `long`, `high`. |
| `beard` | `{"long": 0.6, "cards": 300, "only": "lip" or "chin"}` |
| `loose` | What swings on its own bones: `{"hair_long", "head", "belt_ends", "coat"}`, in metres. |
| `wear` | A list of pieces: `trousers shorts tights shirt vest crop jacket skirt gloves wraps sleeves boots shoes socks`, then `belt sash band`. |

A piece: `{"piece": "trousers", "colour": "2a2d38", "cut": [1.3, 3.9], "loose": 0.02, "weave": "cloth", "trim": "c9a24a", "stripe": "c9a24a"}`.

- `cut` is from where to where, counted by joints: 0 sole, 1 ankle, 2 knee, 3 hip, 4 waist, 5 under the chest, 6 shoulder, 7 neck.
- `arm` (how long a sleeve is) and `sleeve` (from, to) count along the arm: 0 shoulder, 1 elbow, 2 wrist.
- `weave`: `cloth knit leather plain metal`. `neck`: width and depth in metres. `open`: half the gap in front, below and above. `slit`: a skirt open at the sides up to there.
- One person wears at most eight colours. A game changes them by the name of the piece: `RigFlesh.wear(body, path, {"trousers": "223344"})`.
