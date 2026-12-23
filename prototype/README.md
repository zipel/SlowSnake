# Slow Snake: browser prototype

First version 2026-12-23. It was made to answer one question before any watch code: **is it fun?** The rules, the rooms and
the solver still live here, and the watch app is checked against them.

Play it at https://zipel.github.io/slowsnake/, or open `index.html` (one file, no server needed). It loads nothing from
other sites and keeps a run only in the browser.

## What to find out

1. After ten minutes, do you want one more run?
2. Is it clear without reading what the blue stone does, and is it fun to work out how to reach it?
3. Do the buttons feel right: Start straight on, Up is up or left, Down is down or right, Back takes a step back?
4. Do the rooms feel different from each other after ten of them?

## Rules in short

- 37 squares. One press, one step. Eat all, then leave by the hole. You keep your length in the next room (18 at most).
- The score is the room you reach. There are no points and no questions between rooms.
- Every third room has a blue stone. Crossing it makes the snake short again (3), once.
- Five steps back at the start, one more per room, one more for the fewest moves, nine at most. Stuck with none left ends
  the run.
- New things: the blue stone in room 3, boxes from room 4, a mouse from room 7, all together from room 9. The mouse moves
  when you move; the pink dot is its next step.
- Snakes: Grass snake, Two-head (15 rooms cleared in total, turns round once a room), Rock python (45, breaks one rock a
  room).
- The daily run uses the date as its seed. The run is kept after every step.

Not in it yet: steps back earned by walking, doors and keys, sound and vibration.

## Files

- `src/engine.js`: the rules, no drawing. The watch app follows this file (`../source/State.mc`, `Run.mc`).
- `src/game.js`: screens, drawing and input, on 454 x 454 pixels. `src/page.html`: the page around it.
- `src/rooms.js`: 873 rooms, 320 of them with a blue stone. Each is solvable for every snake length from 3 to 18, and each
  stone room has a route that eats everything, crosses the stone last and gets out short.
- `tools/make-rooms.js` makes the rooms with `tools/rooms.c` (about 40 seconds on 10 cores); `tools/test.js` checks the
  rules and replays all 19,088 solutions; `tools/simulate.js` lets computer players play whole runs; `tools/build.js`
  writes `index.html`.

After a change in `src/`: `node tools/test.js && node tools/build.js`, then `node ../tools/pack-rooms.js` for the watch.
To put a new version online, copy `index.html` and `preview.png` (the picture for shared links, made from
`tools/preview.html`) to `slowsnake/` in the zipel.github.io repository.

## Changes after the owner's tests

- 2026-12-23: the screen after a room wasn't understood. "Go on" and "Shed", each with an arrow to its button, looked like
  "next room" and "replay this one". Reworded to "Keep growing" and "Save 21 points".
- 2026-12-23: "saved" and "unsaved" points weren't understood either, so the rule went, not just the words. No points any
  more: the score is the room, and getting short again happens on the board, with the blue stone.

## Tuning (computer players, 2026-12-23)

Middle results over 60 runs. The stone matters; crossing it early or late makes little difference.

| Player | Never uses the stone | Uses it early | After the last bite |
| --- | --- | --- | --- |
| Weak | room 7 | room 10 | room 10 |
| Better | room 10 | room 18 | room 17 |

A room takes 20 to 25 steps. People will differ from these numbers.
