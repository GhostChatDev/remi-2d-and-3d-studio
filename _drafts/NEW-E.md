# NEW-E: staged text (not yet in the repo files)

## 1. Picture lines for 02-GENRES.md

Section 4 (Run-and-gun), under the existing picture line:

![Run-and-gun, arcade pixel](design/genres/04-run-and-gun-arcade-pixel.png)

Section 11 (Top-down action-adventure), under the existing picture line:

![Top-down adventure, temple puzzle](design/genres/11-top-down-adventure-temple.png)

Optional line for section 4, after "Vibe only" (the same pattern as sections 2, 3, 5 and 28):

- **Full recipe:** 18-GAME-RECIPES.md, recipe 05 (an arcade commando run-and-gun: vehicles you can ride, hostages, weapon letters, 2-player drop-in).

---

## 2. New row for the overview table at the top of 18-GAME-RECIPES.md

| 05 Arcade commando run-and-gun | 4 Run-and-gun + 2-player co-op | 2 or 5 | medium | 1 stage + boss, 1 vehicle, 3 weapon letters, 6-8 min |

(Editor's notes: the intro says "Four complete plans" and "All four are medium or hard". Change them to "Five" and "All five" when this recipe goes in.)

## 3. New row for "Which art style from 03 for each recipe"

| 05 Arcade commando run-and-gun | 2 32-bit pixel | 5 90s cartoon thick outlines, 21 Retro-modern arcade HD | 1 16-bit pixel (smaller sprites, fewer frames) |

---

## 4. The recipe (goes after Recipe 04, before "Mix and match")

## Recipe 05. Arcade commando run-and-gun
![Arcade commando run-and-gun](design/genres/04-run-and-gun-arcade-pixel.png)

- **Vibe only:** Metal Slug, Contra. Play them for the busy, funny chaos and the "just made it" feeling. Copy nothing: no heroes, enemy designs, vehicles, weapon letters, HUD words or stage layouts.
- **Genre:** 4 Run-and-gun in 02, with 2-player co-op. **Art style:** 2 32-bit pixel (here at the chunky 384x216 size), or 5 90s cartoon, thick outlines.
- **Our example (rename freely):** *Mossjaw Rumble*. Two retired jungle surveyors, Rook (a stocky man with a heavy gun and a lucky orange bandana) and Sunny (a quick-grinning mechanic with goggles), take back a ruined valley from the Mudcap Legion, a cartoon army in purple fatigues and pot helmets. Their ride: Hopper-07, a squat walker on two chicken legs.
- **The feeling:** "Everything explodes, the grunts panic, my friend jumped into the walker, and I'm laughing while I dodge. One hit and I'm down, but I'm back in two seconds."

### What makes it special
1. **One hit, short blink.** Any enemy bullet or touch costs a life. You drop back in on the spot (no checkpoint walk) and blink for 2 s, untouchable. Deaths are quick, funny and never a long wait.
2. **Weapon letters with limited ammo.** Crates and hostages drop a capsule with a letter. Ours: **R** Rail (a piercing beam), **B** Bouncer (balls that bounce 3 times), **T** Twin (two streams, up-forward and down-forward), **G** Gale (a short wind cone that pushes enemies back). The HUD shows the ammo; at 0 you are back to the pistol, which has infinite ammo (the ∞ sign).
3. **Grenades in an arc.** A separate button throws a grenade in a fixed, readable arc. It's the answer to enemies behind sandbags and on higher ledges. The count is shown by "NADE" in the HUD.
4. **The knife up close.** Press fire with an enemy within reach and the hero swings a knife instead of shooting: a fast, safe kill that rewards being brave.
5. **Vehicles you can ride, with their own health.** Jump into the parked walker: a cannon, more health and a big body. It has its own HP bar ("RIDE" in the HUD). When it is about to break it blinks, you jump out (eject), and it explodes and hits the enemies around it. You walk on, still alive.
6. **Hostages who give you things.** Tied-up captives wait along the stage. Shoot the rope or walk up to them: they cheer, wave and drop a weapon letter, grenades or a bonus. A count at the stage end pays points for each one saved.
7. **Bosses that break in parts.** A boss is a machine made of parts, each with its own health: the cannon, the legs, the core. Break the cannon and its attack is gone; break the legs and it drops lower. Players can see their progress without a single health bar.
8. **2-player drop-in co-op.** Player 2 presses a button at any time and falls in from the top with 3 lives. The camera follows both; nobody is pushed off the screen. "COINS" counts the continues the two players share.

### The numbers (starting targets)
- **Movement:** run 4.5-5 T/s (slower than a platformer hero: you shoot while you move), full speed in 0.05 s; jump 2.5-3 T, apex 0.35 s, fall gravity 1.6x; no double jump; crouch (shoots lower, hitbox 60% height). Aim: forward and up on the ground, down too in the air (diagonals as an option).
- **Hitboxes:** the player's hurtbox is 40-50% of the sprite (02 section 4), centered on the chest; enemies' hurtboxes are the full body.
- **Bullets:** yours 12-15 T/s, pistol 6-8 shots/s on tap; enemy bullets 3-5 T/s, round, bright, with a dark outline; at most 6-10 enemy bullets on screen. An enemy shows its muzzle flash 0.3 s before it shoots.
- **Weapon letters:** R Rail 30-40 shots, pierces everything in a line, 3 shots/s; B Bouncer 60 shots, 6 shots/s; T Twin 150 shots, 10 shots/s; G Gale 80 shots, range 3 T, pushes enemies back 2 T. A new letter refills the same weapon. Losing a life drops you back to the pistol.
- **Grenades:** 10 at the start, at most 2 in the air per player; thrown at 6 T/s forward and 7 T/s up, so on flat ground they land 4-5 T ahead; they burst on contact, blast radius 1.5 T, 5x pistol damage.
- **Knife:** works when an enemy is within 1.2 T; 3 frames startup, 4 active; kills a basic grunt in one hit, 3x pistol damage on bosses.
- **Lives and respawn:** 3 lives per coin; blink 2.0 s at 8 blinks/s; continue countdown 9 s; a section timer of 60 s that only matters if it reaches 0 (you lose a life; turned off on easy). Extra life at 50,000 and 150,000 points.
- **Vehicle:** walker 100 HP; an enemy bullet does 5, a shell 20; cannon 1 shot per 0.6 s at 8 T/s; eject = jump + grenade; at 25% HP it blinks for a 2 s warning; its wreck explodes with a 2 T radius; the rider gets 1 s of i-frames after ejecting. No vehicle in boss rooms (or the boss gets easy).
- **Enemies:** basic grunts 1 hp (one pistol shot), shield grunts 6, turrets 30, light tanks 60-80; at most 8-12 enemies on screen. Every grunt has a 0.4-0.6 s reaction (notice, panic, leap) before it acts: it is the joke and the player's warning at the same time.
- **Hostages and score:** 2-4 hostages per stage; drops: a weapon letter 40%, +5 grenades 25%, a bonus item 35%. Score: grunt 100, grunt hit by a grenade 500, hostage 1,000, a boss part 2,000, a stage clear 10,000.
- **Bosses:** 3-4 parts (for example cannon 60 hp, legs 80, core 150; the core can only be hit when one other part is broken); telegraph 0.5-0.8 s; a fight of 60-120 s; 3 phases as parts break (02 section 4).
- **Stages:** 5-7 minutes each, 3-4 sections and a boss; a full game 5-6 stages (30-45 minutes, short and replayable, like an arcade game).

### Art recipe
- **Size:** 384x216 (5x) like the picture, chunky and readable; or 480x270 (4x) for more room. Tiles 16 px. Heroes 38-44 px tall with big heads and hands (about 2.5-3 heads tall), grunts 30-36 px, the walker about 48x48, bosses 120-200 px.
- **Palette:** 64-96 colours in total, ramps of 4-6 that shift toward blue-green in the shadows and yellow in the light. Jungle stage: mist greens (`#dfe9cf #9dbb9c`), sandy stone (`#64553c #a8935f #e6d8a4`), leaves (`#28503a #558a44`). Heroes in saturated colours the background never uses (`#3a68c4 #e04a2a #ffb428`); every enemy in one purple family (`#3e2660 #5e3a8a #8660b0`); fire and flashes (`#e0561a #ff9a24 #ffd84a #fff8d0`).
- **Outline:** 1 px dark outline (`#1b1220`) on everything you play with: heroes, enemies, vehicles, pickups, bullets. None on far layers.
- **Depth:** far layers lighter, cooler and lower in contrast (mist); the play floor warmer and darker; dark leaves in the front corners. Busy art is fine, as long as the play line stays readable.
- **Animation:** draw the body in two halves: the upper body (3 aim angles: forward, up, down) on top of the legs (idle, run, jump, crouch). That gives every aim on every move with far fewer frames. Run 8-10, idle 4-6 (breathing), shoot 2-3 (flash on frame 1), grenade throw 4, knife 4-5, death 8-12 (comic: a spin and a flop), at 12-15 fps. Enemy reactions: panic 4, leap 3, blown away 6 (a tumbling spin). Effects at 20-24 fps: muzzle flash 2-3, explosion 10-14, smoke puffs 6-8, shell casings a 4-frame spin.
- **Effects:** chunky smoke, fire and dust are drawn sprite animations, not smooth particles (particles look too soft next to pixel art). Bullets are 6x1 px bright streaks. Hit flash: white for 2 frames. Screen shake 2-3 px (base pixels) only for big blasts. Enemies never bleed: they yelp, spin and fly off the screen.
- **Light in Godot:** paint most light into the art (that is the arcade look). Add a `PointLight2D` (Add blend) on the muzzle for 2 frames and a big orange one on explosions that fades in 0.3 s. `Parallax2D` layers: mist sky (0.05), far towers (0.15), trees (0.4), ruin wall (0.7), the play layer (1.0), front leaves (1.3).
- **Shaders:** hit flash, and a **palette swap**: the same grunt frames in new colours for officers and elite grunts (cheap content).

### Sound recipe
- Music: loud, brassy, funky band rock of our own: snare rolls, slap bass, brass stabs, one 1.5-2.5 minute loop per stage, a boss track, short jingles (stage clear 4 s, hostage saved 1 s).
- Effects: short, chunky and bass-heavy: pistol pop, a rattling heavy gun, a rail zap, a grenade "thunk" plus a boom with falling debris, shell casings tinkling on stone, the walker's hiss-clunk steps. Grunts yelp in invented gibberish (record your own). A voice calls each weapon letter as you pick it up ("RAIL!"), recorded by you.
- Mix: at most 3 explosions playing at once; the music ducks 2-3 dB during heavy fire; your own gun is louder than enemy guns so you always hear yourself.

### Small first version
1 jungle stage of 6-8 minutes in 3 sections, 1 boss with 3 parts, 2 heroes (2-player drop-in on one keyboard or two pads), the pistol + 3 weapon letters, grenades and the knife, 1 vehicle (the walker), 4 enemy types, 3 hostages, score, lives, coins and the section timer.

### Build order (steps in 07)
- **0:** the brief, stage 1 drawn as a strip on paper (sections, hostages and what each drops, where the walker is parked, the boss and its parts), the weapon table.
- **1:** the skeleton at 384x216 with pixel settings; autoloads `Game` (score, lives, coins, which players have joined) and a bullet `Pool`.
- **2:** run, jump, crouch, aim up and down; one-hit death and the respawn blink (headless test: a hit during the blink does nothing; the blink lasts 2 s).
- **3:** the weapons, split in parts: 3a the pistol with pooled bullets and the weapon letters with ammo (test: at 0 ammo you are back on the pistol); 3b the grenade arc and the knife (tests: a grenade lands 4-5 T ahead on flat ground; the knife only swings within 1.2 T).
- **4:** one grunt (notice, panic, shoot with a 0.3 s flash) and one turret; points as a Resource table.
- **5:** 5a section 1 in graybox with camera locks and one hostage that drops a capsule; 5b 2-player drop-in (a second input device, a camera that follows both and never pushes a player off; test: player 2 joins mid-section with 3 lives). **6:** playtest: does dying feel fair and fast?
- **7:** style lock: palette, the hero sheet, the jungle `Parallax2D`. **8:** animation with the upper/lower body split. **9:** sound.
- **10:** menus, the coin and continue screen, the HUD (score, lives, GUN with ammo or ∞, NADE, the big timer, P2). **11:** saves (high scores and settings; arcade runs restart from the stage).
- **12:** content batches: the walker alone (HP, eject, explosion; test: ejecting gives 1 s of i-frames), each enemy type, the boss alone (parts as child nodes with their own HP; test: breaking the cannon removes its attack), then stages 2+. **13-16** as usual (step 14: the bullet pool on phones; phone controls: a stick, 3 buttons and an auto-fire option).

### Common mistakes
- Enemy bullets lost in busy art: one bright colour, a dark outline, slower than yours.
- One-hit deaths from shots you never saw: enemies only shoot while on screen, always after a 0.3 s flash.
- No blink after respawn: players die twice in a row and quit.
- A vehicle so strong that the stage plays itself: its HP drains, and it stays out of boss rooms.
- Weapon letters with endless ammo: the pistol becomes useless and pickups stop mattering.
- A co-op camera that drags player 2 off the screen, or scrolls while one player is stuck at the left edge.
- So much smoke, shake and flashing that nobody can see the bullets.
- A look too close to the classics: the same HUD words, the same weapon letters with the same meaning, the same tank shape. Make the words, the letters and the vehicles your own.

### Ready prompt (step 0)
```
Build it: step 0 for a new game, {GAME}, in {REPO}.
Start from recipe 05 (Arcade commando run-and-gun) in 18-GAME-RECIPES. My changes: {e.g. "a frozen harbour instead of a jungle", "the heroes are two retired postal pilots"}.
1. Turn it into a full brief with 01-GAME-BRIEF-TEMPLATE: genre 4 in 02 with 2-player drop-in co-op, art style {2 / 5} from 03. Scope = the recipe's small first version (1 stage of 6-8 minutes, 1 boss with 3 parts, 1 vehicle, 3 weapon letters, 4 enemy types, 3 hostages). Verbs at the start: run and jump, shoot (aim up and down), grenade, knife.
2. Write our own names for the two heroes, the enemy army, the vehicle, the weapon letters and the HUD words. Search test every name (10). Nothing from the vibe-only games: no HUD words, weapon letters or vehicle shapes from them.
3. Draw stage 1 as a strip in GAME-BRIEF.md: the sections, where each hostage waits and what it drops, where the vehicle is parked, the boss and its parts.
4. In BUILD-LOG.md, write the recipe's starting numbers (movement, bullets, ammo, grenade arc, vehicle HP, respawn blink) and the riskiest part (2-player drop-in with one camera) with how step 5b tests it.
5. Then do the rest of step 0 from 07 (GAME-BRIEF.md, WORLD.md, BUILD-LOG.md). No code in this step.
```
