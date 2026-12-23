#!/usr/bin/env python3
"""Makes people for 3D games: a person as text -> a model with muscles, face, hair and cloth on the 27 bones of the kit `rig`.

    python3 tools/people/people.py get                                              fetches the body data once (CC0, one fixed state)
    python3 tools/people/people.py new nora                                         writes tools/people/folk/nora.json to start from
    python3 tools/people/people.py make tools/people/folk/mara.json [--out folder]  one person, about 10 seconds; "make all" makes everybody
    python3 tools/people/people.py look mara [--light hard]                         front, side, back, face and fist in one picture
    python3 tools/people/people.py list [word]                                      everybody, or all shapes of the body with that word

In a game: var body := RigBody3.build(RigFlesh.look(path)); RigFlesh.wear(body, path). FOLK.md says what may stand in the text of a person.
"""
import argparse
import glob
import json
import os
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
STUDIO = os.path.dirname(os.path.dirname(HERE))
SHELF = os.path.join(STUDIO, "shelf", "art", "shelf", "people")
sys.path.insert(0, HERE)


def refuse(text, then):
    print("REFUSED  %s\nnext: %s" % (text, then))
    raise SystemExit(1)


def read(path):
    """A person from a file or by name, checked."""
    if not os.path.exists(path):
        path = os.path.join(HERE, "folk", path if path.endswith(".json") else path + ".json")
    if not os.path.exists(path):
        refuse("there is no person %s" % os.path.basename(path), "python3 tools/people/people.py list")
    try:
        with open(path) as f:
            folk = json.load(f)
    except ValueError as e:
        refuse("%s cannot be read: %s" % (path, e), "mend that line and run it again")
    folk["name"] = os.path.basename(path)[:-5]
    import ppl_hair
    import ppl_make
    bad = [k for k in ("say", "height", "years", "targets", "skin", "eyes", "hair", "wear") if k not in folk]
    if bad:
        refuse("%s says nothing about %s" % (folk["name"], ", ".join(bad)), "look at tools/people/folk/mara.json, it has everything")
    if folk["years"] < 18:
        refuse("only grown people are made here", 'write "years": 18 or more')
    if not folk["wear"]:
        refuse("%s wears nothing" % folk["name"], 'write at least {"piece": "shorts"} into "wear"')
    if folk["hair"].get("cut") not in ppl_hair.CUTS:
        refuse('no cut is called "%s"' % folk["hair"].get("cut"), "take one of: " + ", ".join(ppl_hair.CUTS))
    for one in folk["wear"]:
        if one["piece"] not in ppl_make.PIECES:
            refuse('no piece is called "%s"' % one["piece"], "take one of: " + ", ".join(ppl_make.PIECES))
    return folk


def make(who, out):
    import ppl_data
    import ppl_make
    import ppl_strands
    os.makedirs(out, exist_ok=True)
    all_ = sorted(glob.glob(HERE + "/folk/*.json")) if who == ["all"] else who
    if not os.path.exists(out + "/strands.webp"):
        ppl_strands.picture().save(out + "/strands.webp", quality=66, method=6)
    ppl_make.how_to_read(out + "/strands.webp")
    shutil.copyfile(ppl_data.licence(), out + "/LICENSE.txt")
    for path in all_:
        folk = read(path)
        got = ppl_make.person(folk, out)
        for end in (".glb", "_skin.webp", "_depth.webp"):
            ppl_make.how_to_read(os.path.join(out, folk["name"] + end))
        print("made  %s.glb: %d triangles (%d for phones), %d KB with its pictures" % (folk["name"], got["triangles"], got["light"], got["kb"]))
        if got["triangles"] > 24000 or got["light"] > 12000:
            print("NOTE  that is too much for a crowd: fewer cards of hair, or fewer pieces with trims")
    print("next: python3 tools/people/people.py look %s" % folk["name"])


def look(who, light, out):
    path = who if who.endswith(".glb") else os.path.join(SHELF, who + ".glb")
    if not os.path.exists(path):
        refuse("%s is not made yet" % who, "python3 tools/people/people.py make %s" % who)
    game = os.path.join(STUDIO, "proof", "arcade")
    godot = os.environ.get("GODOT", "godot")
    if not os.path.exists(game + "/.godot/global_script_class_cache.cfg"):
        subprocess.run([godot, "--headless", "--path", game, "--import"], capture_output=True)
    out = os.path.abspath(out or os.path.basename(path)[:-4] + ".png")
    words = [godot, "--path", game, "--rendering-driver", "opengl3", "--audio-driver", "Dummy", "--resolution", "320x180", "-s", HERE + "/look.gd", "--", os.path.abspath(path), out, light]
    if shutil.which("xvfb-run") and not os.environ.get("DISPLAY"):
        words = ["xvfb-run", "-a"] + words
    try:
        ran = subprocess.run(words, capture_output=True, text=True, timeout=180)
    except (OSError, subprocess.TimeoutExpired) as e:
        refuse("no picture came (%s)" % e, "say where Godot 4.7 is: GODOT=/path/to/godot python3 tools/people/people.py look %s" % who)
    if "saved" not in ran.stdout:
        refuse("no picture came:\n" + ran.stdout[-600:] + ran.stderr[-600:], "mend what stands above")
    print("saved %s\nnext: open it large; face, hem and fist show most" % out)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    s = p.add_subparsers(dest="do", required=True)
    s.add_parser("get")
    s.add_parser("new").add_argument("name")
    m = s.add_parser("make")
    m.add_argument("who", nargs="+")
    m.add_argument("--out", default=SHELF)
    k = s.add_parser("look")
    k.add_argument("who")
    k.add_argument("--light", choices=["soft", "hard"], default="soft")
    k.add_argument("--out", default="")
    s.add_parser("list").add_argument("word", nargs="?", default="")
    a = p.parse_args()
    import ppl_data
    try:
        if a.do == "get":
            print("have  %d shapes of the body in %s" % (len(ppl_data.names()) if ppl_data.get() else 0, ppl_data.home()))
            print("next: python3 tools/people/people.py make mara")
        elif a.do == "new":
            to = os.path.join(HERE, "folk", a.name + ".json")
            if os.path.exists(to):
                refuse("%s is there already" % to, "python3 tools/people/people.py make %s" % a.name)
            shutil.copyfile(HERE + "/folk/mara.json", to)
            print("wrote %s\nnext: change it, then python3 tools/people/people.py make %s" % (to, a.name))
        elif a.do == "make":
            ppl_data.get()
            make(a.who, a.out)
        elif a.do == "look":
            look(a.who, a.light, a.out)
        elif a.word:
            ppl_data.get()
            print(" ".join(sorted(n for n in ppl_data.names() if a.word in n)) or "no shape has that word")
            print('next: put one into "targets" of a person, 0 to 1')
        else:
            for f in sorted(glob.glob(HERE + "/folk/*.json")):
                print("%-9s %s" % (os.path.basename(f)[:-5], read(f)["say"]))
            print("next: python3 tools/people/people.py look <name>")
    except (ppl_data.Refused, ValueError) as e:
        text = str(e)
        print("REFUSED  " + text + ("" if "next:" in text else "\nnext: mend that in the file of the person and run it again"))
        raise SystemExit(1)


if __name__ == "__main__":
    main()
