# ===========================================================
#  SHIP_SHAPES.GD  -  What the origami ships look like.
# ===========================================================
#  Each ship is made of folded-paper "facets" (triangles).
#  points: the corners. The ship points to the RIGHT (+x).
#  shade:  + makes that fold lighter, - makes it darker.
#  Change the numbers to fold your own ship!
# ===========================================================

# Blue Squadron: the Paper Dart (a paper airplane seen from above)
const BLUE_SHIP = [
	{"points": [Vector2(38, 0), Vector2(-30, -34), Vector2(-20, -14)], "shade": 0.35},
	{"points": [Vector2(38, 0), Vector2(-20, -14), Vector2(-26, 0)], "shade": 0.1},
	{"points": [Vector2(38, 0), Vector2(-26, 0), Vector2(-20, 14)], "shade": -0.2},
	{"points": [Vector2(38, 0), Vector2(-20, 14), Vector2(-30, 34)], "shade": -0.05},
]

# Red Squadron: the Fold Hawk (a folded paper bird)
const RED_SHIP = [
	# wings
	{"points": [Vector2(8, -6), Vector2(-14, -38), Vector2(-8, -4)], "shade": 0.3},
	{"points": [Vector2(-8, -4), Vector2(-14, -38), Vector2(-24, -18)], "shade": 0.05},
	{"points": [Vector2(8, 6), Vector2(-8, 4), Vector2(-14, 38)], "shade": -0.25},
	{"points": [Vector2(-8, 4), Vector2(-24, 18), Vector2(-14, 38)], "shade": -0.1},
	# tail
	{"points": [Vector2(-20, 0), Vector2(-36, -12), Vector2(-31, 0)], "shade": 0.15},
	{"points": [Vector2(-20, 0), Vector2(-31, 0), Vector2(-36, 12)], "shade": -0.2},
	# body
	{"points": [Vector2(34, 0), Vector2(4, -9), Vector2(-24, 0)], "shade": 0.25},
	{"points": [Vector2(34, 0), Vector2(-24, 0), Vector2(4, 9)], "shade": -0.15},
]
