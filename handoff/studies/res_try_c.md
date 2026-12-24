{
 "job": "Owner's words: \"i want a small 3d fighter with two fighters who look different, one stage and a computer opponent. feel like tekken. then put it on a web page i can open\". Done as an average agent who starts at AGENTS.md. The game is \"Kiln Yard\", in /tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_c/my-fight. The web page is in build/web there.",
 "did": "Files opened, in order:\n1. AGENTS.md (5.9k characters), skill fighting-game (4.1k), skill start-a-game (4.0k), `studio.gd -- list`.\n2. Handbook 42 A1, 33 \u00a71-4, 32 \u00a71-3 (8.9k).\n3. Fight, rig and sound blocks of proof/arcade/CONTRACT.md (about 9k).\n4. kit/fight/data/tove.json (11k), rig_looks.gd (11k), function lists of rig and fight, fight_check.gd, and the start of fight_data.gd and fight_move.gd (about 14k).\n5. Skills ship-it, sound-and-music, menus-and-saves, look-and-light, play-and-look (20k), then three-d and the shelf list (10k).\n6. 25 \u00a71-3 and 27 \u00a71-2. The answer was cut in my window, so I saw only the end of 27.\n7. The example fighter's code, because the skill's own loop is about 12 lines: arn_camera, arn_actor, arn_fight, arn_room, arn_stage, arn_build, parts of arn_fx, arn_style and the shaders (about 80-90k).\n\nThat is roughly 180-190k characters before my first line of code (an estimate). About 60k of it was handbook, contract and skills. The rest was code.\n\nI did not write GAME-BRIEF.md or STYLE-LOCK.md, although start-a-game and look-and-light ask for them. The three questions to the owner were not possible.",
 "result": "WHAT IS THERE\n- A playable match: title with choice of fighter and 5 rival levels, entrance, rounds to 3 wins, K.O. shot, winner page, \"once more\", pause with a move list.\n- Two fighters as my own data, 22 and 21 moves: Ines, a slim kicker, and Hob, a wide man with an apron and yellow gloves. They differ clearly as shapes.\n- One stage of my own: a tile yard at dusk with burning kilns.\n- A tune of my own, thumb buttons for phones, and a web export of 46 MB. Committed locally.\n\nHOW MUCH IS MINE\nAbout 1,750 of roughly 2,580 lines in game/*.gd are the example fighter's files (camera, sparks, body room, actor, match, mesh builder), renamed and trimmed. Several shaders are copied too. The good look of the blows comes from them, not from the loop in the skill. Data, people, stage, floor, sky, fire, HUD, menus, tune and tests are mine.\n\nCHECKED\n- Own tests pass: people 4 checks, balance 3, play-through 8 (title to a won match and \"once more\").\n- Ten computer matches ended 5:5. None of the 34 one-move players beats level 5.\n- The final export ran in Chromium at 960x540: it starts, the keys work, sound peak 0.476, NO ERRORS.\n- The phone layout ran at 568x262 on the export before the last. After it only the colour of the super's glow changed.\n\nNOT CHECKED OR NOT GOOD\n- The whole `studio check` never finished. I stopped it after 290 s in the kits' own tests. ship-it says it must be green before the game goes out.\n- The proof that no combo takes over half a bar has a hole: the lab skips a counter hit with Ines's slowest kick (see stumbles).\n- At 1280x720 the web test tool crashed on its screenshot, on a loaded machine without a graphics card. Speed in a browser with a graphics card is unknown.\n- The page is not online. It is a folder that needs a web address, so the owner cannot open it yet.\n- No person has fought, felt or heard it.\n\nLOOKS, HONESTLY\n- Combo, fight and title pictures look like a real small fighter, and I would want one more try.\n- Weak: heavy last blows burn white over the chest.\n- Weak: the fire shell in the super shot lies in patches across the face.\n- Weak: the glow of a kindled fighter shows the edge of its card.\n- Weak: the floor pattern is busy, and the far town is plain boxes with huge windows.\n- Weak: Ines's front kick into a guard looks soft.",
 "minutes": 46,
 "stumbles": [
  {
   "severity": "must",
   "where": "AGENTS.md, first paragraph, and starters/ (`studio.gd -- list`)",
   "what": "'New project: one command' knows only side-action. A 3D fighter gets an empty project and has to build match flow, camera, sparks, HUD, menus, sound, AGENTS.md and tools alone. My game folder has no AGENTS.md and no tools of its own, so the skills' line 'written for a shell in the folder of the game' (ship-it, menus, look) fails there. I had to use --project from the studio each time.",
   "better": "A starter `fight-3d`: neutral stage, two plain people as data, the camera, sparks, body room, HUD, title, pause, result, touch and web export, green from the first minute. The job then is people, moves and stage."
  },
  {
   "severity": "must",
   "where": "skill fighting-game step 5 and step 9 ('How ours do it: arn_camera.gd ...')",
   "what": "The loop in step 5 poses two bodies and nothing more: no camera code, no hit freeze look, sparks, contact, throws, K.O. shot, HUD or rounds. What makes the blows look good is in about 1,700 lines of games/arena. AGENTS.md says 'the people and places of our example games stay here' but nobody says whether the CODE may be taken. I guessed yes and copied arn_camera, arn_fx, arn_room, arn_actor, arn_fight, arn_build and 8 shaders with a new prefix. An agent who reads it strictly ends with two dolls and no impact.",
   "better": "Move camera, sparks, body room, actor and match into a kit (for example kit/duel3) with a stage interface, listed in table A. Until then one plain line with a copy command: 'the code may be taken, the people and places not', and the list of files with what each needs."
  },
  {
   "severity": "must",
   "where": "tools/godot/gd/bridge_clock.gd line 37, `game step`, skill play-and-look",
   "what": "CPUParticles3D in the stage made `game step` draw every step: 50 steps took 41 s, although start says it 'draws only when somebody looks'. At step 154 the tool said 'The game hung ... An endless loop?', which sent me looking for a loop that was not there. Without the particles 136 steps took 0.8 s. The line counts any connection to frame_pre_draw as 'wanted'; I take it that CPUParticles makes this connection itself (measured by removing it, not read in the engine).",
   "better": "Treat CPUParticles2D/3D like the GPU ones: draw only in the last steps. When a step is slow because of drawing, say so and name the node, not 'endless loop'. A trap line in play-and-look until then."
  },
  {
   "severity": "must",
   "where": "kit/fight/fight_lab.gd, `_slowest()` and search({counter: true}), skill fighting-game step 4",
   "what": "The counter search puts the victim into its slowest unarmoured move from step 1. An attack that starts later than that move is hit first and silently drops out of the search. Measured: Hob's hammer (startup 21) against Ines, counter at the wall: 0 hits while her slowest move had 20, but 4 hits when it had 23. My test was green at first and turned red (90 of 165 health, over half) only after I changed a move of the OTHER fighter. Now Ines's heel (23) against Hob is probably still skipped.",
   "better": "Hold the victim in a stance that counts as a counter hit but never strikes, or move its clock back so that it can not hit first. Print every start move that found no hit, and fail the test when a move that can crumple or launch on counter is missing."
  },
  {
   "severity": "must",
   "where": "proof/web-play.cjs, skill ship-it step 6",
   "what": "At its fixed 1280x720 the screenshot ran into a 30 s timeout on this loaded machine without a graphics card, and the tool died with a raw Node stack trace: no picture, no verdict. With size:480x270 it worked. ship-it does not name `size:`, I found it in the comment of the file.",
   "better": "Catch the timeout, say 'too slow to draw here, try size:640x360', or shrink by itself. Name size: in ship-it, with a word on 3D games."
  },
  {
   "severity": "should",
   "where": "skill fighting-game step 3, '11 to 15 moves are enough'",
   "what": "problems() wants at least 14 kinds for a 3D fighter (fast normal, string, splat, launch, low, armour, homing, throw, air, get-up, lantern, snuff, super, normal). The skill names only lantern and snuff. With a few strings I needed 22 and 21 moves. I learned the list only by reading fight_check.gd.",
   "better": "Print the list of wanted kinds in the skill, say '18 to 22 for 3D', and offer an empty form file with one neutral line for each kind instead of 'take the form of tove.json' (11k characters of another person)."
  },
  {
   "severity": "should",
   "where": "skill fighting-game steps 3-5, looks and light of the stage",
   "what": "No word on a stage: how big, which side is hidden from the camera, where the light comes from, how dark. 33 has no stage section either. My first walls were burning red and the winner stood as a black shape against the sky. The cure (a weak fill light at the camera without specular, a second light from the other side) is in 27 \u00a71 as point 6 of 7, for another kind of game. The copied stage shader squares the colours, so a mild brick colour comes out strongly red.",
   "better": "A short step 'the stage': 10 x 10 m, four sides, hide the one before the camera, one key light, a fill light at the eye, wall colours grayer than you think, no fire behind the heads. With one picture of right and one of wrong."
  },
  {
   "severity": "should",
   "where": "arn_camera.gd winner shot, arn_fight.gd K.O. light (as copied)",
   "what": "The winner shot keeps moving closer and turning as long as the page is open, and cuts off the head of a man of 1.95 m. Any game with a result page meets this. The white light of the last blow (2.6) burns the bodies white, and with 1.0 the chest is still too bright.",
   "better": "Stop the move after about 110 steps, take distance and height from the body, tie the light to a test like the one for sparks (share of burnt pixels)."
  },
  {
   "severity": "should",
   "where": "skill fighting-game step 6 and the words of the HUD",
   "what": "The big words K.O. in the middle covered the loser's head at the best moment of the game. No skill says where words may stand in a fighter. 33 \u00a74 only says that sparks must not hide the blow.",
   "better": "One line: words stand over the legs, at 80 % of the height; faces and hands stay free. The bars go away on the winner page."
  },
  {
   "severity": "should",
   "where": "`studio check words=`",
   "what": "I wrote words=tests/ to run my three tests. It fits every path, so all kit tests ran, among them the slow ones of minutes. After 290 s nothing was finished. ship-it asks for a green check without a word on how long a fighter needs.",
   "better": "A word like `mine` for the tests of the game only, slow kit tests left out when the kit is unchanged, and the expected time at the start."
  },
  {
   "severity": "should",
   "where": "skills sound-and-music and menus-and-saves",
   "what": "Both speak of files that only the side-action start has: game/tune.txt with 'layer, phrase, sting won, shot finale', game/main.gd, game/hud.gd, SndLayers.listen(hero). A fighter has none of them. I guessed the simple song form from kit/sound/songs/fight_1.txt and wrote my own bake script.",
   "better": "In each a short branch 'a fight or an empty project': simple song, bake command, SndBox.add and SndBox.music; what the HUD of a duel needs."
  },
  {
   "severity": "should",
   "where": "skill ship-it, trap on touch, and kit/touch",
   "what": "The touch kit works well, but the example is a hero who jumps. On a fighter's title the cross lay over the menu words and 'ENTER to fight' meant nothing for thumbs. I needed a second layout and my own words.",
   "better": "Give the layout for a fighter (4 limbs, comeback, super) and a menu layout without a cross; remind that hints must change when TchPad.on()."
  },
  {
   "severity": "should",
   "where": "skill ship-it, last steps, for 'a web page i can open'",
   "what": "The skill ends with a folder and 'needs a web address'. The owner asked for a page to open. With no list of the steps at hand he can not open it, and I could only report the folder.",
   "better": "The shortest way for a person who is not a programmer, with ticks: where to drop the zip, which box to tick, what the link looks like. And what an agent may offer itself."
  },
  {
   "severity": "should",
   "where": "Reading in general, 3D fighter",
   "what": "AGENTS.md promises little reading, and skills plus chapters stay small (about 45k characters). But the skill forces you into code: tove.json, rig_looks.gd, fight_check.gd, then the arena scripts, together well over 100k characters before the first line.",
   "better": "With the starter or the kit above most of it falls away. Until then a one-page list of what each arn_ file does, what it needs and its size."
  }
 ],
 "pictures": [
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_c/my-fight/shots/combo.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_c/my-fight/shots/title.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_c/my-fight/shots/result.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_c/my-fight/shots/super.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_c/my-fight/shots/super_hit.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_c/my-fight/shots/ko.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_c/my-fight/shots/blow.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_c/my-fight/shots/launch.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_c/my-fight/shots/pause.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_c/my-fight/shots/web/kick.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_c/my-fight/shots/phone/fight.png",
  "/tmp/claude-0/s/718680101925/scratchpad/bp/skills/try_c/my-fight/shots/phone/start.png"
 ]
}