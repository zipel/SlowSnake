# Slow Snake

A Snake for Garmin watches that **only moves when you press**. It's a puzzle, not a test of speed: eat everything in the
room, leave by the hole, and stay as long as you grew. How deep can you get?

**[Play it in your browser](https://zipel.github.io/slowsnake/)**, with the same rooms and rules as on the watch.

![Three rooms: a green snake with the way out open, a Rock python and a mouse, and a long snake with a box, a blue stone and a mouse](docs/images/rooms.png)

- **One press, one step.** No clock. Put your arm down in the middle of a room and go on tomorrow.
- **You keep your length** from room to room, so your own body becomes the puzzle.
- **A blue stone** in every third room makes you short again, if you can reach it.
- **Boxes to push** from room 4, **a mouse** that moves when you move from room 7.
- **873 rooms**, each proven solvable for every length of snake. A daily run is the same for everyone.
- Two more snakes to unlock. No account, no internet, no ads, no permissions. Free.

## Controls

Arrows at the edge of the screen show where each button takes the snake right now.

| Button | In a room |
| --- | --- |
| Start | straight on |
| Up | up, or left |
| Down | down, or right |
| Back | one step back (nothing to take back: the way out) |
| Hold Up | pause |
| Tap | the side of the snake's head you tap |

## Watches

118 round watches with at least 128 KB for an app, from the fēnix 5 to the fēnix 9, with and without a touchscreen:
`manifest.xml` has the list. Not supported: watches whose screen isn't a full circle (Instinct, Venu Sq, Venu X1), the
Instinct 3 AMOLED (a round window covers part of the screen) and the Instinct Crossover (hands in front of it).

Status (2026-12-23): it runs in the Connect IQ simulator. It hasn't been tried on a real watch yet.

## Build and test

Needs the Connect IQ SDK 9.3 or newer and a developer key.

```
./build.sh                 build for the fēnix 8 47 mm
./build.sh run fr55        build and start in the simulator
./build.sh test            run the unit tests in the simulator
./build.sh demo            the game shows its rooms by itself
./build.sh release         the file to copy to a watch
```

## How it's made

- `source/`: `State.mc` (the rules of a room), `Run.mc` (which room comes next), `Rooms.mc` (the packed rooms), `Game.mc`
  (what a press does), `GameView.mc` and `Look.mc` (drawing and colours).
- `prototype/`: the same game in the browser, where the rules were worked out. Its solver, `tools/rooms.c`, tries every
  move and keeps only rooms that can be solved; `prototype/README.md` has more.
- `tools/pack-rooms.js` packs the rooms for the watch, and records what the prototype does. The unit tests check that the
  watch does exactly the same: 96 random games, step by step, and the choice of 144 rooms.
- `tools/make-watch-files.js` writes the build files and an icon of the right size for each watch.
