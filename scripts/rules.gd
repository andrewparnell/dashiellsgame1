# ===========================================================
#  RULES.GD  -  The rules of the game. Change a number,
#  press Play, and see what happens!
# ===========================================================

# --- The name on the main menu ---
const GAME_TITLE = "PENCIL WARS"
const TAGLINE = "Flick it. Bounce it. Blast it!"

# --- The CPU player ---
const CPU_THINK_TIME = 0.9   # seconds the CPU waits before aiming
const CPU_AIM_TIME = 0.6     # seconds it spends lining up the shot
const CPU_PLACE_TIME = 0.35  # seconds between placing each ship
# How good each CPU level is:
#   aim_error: how shaky its aim is, in degrees (0 = perfect)
#   smart: chance it looks for a hit (1.0 = always, 0.5 = half the time)
const CPU_LEVELS = {
	"Easy":   {"aim_error": 7.0, "smart": 0.45},
	"Medium": {"aim_error": 3.0, "smart": 0.85},
	"Hard":   {"aim_error": 0.8, "smart": 1.0},
}
const DEMO_LEVEL = "Hard"    # the menu's background game
const DEMO_RESTART_TIME = 2.5   # menu background: seconds before a new game starts
const DEMO_STUCK_TURNS = 4      # menu background: restart if nobody can hit anybody for this many turns

# --- The teams ---
const TEAM_NAMES = ["Blue Squadron", "Red Squadron"]
const TEAM_COLORS = [Color("4a90d9"), Color("d9534f")]
const SHIPS_PER_TEAM = 3

# --- The board (a sheet of notebook paper) ---
const BOARD_SIZE = Vector2(1280, 720)

# Where each team may place its ships at the start (x, y, width, height).
# These boxes are set up so the station blocks every straight shot.
# You have to bounce shots off the walls!
const PLACE_ZONES = [Rect2(90, 130, 190, 460), Rect2(1000, 130, 190, 460)]
const MIN_SHIP_GAP = 95      # ships can't be placed closer than this

# --- The station in the middle ---
# Hit it and its eye fires a laser that blows up YOUR ship!
const STATION_NAME = "Paper Moon"
const STATION_POS = Vector2(640, 360)
const STATION_RADIUS = 247        # how big the picture is drawn
const STATION_HIT_RADIUS = 236    # lines stop when they touch this circle
const STATION_EYE = Vector2(-0.51, -0.46)   # where the eye is (part of the radius)
const LASER_COLOR = Color("8f7dff")
const LASER_CHARGE_TIME = 1.1     # seconds the eye charges up
const LASER_TIME = 0.9            # seconds the laser fires before the ship explodes

# --- Ships ---
const SHIP_SIZE = 100        # how big the ship pictures are
const HIT_RADIUS = 40        # how close the pencil line must pass to hit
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

# --- Sounds (in the sounds folder) ---
const SOUND_VOLUME_DB = 0.0   # louder = higher, quieter = lower (try -6)
const MENU_SOUND_DB = -12.0   # the menu's background game is this much quieter
