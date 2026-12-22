# 33. 3D fighting games: camera, side steps, bodies, blows you believe

The rules are in 32. This chapter is about what makes the same rules look and feel like a big 3D fighter. *Measured* numbers come from `proof/arcade/games/arena` (*Last Lantern*: four fighters and a last one, three stages) and from `kit/rig`, the bodies.

![Last Lantern, the tide temple at night](design/arcade/arena-tide-temple.png)

## 1. One line between two people

The fight happens on a line through both fighters. Forward and back run along it. A **side step** turns the line.

| Number | Value |
|---|---|
| Floor | 10 x 10 m, walls on four sides |
| Side step | 22 steps, sideways 14 of them at 52 mm (0.73 m) |
| Attack out of it | from step 8 |
| Guard out of it | from step 13 |
| Tap or hold | up to 6 steps is a step, longer is a jump or a crouch |

A side step beats straight blows. So some blows must follow (`track` in the data), and they must be slower or weaker. Without them the side step wins every time; if all blows follow, nobody steps.

## 2. The camera

It looks across the line, never along it. All of this is in `arn_camera.gd`.

| Number | Value | Why |
|---|---|---|
| Lens | 36 degrees | 70 makes the near fighter a giant |
| Distance | 3.55 to 8.2 m | |
| Room beside both bodies | 1.75 m together | a kick needs space |
| Turning after a side step | 8.5 % of the missing angle per step | at once makes you sick |
| Making room | 16 % per step | fast, or a head is cut off |
| Coming nearer | 4.5 % per step | slow, or it pumps |

**Never cut off a head.** Each step works out the nearest place from which both whole bodies fit, and never goes nearer.

Own shots: entrance, super, last blow, winner. The last blow keeps every head, hand and foot 0.30 m inside the picture. The winner's shot stays 2.0 m away while it moves, or it flies through him.

## 3. The bodies

`RigBody3` is one skin on a real `Skeleton3D`: 27 bones, plus chains for coat tails, scarves and long hair. Ten people, 77 motion clips, all made by code. No animation file.

A clip is a list of key poses: where the fists, feet, hips and head are. Arms and legs are solved from that (two-bone IK). So a clip fits a tall and a short person, and a foot on the floor stays on the floor.

| What | Steps |
|---|---|
| Blending from one clip to another | 4 |
| Into a hit | 3, never more than 5: a hit must snap |
| From lying to standing | up to 14 |
| Startup to active | 0: the limb is out on the first active step |

**The pose follows the rules.** `pose("jab_l", "startup", 0.5)` means halfway through the startup. Make the startup longer in the data and the animation gets slower by itself. We use no `AnimationTree`: the rules are already the state machine.

## 4. Contact

The moment of the hit is the game. In this order:

1. **Both stop** for 8 to 16 steps. Heavy blows longer.
2. **Sparks go on slowly** at 22 % speed while the bodies stand, then fly.
3. **The one who is hit flashes** a little and shakes. The one who hits stands still.
4. **The camera trembles** (squared, so small blows are nearly nothing) and comes nearer after a launch or a heavy blow.
5. **Guard looks cold:** a flat plate and few sparks. You must see without words whether it hit.
6. **A counter hit** is half as big again, with a second ring.

Everything that sparkles is two draw calls (`MultiMesh`), at most 420 pieces.

**Throws need two bodies that agree.** `RigThrow` says where both are at each moment. *Measured while it was built:* the hands stay within 0.62 m of the other body.

## 5. How to look at motion

A single picture lies. Make a **film strip**: 12 pictures of one move beside each other. We found this way: feet in the floor, heads that went up after the last blow, a fall that ended before the body was down. After the fix 211 last blows were played; no head rose more than 12 cm.

## 6. Speed

*Measured* on a machine without a graphics card, so only counts, not frames per second:

| Stage | Draw calls | Triangles |
|---|---|---|
| Rain garden | 104-133 | 134,000-166,000 |
| Low furnace | 77-94 | 30,000-54,000 |
| Tide temple | 103-124 | 113,000-125,000 |
| Temple at night, both lanterns lit | 127-145 | 167,000-176,000 |

The scripts need 0.42 to 0.79 ms per step, with peaks from 3 to 10 ms.

## 7. What a big studio has and we don't

Be honest about this when you plan.

| | Big studio | Here |
|---|---|---|
| Motion | recorded from fighters, thousands of clips | 77 clips written by hand as numbers |
| Faces | bones or shapes, close-ups | a head with brows; no speech, no real close-up |
| Bodies | muscles, skin, cloth that folds | one skin with 27 bones, chains for loose cloth |
| Fighters | commonly reported 20-40, not checked | 4 and a last one |
| Moves for each | commonly reported over 100 for some, not checked | 42 to 49 |
| Balance | years of matches between people | computer matches |
| Online | own servers, ranks | see 35 |

What we do have: the rules, the timing, the camera and the contact. That is what you feel in the hands. The rest is people and years. So choose a style that doesn't ask for faces: painted, toon, masks, small figures.

## Not proven

The feel in human hands, a real controller, frames per second on a real graphics card or phone, and the sound. For lessons, online play and touch in the game itself, see its folder.

## Ready prompt (step 8 of a 3D fighter)

```
Build it: bodies, camera and contact for {GAME}. The rules in gray boxes are done.
Read 33. Copy proof/arcade/kit/rig, and take games/arena/scripts/arn_camera.gd, arn_fx.gd and arn_actor.gd as the start.
1. Two looks as data (RigLooks), different as black shapes too.
2. Every pose comes from the rules (clip, phase, part of the phase). No animation decides anything.
3. Contact in the order of 33 section 4.
4. Pictures: a film strip of 12 for 6 moves. Look at each one and write down what is wrong.
5. Tests: both bodies inside the picture for 3,000 steps of a computer fight; the reach in the data fits the foot of the body.
```
