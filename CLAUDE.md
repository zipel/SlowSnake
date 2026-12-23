# Slow Snake

Shared rules for all the owner's Garmin apps are in `../CLAUDE.md`, which Claude Code loads on its own. This file adds
what is specific to this app, and wins where the two differ. `README.md` describes the game, the controls and the build.

**This repo is public.** Keep personal details, business plans and notes about other developers out of every file and
commit message. The research behind the game stays outside the repo.

A free Connect IQ watch app (Monkey C), device app, 118 round watches, no permissions, no internet.

## Status (2026-12-23)

First version, 0.1. All 118 products build without warnings; the 50 unit tests pass in the simulator on the fēnix 8 47 mm
and the Forerunner 55; played by hand in the simulator on both. **Nothing has been tried on a real watch.** To find out
there:

- How long does a step take to draw? `Game.slow` drops the sliding when drawing takes over 70 ms.
- Does holding Up arrive as `KEY_MENU`, and does a sideways swipe arrive as Back?
- Is the text large enough, and are the MIP colours clear in daylight?

## Rules of the game live in two places

`prototype/src/engine.js` is the original, `source/State.mc` and `Run.mc` are the port. Change both, then:

    node prototype/tools/test.js && node prototype/tools/build.js && node tools/pack-rooms.js && ./build.sh test

`tools/pack-rooms.js` also writes `resources-test/`, which the unit tests compare against. The daily run is the same on every
watch only as long as the rooms and `Run.nextRoom` stay the same.

## Good to know

- Watches differ in three ways, all decided by the screen's width (`Look.mc`): AMOLED from 360 pixels, MIP with 64 colours
  up to 280, and the Forerunner 55 (208) with 8 colours, where the ground is drawn as outlines.
- The buttons Up and Down are only shown on watches that have them (`inputButtons`). Everything also works by touch.
- `GameDelegate` is a plain `InputDelegate`, so a tap arrives with its place on every watch.
- Back never traps anyone: with nothing to take back it opens the pause list, which has "Leave, keep run".
- A run is stored when a room starts and when the app closes, not on every step.
- Only one of the eight parts of the rooms is in memory. Don't loop over all of them in one go: the watchdog stops the app.
- A demo build shares the storage of the real app in the simulator, but doesn't write to it.
- The tests take about 30 seconds. After several runs the simulator stops answering: restart it.
- The browser version is online at https://zipel.github.io/slowsnake/, a copy of `prototype/index.html` in the
  zipel.github.io repository. After a change to the rules or rooms, put it there too, or the daily run differs.

## Not done yet

Steps back earned by walking, doors and keys, sound and vibration, more languages, store listing, Instinct and
rectangular watches.
