# ===========================================================
#  RULES.GD  -  The rules of the game. Change a number,
#  press Play, and see what happens!
# ===========================================================

# --- The teams ---
const TEAM_NAMES = ["Blue Squadron", "Red Squadron"]
const TEAM_COLORS = [Color("4a90d9"), Color("d9534f")]
const SHIPS_PER_TEAM = 3

# --- The board (a sheet of notebook paper) ---
const BOARD_SIZE = Vector2(1280, 720)

# Where each team may place its ships at the start (x, y, width, height).
# These boxes are set up so the station blocks every straight shot.
# You have to bounce shots off the walls!
const PLACE_ZONES = [Rect2(90, 110, 190, 500), Rect2(1000, 110, 190, 500)]
const MIN_SHIP_GAP = 80      # ships can't be placed closer than this

# --- The station in the middle ---
# Hit it and YOUR ship explodes!
const STATION_NAME = "Fold Fortress"
const STATION_POS = Vector2(640, 360)
const STATION_RADIUS = 260
const STATION_COLOR = Color("5d6170")
const STATION_CORE = Color("ff3b2f")

# --- Ships ---
const SHIP_SCALE = 1.2       # make ships bigger or smaller
const HIT_RADIUS = 30        # how close the pencil line must pass to hit
const PICK_RADIUS = 45       # how close you must click to grab your ship
const FRIENDLY_FIRE = false  # false = lines pass right over your own ships
const EXPLOSION_TIME = 0.8   # seconds the explosion lasts

# --- The pencil flick ---
# The line goes exactly where you aim. Drag farther for a longer line.
const FLICK_POWER = 6.0      # how far the line goes for each pixel you drag
const MIN_SHOT = 200         # shortest shot
const MAX_SHOT = 2200        # longest shot
const BOUNCES = 1            # how many times a line can bounce off the edge of the paper
const SHOT_TIME = 0.5        # seconds for the line to draw

# --- Old pencil lines fade away ---
const LINE_FADE = 0.55       # each new shot, older lines get this much as dark
const OLD_LINE_MIN = 0.12    # the faintest an old line gets
