# Hand-over of package 7, "sound" (branch bp/band)

Nobody has heard any of this yet. Everything was counted and measured. Until the owner has listened, say so wherever it is described.

## To hear (for the owner)
`/tmp/claude-0/s/718680101925/scratchpad/bp/band/hear/`: `the-stone-remembers.mp3`, `loose-rivets.mp3` (each once round, then its last blow), `sound-board.mp3` (one minute: speech, announcer, a fight with shouts, beasts, weapons, six blasts, rooms).

## Block for proof/arcade/CONTRACT.md (section "Sound", after SndBand)
```
SndShout    SndShout.listen(hero, "mara"): efforts, cries and last cries by the weight of a blow, never the same twice in a row. People mara ines tobin bruno, beasts ogre troll giant (shelf item "voices"; without it a throat by maths)
SndTalk     SndTalk.say("Who rings at night?", {"voice": "old_man"}): speech by syllables, made by code; letters(line, seconds) writes the text in time; hush()
SndCry      SndCry.play("mossback", place, "hurt"): the cry of a beast from its name; of(name, mood, fields) gives the stream. Moods call, hurt, die, rage
SndAir      SndAir.room("cathedral"): a bed of quiet sounds, single sounds now and then, and the hall of all effects. stone_hall cathedral cave forest street rain wood_room; "" = none
SndBox      also play("call_round_1") the announcer (shelf item "announcer"); play("blast_fuel", at) any line of SndLayers; a limiter on Master
SndLayers   also "shot" {"kind": "", rifle, scatter, cannon, bow, beam, charged}, "charge", "casing", "blast" {"kind": ground air fuel metal water small}
SndSong     a voice may name a real instrument: sample=res://art/shelf/band/violins; hall 0.3 2.4; wide 1.6; channels of its own; v4~12 swells. Only the finished tune goes into a game
```
Tools only, never called by a game: SndReal (plays recordings), SndMouth (a throat by maths), SndHall, SndDesk (stereo desk), tools/snd_tape.gd, tools/hear_all.gd, tools/sound/cut.py.

## Chapter 05, sections 5 to 8, and chapter 40, sections 5, 6, 8, 9: text to take over
**Real instruments.** `godot --headless -s ../../tools/studio.gd -- add band` puts 17 instruments (4.8 MB) into the project for whoever writes tunes. A voice line names one, the rest of the tune stays as it was:
```
hall 0.28 2.2                       # how much of it, seconds until it is silent
wide 1.6                            # more between the two loudspeakers, nothing changes through a single one
channels vln vlc horn drum*         # own channels; the star: letters of drums
voice strings sample=res://art/shelf/band/violins attack=0.05 release=0.4 pan=-0.3
voice kit     sample=res://art/shelf/band/kit beater=1
```
`godot --headless -s kit/sound/tools/make_sounds.gd -- res://game/tune.txt` makes it (about two minutes for 32 bars) and needs ffmpeg once, for packing; the player needs nothing. If a recording is missing, the tune plays with voices by code and names what is missing.
Two examples to copy: `kit/sound/bands/stone_remembers.txt` (orchestra, C minor) and `loose_rivets.txt` (guitars, bass, kit, E minor).
**Rule for loud sounds.** At least 35 % of the strength of a loud sound lies between 200 and 4,000 Hz, or a phone loses it (`tests/test_phone.gd`).
**Listening without ears.** `tools/hear_all.gd -- <tune> board out=/tmp/hear` writes WAV files of what a game would play; `tests/band_bench.gd` paints both tunes into `tests/band.png`.

## Line for AGENTS.md
Sound: `SndAir.room("cave")`, `SndShout.listen(hero, "mara")`, `SndTalk.say(text, {"voice": "old_man"})`, `SndCry.play("mossback", at)`, `SndBox.play("call_fight")`, `SndLayers.play("shot", {"kind": "rifle"}, at)`; tunes with real instruments: a voice line with `sample=` in a tune text, then `make_sounds.gd`.

## Credits (in shelf/items/*.json, licence files beside the sounds)
band: VSCO 2 CE, VCSL, Virtuosity Drums, Meta Open Sound, all CC0. announcer: Kenney Voiceover Pack Fighter, CC0. voices: "Oculus Audio Pack 01" by Oculus VR, LLC, CC BY 4.0: **a game that uses the voices must show the credit line**; `SndShout` without the recordings needs none.
