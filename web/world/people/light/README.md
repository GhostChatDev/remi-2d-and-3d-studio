# The light people: the same eight, for small machines and full streets

Every person of the city gets three lighter bodies here. They are the same person: same face, same coat, same walk.
They are not blocky, and nothing is drawn by hand: a tool measures the finished person and makes the light ones.

| Size | Triangles | For |
|---|---|---|
| near | about 12,000 to 14,000 | the person as made by `make_people.py`: talks, blinks, moves the fingers |
| middle | about 4,500 | across the pavement |
| low | about 1,500 | across the street; the hand is a mitt with a thumb |
| far | about 300 | the end of the street |

Middle, low and far of one person share one picture (512 dots wide), so each is one thing to draw.
The colours are looked at on the near person itself, dot by dot. One dot is about a millimetre: from two metres on a collar looks clean,
from one metre its edge is a little wavy. So let the light bodies begin no nearer than the table `REACH` says.
Glasses are a thin frame of their own (240 triangles in middle, 110 in low), not a band painted on the face.

## Make them (after every change of the people)
```
PYTHONPATH=<folder with bpy> python3 make_light.py --people <folder with the finished .glb files> --jobs 2
```
It finds every `<id>.glb` in the folder and writes `<id>_light.glb` beside it, and one `light.json` with the numbers.
One to two and a half minutes a person. One job takes up to 5.4 GB of memory, so use `--jobs 1` with less than 12 GB. Names at the end make only those: `... nadia hero`. Nothing in the tool is tied to one person.
How good are they? `python3 check_light.py --people <folder>` prints how many millimetres the outline is off and from how many metres nobody sees it.
It also says how far a standing foot slides and how much a move stretches the skin.
In a game that has the people, two more checks say GOOD or BAD:
- `godot --headless --fixed-fps 60 -s check_person.gd` walks from 1 to 40 metres away from everyone and back: exactly one whole body at every step.
  With a screen (without `--headless`) it also counts the triangles that were really drawn.
- `godot --headless -s check_crowd.gd` lets 100 people walk for two minutes: no jumps, no twins one behind the other, no feet that slide sideways.

## Use them in a game (Godot 4.7)
Copy this folder beside `person.gd` and the `_light.glb` files and `light.json` to the people. Then say once how strong the machine is:
```
CityLight.machine = "light"        # "light" (phones, 4 to 6 GB), "middle" or "high"
```
**One person who gets lighter with the distance**
```
add_child(CityPerson.make("nadia"))          # near, middle, low and far, chosen by the distance
add_child(CityPerson.make("nadia", "low"))   # or: always this one
CityLight.dress(p)                           # a person who is there already, after CityLight.machine was changed
```
**A street full of people**
```
var c := CityCrowd.new()
c.add_path([Vector3(8, 0.15, -40), Vector3(8, 0.15, -10), Vector3(30, 0.15, -10)])   # the middle of a pavement
c.fill(40)                         # 40 to 100 people; other coats, heights and steps, no twins side by side
c.stand(Vector3(11, 0.15, -8), 0.5, "talk")     # one who stays: "idle", "talk" or "listen"
c.watch_out_for = player           # they stop before they run into the player
add_child(c)
```
They go up on one side of the path and back on the other, keep their distance and walk past slower ones.
`c.without = ["hero"]` names those who never walk in the crowd. `c.shadows = false` saves half the drawing on weak machines.
`c.soft_light = func(place: Vector3) -> Color: ...` gives them the baked light of your street.
Without the folder `light/`, or for somebody without a `_light.glb`, `CityPerson.make` works as it always did.
**A person of your own, without CityPerson:** `CityLight.body("nadia", "low")` gives a body with bones and all five moves.

## Good to know
- The distances of the three machines stand at the top of `city_light.gd` in the table `REACH`, in metres.
- The people of a crowd have no bones in the game. The graphics card bends them. So they can't pick things up or look at you;
  take a `CityPerson` for those who matter.
- They know nothing of walls and cars. They stay where the path is.
- Light people have no moving lips and eyelids. Whoever talks into the camera should be near.
- `near.py` reads the finished person, `shell.py` lays one closed skin round it, `thin.py` takes triangles away,
  `parts.py` says where they matter (face, hands, hems), `picture.py` lays out and paints the picture.
- Only our own people go in (their base is public domain, CC0), so only free ones come out.
