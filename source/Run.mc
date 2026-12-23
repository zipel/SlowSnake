import Toybox.Lang;

// One run: which room comes next, how long the snake is and how many steps back are left.
class Run {

    static const MAX_LENGTH = 18; // the longest snake that goes into a room
    static const START_BACKS = 5;
    static const MAX_BACKS = 9;
    static const STONE_EVERY = 3;

    var seed as Number;
    var snake as Number;
    var day as Number; // 20261223 for a daily run, else 0
    var number as Number = 0; // the room the snake is in, counted from 1
    var length as Number = State.BASE;
    var backs as Number = START_BACKS;
    var used as Array<Number> = [] as Array<Number>;
    var room as Number = -1;
    var turn as Number = 0;
    var fewest as Boolean = false; // the last room was cleared in the fewest moves

    function initialize(seed as Number, snake as Number, day as Number) {
        self.seed = seed;
        self.snake = snake;
        self.day = day;
    }

    // The same on every watch and in the prototype: 32 bits, never negative.
    static function hash(a as Number, b as Number, c as Number) as Long {
        var values = [a, b, c] as Array<Number>;
        var h = 2166136261l;
        for (var i = 0; i < 3; i++) {
            h = ((h ^ values[i]) * 16777619l) & 0xFFFFFFFFl;
            h = h ^ (h >> 13);
            h = (h * 1540483477l) & 0xFFFFFFFFl;
            h = h ^ (h >> 15);
        }
        return h;
    }

    static function hasStone(n as Number) as Boolean {
        return n % STONE_EVERY == 0;
    }

    // New things come one at a time: the blue stone in room 3, boxes in room 4, a mouse in room 7.
    static function kindFor(seed as Number, n as Number) as Number {
        if (n <= 3) {
            return 0;
        }
        if (n == 4) {
            return 1;
        }
        if (n == 7) {
            return 2;
        }
        var kinds = [0, 1, 2, 3, 3] as Array<Number>;
        var many = n < 7 ? 2 : (n < 9 ? 3 : 5);
        return kinds[(hash(seed, n, 77) % many).toNumber()];
    }

    // The same seed, room number and length always lead to the same room. Deeper is harder, and so is a longer snake.
    function nextRoom() as Void {
        number++;
        var target = 5000 * (number - 1) + 2200 * (length - State.BASE);
        if (target > 95000) {
            target = 95000;
        }
        var kinds = [kindFor(seed, number), 1, 0, 2, 3] as Array<Number>;
        var best = -1;
        for (var k = 0; k < kinds.size() && best < 0; k++) {
            Rooms.load(kinds[k] + (hasStone(number) ? 4 : 0));
            var last = Rooms.first() + Rooms.count();
            var bestScore = 0;
            for (var r = Rooms.first(); r < last; r++) {
                if (used.indexOf(r) >= 0 || (number == 1 && Rooms.food(r) > 2)) {
                    continue;
                }
                var off = Rooms.difficulty(r, length) * 10000 - target;
                var score = (off < 0 ? -off : off) + (hash(seed, number, r) % 1000).toNumber() * 22;
                if (best < 0 || score < bestScore) {
                    bestScore = score;
                    best = r;
                }
            }
        }
        room = best;
        used.add(best);
        turn = (hash(seed, number, 5) % 8).toNumber();
    }

    // Needs nextRoom's part of the rooms, so it's called right after it.
    function enter() as State {
        return Rooms.enter(room, turn, length, snake);
    }

    // The snake is out: it keeps its length and gets steps back.
    function cleared(state as State) as Void {
        loadPart(room);
        fewest = state.moves <= Rooms.fewestMoves(room, length);
        backs += fewest ? 2 : 1;
        if (backs > MAX_BACKS) {
            backs = MAX_BACKS;
        }
        length = state.body.size() > MAX_LENGTH ? MAX_LENGTH : state.body.size();
    }

    // Loads the part of the rooms that has this one.
    static function loadPart(room as Number) as Void {
        for (var p = 0; p < 8; p++) {
            Rooms.load(p);
            if (room >= Rooms.first() && room < Rooms.first() + Rooms.count()) {
                return;
            }
        }
    }

    function pack() as Array {
        return [seed, snake, day, number, length, backs, used.slice(null, null), room, turn];
    }

    static function unpack(a as Array) as Run {
        var run = new Run(a[0] as Number, a[1] as Number, a[2] as Number);
        run.number = a[3] as Number;
        run.length = a[4] as Number;
        run.backs = a[5] as Number;
        run.used = a[6] as Array<Number>;
        run.room = a[7] as Number;
        run.turn = a[8] as Number;
        return run;
    }
}
