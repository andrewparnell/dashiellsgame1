# ===========================================================
#  MAIN.GD  -  Runs the game: placing ships, turns, flicking,
#  bouncing, hits, and drawing everything on the paper.
#  Rules are in rules.gd. Ship looks are in ship_shapes.gd.
# ===========================================================
#  HOW TO PLAY
#  1. Each player places 3 ships inside their box.
#  2. On your turn, press on one of your ships, drag the way
#     you want to shoot, and let go. The line goes exactly
#     where you aim. Drag farther for a longer line.
#  3. Lines bounce off the edge of the paper one time.
#  4. Any enemy ship the line crosses explodes.
#     Hit the fortress in the middle, and YOUR ship explodes!
#  5. Whoever has no ships left loses.
# ===========================================================
extends Node2D

const Rules = preload("res://scripts/rules.gd")
const Shapes = preload("res://scripts/ship_shapes.gd")

const PAPER = Color("fbf8ef")
const GRID = Color("d4e6f3")
const MARGIN = Color("f2a7a7")
const PENCIL = Color("3b3b40")
const KNOCKED_OUT = Color("a3a3a3")

# --- What's happening in the game right now ---
var phase = "place"     # "place" = putting ships down, "battle" = flicking
var ships = []          # each ship: {"team": 0 or 1, "pos": Vector2, "alive": true}
var marks = []          # pencil lines already on the paper
var shots_fired = 0
var turn = 0            # 0 = Blue, 1 = Red
var dragging_ship = -1  # which ship is being flicked (-1 = none)
var drag_point = Vector2.ZERO
var shot = {}           # the line being drawn right now
var explosions = []     # paper bits flying out of exploded ships
var sketches = []       # faint space doodles on the paper
var game_over = false
var time = 0.0

var info_label: Label
var restart_button: Button


func _ready():
	_build_ui()
	_new_game()


func _new_game():
	phase = "place"
	ships = []
	marks = []
	shots_fired = 0
	explosions = []
	turn = 0
	shot = {}
	dragging_ship = -1
	game_over = false
	restart_button.visible = false
	_make_sketches()
	_say_place_message()


func _process(delta):
	time += delta
	for e in explosions:
		e["age"] += delta
	explosions = explosions.filter(func(e): return e["age"] < Rules.EXPLOSION_TIME)
	if not shot.is_empty():
		shot["progress"] += delta / Rules.SHOT_TIME
		if shot["progress"] >= 1.0:
			_finish_shot()
	queue_redraw()


func _unhandled_input(event):
	if game_over or not shot.is_empty():
		return
	var mouse = get_global_mouse_position()
	if phase == "place":
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_try_place(mouse)
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging_ship = _ship_at(mouse, turn)
			drag_point = mouse
		elif dragging_ship != -1:
			_flick(dragging_ship, mouse)
			dragging_ship = -1
	elif event is InputEventMouseMotion and dragging_ship != -1:
		drag_point = mouse


# -----------------------------------------------------------
#  PLACING SHIPS
# -----------------------------------------------------------

func _try_place(point):
	if not Rules.PLACE_ZONES[turn].has_point(point):
		_say(Rules.TEAM_NAMES[turn] + ": put your ship inside your box!")
		return
	for s in ships:
		if s["pos"].distance_to(point) < Rules.MIN_SHIP_GAP:
			_say("Too close to another ship. Try a different spot!")
			return
	ships.append({"team": turn, "pos": point, "alive": true})

	if _ships_left(turn) < Rules.SHIPS_PER_TEAM:
		_say_place_message()
	elif turn == 0:
		turn = 1
		_say_place_message()
	else:
		phase = "battle"
		turn = 0
		_say("Battle! " + Rules.TEAM_NAMES[turn] + "'s turn: drag from a ship and let go!")


func _say_place_message():
	var left = Rules.SHIPS_PER_TEAM - _ships_left(turn)
	_say(Rules.TEAM_NAMES[turn] + ": click in your box to place a ship (%d left)" % left)


# -----------------------------------------------------------
#  FLICKING AND BOUNCING
# -----------------------------------------------------------

func _ship_at(point, team):
	for i in ships.size():
		var s = ships[i]
		if s["alive"] and s["team"] == team and s["pos"].distance_to(point) < Rules.PICK_RADIUS:
			return i
	return -1


func _flick(index, release_point):
	var start = ships[index]["pos"]
	var pull = release_point - start
	if pull.length() < 10:
		return   # barely moved: doesn't count, try again
	var length = clamp(pull.length() * Rules.FLICK_POWER, Rules.MIN_SHOT, Rules.MAX_SHOT)
	var path = _shot_path(start, pull.normalized(), length)
	shot = {"points": path["points"], "hit_station": path["hit_station"],
			"team": turn, "shooter": index, "progress": 0.0}


# Follows the line across the paper. It bounces off the edges
# (up to Rules.BOUNCES times) and stops if it hits the fortress.
func _shot_path(start, direction, length):
	var points = [start]
	var pos = start
	var dir = direction
	var left = length
	var bounces = 0
	while left > 0.5:
		var wall = _wall_ahead(pos, dir)
		var step = min(left, wall["distance"])
		var end = pos + dir * step
		var stopped = _stop_at_station(pos, end)
		if stopped != end:
			points.append(stopped)
			return {"points": points, "hit_station": true}
		points.append(end)
		left -= step
		if step < wall["distance"] or bounces >= Rules.BOUNCES:
			break
		var n = wall["normal"]
		dir = dir - 2.0 * dir.dot(n) * n   # bounce like a pool ball
		bounces += 1
		pos = end
	return {"points": points, "hit_station": false}


# How far until the line reaches the edge of the paper, and which edge.
func _wall_ahead(pos, dir):
	var board = Rules.BOARD_SIZE
	var best = INF
	var normal = Vector2.ZERO
	if dir.x > 0.0001 and (board.x - pos.x) / dir.x < best:
		best = (board.x - pos.x) / dir.x
		normal = Vector2(-1, 0)
	if dir.x < -0.0001 and -pos.x / dir.x < best:
		best = -pos.x / dir.x
		normal = Vector2(1, 0)
	if dir.y > 0.0001 and (board.y - pos.y) / dir.y < best:
		best = (board.y - pos.y) / dir.y
		normal = Vector2(0, -1)
	if dir.y < -0.0001 and -pos.y / dir.y < best:
		best = -pos.y / dir.y
		normal = Vector2(0, 1)
	return {"distance": max(best, 0.0), "normal": normal}


# If the line runs into the fortress, it stops there.
func _stop_at_station(a, b):
	var d = b - a
	if d.length() < 0.001:
		return b
	var f = a - Rules.STATION_POS
	var qa = d.dot(d)
	var qb = 2.0 * f.dot(d)
	var qc = f.dot(f) - Rules.STATION_RADIUS * Rules.STATION_RADIUS
	var check = qb * qb - 4.0 * qa * qc
	if check < 0:
		return b
	var t = (-qb - sqrt(check)) / (2.0 * qa)
	if t >= 0.0 and t <= 1.0:
		return a + d * t
	return b


func _finish_shot():
	var points = shot["points"]
	var team = shot["team"]
	var shooter = shot["shooter"]
	var hit_station = shot["hit_station"]
	shot = {}
	marks.append({"points": points, "shot": shots_fired})
	shots_fired += 1

	# Every enemy ship the line crosses explodes.
	var hits = 0
	for i in ships.size():
		var s = ships[i]
		if not s["alive"] or i == shooter:
			continue
		if s["team"] == team and not Rules.FRIENDLY_FIRE:
			continue
		for k in range(points.size() - 1):
			var closest = Geometry2D.get_closest_point_to_segment(s["pos"], points[k], points[k + 1])
			if closest.distance_to(s["pos"]) < Rules.HIT_RADIUS:
				_explode(i)
				hits += 1
				break

	# Hit the fortress? Your own ship explodes!
	if hit_station:
		_explode(shooter)

	var news = "Miss! "
	if hit_station:
		news = "You hit the " + Rules.STATION_NAME + "! Your ship exploded! "
	elif hits == 1:
		news = "HIT! "
	elif hits == 2:
		news = "DOUBLE HIT! "
	elif hits > 2:
		news = "TRIPLE HIT! "

	var blue_left = _ships_left(0)
	var red_left = _ships_left(1)
	if blue_left == 0 or red_left == 0:
		game_over = true
		restart_button.visible = true
		if blue_left == 0 and red_left == 0:
			_say(news + "Everyone exploded. It's a tie!")
		elif red_left == 0:
			_say(news + Rules.TEAM_NAMES[0] + " WINS!")
		else:
			_say(news + Rules.TEAM_NAMES[1] + " WINS!")
		return

	turn = 1 - team
	_say(news + Rules.TEAM_NAMES[turn] + "'s turn.")


func _explode(index):
	ships[index]["alive"] = false
	explosions.append({"pos": ships[index]["pos"], "color": Rules.TEAM_COLORS[ships[index]["team"]], "age": 0.0})


func _ships_left(team):
	var count = 0
	for s in ships:
		if s["alive"] and s["team"] == team:
			count += 1
	return count


# -----------------------------------------------------------
#  DRAWING
# -----------------------------------------------------------

func _draw():
	_draw_paper()
	_draw_sketches()

	if phase == "place":
		_draw_zone(turn)

	# Old pencil lines: the newest is dark, older ones fade.
	for m in marks:
		var age = shots_fired - 1 - m["shot"]
		_draw_pencil_path(m["points"], max(Rules.OLD_LINE_MIN, pow(Rules.LINE_FADE, age)))

	_draw_station()
	for s in ships:
		_draw_ship(s)
	for e in explosions:
		_draw_explosion(e)

	# Glow around the ships you can flick this turn
	if phase == "battle" and shot.is_empty() and not game_over:
		var glow = Rules.TEAM_COLORS[turn]
		glow.a = 0.35 + 0.25 * sin(time * 5.0)
		for s in ships:
			if s["alive"] and s["team"] == turn:
				draw_arc(s["pos"], Rules.PICK_RADIUS, 0, TAU, 40, glow, 3.0, true)

	# The aim line while you drag
	if dragging_ship != -1:
		var start = ships[dragging_ship]["pos"]
		draw_line(start, drag_point, Color(0, 0, 0, 0.3), 2.0, true)
		draw_circle(drag_point, 6, Color(0, 0, 0, 0.3))

	# The line drawing itself right now
	if not shot.is_empty():
		var partial = _part_of_path(shot["points"], min(shot["progress"], 1.0))
		_draw_pencil_path(partial, 1.0)
		draw_circle(partial[partial.size() - 1], 4, PENCIL)


func _draw_paper():
	var board = Rules.BOARD_SIZE
	draw_rect(Rect2(Vector2.ZERO, board), PAPER)
	for y in range(40, int(board.y), 40):
		draw_line(Vector2(0, y), Vector2(board.x, y), GRID, 1.0)
	draw_line(Vector2(70, 0), Vector2(70, board.y), MARGIN, 2.0)


func _draw_zone(team):
	var zone = Rules.PLACE_ZONES[team]
	var fill = Rules.TEAM_COLORS[team]
	fill.a = 0.10 + 0.05 * sin(time * 4.0)
	draw_rect(zone, fill)
	var edge = Rules.TEAM_COLORS[team]
	edge.a = 0.7
	var c = [zone.position, Vector2(zone.end.x, zone.position.y), zone.end, Vector2(zone.position.x, zone.end.y)]
	for i in 4:
		draw_dashed_line(c[i], c[(i + 1) % 4], edge, 2.0, 10.0)


func _draw_pencil_path(points, strength):
	var col = PENCIL
	for k in range(points.size() - 1):
		var a = points[k]
		var b = points[k + 1]
		col.a = 0.85 * strength
		draw_line(a, b, col, 3.0, true)
		col.a = 0.25 * strength
		draw_line(a + Vector2(1, 1), b + Vector2(-1, 1), col, 2.0, true)


# The first part of a path, for drawing the line as it goes.
func _part_of_path(points, fraction):
	var total = 0.0
	for k in range(points.size() - 1):
		total += points[k].distance_to(points[k + 1])
	var want = total * fraction
	var out = [points[0]]
	for k in range(points.size() - 1):
		var seg = points[k].distance_to(points[k + 1])
		if want <= seg:
			out.append(points[k].lerp(points[k + 1], want / max(seg, 0.001)))
			return out
		out.append(points[k + 1])
		want -= seg
	return out


# The Fold Fortress: a folded paper ball with spiky armor and a glowing core.
func _draw_station():
	var c = Rules.STATION_POS
	var r = Rules.STATION_RADIUS
	var base = Rules.STATION_COLOR
	var light = Vector2(-1, -1).normalized()

	draw_circle(c + Vector2(10, 12), r * 0.84, Color(0, 0, 0, 0.18))   # shadow

	# spiky folded armor around the edge
	var spikes = 16
	for i in spikes:
		var a0 = TAU * i / spikes
		var a1 = TAU * (i + 0.5) / spikes
		var a2 = TAU * (i + 1) / spikes
		var base0 = c + Vector2.RIGHT.rotated(a0) * r * 0.80
		var tip = c + Vector2.RIGHT.rotated(a1) * r
		var base1 = c + Vector2.RIGHT.rotated(a2) * r * 0.80
		var mid = c + Vector2.RIGHT.rotated(a1) * r * 0.80
		var facing = Vector2.RIGHT.rotated(a1).dot(light)
		_draw_facet(PackedVector2Array([base0, tip, mid]), _shaded(base, 0.15 + facing * 0.25), base.darkened(0.5))
		_draw_facet(PackedVector2Array([mid, tip, base1]), _shaded(base, -0.15 + facing * 0.25), base.darkened(0.5))

	# the folded ball
	var outer = []
	for i in 16:
		outer.append(c + Vector2.RIGHT.rotated(TAU * i / 16.0) * r * 0.82)
	var middle = []
	for i in 8:
		middle.append(c + Vector2.RIGHT.rotated(TAU * (i * 2 + 1) / 16.0) * r * 0.55)
	var inner = []
	for i in 8:
		inner.append(c + Vector2.RIGHT.rotated(TAU * i / 8.0) * r * 0.28)

	var facets = []
	for i in 8:
		var o0 = outer[i * 2]
		var o1 = outer[i * 2 + 1]
		var o2 = outer[(i * 2 + 2) % 16]
		var m0 = middle[i]
		var m1 = middle[(i + 1) % 8]
		facets.append([o0, o1, m0])
		facets.append([o1, o2, m0])
		facets.append([m0, o2, m1])
		facets.append([inner[i], m0, inner[(i + 1) % 8]])
		facets.append([m0, m1, inner[(i + 1) % 8]])
	for k in facets.size():
		var pts = facets[k]
		var center = (pts[0] + pts[1] + pts[2]) / 3.0
		var shade = (center - c).normalized().dot(light) * 0.35 * ((center - c).length() / r)
		shade += 0.05 if k % 2 == 0 else -0.05
		_draw_facet(PackedVector2Array(pts), _shaded(base, shade), base.darkened(0.45))

	# glowing core
	var glow = Rules.STATION_CORE
	var pulse = 0.5 + 0.5 * sin(time * 2.5)
	for i in 4:
		glow.a = (0.10 + 0.05 * pulse) * (4 - i)
		draw_circle(c, r * (0.30 - i * 0.05), glow)
	var core = []
	for i in 8:
		core.append(c + Vector2.RIGHT.rotated(TAU * i / 8.0 + PI / 8.0) * r * 0.14)
	for i in 8:
		var col = _shaded(Rules.STATION_CORE, 0.25 if i % 2 == 0 else -0.15)
		_draw_facet(PackedVector2Array([c, core[i], core[(i + 1) % 8]]), col, Rules.STATION_CORE.darkened(0.5))


func _draw_ship(s):
	var team = s["team"]
	var shape = Shapes.BLUE_SHIP if team == 0 else Shapes.RED_SHIP
	var facing = 1.0 if team == 0 else -1.0
	var base = Rules.TEAM_COLORS[team] if s["alive"] else KNOCKED_OUT

	var all_points = []
	for facet in shape:
		var pts = PackedVector2Array()
		for p in facet["points"]:
			pts.append(s["pos"] + Vector2(p.x * facing, p.y) * Rules.SHIP_SCALE)
		all_points.append(pts)

	# shadow under the paper ship (flat on the table when knocked out)
	var lift = Vector2(6, 8) if s["alive"] else Vector2(2, 2)
	for pts in all_points:
		var shadow = PackedVector2Array()
		for p in pts:
			shadow.append(p + lift)
		draw_colored_polygon(shadow, Color(0, 0, 0, 0.15))

	for i in shape.size():
		_draw_facet(all_points[i], _shaded(base, shape[i]["shade"]), base.darkened(0.4))

	if not s["alive"]:
		# scribble an X over it
		var p = s["pos"]
		draw_line(p + Vector2(-26, -26), p + Vector2(26, 26), PENCIL, 4.0, true)
		draw_line(p + Vector2(26, -26), p + Vector2(-26, 26), PENCIL, 4.0, true)


# Paper scraps flying out in a circle, spinning and fading away.
func _draw_explosion(e):
	var t = e["age"] / Rules.EXPLOSION_TIME
	var fade = 1.0 - t
	draw_circle(e["pos"], 20 + 60 * t, Color(1.0, 0.85, 0.3, 0.5 * fade))
	for i in 12:
		var angle = TAU * i / 12.0 + i * 0.4
		var dist = (40 + (i % 3) * 25) * t * 1.6
		var center = e["pos"] + Vector2.RIGHT.rotated(angle) * dist
		var spin = angle + t * 8.0
		var piece = PackedVector2Array([
			center + Vector2(10, 0).rotated(spin),
			center + Vector2(-6, -7).rotated(spin),
			center + Vector2(-5, 8).rotated(spin),
		])
		var col = e["color"].lightened(0.3) if i % 2 == 0 else e["color"]
		col.a = fade
		draw_colored_polygon(piece, col)


func _draw_facet(pts, fill, edge):
	draw_colored_polygon(pts, fill)
	var outline = PackedVector2Array(pts)
	outline.append(pts[0])
	draw_polyline(outline, edge, 1.5, true)


func _shaded(color, amount):
	if amount >= 0:
		return color.lightened(amount)
	return color.darkened(-amount)


# -----------------------------------------------------------
#  FAINT SPACE SKETCHES ON THE PAPER
#  New doodles every game! Add your own kinds below.
# -----------------------------------------------------------

func _make_sketches():
	sketches = []
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	var kinds = ["star", "star", "star", "sparkle", "sparkle", "planet", "comet", "spiral", "moon"]
	var tries = 0
	while sketches.size() < 26 and tries < 400:
		tries += 1
		var pos = Vector2(rng.randf_range(90, 1250), rng.randf_range(50, 700))
		if pos.distance_to(Rules.STATION_POS) < Rules.STATION_RADIUS + 20:
			continue
		var crowded = false
		for other in sketches:
			if other["pos"].distance_to(pos) < 90:
				crowded = true
		if crowded:
			continue
		sketches.append({
			"kind": kinds[rng.randi() % kinds.size()],
			"pos": pos,
			"size": rng.randf_range(10, 26),
			"turn": rng.randf_range(0, TAU),
		})


func _draw_sketches():
	var col = Color(PENCIL.r, PENCIL.g, PENCIL.b, 0.16)
	for s in sketches:
		var p = s["pos"]
		var size = s["size"]
		var spin = s["turn"]
		match s["kind"]:
			"star":
				var pts = PackedVector2Array()
				for i in 11:
					var rad = size if i % 2 == 0 else size * 0.42
					pts.append(p + Vector2.UP.rotated(spin * 0.2 + TAU * i / 10.0) * rad)
				draw_polyline(pts, col, 1.5, true)
			"sparkle":
				draw_line(p + Vector2(-size * 0.6, 0), p + Vector2(size * 0.6, 0), col, 1.5, true)
				draw_line(p + Vector2(0, -size * 0.6), p + Vector2(0, size * 0.6), col, 1.5, true)
				draw_circle(p, 2, col)
			"planet":
				draw_arc(p, size, 0, TAU, 32, col, 1.5, true)
				_sketch_ellipse(p, size * 1.9, size * 0.45, spin * 0.3 - 0.3, col)
			"comet":
				draw_arc(p, size * 0.35, 0, TAU, 16, col, 1.5, true)
				var back = Vector2.RIGHT.rotated(spin)
				for k in 3:
					var side = back.orthogonal() * (k - 1) * size * 0.25
					draw_line(p + back * size * 0.4 + side, p + back * size * (2.2 - abs(k - 1) * 0.5) + side, col, 1.5, true)
			"spiral":
				var pts = PackedVector2Array()
				for i in 40:
					var a = spin + i * 0.3
					pts.append(p + Vector2.RIGHT.rotated(a) * (2 + i * size / 40.0))
				draw_polyline(pts, col, 1.5, true)
			"moon":
				draw_arc(p, size, spin + 0.6, spin + TAU - 0.6, 24, col, 1.5, true)
				draw_arc(p + Vector2.RIGHT.rotated(spin) * size * 0.45, size * 0.75, spin + 1.1, spin + TAU - 1.1, 20, col, 1.5, true)


func _sketch_ellipse(center, rx, ry, angle, col):
	var pts = PackedVector2Array()
	for i in 33:
		var t = TAU * i / 32.0
		pts.append(center + Vector2(cos(t) * rx, sin(t) * ry).rotated(angle))
	draw_polyline(pts, col, 1.5, true)


# -----------------------------------------------------------
#  WORDS AND BUTTONS
# -----------------------------------------------------------

func _build_ui():
	info_label = Label.new()
	info_label.position = Vector2(0, 8)
	info_label.size = Vector2(Rules.BOARD_SIZE.x, 44)
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label.add_theme_font_size_override("font_size", 26)
	info_label.add_theme_color_override("font_color", Color("2b2b2b"))
	info_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(info_label)

	var station_label = Label.new()
	station_label.text = Rules.STATION_NAME
	station_label.position = Rules.STATION_POS + Vector2(-100, Rules.STATION_RADIUS * 0.40)
	station_label.size = Vector2(200, 30)
	station_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	station_label.add_theme_font_size_override("font_size", 20)
	station_label.add_theme_color_override("font_color", Color("f2f2f2"))
	station_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(station_label)

	restart_button = Button.new()
	restart_button.text = "Play again"
	restart_button.size = Vector2(200, 52)
	restart_button.position = Vector2(Rules.BOARD_SIZE.x / 2 - 100, Rules.BOARD_SIZE.y - 70)
	restart_button.add_theme_font_size_override("font_size", 24)
	restart_button.pressed.connect(_new_game)
	add_child(restart_button)


func _say(text):
	info_label.text = text
