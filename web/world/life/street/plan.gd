extends RefCounted
## Where the cars, people and lights of our street corner (../look) go. A game of its own writes such a file for its own streets; the tools know nothing of it.
## Metres. Lantern Av runs along z, Harbor St along x, they meet round (0, 0, -3).


## Three moments, one after the other: the cars of Lantern Av, the cars of Harbor St, all people.
static func lights(s: Node3D) -> void:
	s.add_phase(["main"], 15.0)
	s.add_phase(["cross"], 12.0)
	s.add_walk_phase(["walk"], 23.0, 16.0)


## The lenses of the posts that stand in made/street.json.
static func lamps(s: Node3D, facts: Dictionary) -> void:
	for h: Array in facts.get("signal_heads", []):
		var main := absf(cos(h[3])) > 0.7
		s.add_lamp("main" if main else "cross", Vector3(h[0], h[1], h[2]), h[3])
	for h: Array in facts.get("walk_heads", []):
		s.add_walk_lamp("walk", Vector3(h[0], h[1], h[2]), h[3])


static func lanes(t: Node3D) -> void:
	var in_south: int = t.add_lane([Vector3(30, 0, 61.6), Vector3(2.6, 0, 61.6), Vector3(2.6, 0, 4.4)], "main")
	var out_north: int = t.add_lane([Vector3(2.6, 0, -10.2), Vector3(2.6, 0, -66.7), Vector3(38, 0, -66.7)])
	var in_north: int = t.add_lane([Vector3(-36, 0, -66.7), Vector3(-2.8, 0, -66.7), Vector3(-2.8, 0, -10.8)], "main")
	var out_south: int = t.add_lane([Vector3(-2.8, 0, 4.2), Vector3(-2.8, 0, 61.6), Vector3(-32, 0, 61.6)])
	var in_west: int = t.add_lane([Vector3(-93.8, 0, 44), Vector3(-93.8, 0, -0.9), Vector3(-12.4, 0, -0.9)], "cross")
	var out_east: int = t.add_lane([Vector3(10.8, 0, -0.9), Vector3(91.6, 0, -0.9), Vector3(91.6, 0, 44)])
	var in_east: int = t.add_lane([Vector3(91.6, 0, -50), Vector3(91.6, 0, -5.0), Vector3(11.9, 0, -5.0)], "cross")
	var out_west: int = t.add_lane([Vector3(-11.2, 0, -5.0), Vector3(-93.8, 0, -5.0), Vector3(-93.8, 0, -50)])
	for way: Array in [[in_south, out_north, out_east, out_west], [in_north, out_south, out_west, out_east], [in_west, out_east, out_south, out_north], [in_east, out_west, out_north, out_south]]:
		t.join(way[0], way[1], 6.0)        # straight on
		t.join(way[0], way[2], 2.6)        # to the right
		t.join(way[0], way[3], 1.6)        # to the left, across those who come


## The pavements and the four crossings. facts: made/street.json, for posts, trees and boxes.
static func ways(w: Node3D, facts: Dictionary) -> void:
	for q: Array in facts.get("posts", []):
		w.add_post(Vector3(q[0], 0, q[1]), q[2])
	const Y: float = 0.15
	# pavements: from the corner outwards
	w.add_way([Vector3(8.2, Y, -12.0), Vector3(8.4, Y, -58)], 2.3)
	w.add_way([Vector3(8.2, Y, -12.0), Vector3(12.4, Y, -10.75), Vector3(15.0, Y, -10.6), Vector3(17.6, Y, -9.5), Vector3(20.0, Y, -9.45), Vector3(22.0, Y, -10.8), Vector3(52, Y, -10.8)], 1.5)
	w.add_way([Vector3(-8.7, Y, -11.4), Vector3(-8.7, Y, -58)], 2.4)
	w.add_way([Vector3(-8.7, Y, -11.4), Vector3(-10.9, Y, -10.75), Vector3(-52, Y, -10.9)], 1.7)
	w.add_way([Vector3(8.3, Y, 5.4), Vector3(8.6, Y, 7.5), Vector3(8.6, Y, 56)], 1.9)
	w.add_way([Vector3(8.3, Y, 5.4), Vector3(52, Y, 5.2)], 1.6)
	w.add_way([Vector3(-8.8, Y, 5.4), Vector3(-9.0, Y, 7.5), Vector3(-9.0, Y, 56)], 1.9)
	w.add_way([Vector3(-8.8, Y, 5.4), Vector3(-52, Y, 5.2)], 1.6)
	# over the road: kerb, road, kerb
	w.add_crossing([Vector3(6.75, Y, -11.6), Vector3(6.2, 0, -10.0), Vector3(4.6, 0, -7.7), Vector3(-4.9, 0, -7.7), Vector3(-6.6, 0, -10.0), Vector3(-7.45, Y, -11.0)], 1.9, "walk")
	w.add_crossing([Vector3(6.95, Y, 5.0), Vector3(6.2, 0, 4.0), Vector3(4.6, 0, 1.7), Vector3(-4.9, 0, 1.7), Vector3(-6.6, 0, 4.0), Vector3(-7.45, Y, 5.0)], 1.9, "walk")
	w.add_crossing([Vector3(8.7, Y, -11.0), Vector3(7.98, Y, -10.1), Vector3(8.3, 0, -8.8), Vector3(8.6, 0, -7.6), Vector3(8.6, 0, 2.8), Vector3(8.6, Y, 4.0)], 1.7, "walk")
	w.add_crossing([Vector3(-9.1, Y, -11.0), Vector3(-8.95, Y, -10.0), Vector3(-9.1, 0, -8.8), Vector3(-9.1, 0, 2.8), Vector3(-9.1, Y, 4.0)], 1.7, "walk")


## Some who stand and talk, or wait for nothing.
static func standing(w: Node3D) -> void:
	w.stand(Vector3(12.95, 0.15, -11.35), PI / 2 + 0.15, "talk")
	w.stand(Vector3(12.15, 0.15, -11.25), -PI / 2 + 0.1, "listen")
	w.stand(Vector3(-9.55, 0.15, -12.0), 2.6, "idle")
	w.stand(Vector3(9.25, 0.15, 15.2), PI / 2 + 0.4, "listen")
	w.stand(Vector3(8.8, 0.15, 15.9), -0.5, "talk")
	w.stand(Vector3(-14.2, 0.15, 5.7), -0.3, "talk")
	w.stand(Vector3(-14.4, 0.15, 4.9), PI - 0.2, "listen")
