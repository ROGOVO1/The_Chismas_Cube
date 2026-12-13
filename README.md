# The_Chrismas_Cube
work in a factory where you solve rubiks cube


A Godot 4 game where you are an elf in Santa's warehouse. Your job: order Rubik's cubes,
solve them and send them to Santa. The bigger the cube, the more gold you earn... but the
warehouse gets darker and stranger with every delivery.

## Playing

1. Install [Godot 4.7](https://godotengine.org/download) (or newer).
2. In Godot: **Import**, then pick the `project.godot` file.
3. Press **F5**: the main menu opens (**Start**, **Settings**, **Quit**).
4. **Start** asks for the mode, then plays the intro cutscene (**Enter** skips it), then
   the game:
   - **Easy**: for people who don't know how to solve a cube. The cubes are only turned a
     few times (3 for a 2x2, 4 for a 3x3, 5 for a 4x4, 6 for a 5x5), and the **Hint**
     button (or **H**) turns the cube one move back toward solved: pressed again and
     again, it solves it.
   - **Normal**: for people who know how to solve a cube. Real scrambles (10 to 50
     turns), no hint. (Don't know how? **Benji**, at the warehouse's door, talks you
     through it on the radio: press **B** at the station. See *Benji Pell, at the door*.)

   The mode is chosen each time the game starts (the gold and the cubes are kept).

## A day at the warehouse

The game goes **day by day**. Each day has a **quota**: the gold Santa wants from your
solved cubes that day (50 on day 1, 100 on day 2, then 150 every day after that).

1. You **wake up at home**, and the car takes you to the warehouse (see below).
2. Solve and send cubes until the quota is met. The top left corner shows the day and how
   much you have earned ("Day 1   Quota: 20 / 50 gold"). Spending gold on unlocks does
   not count against it: only what Santa pays counts.
3. Once the quota is met, go to the **order terminal** and press **CALL THE REINDEER**
   (or **R**). A few seconds later its car honks: it waits in front of the gate.
4. Walk to the car, aim at it and press **E** to **get in and go home**. The day ends
   ("DAY 1 COMPLETE"), and the next one begins in your bed.

The day and its earnings are saved: quitting in the middle of a day brings you back to the
warehouse, with what you had earned.

### Day 1: someone in the dark

The first evening, once the reindeer is called, step out of the warehouse to go to its car:
somewhere behind you and to your left, in the dark, **someone starts running at you**. You
never see them, you only hear them: heavy steps in the snow, faster and faster, panting
louder and louder... then they are right behind you, a breath on your neck, and nothing more.
It happens once (it is saved). (`scripts/runner.gd`: only sounds, no model.)

### Day 2: the elf by the fire

The second morning, an elf warms its hands at the fire in the drum, near the door. As you
come in, a cutscene plays (`scripts/collapse.gd`; **Enter** skips it): the elf turns and
stares at you, clutches its chest, staggers toward the door and **collapses**. Your heart
pounds, the view narrows. You take out your phone and **call Santa**. It rings twice. You
tell him what happened. A long silence, then: *"No... it can't be right...?"* Another
silence. *"...All right. I'm sending somebody."* Click. Black: **ONE HOUR LATER...**

**Detective Hollis** is there, standing over the body with a flashlight and a notebook:
long dark hair, a long white t-shirt, jeans, a badge on a cord (`scripts/detective.gd`,
modeled in `Characters.detective()`). They look up at you when you come near; aim at them
and press **E** to talk. The body stays on the floor for the rest of the day, and the other
elves keep away from the fire. The cutscene plays once (it is saved: come back to the game
and the detective is already there).

**Later that day, while you solve a cube**, one of the other elves leaves its work and comes
to you, slowly, wringing its hands, looking at the floor. It stops beside you and looks up:
*"I saw what happened... Please, tell me I'm going to be all right."* Choose your answer
(click it, or press **1** or **2**):

1. *"What are you talking about, twin?"*: its face crumples, it hides it in its hands and
   walks back the way it came, sobbing.
2. *"Yes. You'll be all right."*: it nods... *"Thank you."* and it goes back to work.

Then you are back at your cube. It comes once (your answer is saved: `scripts/witness.gd`,
the conversation box in `scripts/dialogue_ui.gd`). If you leave the station before it gets to
you, it waits in front of it, staring; walk up to it, or go back to your cube.

**At the end of the day**, once you call the reindeer, Hollis leaves the body and walks over
to you: *"Hey. I need you tonight."* ... *"Come behind the warehouse. I need to talk to you."*
Then they go back to the body (**Enter** skips it).

### The night before day 3

After day 2, you don't wake up in bed: **THE NIGHT BEFORE DAY 3**. You couldn't sleep, and
you walked back through the forest. You stand in front of the gate, in the dark: a black sky,
a cold moon, the snow blue under it, no music, only the wind. Nothing works tonight: no
cubes, no terminal, no arcade, nobody to talk to ("Not tonight. Hollis is waiting behind the
warehouse."). Go round the warehouse (along its right side) to its back: Hollis waits there
in the dark, their flashlight on the snow, their face lit from below. Come close, and they
tell you what they found. Then you walk home... and day 3 begins in your bed. If you quit
during the night, the night starts again (it is saved).

## Arriving at the warehouse

Every day, you **wake up in your bed**, in your little wooden house ("DAY 2" on the black
screen, with its quota): the alarm clock rings, you open your eyes, sit up and stand (**Enter** skips it). Look around (the
letter on the table, the calendar...), then aim at the door and press **E** to go outside.

Then you arrive **by car**: a reindeer drives, you sit in the passenger
seat (the mouse looks around, **Enter** skips the ride). The car crosses the forest and
stops in front of the warehouse **gate**. Press **E** to **get out of the car**... and watch
the reindeer drive off like in a cartoon (a honk, spinning wheels, boing! and zoom into the
sky). On the way, the reindeer tells you the day's quota.

The gate is locked with a **4-digit code** (a new one every game). The reindeer gives you a
hint... **Look** at the "WELCOME" mat in front of the gate ("E: push the mat" only shows
when you aim at the mat) and press **E** to push it. Then aim at the box on the right
pillar and press **E** to type the code (with the mouse or the number keys, **Enter** to
confirm).

Once the gate is open, it is saved: it stays open on the next days. "Erase save" goes back
to day 1, with the gate locked again.

In **Settings**: volume, music, brightness, mouse sensitivity, field of view (60° to
110°, in first person), graphics quality (Low,
Medium, High), fullscreen, and erasing the save.

Fullscreen (**F11**) does not work while the game runs in the editor's "Game" tab: that is a
Godot limitation. To try it, turn off the tab's *Embed Game* option, or export the game.

## The warehouse

A huge, dark steel shed, lit by a few hanging lamps (some flicker, some are dead). Big
exhaust fans drone in the walls. The cube station is on the left; beyond the racks, the
other half belongs to the **elves**.

1. **Order** a cube at the **order terminal** (the old green computer next to the station):
   pick a size, with the mouse or the keys **2** to **5**. A size that is still locked is
   unlocked with gold and ordered in one go.
2. The cube comes in on the **incoming conveyor belt**, through the rubber strips of the
   hatch in the back wall, and the **station** lifts it up. Its light ring tells you what
   is going on: red = empty, blinking amber = busy, green = ready.
3. Look at the cube and press **E** to **solve** it: the cube rises a little higher and a
   lamp lights it up, so you can see every sticker.
4. Once it is solved, **Send to Santa**: the cube goes down onto the **outgoing belt** and
   leaves through the "TO SANTA" hatch in the left wall. A red beacon flashes, the counter
   above the back hatch goes up... and Santa answers with a letter. Stranger every time.

Ordering a new cube while one is still waiting on the station throws that one into the
**scrap bin**.

### The break corner

Behind the order terminal, for when a cube gets the better of you ("CUBE GOT YOU DOWN?
TAKE A BREAK!"): a little **90s party**. A purple carpet covered in neon confetti, a
mirror ball hanging from a girder with colored lights circling around it, streamers
strung from its wire to the sign and the roof beams, balloons, two beanbags, a low table (a half-eaten pizza, soda cans, a cassette, a lava
lamp, glow sticks), a boombox playing a dance loop, and a neon sign: "BREAK CORNER  ~
totally rad since '96 ~". Late at night, the tape starts to drag...

And an arcade cabinet, in the open in front of the sign: a glowing marquee, speakers, the
screen slanted back in its bezel ("INSERT NOTHING"), a joystick and three buttons on the
control panel, a coin door that says FREE PLAY, neon zigzags on its sides. Beside it, a
neon sign on a post points at it: "GAIN EASY COIN HERE", a gold coin spinning on top. Aim
at its screen and press **E** to play **ELF EXPRESS '96**, an endless runner, fullscreen. An elf on roller skates races down three candy-striped tracks through the
snowy night, between rows of snowy pines: change track to dodge the runaway toy trains, jump over the stacks of
presents, slide under the candy-cane gates, and pick up the coins. The longer you last,
the faster it goes... and **the more coins appear**: longer lines of them, more often, arcs
over the presents, a second line later on, and every 30 seconds a **COIN RUSH** (coins on
every track). One track is always clear, next to the one clear just before, so there is
always a way through, and coins never sit inside an obstacle. When you crash, **every 10 coins become 1 gold** for Santa, and it counts for
the day's quota: a way to earn gold without solving a cube. The best distance is saved.

### Benji Pell, at the door

Just inside the warehouse's door, on the right, stands **Benji Pell**, a rookie investigator
who came to ask questions one winter night and never left: an open brown jacket, a loosened red tie, messy hair, his revolver back in its holster,
a little cube in his hands. He turns toward you when you come near. Look at him and press
**E** to talk: he apologizes, talks about the place, and gives tips.

**The first day**, nobody has come in for a long time... When you step through the door, he
jumps out of the dark, his revolver an inch from your face, lit from below: a flash,
"FREEZE!", a crash of strings and a screech, the screen shakes. Then he lowers the gun,
embarrassed, and goes back to his place. It only happens once (it is saved).

**He helps with the cubes.** At the station, press **B** (or the **Ask Benji** button):
his radio opens on the right of the screen. It reads your cube as it is, says which step of
a beginner's method you are at, how far along it is ("Cross pieces done: 2 of 4"), and
exactly how to do it, with the real moves in standard notation (**R U R' U'**...). It
follows the cube live: after every move, it tells the next thing to do.

- **The method**, built from the bottom up (the camera only circles the cube, so the last
  steps, with the most moves, are done on the top, where they are easy to see):
  - 2x2: the bottom layer, the top face (**R U R' U R U2 R'**), the top corners
    (**R' F R' B2 R F' R' B2 R2**);
  - 3x3: the bottom cross, the bottom corners (**R U R' U'**), the middle layer
    (**U R U' R' U' F' U F**, **U' L' U L U F U' F'**), the top cross (**F R U R' U' F'**),
    the top edges (**R U R' U R U2 R' U**), the top corners' places (**U R U' L' U R' U' L**),
    their twist (**R' D' R D**);
  - 4x4 and 5x5: the centers, the edges (paired at the front-left with
    **Uw' R U R' F R' F' R Uw** and **Dw R U R' F R' F' R Dw'**), then the 3x3's steps, with
    the 4x4's two parities (**r2 B2 U2 l U2 r' U2 r U2 F2 r F2 l' B2 r2**,
    **r2 U2 r2 Uw2 r2 u2**) and the 5x5's last-edge parity, which it spots by itself.
- It uses the colors of your cube ("the yellow cross", "until its white faces up"), and tells
  which faces you are looking at ("front green, right red, top white").
- **< Step** and **Step >** read the other steps, **Now** comes back to yours, **Notation**
  explains the letters and how to do each move with the mouse (R: drag the right column of the
  front face up; U: drag the top row to the left; F: on the top face, drag the row nearest you
  to the right...).
- During the last step, **R' D' R D** mixes the bottom up on purpose: as long as you only turn
  the top, the bottom and that one side, he stays on that step instead of starting over.

Every sequence he gives was checked on a simulated cube, and a simulated player following his
written instructions to the letter solved every random cube it was given (400 3x3s, 400 2x2s,
300 4x4s with parities, 100 5x5s with the edge parity, and paired the edges of 60 4x4s and 60
5x5s): `python3 tools/check_coach.py` (plain Python 3) runs it again.

## The elves

Seven elves work on their side of the warehouse, with a very simple mind. Each one picks
a free place for its next job, hurries there along the aisles (waiting a moment when
another elf is in the way), does the job for a while, then picks again. They walk like
cartoon characters: big strides, a bouncy hop at every step (squashed as a foot lands,
stretched at the top), a waddle from side to side, arms swinging wide. They walk where
they look: their eyes turn into the next aisle before a corner, their body follows, and
they turn on the spot before setting off.

- **work** at a workbench, hammering at broken cubes;
- **fetch a present** from a pallet and put it away on the rack by the right wall;
- **rest**, standing in front of the bunk beds, head down (they never lie down);
- **warm their hands** at the fire in the drum, on the cube side.

Come close and they stop whatever they are doing... and stare at you. Stand in an elf's
way and it waits. Look at one and press **E** to talk to it: it will answer, more or less.
The more Santa's letters get strange, the further away they notice you, the longer they
stare, the more they whisper, and in the end their eyes glow.

Their mind is cheap: the crew moves them all in one loop, they look around only a few
times a second, the ways between the aisles are worked out once at the start, and their
bodies are only animated while they are on screen (every other frame when far away).

## Controls

**Walking around** (first person):

| Action | Control |
|---|---|
| Walk | W A S D (QWERTY layout) or the arrow keys |
| Look around | Mouse |
| Run | Shift |
| Jump | Space |
| Zoom in a little (hold) | C |
| Use what you aim at (terminal, cube, mat, code keypad), talk to an elf, to Benji or to the detective | E |
| Skip a cutscene (waking up, the collapse, Hollis's summons, the night's title) | Enter |
| Get out of the car (on arrival) | E |
| Get in the reindeer's car and go home (quota met, reindeer called) | E |
| Pause (resume, settings, menu) | Esc |
| Fullscreen | F11 |
| Go to the model room, and back (debug) | Shift + `` ` `` (top-left key, under Esc) |
| Meet today's quota at once (debug; also at the station and the terminal) | Shift + `\` |

**At the order terminal**:

| Action | Control |
|---|---|
| Order a cube | Click a button, or keys 2 to 5 |
| Call the reindeer (once the day's quota is met) | Click the button, or R |
| Close the terminal | Esc or E |

**At the arcade cabinet** (ELF EXPRESS '96):

| Action | Control |
|---|---|
| Start a run | Space or Enter |
| Change track | Left / Right, or A / D (Q / D on AZERTY) |
| Jump | Up, W (Z on AZERTY) or Space |
| Slide (or drop fast from a jump) | Down or S |
| Leave (a run in progress ends, its coins are paid) | Esc (or E between runs) |

**At the station**:

| Action | Control |
|---|---|
| Turn a slice | Left click on the cube + drag |
| Orbit the cube | Right click + drag (or drag beside the cube) |
| Zoom | Mouse wheel |
| Undo | Ctrl+Z |
| Hint: one move back toward solved (easy mode) | H, or the "Hint" button |
| Benji's help on the radio: which step, which moves (B again closes it) | B, or the "Ask Benji" button |
| Leave the station | E |
| Solve (debug) | `` ` `` (top-left key, under Esc) |

## Cubes

| Cube | Reward | Price to unlock |
|---|---|---|
| 2x2 | 10 gold | free |
| 3x3 | 50 gold | 30 gold |
| 4x4 | 200 gold | 150 gold |
| 5x5 | 1000 gold | 600 gold |

## The world

- **The warehouse**: corrugated steel walls, two halves (the cubes and the elves), a roll-up door stuck half open, steel
  columns and girders, pallet racks full of boxes, a forklift, the two conveyor belts and
  the station, the order terminal, a scrap bin, oil drums and a fire burning in one of
  them, hanging chains, exhaust fans in the walls (one is dying: it stops, then jerks
  back into motion with a clunk; another lets daylight in, and its blades' shadows sweep
  the floor), lockers (number 41 is open...), the "employee of the month" poster,
  a clock stopped at one minute to midnight, a dead Christmas tree, a string of Christmas
  lights, something big under a tarp, and "SANTA IS WATCHING" painted on the back wall.
  On the elves' side: four elf-sized workbenches, three-tier bunk beds (some taken), the
  days counted on the wall, pallets of presents, a quota board ("NO TALKING. NO STOPPING.
  NO LEAVING.") and "ELVES ONLY" painted on the floor.
- **Outside**: it snows! A forest of snowy pine trees, snowmen (aim at a carrot nose and
  press **E**: it falls off into the snow), a sleigh, lamp posts,
  Santa's mailbox, a frozen pond (with a hole in the ice), and footprints leaving the
  road... up to an abandoned elf hat.
- **The road**: snowbanks, red and white snow poles, a "SANTA'S WAREHOUSE" sign and a
  "beware of reindeer" sign.
- **The yard**: a wooden fence with Christmas lights, a wrought-iron gate with a code
  keypad, a security camera that follows you with its eye, and the guard's hut (someone is
  at the window... when you look from far away).

## Sounds

Every sound is made by synthesis, with no downloaded file, by `tools/generate_sounds.py`
(it needs Python 3 and numpy). To make them again or change them:

```
python3 tools/generate_sounds.py
```

Music box music ("Jingle Bells", public domain), footsteps on concrete and in the snow, a
fire, the wind outside, the hum of the warehouse, the heavy drone of the fans (and the dying one's clunk), the elves' footsteps, hammers
and whispers, conveyor belts, rubber strips flapping,
the terminal's beeps and printer, a cube crashing into the scrap bin, a buzzing lamp, the
cube's clicks, a victory chime, sleigh bells, the cutscene's typewriter and rumbles, the
car's engine, its door, the creaking gate, the keypad's beeps, the sliding mat, the
reindeer's departure (honk, boing, zoom and a little twinkling star), Benji's jumpscare
(a revolver's click, then clashing strings, a screech and a thump), the break corner's
90s dance loop (kick, claps, hats, a bouncy bass and synth stabs) with the arcade game's
coin, jump and crash bleeps, the runner of the first evening (running steps in the snow,
panting, a close breath), and the second morning's cutscene (a gasp, a body hitting the
floor, a heartbeat, a phone dialing S-A-N-T-A, ringing, a muffled voice on the line, and
the busy tone after the call), and the frightened elf who comes to the station (a sniffle,
and its sobbing as it walks away).

The sounds that last (hum, drones) stay easy on the ears, even with headphones: no strong
pure bass tone throbbing with a close neighbour (it presses on the ears), no high steady
whine (around 3 kHz, the ear is at its most sensitive), nothing below 30-40 Hz.

## Performance

The world is built in code from thousands of little boxes, cylinders and spheres. To keep
it light (`scripts/optimize.gd`):

- **Merged meshes**: once the warehouse, the yard and the outside are built, every piece
  that never moves is melted into a few big meshes (one per material, in squares of
  10 m), so there are far fewer draw calls. What moves (fan blades, chains, rubber strips,
  the gate's leaves, the mat, the security camera...) is merged on its own and still moves.
- **Frustum culling**: what is not in front of the camera is not drawn (the squares above
  keep this working; the forest is cut into squares of 35 m for the same reason).
- **Occlusion culling**: the walls of the warehouse and its stuck shutter hide what is
  behind them. Inside, the outside is not drawn; outside, the inside is not drawn
  (except what can be seen through the door and the hatches).
- **Distance culling**: small details (bolts, cubies, grille bars...) are not drawn beyond
  24 m, small texts beyond the distance where they could be read. What glows (bulbs,
  screens) is always drawn: in the dark, it is seen from afar.
- **Lights** fade out beyond 40 m, their shadows beyond 24 m. Tiny details cast no shadow,
  nor do the fire's flames (they would make it redraw its shadows on every frame).
  Inside, the sun's shadows use 2 cascades instead of 4.
- **Snow**: deep inside the warehouse, the snow outside stops falling (it cannot be seen).
- **Elves**: they look around only a few times a second, and their bodies are only
  animated while on screen.
- **Lamps and garland**: only what changed is sent to the renderer.

**Graphics quality** (Settings): *High* has everything; *Medium* turns off ambient
occlusion and uses 2 sun shadow cascades; *Low* also turns off the glow, uses hard,
smaller shadows, and draws the 3D at 70 % of the resolution (scaled up with AMD FSR).

## The model room

**Shift + `` ` ``** (while walking) leads to the model room, a bright room far away
from everything, where every character of the game stands on its own plinth: the elf
(as it is, carrying a present, staring late at night), the reindeer at its wheel and out of
its car (on its four legs), the snowman, the guard behind its window and out of it (in his
fancy black suit; he has the detailed body: real eyes with their whites, a nose, lips,
a jaw, fingers, and his hands folded in front of him like a bodyguard). The next rows hold the story's people, not in the game yet: **Santa
Claus** (dirty, patched, hunched, dragging an empty sack), **Mrs. Claus** (a long green
velvet dress, a red shawl, silver hair in a bun, gold spectacles, a lantern that really
glows), **Krampus** (the shaggy horned figure of the old Alpine tales: goat legs, glowing
eyes, a long tongue, bells, a chain, a birch switch, a wicker basket on his back),
**The Naughty List** (Santa's cursed book, open on its lectern: its rules on the left page,
names on the right one, some crossed out in red, the last one is yours; the list spills down
to the floor beside a tipped pot of red ink), a **chimney sweep** (sooty black coat, battered
top hat, his long brush over his shoulder), a **courier** (orange high-visibility jacket, cap,
a parcel from the North Pole), a **reporter** (yellow puffy parka, teal beanie and scarf, a
"24" microphone), the **lead investigator** (white t-shirt, long white hair), **Detective
Hollis** (long dark hair, a long white t-shirt, jeans, a flashlight and a notebook; in the
game on day 2) and five common
investigators (trench coats, a forensic suit, a flashlight, a camera, a clipboard, a coffee...).
The last row holds **Benji Pell** twice: calm, as he waits at the door, and armed, as he
jumps out the first day. In front of each plinth: its name and the function
that builds it; beside it, a ruler (from the plinth's top, a tick every 10 cm). The floor
has a line every meter. Shift + `` ` `` again: back to where you were.

To show a new model there, add a line to `_models()` in `scripts/model_room.gd`: its
name, where it comes from, and a function that builds it (its feet at the origin, facing
+Z). The room grows by itself (8 models in a row, then a new row behind). The story's
characters are built in `scripts/characters.gd` (Benji in `scripts/benji.gd`); a new common investigator is one more
line in `Characters.INVESTIGATORS` (its coat, skin, hair, hat, glasses, what it holds). It is only
built the first time you go there, and hidden while you are not in it: it costs nothing
to the game.

## Structure

```
project.godot
SUMMARY.md              A summary of the game and of how to work on it (for a new session)
scenes/menu.tscn        Main menu (the starting scene)
scenes/intro.tscn       Intro cutscene
scenes/main.tscn        The game
scripts/menu.gd         Main menu: floating cube, snow, buttons
scripts/intro.gd        The cutscene (drawn in code)
scripts/sound.gd        Sounds and music (autoload)
scripts/main.gd         The game: walk / solve modes, ordering and delivering cubes, UI, pause menu
scripts/arrival.gd      The morning ride by car (driven by a reindeer) and its departure
scripts/pickup.gd       The end of the day: the reindeer's car comes back to take the elf home
scripts/gate.gd         The fence, the gate, the code keypad, the mat, the guard's hut
scripts/keypad_ui.gd    The code keypad (on screen)
scripts/terminal_ui.gd  The order terminal's screen
scripts/party_corner.gd The break corner behind the terminal: a 90s party and its arcade cabinet
scripts/arcade_ui.gd    ELF EXPRESS '96, the cabinet's endless runner (drawn in code); its coins become gold
scripts/player.gd       The elf (first-person movement)
scripts/warehouse.gd    The warehouse (walls, belts, station, lamps, furniture...)
scripts/elf_crew.gd     The elves' crew: aisles, places, jobs, paths
scripts/elf.gd          One elf: walk, work, rest, carry, stare
scripts/outside.gd      The outside (snow, forest, scenery)
scripts/props.gd        The 3D models (racks, forklift, terminal, elves, bunk beds, car, reindeer, guard...)
scripts/optimize.gd     Merges still pieces into big meshes, hides far details, fades far lights
scripts/model_room.gd   The model room (Shift + `): every character on its plinth
scripts/characters.gd   The story's people (Santa, Mrs. Claus, Krampus, the guard, the investigators...), the Naughty List
scripts/benji.gd        Benji Pell at the door: his two models (calm, armed), the first day's jumpscare, his lines
scripts/runner.gd       Day 1, on the way to the car: someone runs at the elf in the dark (sounds only)
scripts/victim.gd       Day 2: the elf by the fire, and its collapse (posed by the cutscene's clock)
scripts/collapse.gd     Day 2's cutscene: the collapse, the shock, the phone call to Santa, one hour later
scripts/detective.gd    Day 2: Detective Hollis, over the body (flashlight, lines, walking); the night: behind the warehouse
scripts/witness.gd      Day 2: the frightened elf who comes to the station while you solve
scripts/dialogue_ui.gd  A conversation box with answers to choose (the frightened elf)
scripts/cube_coach.gd   Benji's radio: reads a cube, finds the step it is at, says how to do it (real moves)
scripts/house.gd        The elf's house, where every day begins (waking up in bed)
scripts/settings.gd     The player's settings (autoload)
scripts/settings_panel.gd  The "Settings" panel (menu and pause)
scripts/ui_style.gd     Shared style for buttons and panels
scripts/rubik_cube.gd   N x N cube (building, turning, "solved" detection)
scripts/game_state.gd   Money, unlocks, the day and its quota, save (autoload)
sounds/                 The sounds (.wav)
tools/generate_sounds.py  Makes the sounds
tools/check_coach.py    Checks Benji's advice on a simulated cube (a player following it solves random cubes)
tests/test_cube.gd      Tests: godot --headless --path . -s tests/test_cube.gd
```
