extends BlaHall
## Mirelle and Vesper in their halls: each pattern warns before anything hurts.


func run() -> void:
	for id: String in ["garden", "dusk"]:
		await patterns(id)
