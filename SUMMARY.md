# The_Chrismas_Cube: summary for the next session

## The project
- A Godot 4.7 game (Forward Plus renderer), all in GDScript, with a horror tone.
- The player is an elf in Santa's warehouse who solves Rubik's cubes for gold.
- Repo: https://github.com/ROGOVO1/The_Chismas_Cube, branch `main`.
- Last feature commit when this was written: `eaf8d4d` ("Add Mrs. Claus, Krampus, a chimney sweep, a courier, a reporter and the Naughty List").
- The world, models, UI and cutscene are all built in code, from primitive shapes. Sounds are synthesized by `tools/generate_sounds.py` (Python + numpy).

## Rules for working on it
- Use English everywhere: code, UI, README, commits and replies (even when the user writes in French).
- User preferences:
  - A prompt starting with "-%" means: answer with a percentage and nothing else.
  - A prompt starting with "-N" means: ignore that prompt's instruction.
- Don't run Godot or pip install (both were refused). Review the code by hand and tell the user it is untested.
- Commit with `git -c user.name="Claude" -c user.email="noreply@anthropic.com" commit`, with the co-author and session lines at the end of the message.
- Push with retries: `for i in 1 2 3 4; do git push origin main && break; sleep $((2**i)); done`.
- Don't recreate copyrighted characters or works. Earlier requests were replaced by original characters (Death Note became the original "Naughty List" and original characters).
- Keep the README up to date with every feature.

## GDScript gotchas met so far
- `:=` can't infer a type from a Variant. For example, `side` in `for side in [-1, 1]` is untyped, so write `var x: float = side * 0.17`.
- Avoid ternaries whose two branches have different types.
- Avoid inline multiline lambdas; use methods, and `Callable.bind` (bound arguments come after the call's own arguments).
- Rotations:
  - The Euler order is YXZ.
  - A positive rotation about X tips +Y toward +Z.
  - A positive rotation about Z raises the +X end.
- Characters face +Z, so their right hand is on the −X side.

## How the game plays
1. **Main menu** (Start, Settings, Quit). Start asks for the mode:
   - **Easy**: short scrambles, plus a Hint button (H) that undoes one move toward solved.
   - **Normal**: real scrambles, no hint. Benji's radio (B at the station) teaches a real method.
   
   Then the intro cutscene plays (Enter skips it).
2. **Day loop.** Each day has a gold quota: 250, 400, 600, 850, 1200, then +400 a day.
   1. The elf wakes up in bed at home (DAY N screen, alarm clock) and goes out the door (E).
   2. A reindeer drives the elf to the warehouse by car and says the quota. The elf gets out with E, and the reindeer zooms off like a cartoon.
   3. The **gate** has a 4-digit code (hint: push the WELCOME mat). It stays open once found.
   4. In the warehouse: order a cube at the **terminal** (2x2 to 5x5, the bigger sizes unlocked with gold). It arrives on a conveyor belt at the **station**. Solve it (E), then **send it to Santa**. Santa answers with letters that get stranger each time.
   5. Once the quota is met: at the terminal, **CALL THE REINDEER** (R). The car comes back; press E on it to go home. "DAY N COMPLETE", then the next day.
   
   The day and its earnings are saved in `user://save.cfg`.
3. **Cube rewards:**

   | Cube | Reward | Unlock price |
   |---|---|---|
   | 2x2 | 10 gold | free |
   | 3x3 | 50 gold | 30 gold |
   | 4x4 | 200 gold | 150 gold |
   | 5x5 | 1000 gold | 600 gold |
4. **Elves**: 7 elves with a simple AI (work, fetch presents, rest, warm their hands at a fire). They stop and stare at the player and talk when spoken to (E). They get creepier as Santa's letters get stranger (eyes glowing in the end).
5. **The world:**
   - the dark warehouse (flickering lamps, fans, racks, forklift, lockers, "SANTA IS WATCHING");
   - **the last night** (`last_night.gd`), in the warehouse's front right corner: 10 people frozen since the clock stopped at 23:59, and the empty place of the 11th (see below);
   - **Benji Pell** (`benji.gd`), just inside the door: the first day's jumpscare, and the cube coach (see below);
   - the snowy outside (forest, snowmen with carrot noses that fall off, a frozen pond, footprints leading to an abandoned elf hat);
   - the road;
   - the yard (fence, gate, a security camera that follows you, the guard's hut).
6. **Controls:**
   - WASD to walk, the mouse to look, Shift to run, Space to jump;
   - **C (hold) to zoom a little**;
   - E to use or talk, Esc to pause, F11 for fullscreen.
   - At the station: left-drag turns a slice, right-drag orbits, the wheel zooms, Ctrl+Z undoes, H gives a hint, **B opens Benji's radio**.
   - Debug: ` solves the cube; Shift+` goes to the model room; Shift+\ meets today's quota (`GameState.debug_meet_quota()`: `day_earned = quota()`, gold unchanged; any mode but pause and cutscenes).
7. **Settings**: volume, music, brightness, mouse sensitivity, FOV (60 to 110°), graphics quality (Low, Medium or High), fullscreen, erase save.
8. **Performance** (`optimize.gd`):
   - static meshes merged in 10 m chunks;
   - occlusion culling;
   - small details hidden when far away;
   - lights fade out with distance;
   - elves animated only while on screen.

## The model room (Shift + `, debug)
- Characters stand on plinths, 8 per row, each with its name and a ruler.
- To add a model, add a line to `_models()` in `scripts/model_room.gd` (name, source, a builder method).
- **In the game**: the elf (3 poses), the reindeer driver, the snowman, the guard at the gate.
- **Built but not in the game yet** (in `scripts/characters.gd`):
  - the guard in a fancy suit (detailed face and hands);
  - a dirty, dejected Santa;
  - the reindeer out of its car;
  - Mrs. Claus (with a lantern that glows);
  - Krampus;
  - **The Naughty List**, Santa's cursed book on a lectern. Its rules: a name written is never forgiven, each name costs one solved cube, an unpaid debt is paid with the writer's own name. Its last name is "the new cube elf".
  - a chimney sweep, a courier, a reporter;
  - the lead investigator (white t-shirt, long white hair);
  - 5 common investigators (`Characters.INVESTIGATORS`).
- **Character helpers** in characters.gd:
  - `_human(look)` (a body; `"detailed": true` gives a real face and fingers);
  - `_reach()` (two-bone arm IK);
  - `_hair(style)`: short, slick, long, ponytail, messy, bald;
  - `_fedora`, `_flat_cap`, `_baseball_cap`, `_glasses`, `_mustache`, `_hold`.

## The last night (in the warehouse)
- Asked for: the cast of a famous anime's final warehouse showdown, and a "Christmas Note" inspired by its notebook. Made as **original** characters playing the same kinds of parts, with original names, looks and rules.
- Noel Ashgrove (the culprit, "the Snow Judge"), Ambrose Vane (his follower, writing in the note), the Yule Shade (the spirit who owns the note, on a crate; its head turns toward the player only while unseen), Wren (the child genius, sitting with a cube), her agents Ivo Halvard, Solveig Rask (a flashlight with a real light), Corwin Hale (a second note), and the task force Dorian Krell (handcuffs), Ida Moss (radio), Tobias Mogg.
- Benji Pell's place is empty (two clean shoe prints): his name in the note is unfinished ("Benji Pe"), so he walked out. He is at the door now (below).
- Looking at someone shows who they are. E on the note in Ambrose's hands opens it (`Mode.READING` in main.gd, `_build_note_panel()`); E or Esc closes it.
- The Christmas Note: `LastNightCast.NOTE_RULES` (6 rules), `NOTE_NAMES`, `NOTE_LAST_NAME` (in red: Noel). Models: `christmas_note()` (closed), `christmas_note_open()`, `note_table()` (model room).
- All of them are also in the model room (Benji twice: calm and armed).

## Benji Pell, at the door (`benji.gd`, `cube_coach.gd`)
- Asked for: Benji at the warehouse's entrance, a jumpscare on the first day, and him helping to solve cubes "with real information".
- `Benji` (built by warehouse.gd at `SPOT`, inside, right of the door): a calm model (`LastNightCast.benji(..., false)`: holstered revolver, a cube in both hands; it turns toward the player) and an armed one (`benji(..., true)`), both `Optimize.moving`. E on him: "talk to Benji" (`LINES`).
- The jumpscare: on day 1, while `GameState.met_benji` is false (saved), he is hidden; when the player's feet enter the doorway (`should_scare()`), main.gd's `_benji_scare()` puts the armed model 0.8 m in front of the eyes, lit from below, plays the "scare" sound (generated, at the end of generate_sounds.py) and "boom", a white flash, "FREEZE!", a camera shake (h/v_offset), then black and `settle()`. Skipped if the day starts inside the warehouse.
- The radio (main.gd: `_build_radio_panel()`, `_refresh_radio()`, key B handled before the station check): `CubeCoach.advise(cube)` reads the stickers (never while `cube.busy`), finds the step and returns BBCode text with the real moves; refreshed on `move_finished`; "You're looking at" comes from the camera's yaw; `< Step`, `Now`, `Step >`, `Notation` (`CubeCoach.NOTATION`, with the mouse drags).
- The method: first layer on the bottom (D), last layer on top (U), because the solve camera cannot look from below. 2x2: 3 steps; 3x3: 7; 4x4/5x5: centers, edges (built at the FRONT-LEFT: the pairing sequences flip the front-right edge's middle piece on a 5x5), then the 3x3's steps, with the parities detected.
- During the twist (R' D' R D), the bottom is mixed up on purpose: `_coach_advice()` keeps the twist step while `CubeCoach.twist_moves_only()` (only U, D and one side turned since the step was reached, from `cube.history`).
- **`tools/check_coach.py`** (plain Python, runs here): a cube simulator, a port of the coach's checks, and a player that follows the written instructions to the letter on random cubes. Any change to cube_coach.gd's checks or texts must be mirrored there and re-run.

## Main files
| File | What it does |
|---|---|
| `scripts/main.gd` | the game: walking and solving modes, orders, deliveries, UI, pause, day end |
| `scripts/game_state.gd` | autoload: gold, unlocks, day, quota, save |
| `scripts/player.gd` | first-person elf (zoom on C) |
| `scripts/house.gd` | wake-up house |
| `scripts/arrival.gd` | morning car ride |
| `scripts/pickup.gd` | evening car pickup |
| `scripts/gate.gd`, `scripts/keypad_ui.gd` | gate and code keypad |
| `scripts/terminal_ui.gd` | order terminal (and the call-the-reindeer button) |
| `scripts/warehouse.gd` | the warehouse |
| `scripts/outside.gd` | the outside |
| `scripts/elf.gd`, `scripts/elf_crew.gd` | the elves |
| `scripts/props.gd` | 3D model primitives and props |
| `scripts/characters.gd` | story characters |
| `scripts/last_night.gd`, `scripts/last_night_cast.gd` | the last night: the frozen scene in the warehouse, its people, the Christmas Note |
| `scripts/benji.gd` | Benji Pell at the door: two models, the day-1 jumpscare, his lines |
| `scripts/cube_coach.gd` | Benji's radio: which step a cube is at and how to do it |
| `tools/check_coach.py` | checks the coach on a simulated cube (Python) |
| `scripts/model_room.gd` | the model room |
| `scripts/optimize.gd` | performance |
| `scripts/rubik_cube.gd` | N×N cube logic |
| `scripts/sound.gd` | sound (autoload) |
| `scripts/settings.gd`, `scripts/settings_panel.gd` | settings |
| `scripts/menu.gd` | main menu |
| `scripts/intro.gd` | intro cutscene |
| `tests/test_cube.gd` | cube tests |

## Open ideas / next steps
- Put the Naughty List in the game, for example on the table in the elf's house.
- Bring the new characters (Santa, Mrs. Claus, Krampus, the investigators...) into the story and the levels.
- The last night: maybe let the player take the Christmas Note, or make the Shade come for "one last name" on a late day.
- Benji: more lines as the days go on (and as Santa's letters get strange); maybe he reacts when a cube is sent.
- Test everything in Godot: the latest features (the day loop, the pickup car, zoom, all the new models, the last night, Benji's jumpscare and radio) have never been run in the engine.
