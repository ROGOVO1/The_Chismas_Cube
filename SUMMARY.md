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
- Detective Hollis must stay an original character (no traits borrowed from a famous detective: no crouching, no thumb to the mouth, no eye bags, not barefoot). Don't call the break corner "autistic".
- Don't recreate copyrighted characters or works. Earlier requests were replaced by original characters (Death Note became the original "Naughty List" and original characters). A later Death-Note-inspired scene in the warehouse ("the last night" and its "Christmas Note") was removed at the user's request: don't bring it back.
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
2. **Day loop.** Each day has a gold quota: 50 on day 1, 100 on day 2, then 150 every day after that.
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
4. **Elves**: 7 elves with a simple AI (work, fetch presents, rest, warm their hands at a fire). They stop and stare at the player and talk when spoken to (E). They walk like cartoons (bouncy hop, squash and stretch, waddle). They get creepier as Santa's letters get stranger (eyes glowing in the end).
5. **The world:**
   - the dark warehouse (flickering lamps, fans, racks, forklift, lockers, "SANTA IS WATCHING");
   - **the break corner** (`party_corner.gd`), behind the order terminal: a 90s party (mirror ball, colored lights, neon sign, beanbags, pizza, boombox playing the "party" loop) and an arcade cabinet (side panels drawing its outline; the control panel and the slanted screen are built in tilted groups inside it, so nothing pokes out). E on its screen opens **ELF EXPRESS '96** (`arcade_ui.gd`, `Mode.ARCADE` in main.gd): an original endless runner (3 tracks; toy trains to dodge, presents to jump, candy-cane gates to slide under). The longer the run, the more coins (longer lines, more often, coin rushes every 30 s). Fair rows: the free track moves at most one track per row, no train on the track free just before, no obstacle on a line of coins. The game fills the whole screen (sizes follow the screen's height; snowy pines line the tracks on wide screens). A "GAIN EASY COIN HERE" sign with a spinning gold coin stands right of the cabinet, its arrow pointing at it. At the crash, 10 coins = 1 gold, counted for the quota (`GameState.earn_from_arcade()`); the best distance is saved (`arcade_best`). Made for players who can't solve a cube;
   - **Benji Pell** (`benji.gd`), just inside the door: the first day's jumpscare, and the cube coach (see below);
   - **the day events** (see "Day events" below): the runner of day 1 (sounds only), the collapse of day 2, Detective Hollis, the frightened elf, Hollis's summons and the night before day 3 behind the warehouse;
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
  - (in the game on day 2) **Detective Hollis**, `Characters.detective()`: long dark hair, a long white tee, jeans, a badge on a cord, a flashlight (`parts["lamp"]`: its −Z is the beam) and a notebook;
  - 5 common investigators (`Characters.INVESTIGATORS`).
- **Character helpers** in characters.gd:
  - `_human(look)` (a body; `"detailed": true` gives a real face and fingers);
  - `_reach()` (two-bone arm IK);
  - `_hair(style)`: short, slick, long, ponytail, messy, bald;
  - `_fedora`, `_flat_cap`, `_baseball_cap`, `_glasses`, `_mustache`, `_hold`.

## Benji Pell, at the door (`benji.gd`, `cube_coach.gd`)
- Asked for: Benji at the warehouse's entrance, a jumpscare on the first day, and him helping to solve cubes "with real information".
- `Benji` (built by warehouse.gd at `SPOT`, inside, right of the door): a calm model (`Benji.build(..., false)`: holstered revolver, a cube in both hands; it turns toward the player) and an armed one (`build(..., true)`), both `Optimize.moving`. E on him: "talk to Benji" (`LINES`).
- The jumpscare: on day 1, while `GameState.met_benji` is false (saved), he is hidden; when the player's feet enter the doorway (`should_scare()`), main.gd's `_benji_scare()` puts the armed model 0.8 m in front of the eyes, lit from below, plays the "scare" sound (generated, at the end of generate_sounds.py) and "boom", a white flash, "FREEZE!", a camera shake (h/v_offset), then black and `settle()`. Skipped if the day starts inside the warehouse.
- The radio (main.gd: `_build_radio_panel()`, `_refresh_radio()`, key B handled before the station check): `CubeCoach.advise(cube)` reads the stickers (never while `cube.busy`), finds the step and returns BBCode text with the real moves; refreshed on `move_finished`; "You're looking at" comes from the camera's yaw; `< Step`, `Now`, `Step >`, `Notation` (`CubeCoach.NOTATION`, with the mouse drags).
- The method: first layer on the bottom (D), last layer on top (U), because the solve camera cannot look from below. 2x2: 3 steps; 3x3: 7; 4x4/5x5: centers, edges (built at the FRONT-LEFT: the pairing sequences flip the front-right edge's middle piece on a 5x5), then the 3x3's steps, with the parities detected.
- During the twist (R' D' R D), the bottom is mixed up on purpose: `_coach_advice()` keeps the twist step while `CubeCoach.twist_moves_only()` (only U, D and one side turned since the step was reached, from `cube.history`).
- **`tools/check_coach.py`** (plain Python, runs here): a cube simulator, a port of the coach's checks, and a player that follows the written instructions to the letter on random cubes. Any change to cube_coach.gd's checks or texts must be mirrored there and re-run.

## Day events (`runner.gd`, `victim.gd`, `collapse.gd`, `detective.gd`, `witness.gd`, the night in main.gd)
- Asked for: on day 1, the sound of someone sprinting at the elf on the way to the reindeer's car (only a sound, no model); on day 2, a cutscene as the elf reaches the warehouse: an elf has a heart attack, the elf is shocked, calls Santa, who says "No... it can't be right...?" then "...All right. I'm sending somebody."; then a detective (long hair, a long white tee-shirt, jeans).
- **Runner** (day 1): main.gd's `_should_hear_runner()` (day 1, `GameState.heard_runner` false, the reindeer called, the elf outside) starts a `Runner`: two alternating 3D step players and a panting loop, from 26 m behind-left, 6 → 9.5 m/s; at 0.9 m it breathes behind the elf's head (`breath_close`), then frees itself. `_go_home()` stops it. Saved once (`mark_heard_runner()`).
- **Victim** (day 2, built by main.gd's `_build_day_two()`): an elf at the fire drum (`Victim.SPOT`). `pose(t)` gives its pose t seconds into the cutscene (stare, clutch, stagger, fall on its side toward the door, twitches, still at `STILL`); `lie()` puts it down at once. Its collision switches from standing to lying.
- **Collapse** (cutscene, `Mode.CUTSCENE`): starts when the elf is inside within 8 m of the victim, once (`GameState.saw_collapse`, saved at the start: a reload shows the aftermath). Everything comes from its clock `_t`: the victim's pose, the camera (`player.set_view()` / `view_toward()`), `player.fov_scale` (the view narrows in the shock), letterbox bars, subtitles, the phone viewmodel under `player.camera` (SANTA, "calling...", the call's time, "call ended"), the fade and "ONE HOUR LATER...". Sounds are timed events (gasp, thud, heartbeat, dial, two rings, phone_voice twice, hangup). At `LATER` (in the black) the elf is moved to `LATER_SPOT` and `detective_arrives` makes main.gd add the detective. Enter = `skip()`. Esc pauses (`set_paused`).
- **Detective** (day 2, after the cutscene): stands behind the body (`Detective.SPOT`), the flashlight's beam on it, the head turning toward the elf within 6 m. E: "talk to the detective" (`LINES`, one after the other). Aiming at the body: "He isn't breathing. His eyes are still open." The crew has no fire spots on day 2 (`elf_crew.gd`).
- **Witness** (day 2, after the collapse): asked for: while solving, an elf comes slowly and says "I saw what happened... please tell me I'm going to be all right"; the answers "What are you talking about, twin?" (it goes back crying) or "Yes, you'll be all right" ("Thank you"). main.gd's `_update_witness()` spawns a `Witness` after `WITNESS_DELAY` (12 s) of solving on day 2 while `GameState.witness_answer` is 0 (saved: 1 rude, 2 kind). It walks the crew's aisles (`PATH_IN`: crossings 6, 3, 2, 1, then `APPROACH` in front of the station), then straight to 1 m from the elf only while they solve (`come_close`); otherwise it waits at `APPROACH`, staring (a walking elf within 1.8 m starts the talk too). `Mode.TALK`: the solve camera glides to the elf's eyes (`_update_talk_camera`), `DialogueUI` (`dialogue_ui.gd`: typed line, numbered answer buttons, keys 1/2) asks; `_on_witness_answer()` saves, `witness.answer(kind)` (cries with its face in its hands and the "sob" loop, or nods and bows), then back to SOLVE (or WALK). It walks back the way it came and frees itself once out of sight.
- **Summons** (end of day 2): asked for: the detective checking on the body comes to you: "Hey, I need you tonight" / "Come behind the warehouse, I need to talk to you". main.gd's `_should_summon()` (day 2, the reindeer called, `GameState.hollis_asked` false, the elf inside, WALK) → `_start_summons()`: CUTSCENE, the elf's view follows Hollis (`_talk_point`, `_update_talk_camera`), `detective.walk(OUT_PATH + a stop 1.3 m from the elf)`; on `arrived`, the two lines in the dialogue box (shown in CUTSCENE too), then `detective.go_home()`. Enter: `_skip_summons()` (the lines as a message; `put_home()` if they had not arrived).
- **The night before day 3** (asked for: a night before day 3, the detective behind the warehouse, no activities): `GameState.next_day()` sets `night = day == 3` (saved; `end_night()` clears it). main.gd `_ready`: `_make_night()` (dark sky, moon-blue sun at 0.25, outside ambient/fog in `_outside_ambient`, `_outside_fog`, `_outside_density`), `_add_night_detective()` (`Detective.night = true`: at `NIGHT_SPOT` (21, -13.2), behind the warehouse, facing the back right corner; flashlight further ahead; a bounce light lights their face), no music, `_start_night()` (title on black, Enter skips via `_wake_tween`, the elf at `Gate.ARRIVAL_SPOT`). `_find_interaction()` → `_night_interaction()`: only Hollis; anything else says "Not tonight...". Within `MEET_DISTANCE` (3.2 m), `_start_night_talk()`: Mode.TALK, `NIGHT_LINES` (plus `NIGHT_RUNNER_LINE` if `heard_runner`) timed in `_talk_tween`, then `_end_night()`: black, `GameState.end_night()`, reload → day 3 wakes up as usual. The lines are placeholders for the story: change them freely.
- **Detective walking** (`detective.gd`): the model is merged with `_g`, the body, legs, arms and head as `Optimize.moving()` units, so the legs swing and the body bobs; `walk(points, then_face)`, `arrived`, `go_home()`, `put_home()`, `face()`, `feet()`; snow or concrete steps.
- The new sounds are at the end of `generate_sounds.py` (`run_snow_1..3`, `pant`, `breath_close`, `gasp`, `thud`, `heartbeat`, `dial`, `ring`, `hangup`, `phone_voice`, `sob`, `sniffle`). Running the script also regenerates `crash.wav` and `party.wav` slightly differently: restore those with `git checkout` if they were not meant to change.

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
| `scripts/benji.gd` | Benji Pell at the door: two models, the day-1 jumpscare, his lines |
| `scripts/runner.gd` | day 1: the unseen runner on the way to the car (sounds only) |
| `scripts/victim.gd`, `scripts/collapse.gd`, `scripts/detective.gd` | day 2: the elf who collapses, the cutscene and phone call, Detective Hollis |
| `scripts/witness.gd`, `scripts/dialogue_ui.gd` | day 2: the frightened elf who comes to the station, and the answer box |
| `scripts/party_corner.gd`, `scripts/arcade_ui.gd` | the 90s break corner behind the terminal, and its arcade runner |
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
- Benji: more lines as the days go on (and as Santa's letters get strange); maybe he reacts when a cube is sent.
- Who was the runner of day 1? Why did the elf die? The detective's investigation (more lines, clues, interviews) could carry the story through day 3 and after.
- Test everything in Godot: the latest features (the day loop, the pickup car, zoom, all the new models, the elves' cartoon walk, Benji's jumpscare and radio, the runner, the collapse cutscene, the detective, the frightened elf and its dialogue, the summons, the night) have never been run in the engine.
- The witness's answer (`GameState.witness_answer`) is saved but changes nothing yet: it could matter later (the elf avoids you, or helps the detective).
