import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Test;
import Toybox.WatchUi;

// The watch has to play exactly like the browser prototype. tools/pack-rooms.js writes what the prototype does to
// resources-test/; ./build.sh test runs these in the simulator. Split up, as a long test trips the watchdog.
(:test)
module Vectors {

    function get(key as String) as Array {
        Board.setUp();
        return (WatchUi.loadResource(Rez.JsonData.Vectors) as Dictionary)[key] as Array;
    }

    function add(sum as Number, value as Number) as Number {
        return (sum * 31 + value + 100) % 1000003;
    }

    function addAll(sum as Number, list as Array<Number>) as Number {
        for (var i = 0; i < list.size(); i++) {
            sum = add(sum, list[i]);
        }
        return add(sum, -1);
    }

    function addState(sum as Number, s as State) as Number {
        sum = addAll(addAll(addAll(sum, s.body), s.boxes), s.apples);
        sum = add(add(sum, s.mouse), s.mouse < 0 ? 0 : s.mouseLooks);
        return add(add(add(add(sum, s.stone), s.power ? 1 : 0), s.moves), s.out ? 1 : 0);
    }

    // One recorded game: every state on the way has to match.
    function walk(logger as Logger, w as Array) as Boolean {
        Run.loadPart(w[0] as Number);
        var s = Rooms.enter(w[0] as Number, w[1] as Number, w[2] as Number, w[3] as Number) as State?;
        var steps = (w[4] as String).toCharArray();
        var sum = addState(1, s as State);
        for (var i = 0; i < steps.size(); i++) {
            s = steps[i] == 'T' ? (s as State).turnRound() : (s as State).step(steps[i].toNumber() - 48);
            if (s == null) {
                logger.error(("room " + w[0] + ": step " + i + " refused") as String);
                return false;
            }
            var ways = 0;
            for (var d = 0; d < 4; d++) {
                if (s.look(d) != STEP_NO) {
                    ways += 1 << d;
                }
            }
            sum = add(addState(sum, s), ways);
        }
        if (sum != w[5] as Number) {
            logger.error(("room " + w[0] + " turn " + w[1] + " length " + w[2] + " snake " + w[3] + ": " + sum + " instead of " + w[5]) as String);
            return false;
        }
        return true;
    }

    function walks(logger as Logger, part as Number) as Boolean {
        var all = get("walks");
        var good = true;
        for (var i = part; i < all.size(); i += 16) {
            good = walk(logger, all[i] as Array) && good;
        }
        return good;
    }

    function picks(logger as Logger, index as Number) as Boolean {
        var want = get("picks")[index] as Array<Number>;
        var run = new Run(want[0], GRASS_SNAKE, 0);
        for (var i = 1; i < want.size(); i++) {
            run.nextRoom();
            if (run.room * 8 + run.turn != want[i]) {
                logger.error(("seed " + want[0] + " room " + i + ": " + run.room + "/" + run.turn + " instead of " + want[i] / 8 + "/" + want[i] % 8) as String);
                return false;
            }
            run.length = run.number % 3 != 0 ? (run.length + 3 > 18 ? 18 : run.length + 3) : 3;
        }
        return true;
    }

    // All rooms of one part, turned: rocks, things and numbers.
    function rooms(logger as Logger, part as Number) as Boolean {
        var want = get("rooms") as Array<Number>;
        Rooms.load(part);
        var sum = 7;
        for (var r = Rooms.first(); r < Rooms.first() + Rooms.count(); r++) {
            var s = Rooms.enter(r, 5, 3, 0);
            for (var c = 0; c < Board.CELLS; c++) {
                sum = (sum * 31 + s.rocks[c] + 100) % 1000003;
            }
            for (var i = 0; i < s.boxes.size(); i++) {
                sum = add(sum, s.boxes[i]);
            }
            for (var i = 0; i < s.apples.size(); i++) {
                sum = add(sum, s.apples[i]);
            }
            sum = add(add(sum, s.mouse < 0 ? -1 : s.mouse * 4 + s.mouseLooks), s.stone);
            sum = add(add(add(sum, s.hole), s.exit), s.body[0]);
            sum = add(add(sum, Rooms.fewestMoves(r, 9)), Rooms.difficulty(r, 14));
        }
        if (sum != want[part]) {
            logger.error(("part " + part + ": " + sum + " instead of " + want[part]) as String);
        }
        return sum == want[part];
    }

    function solutions(logger as Logger, part as Number) as Boolean {
        Board.setUp();
        var all = WatchUi.loadResource(Rez.JsonData.Solutions) as Array<Array>;
        for (var i = part; i < all.size(); i += 8) {
            Run.loadPart(all[i][0] as Number);
            var stony = false;
            var s = Rooms.enter(all[i][0] as Number, i % 8, all[i][1] as Number, 0) as State?;
            stony = (s as State).stone >= 0;
            var steps = (all[i][2] as String).toCharArray();
            for (var j = 0; j < steps.size() && s != null; j++) {
                s = s.step(Board.turnDirection(steps[j].toNumber() - 48, i % 8));
            }
            if (s == null || !s.out || (stony && s.body.size() != State.BASE)) {
                logger.error(("room " + all[i][0] + " length " + all[i][1] + " doesn't end outside") as String);
                return false;
            }
        }
        return true;
    }
}

(:test)
function hashMatches(logger as Logger) as Boolean {
    var all = Vectors.get("hashes");
    for (var i = 0; i < all.size(); i++) {
        var v = all[i] as Array;
        var h = Run.hash(v[0] as Number, v[1] as Number, v[2] as Number).toString();
        if (!h.equals(v[3] as String)) {
            logger.error((h + " instead of " + v[3]) as String);
            return false;
        }
    }
    return true;
}

(:test)
function rooms0(logger as Logger) as Boolean {
    return Vectors.rooms(logger, 0);
}

(:test)
function rooms1(logger as Logger) as Boolean {
    return Vectors.rooms(logger, 1);
}

(:test)
function rooms2(logger as Logger) as Boolean {
    return Vectors.rooms(logger, 2);
}

(:test)
function rooms3(logger as Logger) as Boolean {
    return Vectors.rooms(logger, 3);
}

(:test)
function rooms4(logger as Logger) as Boolean {
    return Vectors.rooms(logger, 4);
}

(:test)
function rooms5(logger as Logger) as Boolean {
    return Vectors.rooms(logger, 5);
}

(:test)
function rooms6(logger as Logger) as Boolean {
    return Vectors.rooms(logger, 6);
}

(:test)
function rooms7(logger as Logger) as Boolean {
    return Vectors.rooms(logger, 7);
}

(:test)
function picks0(logger as Logger) as Boolean {
    return Vectors.picks(logger, 0);
}

(:test)
function picks1(logger as Logger) as Boolean {
    return Vectors.picks(logger, 1);
}

(:test)
function picks2(logger as Logger) as Boolean {
    return Vectors.picks(logger, 2);
}

(:test)
function picks3(logger as Logger) as Boolean {
    return Vectors.picks(logger, 3);
}

(:test)
function picks4(logger as Logger) as Boolean {
    return Vectors.picks(logger, 4);
}

(:test)
function picks5(logger as Logger) as Boolean {
    return Vectors.picks(logger, 5);
}

(:test)
function walks0(logger as Logger) as Boolean {
    return Vectors.walks(logger, 0);
}

(:test)
function walks1(logger as Logger) as Boolean {
    return Vectors.walks(logger, 1);
}

(:test)
function walks2(logger as Logger) as Boolean {
    return Vectors.walks(logger, 2);
}

(:test)
function walks3(logger as Logger) as Boolean {
    return Vectors.walks(logger, 3);
}

(:test)
function walks4(logger as Logger) as Boolean {
    return Vectors.walks(logger, 4);
}

(:test)
function walks5(logger as Logger) as Boolean {
    return Vectors.walks(logger, 5);
}

(:test)
function walks6(logger as Logger) as Boolean {
    return Vectors.walks(logger, 6);
}

(:test)
function walks7(logger as Logger) as Boolean {
    return Vectors.walks(logger, 7);
}

(:test)
function walks8(logger as Logger) as Boolean {
    return Vectors.walks(logger, 8);
}

(:test)
function walks9(logger as Logger) as Boolean {
    return Vectors.walks(logger, 9);
}

(:test)
function walks10(logger as Logger) as Boolean {
    return Vectors.walks(logger, 10);
}

(:test)
function walks11(logger as Logger) as Boolean {
    return Vectors.walks(logger, 11);
}

(:test)
function walks12(logger as Logger) as Boolean {
    return Vectors.walks(logger, 12);
}

(:test)
function walks13(logger as Logger) as Boolean {
    return Vectors.walks(logger, 13);
}

(:test)
function walks14(logger as Logger) as Boolean {
    return Vectors.walks(logger, 14);
}

(:test)
function walks15(logger as Logger) as Boolean {
    return Vectors.walks(logger, 15);
}

(:test)
function solutions0(logger as Logger) as Boolean {
    return Vectors.solutions(logger, 0);
}

(:test)
function solutions1(logger as Logger) as Boolean {
    return Vectors.solutions(logger, 1);
}

(:test)
function solutions2(logger as Logger) as Boolean {
    return Vectors.solutions(logger, 2);
}

(:test)
function solutions3(logger as Logger) as Boolean {
    return Vectors.solutions(logger, 3);
}

(:test)
function solutions4(logger as Logger) as Boolean {
    return Vectors.solutions(logger, 4);
}

(:test)
function solutions5(logger as Logger) as Boolean {
    return Vectors.solutions(logger, 5);
}

(:test)
function solutions6(logger as Logger) as Boolean {
    return Vectors.solutions(logger, 6);
}

(:test)
function solutions7(logger as Logger) as Boolean {
    return Vectors.solutions(logger, 7);
}

// A run comes back from storage as it was.
(:test)
function runIsKept(logger as Logger) as Boolean {
    Board.setUp();
    var run = new Run(42, TWO_HEAD, 0);
    for (var i = 0; i < 6; i++) {
        run.nextRoom();
    }
    var s = run.enter();
    var again = State.unpack(s.pack());
    var copy = Run.unpack(run.pack());
    var before = Vectors.addState(1, s);
    for (var c = 0; c < Board.CELLS; c++) {
        if (s.rocks[c] != again.rocks[c]) {
            return false;
        }
    }
    copy.nextRoom();
    run.nextRoom();
    return before == Vectors.addState(1, again) && again.snake == TWO_HEAD && copy.room == run.room && copy.turn == run.turn;
}

// Random presses through every screen, drawing as it goes: nothing may crash, and the numbers have to make sense.
(:test)
module Presses {

    function play(logger as Logger, seed as Number) as Boolean {
        Board.setUp();
        Math.srand(seed * 7919 + 1);
        var game = new Game();
        game.keeps = false;
        game.cleared = 60;
        game.snake = seed % 3;
        var size = {:width => 120, :height => 120};
        var bitmap = null as Graphics.BufferedBitmap?;
        if ((Graphics has :createBufferedBitmap) && (Graphics has :ResourceReference) && (Graphics.ResourceReference has :get)) {
            bitmap = Graphics.createBufferedBitmap(size).get() as Graphics.BufferedBitmap;
        } else {
            bitmap = new Graphics.BufferedBitmap(size);
        }
        var dc = bitmap.getDc();
        var view = new GameView(game);
        view.onLayout(dc);
        var buttons = [:up, :start, :down, :back, :menu] as Array<Symbol>;
        var modes = 0;
        for (var i = 0; i < 260; i++) {
            if (i % 65 == 0) { // from here on in a later room, with everything in it
                var run = new Run(seed * 100 + i, game.snake, 0);
                run.number = 2 + (seed * 5 + i / 13) % 24;
                run.length = 3 + (seed + i) % 16;
                run.nextRoom();
                game.run = run;
                game.state = run.enter();
                game.history = [] as Array<State>;
                game.mode = MODE_PLAY;
            }
            var button = buttons[Math.rand() % (Math.rand() % 4 == 0 ? 5 : 3)];
            if (game.mode == MODE_MENU && button == :back) {
                button = :start;
            } else if (game.mode == MODE_PAUSE && button == :start && game.selected == game.pauseItems().size() - 1) {
                button = :up; // not "Leave": that ends the test
            }
            if (!game.press(button)) {
                logger.error("a press was handed to the watch");
                return false;
            }
            modes |= 1 << (game.mode as Number);
            if (i % 3 == 0) {
                view.onUpdate(dc);
            }
            var run = game.run;
            var s = game.state;
            if (run != null && s != null && (run.backs < 0 || run.backs > 9 || run.length > 18 || s.body.size() < 3 || game.history.size() > 9)) {
                logger.error(("backs " + run.backs + " length " + run.length + " body " + s.body.size()) as String);
                return false;
            }
        }
        game.stopTimer();
        logger.debug(("screens seen: " + modes) as String);
        return true;
    }
}

(:test)
function presses0(logger as Logger) as Boolean {
    return Presses.play(logger, 0);
}

(:test)
function presses1(logger as Logger) as Boolean {
    return Presses.play(logger, 1);
}

(:test)
function presses2(logger as Logger) as Boolean {
    return Presses.play(logger, 2);
}

(:test)
function presses3(logger as Logger) as Boolean {
    return Presses.play(logger, 3);
}

(:test)
function presses4(logger as Logger) as Boolean {
    return Presses.play(logger, 4);
}

(:test)
function presses5(logger as Logger) as Boolean {
    return Presses.play(logger, 5);
}

(:test)
function presses6(logger as Logger) as Boolean {
    return Presses.play(logger, 6);
}

(:test)
function presses7(logger as Logger) as Boolean {
    return Presses.play(logger, 7);
}

(:test)
function presses8(logger as Logger) as Boolean {
    return Presses.play(logger, 8);
}

(:test)
function presses9(logger as Logger) as Boolean {
    return Presses.play(logger, 9);
}
