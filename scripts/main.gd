# ===========================================================
#  MAIN.GD  -  Runs the game: placing ships, turns, flicking,
#  bouncing, hits, and drawing everything on the paper.
#  Rules are in rules.gd. Pictures are in the art folder.
# ===========================================================
#  HOW TO PLAY
#  1. Each player places 3 ships inside their box.
#  2. On your turn, press on one of your ships, drag the way
#     you want to shoot, and let go. The line goes exactly
#     where you aim. Drag farther for a longer line.
#  3. Lines bounce off the edge of the paper one time.
#  4. Any enemy ship the line crosses explodes.
#     Hit Paper Moon in the middle, and YOUR ship explodes!
#  5. Whoever has no ships left loses.
#
#  The main menu plays a CPU vs CPU game in the background.
#  The CPU player's brain is in the "CPU PLAYER" section.
# ===========================================================
extends Node2D

const Rules = preload("res://scripts/rules.gd")
const SHIP_PICTURES = [preload("res://art/blue_ship.png"), preload("res://art/red_ship.png")]
const STATION_PICTURE = preload("res://art/paper_moon.png")
const STATION_BALL_FRACTION = 0.99   # how much of the picture's width is the ball
const SOUNDS = {
	"flick": preload("res://sounds/flick.ogg"),
	"explode": preload("res://sounds/explode.ogg"),
	"charge": preload("res://sounds/charge.ogg"),
	"fire": preload("res://sounds/fire.ogg"),
}

const PAPER = Color("fbf8ef")
const GRID = Color("d4e6f3")
const MARGIN = Color("f2a7a7")
const PENCIL = Color("3b3b40")
const KNOCKED_OUT = Color("a3a3a3")

# --- What's happening in the game right now ---
var mode = "menu"       # "menu" = CPU vs CPU behind the menu, "1p" = you vs CPU, "2p" = two players
var cpu_level = "Medium"   # "Easy", "Medium" or "Hard" (see CPU_LEVELS in rules.gd)
var phase = "place"     # "place" = putting ships down, "battle" = flicking
var ships = []          # each ship: {"team": 0 or 1, "pos": Vector2, "alive": true}
var marks = []          # pencil lines already on the paper
var shots_fired = 0
var turn = 0            # 0 = Blue, 1 = Red
var dragging_ship = -1  # which ship is being flicked (-1 = none)
var drag_point = Vector2.ZERO
var shot = {}           # the line being drawn right now
var explosions = []     # paper bits flying out of exploded ships
var laser = {}          # Paper Moon's laser blasting a ship that hit it
var sketches = []       # faint space doodles on the paper
var game_over = false
var time = 0.0
var cpu_timer = 0.0     # CPU waits a moment before each move
var cpu_aim = {}        # the shot the CPU is lining up
var demo_timer = 0.0    # menu background: pause before the next game
var demo_stuck = 0      # menu background: CPU turns in a row with no possible hit

var info_label: Label
var restart_button: Button
var menu_button: Button
var corner_menu_button: Button
var menu: Control
var sound_players = {}


func _ready():
	for sound_name in SOUNDS:
		var player = AudioStreamPlayer.new()
		player.stream = SOUNDS[sound_name]
		player.max_polyphony = 4   # several explosions can play at once
		add_child(player)
		sound_players[sound_name] = player
	_build_ui()
	_build_menu()
	_start_mode("menu")


func _start_mode(new_mode, level = ""):
	mode = new_mode
	if level != "":
		cpu_level = level
	menu.visible = mode == "menu"
	info_label.visible = mode != "menu"
	corner_menu_button.visible = mode != "menu"
	_new_game()


func _is_cpu(team):
	return mode == "menu" or (mode == "1p" and team == 1)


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
	laser = {}
	cpu_aim = {}
	demo_stuck = 0
	restart_button.visible = false
	menu_button.visible = false
	_make_sketches()
	_say_place_message()
	_cpu_wait()


func _process(delta):
	time += delta
	for e in explosions:
		e["age"] += delta
	explosions = explosions.filter(func(e): return e["age"] < Rules.EXPLOSION_TIME)
	if not laser.is_empty():
		laser["age"] += delta
		if not laser["fired"] and laser["age"] >= Rules.LASER_CHARGE_TIME:
			laser["fired"] = true
			_play("fire")
		if laser["age"] >= Rules.LASER_CHARGE_TIME + Rules.LASER_TIME:
			var done = laser
			laser = {}
			_explode(done["target"])
			_end_turn(done["team"], done["news"])
	if not shot.is_empty():
		shot["progress"] += delta / Rules.SHOT_TIME
		if shot["progress"] >= 1.0:
			_finish_shot()
	_run_cpu(delta)
	if mode == "menu" and game_over:
		demo_timer -= delta
		if demo_timer <= 0:
			_new_game()
	queue_redraw()


func _unhandled_input(event):
	if mode == "menu" or _is_cpu(turn):
		return
	if game_over or not shot.is_empty() or not laser.is_empty():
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
	_cpu_wait()


func _say_place_message():
	if _is_cpu(turn):
		_say(_team_label(turn) + " is placing ships...")
		return
	var left = Rules.SHIPS_PER_TEAM - _ships_left(turn)
	_say(Rules.TEAM_NAMES[turn] + ": click in your box to place a ship (%d left)" % left)


func _team_label(team):
	if mode == "1p" and team == 1:
		return Rules.TEAM_NAMES[team] + " (CPU " + cpu_level + ")"
	return Rules.TEAM_NAMES[team]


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
	_fire(index, pull.normalized(), length)


func _fire(index, direction, length):
	_play("flick")
	var path = _shot_path(ships[index]["pos"], direction, length)
	shot = {"points": path["points"], "hit_station": path["hit_station"],
			"team": ships[index]["team"], "shooter": index, "progress": 0.0}


# Follows the line across the paper. It bounces off the edges
# (up to Rules.BOUNCES times) and stops if it hits Paper Moon.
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


# If the line runs into Paper Moon, it stops there.
func _stop_at_station(a, b):
	var d = b - a
	if d.length() < 0.001:
		return b
	var f = a - Rules.STATION_POS
	var qa = d.dot(d)
	var qb = 2.0 * f.dot(d)
	var qc = f.dot(f) - Rules.STATION_HIT_RADIUS * Rules.STATION_HIT_RADIUS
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
	var hit_list = _ships_hit(points, team, shooter)
	for i in hit_list:
		_explode(i)
	var hits = hit_list.size()

	var news = "Miss! "
	if hit_station:
		news = _team_label(team) + " hit " + Rules.STATION_NAME + "! Ship exploded! "
	elif hits == 1:
		news = "HIT! "
	elif hits == 2:
		news = "DOUBLE HIT! "
	elif hits > 2:
		news = "TRIPLE HIT! "

	# Hit Paper Moon? Its eye fires a laser and YOUR ship explodes!
	if hit_station:
		laser = {"target": shooter, "team": team, "news": news, "age": 0.0, "fired": false}
		_play("charge")
		_say(_team_label(team) + " hit " + Rules.STATION_NAME + "! Uh oh...")
		return

	_end_turn(team, news)


# Which ships a line crosses (not the shooter, and not teammates unless FRIENDLY_FIRE).
func _ships_hit(points, team, shooter):
	var hit_list = []
	for i in ships.size():
		var s = ships[i]
		if not s["alive"] or i == shooter:
			continue
		if s["team"] == team and not Rules.FRIENDLY_FIRE:
			continue
		for k in range(points.size() - 1):
			var closest = Geometry2D.get_closest_point_to_segment(s["pos"], points[k], points[k + 1])
			if closest.distance_to(s["pos"]) < Rules.HIT_RADIUS:
				hit_list.append(i)
				break
	return hit_list


func _end_turn(team, news):
	var blue_left = _ships_left(0)
	var red_left = _ships_left(1)
	if blue_left == 0 or red_left == 0:
		game_over = true
		demo_timer = Rules.DEMO_RESTART_TIME
		if mode != "menu":
			restart_button.visible = true
			menu_button.visible = true
		if blue_left == 0 and red_left == 0:
			_say(news + "Everyone exploded. It's a tie!")
		elif red_left == 0:
			_say(news + _team_label(0) + " WINS!")
		elif mode == "1p":
			_say(news + "The CPU wins. Try again!")
		else:
			_say(news + _team_label(1) + " WINS!")
		return

	turn = 1 - team
	if _is_cpu(turn):
		_say(news + _team_label(turn) + " is aiming...")
	else:
		_say(news + Rules.TEAM_NAMES[turn] + "'s turn.")
	_cpu_wait()


# -----------------------------------------------------------
#  CPU PLAYER
#  The CPU tries lots of directions from each of its ships,
#  follows each line (with its bounce), and picks one that
#  hits an enemy without touching Paper Moon, aiming at the
#  middle of the safest opening. Then it wobbles
#  its aim a little so it can miss.
#  Easy, Medium and Hard are set up in CPU_LEVELS in rules.gd.
# -----------------------------------------------------------

func _cpu_wait():
	cpu_timer = Rules.CPU_THINK_TIME * (0.5 if mode == "menu" else 1.0)


func _run_cpu(delta):
	if game_over or not _is_cpu(turn) or not shot.is_empty() or not laser.is_empty():
		return
	if not cpu_aim.is_empty():
		cpu_aim["age"] += delta
		if cpu_aim["age"] >= Rules.CPU_AIM_TIME:
			var aim = cpu_aim
			cpu_aim = {}
			_fire(aim["ship"], aim["direction"], Rules.MAX_SHOT)
		return
	cpu_timer -= delta
	if cpu_timer > 0:
		return
	if phase == "place":
		_cpu_place()
	else:
		_cpu_pick_shot()


func _cpu_place():
	var zone = Rules.PLACE_ZONES[turn]
	for attempt in 200:
		var spot = zone.position + Vector2(randf() * zone.size.x, randf() * zone.size.y)
		var ok = true
		for s in ships:
			if s["pos"].distance_to(spot) < Rules.MIN_SHIP_GAP:
				ok = false
		if ok:
			_try_place(spot)
			cpu_timer = Rules.CPU_PLACE_TIME
			return


func _cpu_pick_shot():
	# Try every direction (1 degree apart) from every CPU ship and score it:
	#   +10 for each enemy it would hit, -100 if it would hit Paper Moon.
	var steps = 360
	var best_score = -1000
	var scores = {}
	for i in ships.size():
		var s = ships[i]
		if not s["alive"] or s["team"] != turn:
			continue
		var row = []
		for step in steps:
			var direction = Vector2.RIGHT.rotated(TAU * step / steps)
			var path = _shot_path(s["pos"], direction, Rules.MAX_SHOT)
			var score = -100
			if not path["hit_station"]:
				score = _ships_hit(path["points"], turn, i).size() * 10
			row.append(score)
			best_score = max(best_score, score)
		scores[i] = row

	# How good is this CPU? (The menu background always plays at DEMO_LEVEL.)
	var level = Rules.CPU_LEVELS[Rules.DEMO_LEVEL if mode == "menu" else cpu_level]

	# A less "smart" CPU sometimes doesn't look for a hit and just
	# takes any safe shot.
	var target = best_score
	if best_score > 0 and randf() > level["smart"]:
		for i in scores:
			if scores[i].has(0):
				target = 0

	# Find every run of target-scoring directions in a row. Aiming at the
	# middle of the widest run is the safest shot.
	var runs = []
	for i in scores:
		var row = scores[i]
		var k = 0
		while k < steps:
			if row[k] == target:
				var j = k
				while j + 1 < steps and row[j + 1] == target:
					j += 1
				runs.append({"ship": i, "width": j - k + 1, "middle": (k + j) / 2.0})
				k = j + 1
			else:
				k += 1
	if runs.is_empty():
		_end_turn(turn, "")
		return

	var pick = runs[randi() % runs.size()]
	if target > 0:
		for r in runs:
			if r["width"] > pick["width"]:
				pick = r
	if best_score > 0:
		demo_stuck = 0
	else:
		# No hit is possible right now. In the menu background, start a new game
		# instead of watching both sides miss forever.
		demo_stuck += 1
		if mode == "menu" and demo_stuck >= Rules.DEMO_STUCK_TURNS:
			game_over = true
			demo_timer = 1.0
			return

	var angle = TAU * pick["middle"] / steps
	angle += deg_to_rad(randf_range(-level["aim_error"], level["aim_error"]))
	cpu_aim = {"ship": pick["ship"], "direction": Vector2.RIGHT.rotated(angle), "age": 0.0}


func _explode(index):
	_play("explode")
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
	if not laser.is_empty():
		_draw_laser()

	# Glow around the ships you can flick this turn
	if phase == "battle" and shot.is_empty() and laser.is_empty() and not game_over:
		var glow = Rules.TEAM_COLORS[turn]
		glow.a = 0.35 + 0.25 * sin(time * 5.0)
		for s in ships:
			if s["alive"] and s["team"] == turn:
				draw_arc(s["pos"], Rules.PICK_RADIUS, 0, TAU, 40, glow, 3.0, true)

	# The CPU lining up its shot
	if not cpu_aim.is_empty():
		var from = ships[cpu_aim["ship"]]["pos"]
		var pull = min(cpu_aim["age"] / Rules.CPU_AIM_TIME, 1.0) * 140.0
		draw_line(from, from + cpu_aim["direction"] * pull, Color(0, 0, 0, 0.3), 2.0, true)
		draw_circle(from + cpu_aim["direction"] * pull, 6, Color(0, 0, 0, 0.3))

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


# Paper Moon: the station picture, drawn so the ball matches STATION_RADIUS.
# (Its hit circle, STATION_HIT_RADIUS, is a little smaller so lines must touch the ball.)
func _draw_station():
	var c = Rules.STATION_POS
	var r = Rules.STATION_RADIUS
	draw_circle(c + Vector2(7, 9), r * 0.95, Color(0, 0, 0, 0.16))   # shadow
	var size = Vector2(r, r) * 2.0 / STATION_BALL_FRACTION
	draw_texture_rect(STATION_PICTURE, Rect2(c - size / 2.0, size), false)


func _draw_ship(s):
	var picture = SHIP_PICTURES[s["team"]]
	var pic_size = picture.get_size()
	var size = pic_size * (Rules.SHIP_SIZE / max(pic_size.x, pic_size.y))
	var rect = Rect2(s["pos"] - size / 2.0, size)

	# shadow under the paper ship (flat on the table when knocked out)
	var lift = Vector2(6, 8) if s["alive"] else Vector2(2, 2)
	draw_texture_rect(picture, Rect2(rect.position + lift, size), false, Color(0, 0, 0, 0.25))

	if s["alive"]:
		draw_texture_rect(picture, rect, false)
	else:
		draw_texture_rect(picture, rect, false, Color(0.5, 0.5, 0.5, 0.7))
		# scribble an X over it
		var p = s["pos"]
		draw_line(p + Vector2(-30, -30), p + Vector2(30, 30), PENCIL, 4.0, true)
		draw_line(p + Vector2(30, -30), p + Vector2(-30, 30), PENCIL, 4.0, true)


# Paper Moon's laser: first the eye charges up and glows brighter,
# then a glowing beam shoots from the eye to the ship.
func _draw_laser():
	var eye = Rules.STATION_POS + Rules.STATION_EYE * Rules.STATION_RADIUS
	var target = ships[laser["target"]]["pos"]
	var col = Rules.LASER_COLOR
	var flicker = 0.85 + 0.15 * sin(time * 60.0)

	if laser["age"] < Rules.LASER_CHARGE_TIME:
		var charge = laser["age"] / Rules.LASER_CHARGE_TIME   # 0 to 1
		var pulse = 0.75 + 0.25 * sin(time * (10.0 + 30.0 * charge))
		draw_circle(eye, (10 + 34 * charge) * pulse, Color(col.r, col.g, col.b, 0.15 + 0.35 * charge))
		draw_circle(eye, 4 + 9 * charge, Color(1, 1, 1, 0.4 + 0.5 * charge))
		# little sparks getting sucked into the eye
		for i in 6:
			var spin = time * 3.0 + i * TAU / 6.0
			var dist = 60.0 * (1.0 - fmod(charge * 3.0 + i / 6.0, 1.0))
			draw_circle(eye + Vector2.RIGHT.rotated(spin) * dist, 3, Color(col.r, col.g, col.b, 0.8))
		return

	var t = (laser["age"] - Rules.LASER_CHARGE_TIME) / Rules.LASER_TIME
	var reach = min(t / 0.35, 1.0)                 # beam grows out of the eye
	var tip = eye.lerp(target, reach)
	draw_circle(eye, 26 * flicker, Color(col.r, col.g, col.b, 0.35))   # eye flash
	draw_circle(eye, 12, Color(1, 1, 1, 0.9))
	draw_line(eye, tip, Color(col.r, col.g, col.b, 0.25), 26 * flicker, true)   # outer glow
	draw_line(eye, tip, Color(col.r, col.g, col.b, 0.6), 12 * flicker, true)
	draw_line(eye, tip, Color(1, 1, 1, 0.95), 4, true)                       # hot white core
	if reach >= 1.0:
		draw_circle(target, 30 * flicker, Color(col.r, col.g, col.b, 0.5))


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


	restart_button = _paper_button("Play again", 24)
	restart_button.size = Vector2(200, 56)
	restart_button.position = Vector2(Rules.BOARD_SIZE.x / 2 - 215, Rules.BOARD_SIZE.y - 76)
	restart_button.pressed.connect(_new_game)
	add_child(restart_button)

	menu_button = _paper_button("Main menu", 24)
	menu_button.size = Vector2(200, 56)
	menu_button.position = Vector2(Rules.BOARD_SIZE.x / 2 + 15, Rules.BOARD_SIZE.y - 76)
	menu_button.pressed.connect(_start_mode.bind("menu"))
	add_child(menu_button)

	corner_menu_button = _paper_button("Menu", 18)
	corner_menu_button.size = Vector2(80, 36)
	corner_menu_button.position = Vector2(Rules.BOARD_SIZE.x - 92, 10)
	corner_menu_button.pressed.connect(_start_mode.bind("menu"))
	add_child(corner_menu_button)


# The main menu: a paper card with the title and two buttons.
# The CPU vs CPU game keeps playing behind it.
func _build_menu():
	menu = Control.new()
	menu.size = Rules.BOARD_SIZE
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(menu)

	var haze = ColorRect.new()   # fades the battle behind the menu a little
	haze.size = Rules.BOARD_SIZE
	haze.color = Color(PAPER.r, PAPER.g, PAPER.b, 0.35)
	haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(haze)

	var card = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color(PAPER.r, PAPER.g, PAPER.b, 0.93)
	style.border_color = PENCIL
	style.set_border_width_all(4)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(28)
	style.shadow_color = Color(0, 0, 0, 0.25)
	style.shadow_size = 10
	style.shadow_offset = Vector2(6, 8)
	card.add_theme_stylebox_override("panel", style)
	card.custom_minimum_size = Vector2(620, 0)
	var center = CenterContainer.new()   # keeps the card in the middle of the paper
	center.size = Rules.BOARD_SIZE
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(center)
	center.add_child(card)

	var column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	card.add_child(column)

	var title = Label.new()
	title.text = Rules.GAME_TITLE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 96)
	title.add_theme_color_override("font_color", PENCIL)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.2))
	title.add_theme_constant_override("shadow_offset_x", 4)
	title.add_theme_constant_override("shadow_offset_y", 4)
	column.add_child(title)

	var tagline = Label.new()
	tagline.text = Rules.TAGLINE
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override("font_size", 26)
	tagline.add_theme_color_override("font_color", Color("6b6b72"))
	column.add_child(tagline)

	var one_label = Label.new()
	one_label.text = "1 Player vs CPU"
	one_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	one_label.add_theme_font_size_override("font_size", 30)
	one_label.add_theme_color_override("font_color", PENCIL)
	column.add_child(one_label)

	var levels_row = HBoxContainer.new()
	levels_row.add_theme_constant_override("separation", 12)
	column.add_child(levels_row)
	for level_name in ["Easy", "Medium", "Hard"]:
		var level_button = _paper_button(level_name, 28)
		level_button.custom_minimum_size = Vector2(0, 64)
		level_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		level_button.pressed.connect(_start_mode.bind("1p", level_name))
		levels_row.add_child(level_button)

	var two = _paper_button("2 Players", 32)
	two.custom_minimum_size = Vector2(0, 72)
	two.pressed.connect(_start_mode.bind("2p"))
	column.add_child(two)



# A button that looks like a card of paper with a pencil outline.
func _paper_button(text, font_size):
	var button = Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", font_size)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, PENCIL)
	var looks = {"normal": Color("ffffff"), "hover": Color("e8f1fb"), "pressed": Color("d4e6f3"), "focus": Color("ffffff")}
	for state in looks:
		var box = StyleBoxFlat.new()
		box.bg_color = looks[state]
		box.border_color = PENCIL
		box.set_border_width_all(3)
		box.set_corner_radius_all(10)
		box.set_content_margin_all(8)
		button.add_theme_stylebox_override(state, box)
	return button


# Plays a sound. The menu's background game plays its sounds quieter.
func _play(sound_name):
	var player = sound_players[sound_name]
	player.volume_db = Rules.SOUND_VOLUME_DB
	if mode == "menu":
		player.volume_db += Rules.MENU_SOUND_DB
	player.play()


func _say(text):
	info_label.text = text
