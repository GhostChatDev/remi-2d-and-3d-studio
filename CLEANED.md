# What was cleaned up

On 29 December 2026 the repository without `.git` went from 259.7 MB to 191.0 MB (1 MB = 1,000,000 bytes, files that git keeps). `design/source/size.test.js` is red above 500 MB, the most that the owner wants, and names the biggest folders.

**Everything can still be found in commit `788f537c928e03f083f5a90316316d56b7619af4`**, the last one before the clean-up. One file back: `git checkout 788f537c -- proof/arcade/games/arena/shots/6_juggle.png`. The git history was not changed, so a clone with all its history is as large as before.

## Removed: old screenshots of the example games

31 pictures, 16.5 MB. No page, code or test uses them.

| Folder | Pictures removed | Size | Kept |
|---|---|---|---|
| `proof/arcade/games/arena/shots` | 7 | 10.46 MB | `5_palm_on_guard.png` |
| `proof/arcade/games/warden/shots` | 3 | 2.88 MB | `1_sail.png` |
| `proof/arcade/games/net_duel/shots` | 3 | 2.02 MB | `under_the_sea.png` |
| `proof/arcade/games/castle/shots` | 3 | 0.33 MB | `3_host.png` |
| `proof/arcade/games/street/shots` | 4 | 0.27 MB | `2_glassworks.png` |
| `proof/arcade/games/reed_yard/shots` | 2 | 0.17 MB | `1_storm.png` |
| `proof/arcade/games/rungun/shots` | 3 | 0.17 MB | `3_scrap_crab.png` |
| `proof/arcade/games/held_moon/shots` | 3 | 0.09 MB | `1_twelfth.png` |
| `proof/arcade/games/blade/shots` | 3 | 0.14 MB | `4_vesper.png` |

**Why one picture stays in each folder:** `proof/arcade/tools/make_front.gd` makes the picture on the arcade's front page from it, and `proof/arcade/tests/test_front.gd` checks that they belong together. The other three games have only that one.

## Removed: pictures of the showcase

The folder `showcase/drowned-map/shots`: 54 pictures of Remi and his moves, 6.1 MB. Only a sentence in `art/remi/MOVES.md` pointed at them; it is gone too. The game of the showcase with all its art stays.

## Removed: old working notes

The folder `handoff/`: 39 files, 1.6 MB. Studies, reviews, scripts and pictures that the builders of 23 December left for each other. No page, code or test uses them, and `HANDOFF.md`, the page to go on from, does not name them. It stays.

## Converted: pictures of the handbook, PNG to WebP

92 pictures, quality 88, the same size in pixels, the same names with the ending `.webp`. 20 of them, flat pixel art and dots, are larger as WebP than they were as PNG; together that is 2.2 MB.

| Folder | Pictures | PNG | WebP |
|---|---|---|---|
| `design/genres` | 39 | 20.2 MB | 6.7 MB |
| `design/styles` | 29 | 16.6 MB | 4.9 MB |
| `design/styles-3d` | 12 | 16.7 MB | 2.7 MB |
| `design/proof` | 8 | 4.1 MB | 0.5 MB |
| `design/recipes` | 4 | 2.4 MB | 0.7 MB |
| Together | 92 | 60.0 MB | 15.5 MB |

`design/source/render.js` and `proof/relay-yard/gallery/render.gd` draw them as WebP from now on. The PNGs hold every pixel exactly: take one from the commit above before you edit it.
