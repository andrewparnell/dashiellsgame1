# Dashiell's Game: Paper Squadrons

A 2-player pencil-flick space battle on notebook paper, with origami ships. Made with Godot by Dashiell and Dad, using only free, open-source tools and original art.

## How to play
- **Blue Squadron** (paper airplanes) starts on the left. **Red Squadron** (folded paper birds) starts on the right. **Paper Moon**, the origami station, sits in the middle.
- Players take turns. On your turn, press on one of your ships, drag toward the enemy, and let go. That's the pencil flick. The farther you drag, the farther the line goes, and a shaky hand makes it wobble a little.
- **Any enemy ship the line crosses explodes.** Lines pass right over your own ships.
- **Miss?** It doesn't count, and your turn is over.
- **Hit Paper Moon?** The ship that shot explodes!
- Blow up all 3 enemy ships to win.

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
| Make aiming harder or easier | `scripts/rules.gd` | Change `WOBBLE_DEGREES` (0 = perfect aim) |
| Make shots go farther | `scripts/rules.gd` | Raise `FLICK_POWER` or `MAX_SHOT` |
| Turn friendly fire on | `scripts/rules.gd` | Set `FRIENDLY_FIRE = true` |
| Make the station bigger | `scripts/rules.gd` | Raise `STATION_RADIUS` |
| Rename teams or the station | `scripts/rules.gd` | Change `TEAM_NAMES` or `STATION_NAME` |
| Fold a new ship | `scripts/ship_shapes.gd` | Move the corner points, or change a `shade` |

## Ideas for later
- Ships can move one space instead of shooting
- Shields: a ship survives its first hit
- More ships, or asteroids that block lines
- Sound effects from freesound.org, and a title screen

## Credits
- Engine: Godot (MIT license)
- Art: original origami-style shapes drawn in code for this project
