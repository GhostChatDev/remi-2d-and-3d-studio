class_name ArnSim
extends FightSim
## The rules of a match over a line. How long an entrance or a fall lasts depends only on the state itself here, so two machines
## that go back and play steps again always come to the same place.


func step(a: int, b: int) -> void:
	rules.intro_steps = ArnFight.FIRST_INTRO if round == 1 else ArnFight.NEXT_INTRO
	rules.ko_steps = ArnFight.LAST_KO if wins[0] >= rules.rounds_to_win or wins[1] >= rules.rounds_to_win else ArnFight.NEXT_KO
	super.step(a, b)
