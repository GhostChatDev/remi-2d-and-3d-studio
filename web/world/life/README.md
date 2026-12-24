# A street that lives: cars, lights, people, a train, birds and a hero
Seven small tools for any 3D game of the studio. Each one works alone. Our street corner (`../look`) is only the example.

| Tool | What it does |
|---|---|
| `CityTraffic` | cars that keep their distance, stop at red and for people, turn in clean arcs, come and go where nobody looks |
| `CitySignals` | lights for cars and for people; two that cross are never green together |
| `CityWalkers` | people who walk, wait at red, cross at green, walk round posts, cars, each other and the hero |
| `CityRide` | something that passes now and then: a train, a ferry |
| `CityBirds`, `CityDrift` | birds that circle or look for crumbs and fly up; steam and falling leaves |
| `CityWalk` | the hero seen from behind: stands, walks, runs; keys, game pad and touch; the camera never goes through a wall |
| `CityBudget` | three settings (light, middle, high) and a watcher that gives way softly when pictures take too long |

## See it
Build the street as `../look/README.md` says (with the people of `../people` and `../people/light`). Copy this folder into it as `life/`, then once `godot --headless --import`.

    godot --rendering-driver opengl3 --resolution 1280x720 -s life/play.gd -- day        walk through it yourself (or: night; pier only shows)
    godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 -s life/shoot.gd -- day 1280 try "0:hero"      a picture and what it costs

W A S D or the arrows walk, Shift runs, the mouse looks round, Escape lets the mouse go. On glass: left thumb walks, right thumb looks.

## Put it into your own game
At the top of every file stand five lines that show how to use it. The shortest street:
```
var lights := CitySignals.new(); add_child(lights)
lights.add_phase(["main"], 14.0)                     # green for the cars of the main street, seconds
lights.add_walk_phase(["walk"], 16.0)                # then green for all people
var cars := CityTraffic.new(); add_child(cars)
var here := cars.add_lane([Vector3(3, 0, 60), Vector3(3, 0, 4)], "main")      # ends at the stop line
var there := cars.add_lane([Vector3(3, 0, -10), Vector3(3, 0, -70)])
cars.join(here, there)                               # straight on or round a corner: the arc makes itself
cars.signals = lights
cars.fill(8)                                         # plain cars made by code; add_kind("sedan", "res://...glb") for better ones
```
Metres everywhere, `-Z` is ahead, right hand traffic is only a matter of where you put the lanes.
`street/plan.gd` is a whole crossing: twelve ways over it, eight pavements, four crossings for people.
`street/life.gd` shows how all tools are tied together.

**Good to know**
- Where a lane begins or ends in the open, cars appear and vanish. Put these ends round a corner.
- `join` finds by itself where two ways touch. A car drives onto the crossing only when its whole way over it is free. So nobody gets stuck there.
- People wait where a crossing begins. Leave one and a half metres of free pavement there, without posts and boxes.
- People need the finished people of `../people/light`. Cars, lights, birds, train and hero work without any file.
- Soft light: `soft_light = func(place: Vector3) -> Color` gives cars and people the baked light of your street.

## The budget
`budget.use("light")` for phones and 4 GB, `"middle"` for 6 GB, `"high"` for more, `budget.use()` guesses from the memory.
Every number stands with its unit in the table `SETTINGS`. The watcher goes down one step after four slow seconds, never for one long picture.
It goes up only after 25 good seconds, and each time that was wrong it waits twice as long. So it never pumps.

Measured by day at 1280 x 720 with "light": 8 cars and 14 people, 50,000 to 144,000 triangles, 46 to 112 draw calls, 98 MB of pictures, 25 MB of shapes, 1 ms of rules a picture. Not measured on a real 4 GB machine.

## Tests (no screen needed)
Inside the game: `godot --headless --fixed-fps 60 -s life/tests/<name>.gd`. The last line says GOOD or BAD.

| Test | Looks after |
|---|---|
| `test_signals` | cars and people never go together, at least two seconds between them |
| `test_traffic` | ten minutes: no car in another, none through red, nobody run over, nobody stuck, clean arcs |
| `test_walkers` | ten minutes with cars and a player: nobody on the road at red, in a post, in a car or in each other, no sliding feet |
| `test_budget` | made up times of a picture: steps down and up as it should, no pumping |
| `test_small` | train, ferry and birds never jump; birds fly up in time |
| `test_walk` | two minutes in a yard: the camera is never in a wall, the hero walks through nobody |

## Open (paused on 24 December 2026, the 2D games go first)
- `test_walkers` is red: once in ten minutes (after 373 s) somebody is still on the road at red. The other tests are good.
- Nobody but the maker has judged pictures and films yet.
