# Pencil Wars

A 2-player pencil-flick space battle on notebook paper, with origami ships. Made with Godot by Dashiell and Dad, using only free, open-source tools and original art.

## How to play
- **Main menu:** choose **1 Player vs CPU** (**Easy**, **Medium** or **Hard**) or **2 Players** (take turns on the same screen). Behind the menu, the CPU plays itself on a loop. During a game, **Menu** (top right) goes back.
- **Blue Squadron** (origami X-wings) plays on the left. **Red Squadron** (origami TIE fighters) plays on the right. **Paper Moon**, the battle station, sits in the middle and blocks every straight shot.
- **Place your ships:** Blue clicks three times inside the blue box, then Red does the same in the red box.
- **Flick:** on your turn, press on one of your ships, drag the way you want to shoot, and let go. The line goes exactly where you aim. Drag farther for a longer line.
- **Bounce:** lines bounce off the edge of the paper one time. That's how you get around Paper Moon!
- **Any enemy ship the line crosses explodes.** Lines pass right over your own ships.
- **Miss?** It doesn't count, and your turn is over.
- **Hit Paper Moon?** Its eye fires a laser and blasts the ship that shot!
- Whoever has no ships left loses.
- Old pencil lines fade a little more each turn, and the paper gets new space doodles every game.

## Set up (one time, about 10 minutes)
1. Download **Godot 4** (standard version, not .NET) from godotengine.org.
2. Open Godot and choose **Import**. Pick `project.godot` in this folder.
3. Install the web export templates: **Editor > Manage Export Templates > Download and Install**.

## Playtest in the browser
- In the editor's top-right toolbar, click the **Remote Debug** button (the browser icon), then **Run in Browser**.
- Change something, save, and click it again to try the new version.
- The quicker check: press **F5** to play it in a regular window.

## Play it from GitHub (automatic)
1. Create a new repository on GitHub and upload this whole folder to it, including the hidden `.github` folder.
2. In the repo, go to **Settings > Pages** and set **Source** to **GitHub Actions**.
3. Every push to `main` now builds the game. Watch it run on the **Actions** tab (about 3 minutes).
4. When it's done, the game is live at `https://YOUR-USERNAME.github.io/REPO-NAME/`.

If you upgrade Godot, change `GODOT_VERSION` in `.github/workflows/publish-game.yml` to match.

## Share it on Netlify
1. **Project > Export > Web > Export Project** writes the game to `build/web/`.
2. Drag the `build/web` folder onto app.netlify.com/drop. You get a link that works on any device.

## Dashiell's guide: change the game!
| Want to... | Open this file | Try this |
|---|---|---|
| Allow more bounces | `scripts/rules.gd` | Set `BOUNCES = 2` |
| Change where ships can go | `scripts/rules.gd` | Edit `PLACE_ZONES` |
| Make shots go farther | `scripts/rules.gd` | Raise `FLICK_POWER` or `MAX_SHOT` |
| Turn friendly fire on | `scripts/rules.gd` | Set `FRIENDLY_FIRE = true` |
| Make old lines fade faster | `scripts/rules.gd` | Lower `LINE_FADE` |
| Draw new space doodles | `scripts/main.gd` | Find `_draw_sketches()` |
| Make Paper Moon bigger or smaller | `scripts/rules.gd` | Change `STATION_RADIUS` and `STATION_HIT_RADIUS` together |
| Change the laser | `scripts/rules.gd` | Edit `LASER_COLOR` or `LASER_TIME` |
| Change the title on the menu | `scripts/rules.gd` | Edit `GAME_TITLE` or `TAGLINE` |
| Tune Easy / Medium / Hard | `scripts/rules.gd` | Edit `CPU_LEVELS` (`aim_error` and `smart`) |
| Rename teams or the station | `scripts/rules.gd` | Change `TEAM_NAMES` or `STATION_NAME` |
| Change Paper Moon's picture | `art/paper_moon.png` | Swap in a new square picture with a see-through background |
| Change a ship's picture | `art/blue_ship.png`, `art/red_ship.png` | Swap in a picture with a see-through background (Blue's should point right) |
| Make ships bigger | `scripts/rules.gd` | Raise `SHIP_SIZE` |

## Ideas for later
- Ships can move one space instead of shooting
- A bounce counter: bonus points for trick shots
- Shields: a ship survives its first hit
- More ships, or asteroids that block lines
- Sound effects from freesound.org, and a title screen

## Credits
- Engine: Godot (MIT license)
- Art: ship and Paper Moon pictures supplied by Andrew (backgrounds removed, ships color-tinted)
