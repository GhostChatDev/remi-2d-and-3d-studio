# 3D test: is a phone quick enough?

A page for one question, before the first 3D kind of Remi Game Studio is built. A small yard in 3D plays by itself for half a minute; then the page says **good**, **so-so** or **too slow**, with the pictures a second and the longest wait. It lies beside the studio as `3d-test/`, needs no account, keeps nothing and sends nothing.

```
node web/room3d/build.js --out <page folder> --work <folder for the Godot project>     about 10 seconds; web/remi/tools/build.js does it too
node --test web/room3d/tests/*.test.js                                                 what the numbers mean
node web/room3d/tests/browser.cjs <page folder> <pictures> [part]                      somebody opens it on a phone
```

## What is in the picture
The work a sword game gives a phone, no game: a hero and two foes with bones (kit `rig`), blades with a trail, sparks, one sun with a shadow, one lamp, haze, a walking camera. At most 23 draw calls and 57,000 triangles (limits: 100 and 60,000).
- One body has 11,000 triangles, and a shadow draws it once more. So only the hero throws a real shadow, the foes have a dark spot under the feet. **Bodies are the budget**: all of the yard together has 5,700.
- Everything that stands still is one mesh.
- 3D is painted with 0.8 of the screen's points, the light version with 0.55 and no shadow (`LEVELS` in `game/room.gd`).

## What the words mean
`LIMITS` in `page/measure.js`. Good: at least 55 pictures a second, at most 2 % of the time in waits over 0.05 seconds, none over half a second. So-so: 28, 5 % over 0.12, none over 1.5. It is the time that counts, not the number of slow pictures: on a quick screen that would hide freezes. The first 3 seconds stand for themselves. Looking away in the middle starts the half minute anew. Evenly 30 is mostly the battery saver, and the card says so.

**A wrong "good" is worse than no answer.** Only pictures that the game itself reports are counted (`heard` in `page/test.js`). Did the engine die, did a shader fail, did the phone take the picture away, is there no memory: then the page says so and gives no verdict. `tests/browser.cjs` breaks each of these on purpose.

## Measured, without a phone
| | |
|---|---|
| To load | 8.3 MB: the 3D engine 8.1, the yard 0.2. (Remi with all his kinds: engine 6.8, games 8.9) |
| At 10 megabits a second | about 7 seconds |
| From loaded to the first picture | 2.8 s here; 5.6 s and 8.0 s with the processor slowed 4 and 6 times |
| Work of the processor for one picture | 3 ms; 10.5 and 14 ms slowed 4 and 6 times. 60 pictures a second leave 16.6 |

## Not proven
How quick the graphics chip of a real phone paints it: here all is painted by the processor, so the pictures a second of a test run say nothing. That is what the page is for. Half a minute also does not show what heat does after a quarter of an hour, and there is no sound in it, no foe who thinks and nothing to bump into. Not tried: Safari, Firefox, and Vercel itself. Its answer to the address without the slash is only imitated in the test.
