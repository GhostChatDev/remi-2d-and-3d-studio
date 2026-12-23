"""Writes SOURCES.md: everything from outside, who made it, where it comes from and which finished file it went into.
   python3 make/sources.py 2026-12-23   (the day of the download; asks api.polyhaven.com for the makers' names)"""
import json, sys
from concurrent.futures import ThreadPoolExecutor
import get
day = sys.argv[1]
def who(n):
    d = json.loads(get.curl("https://api.polyhaven.com/info/" + n)); return d["name"], ", ".join(d["authors"])
rows = [(n, "made/surf_d.png, made/surf_n.png" + (", made/room_*.png" if n == "weathered_planks" else "")) for n in get.SURFACES]
rows += [(n, "made/sky_day.hdr, made/sky_night.hdr" if "kloofendal" in n else "made/sky_sunset.hdr") for n in get.SKIES]
rows += [(n, "made/props_d.png, made/props_n.png, made/street.glb, made/pier.glb" + (", made/room_*.png" if n == "potted_plant_04" else "")) for n in get.STREET] + [(n, "made/room_*.png, made/rooms.png") for n in get.ROOMS]
with ThreadPoolExecutor(8) as pool: names = list(pool.map(who, [r[0] for r in rows]))
out = [f"# What comes from outside", "", f"Written by `make/sources.py`. Everything in this table is CC0 1.0 (free for all, no naming asked) from Poly Haven, licence page polyhaven.com/license, fetched on {day} by `make/get.py` through api.polyhaven.com. We name the makers all the same, with thanks.", "", "| Thing | Made by | Address | Went into |", "|---|---|---|---|"]
out += [f"| {n} | {a} | polyhaven.com/a/{r[0]} | {r[1]} |" for r, (n, a) in zip(rows, names)]
out += ["", "## Letters", "Only pictures of the letters are used (`made/signs.png`, `made/room_*.png`), no font file is in the game.", "", "| Font | Licence | From |", "|---|---|---|",
 "| DejaVu Sans, Serif, Sans Mono (bold) | Bitstream Vera licence, changes in the public domain | dejavu-fonts.github.io, Debian package fonts-dejavu |", "| Inter, Inter Display (bold, extra bold) | SIL Open Font License 1.1 | rsms.me/inter, Debian package fonts-inter |", "| Liberation Serif (bold) | SIL Open Font License 1.1 | github.com/liberationfonts, Debian package fonts-liberation |",
 "", "## People", "They come from `../people`; their sources are written there.", "", "## Everything else", "Houses, cars, train, trees, ferry, hydrant, benches, boards, signs, names and posters are made by the code in this folder. Blender is used as a tool on the machine only; nothing of it is in here or in the game."]
open("SOURCES.md", "w").write("\n".join(out) + "\n"); print(len(rows), "things")
