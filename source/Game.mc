import Toybox.Application;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

enum Mode {
    MODE_MENU,
    MODE_PLAY,
    MODE_PAUSE,
    MODE_OVER,
    MODE_SNAKES,
    MODE_HELP
}

enum Movement {
    MOVE_NONE,
    MOVE_STEP, // one square
    MOVE_BACK, // one step back
    MOVE_BUMP, // that way is blocked
    MOVE_SINK, // down the hole
    MOVE_TITLE, // the number of the next room
    MOVE_STUCK // no way on and no steps back left
}

// What happens on which press. GameView draws it, GameDelegate passes on buttons and taps.
class Game {

    // Rooms to clear, over all runs, before a snake can be chosen.
    static const SNAKE_AT = [0, 15, 45] as Array<Number>;
    static const MENU = [Rez.Strings.Play, Rez.Strings.DailyRun, Rez.Strings.Snakes, Rez.Strings.HowToPlay] as Array<ResourceId>;

    var mode as Mode = MODE_MENU;
    var selected as Number = 0;
    var run as Run?;
    var state as State?;
    var history as Array<State> = [] as Array<State>;
    var oldSkin as Array<Number>?; // the body before the blue stone
    var keeps as Boolean = true; // the demo and the tests don't keep their runs
    var tip as Symbol?; // shown once with a room's number: :first, :stone, :box or :mouse

    // The end of a run.
    var gaveUp as Boolean = false;
    var record as Boolean = false;
    var clearedBefore as Number = 0;

    // Kept between runs.
    var deepest as Number = 0;
    var cleared as Number = 0;
    var snake as Number = GRASS_SNAKE;
    var day as Number = 0;
    var dayDeepest as Number = 0;
    private var _seen as Array<String> = [] as Array<String>;

    // The movement on the screen.
    var movement as Movement = MOVE_NONE;
    var from as State?;
    var direction as Number = 0;
    var slow as Boolean = false; // set by the view when drawing takes long: then things don't slide
    private var _started as Number = 0;
    private var _length as Number = 1;
    private var _timer as Timer.Timer = new Timer.Timer();

    function initialize() {
        var kept = Application.Storage.getValue("kept") as Array?;
        if (kept != null) {
            deepest = kept[0] as Number;
            cleared = kept[1] as Number;
            snake = kept[2] as Number;
            day = kept[3] as Number;
            dayDeepest = kept[4] as Number;
            _seen = kept[5] as Array<String>;
        }
        // A run that was left goes on where it was.
        var left = Application.Storage.getValue("run") as Array?;
        if (left != null) {
            run = Run.unpack(left[0] as Array);
            state = State.unpack(left[1] as Array);
            var old = left[2] as Array<Array>;
            for (var i = 0; i < old.size(); i++) {
                history.add(State.unpack(old[i]));
            }
            mode = MODE_PLAY;
        }
    }

    function keep() as Void {
        if (!keeps) {
            return;
        }
        Application.Storage.setValue("kept", [deepest, cleared, snake, day, dayDeepest, _seen] as Array<Application.Storage.ValueType>);
    }

    // Called when a room starts and when the game closes, not on every step.
    function keepRun() as Void {
        if (!keeps) {
            return;
        }
        var r = run;
        var s = state;
        if (r == null || s == null || (mode != MODE_PLAY && mode != MODE_PAUSE)) {
            Application.Storage.deleteValue("run");
            return;
        }
        if (s.out) { // closed on the way down the hole
            r.cleared(s);
            goDown();
            r = run as Run;
            s = state as State;
        }
        var old = [] as Array<Array>;
        for (var i = 0; i < history.size(); i++) {
            old.add(history[i].pack());
        }
        Application.Storage.setValue("run", [r.pack(), s.pack(), old] as Array<Application.Storage.ValueType>);
    }

    static function today() as Number {
        var d = Time.Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        return d.year * 10000 + (d.month as Number) * 100 + d.day;
    }

    function isOpen(index as Number) as Boolean {
        return cleared >= SNAKE_AT[index];
    }

    // ---- a run ------------------------------------------------------------------------------------------------------

    private function begin(daily as Boolean) as Void {
        var date = daily ? today() : 0;
        if (!daily) {
            Math.srand(System.getTimer() + Time.now().value());
        }
        run = new Run(daily ? date : Math.rand() & 0x7FFFFFFF, snake, date);
        goDown();
        showRoom();
    }

    // Sets up the next room.
    private function goDown() as Void {
        var r = run as Run;
        r.nextRoom();
        state = r.enter();
        history = [] as Array<State>;
        oldSkin = null;
        mode = MODE_PLAY;
    }

    private function showRoom() as Void {
        var s = state as State;
        tip = null;
        if ((run as Run).number == 1 && isNew("first")) {
            tip = :first;
        } else if (s.stone >= 0 && isNew("stone")) {
            tip = :stone;
        } else if (s.boxes.size() > 0 && isNew("box")) {
            tip = :box;
        } else if (s.mouse >= 0 && isNew("mouse")) {
            tip = :mouse;
        }
        keepRun();
        move(MOVE_TITLE, 700, null);
    }

    // For Demo: a room of its choice, with its tip.
    (:demo)
    function showDemo(room as State, number as Number) as Void {
        keeps = false;
        var r = new Run(1, room.snake, 0);
        r.number = number;
        run = r;
        state = room;
        history = [] as Array<State>;
        oldSkin = null;
        mode = MODE_PLAY;
        tip = number == 3 ? :stone : (number == 4 ? :box : (number == 7 ? :mouse : null));
        move(MOVE_TITLE, 700, null);
    }

    private function isNew(key as String) as Boolean {
        if (_seen.indexOf(key) >= 0) {
            return false;
        }
        _seen.add(key);
        keep();
        return true;
    }

    function step(way as Number) as Void {
        var s = state as State;
        var what = s.look(way);
        direction = way;
        if (what == STEP_NO) {
            move(MOVE_BUMP, 120, null);
            return;
        }
        remember(s);
        state = s.step(way);
        oldSkin = what == STEP_SHORT ? s.body : null;
        if (what == STEP_OUT) {
            move(MOVE_SINK, 160 + 20 * s.body.size(), s);
        } else {
            move(MOVE_STEP, 100, s);
        }
    }

    // For steps back.
    private function remember(s as State) as Void {
        history.add(s);
        if (history.size() > Run.MAX_BACKS) {
            history = history.slice(1, null);
        }
    }

    function isStuck() as Boolean {
        return !(state as State).canMove();
    }

    private function stepBack() as Void {
        var r = run as Run;
        if (history.size() == 0 || r.backs == 0) {
            pause(); // nothing to take back: Back leads out, as everywhere on the watch
            return;
        }
        var s = state;
        state = history[history.size() - 1];
        history = history.slice(0, history.size() - 1);
        r.backs--;
        oldSkin = null;
        move(MOVE_BACK, 80, s);
    }

    private function turnRound() as Void {
        var s = (state as State).turnRound();
        if (s != null) {
            remember(state as State);
            state = s;
            oldSkin = null;
        }
        mode = MODE_PLAY;
        WatchUi.requestUpdate();
    }

    private function finish(byChoice as Boolean) as Void {
        var r = run as Run;
        gaveUp = byChoice;
        record = r.number > deepest;
        clearedBefore = cleared;
        cleared += r.number - 1;
        if (record) {
            deepest = r.number;
        }
        if (r.day != 0) {
            if (day != r.day) {
                day = r.day;
                dayDeepest = 0;
            }
            if (r.number > dayDeepest) {
                dayDeepest = r.number;
            }
        }
        mode = MODE_OVER;
        keep();
        keepRun();
        Rooms.unload();
        WatchUi.requestUpdate();
    }

    private function pause() as Void {
        mode = MODE_PAUSE;
        selected = 0;
        WatchUi.requestUpdate();
    }

    function pauseItems() as Array<ResourceId> {
        var items = [Rez.Strings.GoOn] as Array<ResourceId>;
        if ((state as State).canTurn()) {
            items.add(Rez.Strings.TurnRound);
        }
        items.addAll([Rez.Strings.GiveUp, Rez.Strings.Leave] as Array<ResourceId>);
        return items;
    }

    // ---- buttons and taps -------------------------------------------------------------------------------------------

    // :up, :down, :start, :back or :menu. False hands the press to the watch: Back in the menu leaves the game.
    function press(button as Symbol) as Boolean {
        switch (mode) {
            case MODE_MENU:
                if (button == :back) {
                    return false;
                }
                list(button, MENU.size());
                break;
            case MODE_SNAKES:
                if (button == :back || button == :menu) {
                    show(MODE_MENU, 2);
                } else {
                    list(button, SNAKE_AT.size());
                }
                break;
            case MODE_HELP:
                show(MODE_MENU, 3);
                break;
            case MODE_PAUSE:
                if (button == :back || button == :menu) {
                    show(MODE_PLAY, 0);
                } else {
                    list(button, pauseItems().size());
                }
                break;
            case MODE_OVER:
                if (button == :start) {
                    begin((run as Run).day != 0);
                } else if (button == :back || button == :menu) {
                    show(MODE_MENU, 0);
                }
                break;
            default:
                pressInRoom(button);
        }
        return true;
    }

    private function show(next as Mode, item as Number) as Void {
        mode = next;
        selected = item;
        WatchUi.requestUpdate();
    }

    private function list(button as Symbol, size as Number) as Void {
        if (button == :up) {
            selected = (selected + size - 1) % size;
        } else if (button == :down) {
            selected = (selected + 1) % size;
        } else if (button == :start) {
            choose(selected);
            return;
        }
        WatchUi.requestUpdate();
    }

    // A row of the list on the screen.
    function choose(item as Number) as Void {
        selected = item;
        if (mode == MODE_MENU) {
            if (item < 2) {
                begin(item == 1);
            } else {
                show(item == 2 ? MODE_SNAKES : MODE_HELP, item == 2 ? snake : 0);
            }
        } else if (mode == MODE_SNAKES) {
            if (isOpen(item)) {
                snake = item;
                keep();
                show(MODE_MENU, 0);
            } else {
                WatchUi.requestUpdate();
            }
        } else if (mode == MODE_PAUSE) {
            var what = pauseItems()[item];
            if (what == Rez.Strings.TurnRound) {
                turnRound();
            } else if (what == Rez.Strings.GiveUp) {
                finish(true);
            } else if (what == Rez.Strings.Leave) {
                keepRun();
                System.exit();
            } else {
                show(MODE_PLAY, 0);
            }
        }
    }

    private function pressInRoom(button as Symbol) as Void {
        if (skip()) {
            return;
        }
        if (button == :back) {
            stepBack();
        } else if (button == :menu) {
            pause();
        } else if (isStuck()) {
            if (button == :start) {
                turnRound();
            }
        } else {
            step(wayOf(button));
        }
    }

    // Three buttons are enough: Start goes straight on, Up is up or left, Down is down or right.
    function wayOf(button as Symbol) as Number {
        var way = (state as State).heading();
        if (button == :start) {
            return way;
        }
        if (way % 2 == 1) {
            return button == :up ? 0 : 2;
        }
        return button == :up ? 3 : 1;
    }

    // A new press never waits for a movement to end. While the number of a room shows, it only skips that.
    function skip() as Boolean {
        var wasTitle = movement == MOVE_TITLE || movement == MOVE_SINK || movement == MOVE_STUCK;
        settle();
        return wasTitle;
    }

    // ---- movements --------------------------------------------------------------------------------------------------

    private function move(kind as Movement, ms as Number, before as State?) as Void {
        movement = kind;
        from = before;
        _started = System.getTimer();
        _length = slow && kind != MOVE_TITLE && kind != MOVE_STUCK ? 1 : ms;
        _timer.start(method(:onFrame), 50, true);
        WatchUi.requestUpdate();
    }

    // How far the movement is, 0 to 1.
    function progress() as Float {
        var p = (System.getTimer() - _started).toFloat() / _length;
        return p > 1.0 ? 1.0 : p;
    }

    function onFrame() as Void {
        if (progress() < 1.0) {
            WatchUi.requestUpdate();
        } else if (movement == MOVE_TITLE && tip != null) {
            _timer.stop(); // a tip stays until a press
            WatchUi.requestUpdate();
        } else {
            settle();
        }
    }

    private function settle() as Void {
        var was = movement;
        if (was == MOVE_NONE) {
            return;
        }
        movement = MOVE_NONE;
        _timer.stop();
        if (was == MOVE_SINK) {
            (run as Run).cleared(state as State);
            goDown();
            showRoom();
        } else if (was == MOVE_STUCK) {
            finish(false);
        } else if (was == MOVE_STEP && isStuck() && (run as Run).backs == 0 && !(state as State).canTurn()) {
            move(MOVE_STUCK, 900, null);
        }
        WatchUi.requestUpdate();
    }

    function stopTimer() as Void {
        _timer.stop();
    }
}
