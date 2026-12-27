extends RefCounted
const A := ActInput.ATTACK
const D := ActInput.DASH
const GU := ActInput.SPECIAL
const R := ActInput.RIGHT
const L := ActInput.LEFT
const DN := ActInput.DOWN
const UP := ActInput.UP
const SCENES := {
	"chain": {"gap": 1700, "steps": 170, "keys": [[10, 0, A], [16, 0, A], [22, 0, A], [28, 0, A], [34, 0, A], [40, 0, A], [46, 0, A], [52, 0, A], [58, 0, A], [64, 0, A], [70, 0, A], [76, 0, A]]},
	"repel": {"gap": 1500, "steps": 330, "keys": [], "auto": [[1, "cuts", 4, 92], [0, "repel", 0, 120], [0, "cuts", 104, 190], [1, "repel", 104, 170], [1, "cuts", 172, 230], [0, "repel", 191, 230], [0, "cuts", 232, 300]]},
	"sway": {"gap": 1500, "steps": 300, "keys": [[130, 1, DN | A, 3], [156, 0, A], [166, 0, A]], "auto": [[1, "red", 2, 8], [0, "aside", 0, 60], [0, "cuts", 56, 84], [0, "over", 125, 160], [1, "cuts", 220, 228], [0, "under", 220, 250], [0, "cuts", 240, 270]]},
	"finish": {"gap": 1500, "steps": 250, "keys": [], "auto": [[1, "cuts", 4, 60], [0, "repel", 0, 72], [0, "end", 0, 250]], "set": {"posture": [0, 930]}},
	"finish2": {"gap": 1500, "steps": 250, "keys": [], "auto": [[1, "cuts", 4, 60], [0, "repel", 0, 72], [0, "end2", 0, 250]], "set": {"posture": [0, 930]}},
	"finish3": {"gap": 1500, "steps": 330, "keys": [], "auto": [[1, "cuts", 4, 60], [0, "repel", 0, 72], [0, "end2", 0, 250]], "set": {"posture": [0, 930], "wins": [1, 0]}},
}
