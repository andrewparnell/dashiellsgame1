# ===========================================================
#  MAIN.GD  -  Runs the game: turns, flicking, hits, drawing.
#  Rules are in rules.gd. Ship looks are in ship_shapes.gd.
# ===========================================================
#  HOW TO PLAY: On your turn, press on one of your ships,
#  drag toward the enemy, and let go. The longer you drag,
#  the farther the pencil line goes. Any enemy ship the line
#  crosses explodes. Miss, and your turn is over.
#  Hit the station in the middle, and YOUR ship explodes!
#  Blow up all 3 enemy ships to win!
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
var ships = []          # each ship: {"team": 0 or 1, "pos": Vector2, "alive": true}
var marks = []          # pencil lines already on the paper
var turn = 0            # 0 = Blue, 1 = Red
var dragging_ship = -1  # which ship is being flicked (-1 = none)
var drag_point = Vector2.ZERO
var shot = {}           # the line being drawn right now
var explosions = []     # paper bits flying out of exploded ships
var game_over = false
var time = 0.0

var info_label: Label
var restart_button: Button


func _ready():
	_build_ui()
	_new_game()


func _new_game():
	ships = []
	for row in Rules.SHIP_ROWS:
		ships.append({"team": 0, "pos": Vector2(Rules.LEFT_X, row), "alive": true})
	for row in Rules.SHIP_ROWS:
		ships.append({"team": 1, "pos": Vector2(Rules.RIGHT_X, row), "alive": true})
	marks = []
	turn = 0
	shot = {}
	dragging_ship = -1
	game_over = false
	restart_button.visible = false
	_say(Rules.TEAM_NAMES[turn] + "'s turn: drag from a ship and let go!")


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


# -----------------------------------------------------------
#  FLICKING
# -----------------------------------------------------------

func _unhandled_input(event):
	if game_over or not shot.is_empty():
		return
	var mouse = get_global_mouse_position()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging_ship = _ship_at(mouse, turn)
			drag_point = mouse
		elif dragging_ship != -1:
			_flick(dragging_ship, mouse)
			dragging_ship = -1
	elif event is InputEventMouseMotion and dragging_ship != -1:
		drag_point = mouse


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
	# A real pencil flick is a little shaky, so the angle wobbles.
	var wobble = deg_to_rad(randf_range(-Rules.WOBBLE_DEGREES, Rules.WOBBLE_DEGREES))
	var direction = Vector2.RIGHT.rotated(pull.angle() + wobble)
	var length = clamp(pull.length() * Rules.FLICK_POWER, Rules.MIN_SHOT, Rules.MAX_SHOT)
	var aim_end = start + direction * length
	var end = _stop_at_station(start, aim_end)
	var hit_station = end != aim_end
	shot = {"from": start, "to": end, "team": turn, "shooter": index,
			"hit_station": hit_station, "progress": 0.0}


# If the line runs into the station, it stops there.
func _stop_at_station(a, b):
	var d = b - a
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
	var from = shot["from"]
	var to = shot["to"]
	var team = shot["team"]
	var shooter = shot["shooter"]
	var hit_station = shot["hit_station"]
	shot = {}
	marks.append({"from": from, "to": to, "team": team})

	# Every other ship the line crosses explodes.
	var hits = 0
	for i in ships.size():
		var s = ships[i]
		if not s["alive"] or i == shooter:
			continue
		if s["team"] == team and not Rules.FRIENDLY_FIRE:
			continue
		var closest = Geometry2D.get_closest_point_to_segment(s["pos"], from, to)
		if closest.distance_to(s["pos"]) < Rules.HIT_RADIUS:
			_explode(i)
			hits += 1

	# Hit the station? Your own ship explodes!
	if hit_station:
		_explode(shooter)

	var news = "Miss! "
	if hit_station:
		news = "You hit " + Rules.STATION_NAME + "! Your ship exploded! "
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
	for m in marks:
		_draw_pencil_line(m["from"], m["to"])
	_draw_station()
	for s in ships:
		_draw_ship(s)
	for e in explosions:
		_draw_explosion(e)

	# Glow around the ships you can flick this turn
	if shot.is_empty() and not game_over:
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
		var tip = shot["from"].lerp(shot["to"], min(shot["progress"], 1.0))
		_draw_pencil_line(shot["from"], tip)
		draw_circle(tip, 4, PENCIL)


func _draw_paper():
	var board = Rules.BOARD_SIZE
	draw_rect(Rect2(Vector2.ZERO, board), PAPER)
	for y in range(40, int(board.y), 40):
		draw_line(Vector2(0, y), Vector2(board.x, y), GRID, 1.0)
	draw_line(Vector2(70, 0), Vector2(70, board.y), MARGIN, 2.0)


func _draw_pencil_line(a, b):
	var col = PENCIL
	col.a = 0.85
	draw_line(a, b, col, 3.0, true)
	col.a = 0.25
	draw_line(a + Vector2(1, 1), b + Vector2(-1, 1), col, 2.0, true)


func _draw_station():
	var c = Rules.STATION_POS
	var r = Rules.STATION_RADIUS
	var base = Rules.STATION_COLOR
	var light = Vector2(-1, -1).normalized()

	draw_circle(c + Vector2(8, 10), r, Color(0, 0, 0, 0.15))   # shadow

	var outer = []
	for i in 12:
		outer.append(c + Vector2.RIGHT.rotated(TAU * i / 12.0) * r)
	var inner = []
	for i in 6:
		inner.append(c + Vector2.RIGHT.rotated(TAU * (i * 2 + 1) / 12.0) * r * 0.5)

	var facets = []
	for i in 6:
		var o0 = outer[i * 2]
		var o1 = outer[i * 2 + 1]
		var o2 = outer[(i * 2 + 2) % 12]
		var in0 = inner[i]
		var in1 = inner[(i + 1) % 6]
		facets.append([o0, o1, in0])
		facets.append([o1, o2, in0])
		facets.append([in0, o2, in1])
		facets.append([c, in0, in1])

	for k in facets.size():
		var pts = facets[k]
		var middle = (pts[0] + pts[1] + pts[2]) / 3.0
		var shade = (middle - c).normalized().dot(light) * 0.3 * ((middle - c).length() / r)
		shade += 0.04 if k % 2 == 0 else -0.04   # makes the folds show
		_draw_facet(PackedVector2Array(pts), _shaded(base, shade), base.darkened(0.35))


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
#  WORDS AND BUTTONS
# -----------------------------------------------------------

func _build_ui():
	info_label = Label.new()
	info_label.position = Vector2(0, 8)
	info_label.size = Vector2(Rules.BOARD_SIZE.x, 44)
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label.add_theme_font_size_override("font_size", 28)
	info_label.add_theme_color_override("font_color", Color("2b2b2b"))
	info_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(info_label)

	var station_label = Label.new()
	station_label.text = Rules.STATION_NAME
	station_label.position = Rules.STATION_POS + Vector2(-100, Rules.STATION_RADIUS + 14)
	station_label.size = Vector2(200, 30)
	station_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	station_label.add_theme_font_size_override("font_size", 20)
	station_label.add_theme_color_override("font_color", Color("5a4a80"))
	station_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(station_label)

	restart_button = Button.new()
	restart_button.text = "Play again"
	restart_button.size = Vector2(200, 52)
	restart_button.position = Vector2(Rules.BOARD_SIZE.x / 2 - 100, Rules.BOARD_SIZE.y - 80)
	restart_button.add_theme_font_size_override("font_size", 24)
	restart_button.pressed.connect(_new_game)
	add_child(restart_button)


func _say(text):
	info_label.text = text
