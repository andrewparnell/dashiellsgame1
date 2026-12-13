# ===========================================================
#  RULES.GD  -  The rules of the game. Change a number,
#  press Play, and see what happens!
# ===========================================================

# --- The teams ---
const TEAM_NAMES = ["Blue Squadron", "Red Squadron"]
const TEAM_COLORS = [Color("4a90d9"), Color("d9534f")]

# --- The board (a sheet of notebook paper) ---
const BOARD_SIZE = Vector2(1280, 720)
const LEFT_X = 170               # where Blue's ships start
const RIGHT_X = 1110             # where Red's ships start
const SHIP_ROWS = [190, 360, 530]   # up-and-down spots for the 3 ships

# --- What blows up ---
# Any ship the line crosses explodes.
# If the line hits the station, the ship that shot explodes instead!
const FRIENDLY_FIRE = false  # false = lines pass right over your own ships
const EXPLOSION_TIME = 0.8   # seconds the explosion lasts

# --- The station in the middle. Hit it and YOUR ship explodes! ---
const STATION_NAME = "Paper Moon"
const STATION_POS = Vector2(640, 380)
const STATION_RADIUS = 95
const STATION_COLOR = Color("a58fd6")

# --- Ships ---
const SHIP_SCALE = 1.2       # make ships bigger or smaller
const HIT_RADIUS = 30        # how close the pencil line must pass to hit
const PICK_RADIUS = 45       # how close you must click to grab your ship

# --- The pencil flick ---
const FLICK_POWER = 4.0      # how far the line goes for each pixel you drag
const MIN_SHOT = 150         # shortest shot
const MAX_SHOT = 1100        # longest shot
const WOBBLE_DEGREES = 7.0   # shaky hand! bigger = harder to aim
const SHOT_TIME = 0.35       # seconds for the line to draw
