import Toybox.Lang;

// What a step would do.
enum Step {
    STEP_NO,
    STEP_GO,
    STEP_EAT,
    STEP_PUSH,
    STEP_SHORT,
    STEP_OUT,
    STEP_BREAK
}

enum Snake {
    GRASS_SNAKE,
    TWO_HEAD,
    ROCK_PYTHON
}

// One moment in a room. A step gives a new State and leaves the old one as it was, so steps back are simply the old ones.
class State {

    static const BASE = 3; // the shortest snake

    var body as Array<Number> = [] as Array<Number>; // cells from head to tail; what is still in the hole counts as on the hole
    var rocks as ByteArray = []b; // 1 for a rock, per cell
    var boxes as Array<Number> = [] as Array<Number>;
    var apples as Array<Number> = [] as Array<Number>;
    var mouse as Number = -1; // cell, or -1
    var mouseLooks as Number = 0;
    var stone as Number = -1; // the blue stone, or -1
    var hole as Number = 0; // where the snake came from
    var exit as Number = 0;
    var snake as Number = GRASS_SNAKE;
    var power as Boolean = false; // the snake's trick, once per room
    var moves as Number = 0;
    var out as Boolean = false;

    function initialize() {
    }

    private function copy() as State {
        var s = new State();
        s.body = body;
        s.rocks = rocks;
        s.boxes = boxes;
        s.apples = apples;
        s.mouse = mouse;
        s.mouseLooks = mouseLooks;
        s.stone = stone;
        s.hole = hole;
        s.exit = exit;
        s.snake = snake;
        s.power = power;
        s.moves = moves + 1;
        return s;
    }

    // Things left to eat.
    function left() as Number {
        return apples.size() + (mouse >= 0 ? 1 : 0);
    }

    private static function holds(list as Array<Number>, cell as Number) as Boolean {
        return list.indexOf(cell) >= 0;
    }

    // Free for a box or the mouse to go to.
    function isFree(cell as Number) as Boolean {
        return cell >= 0 && rocks[cell] == 0 && cell != exit && cell != stone
            && !holds(boxes, cell) && !holds(body, cell) && !holds(apples, cell);
    }

    // The first body cell that isn't under the head.
    private function neck() as Number {
        for (var i = 1; i < body.size(); i++) {
            if (body[i] != body[0]) {
                return body[i];
            }
        }
        return -1;
    }

    // The way the snake looks.
    function heading() as Number {
        return Board.towards(neck(), body[0]);
    }

    function look(direction as Number) as Step {
        var c = Board.next(body[0], direction);
        if (out || c < 0) {
            return STEP_NO;
        }
        if (rocks[c] != 0) {
            return snake == ROCK_PYTHON && power ? STEP_BREAK : STEP_NO;
        }
        if (c == exit) {
            return left() > 0 ? STEP_NO : STEP_OUT;
        }
        var i = body.indexOf(c);
        if (i >= 0 && (i < body.size() - 1 || c == neck())) {
            return STEP_NO; // only the tip of the tail moves away in time
        }
        if (holds(boxes, c)) {
            var to = Board.next(c, direction);
            return isFree(to) && to != mouse ? STEP_PUSH : STEP_NO;
        }
        if (c == stone && body.size() > BASE) {
            return STEP_SHORT;
        }
        return holds(apples, c) || c == mouse ? STEP_EAT : STEP_GO;
    }

    // The state after a step, or null if the step isn't allowed.
    function step(direction as Number) as State? {
        var what = look(direction);
        if (what == STEP_NO) {
            return null;
        }
        var c = Board.next(body[0], direction);
        var s = copy();
        if (what == STEP_OUT) {
            s.out = true;
        } else if (what == STEP_BREAK) {
            s.rocks = rocks.slice(null, null);
            s.rocks[c] = 0;
            s.power = false;
        } else if (what == STEP_PUSH) {
            s.boxes = boxes.slice(null, null);
            s.boxes[boxes.indexOf(c)] = Board.next(c, direction);
        } else if (what == STEP_EAT) {
            if (c == mouse) {
                s.mouse = -1;
            } else {
                s.apples = apples.slice(null, null);
                s.apples.remove(c);
            }
        }
        var keep = body.size() - 1; // the tail follows
        if (what == STEP_EAT) {
            keep = body.size(); // the tail stays where it is: one longer
        } else if (what == STEP_SHORT) {
            keep = BASE - 1;
            s.stone = -1;
        }
        var front = [c] as Array<Number>;
        front.addAll(body.slice(0, keep));
        s.body = front;
        if (s.mouse >= 0 && !s.out) {
            s.moveMouse();
        }
        return s;
    }

    // The mouse takes one step too, and turns round when its way is blocked.
    function moveMouse() as Void {
        var to = Board.next(mouse, mouseLooks);
        if (!isFree(to)) {
            mouseLooks = (mouseLooks + 2) % 4;
            to = Board.next(mouse, mouseLooks);
            if (!isFree(to)) {
                return;
            }
        }
        mouse = to;
    }

    // Where the mouse goes next if nothing gets in its way, or -1.
    function mouseNext() as Number {
        if (mouse < 0) {
            return -1;
        }
        var to = Board.next(mouse, mouseLooks);
        if (!isFree(to)) {
            to = Board.next(mouse, (mouseLooks + 2) % 4);
        }
        return isFree(to) ? to : -1;
    }

    function canMove() as Boolean {
        for (var d = 0; d < 4; d++) {
            if (look(d) != STEP_NO) {
                return true;
            }
        }
        return false;
    }

    // Two-head: the tail becomes the head.
    function canTurn() as Boolean {
        return snake == TWO_HEAD && power && !out;
    }

    function turnRound() as State? {
        if (!canTurn()) {
            return null;
        }
        var s = copy();
        s.power = false;
        s.body = body.reverse();
        return s;
    }

    // Numbers only, to keep a run in storage.
    function pack() as Array {
        var rows = [0, 0] as Array<Number>;
        for (var c = 0; c < Board.CELLS; c++) {
            if (rocks[c] != 0) {
                rows[c / 20] |= 1 << (c % 20);
            }
        }
        return [body, rows, boxes, apples, mouse, mouseLooks, stone, hole, exit, snake, power ? 1 : 0, moves];
    }

    static function unpack(a as Array) as State {
        var s = new State();
        var rows = a[1] as Array<Number>;
        s.rocks = new [Board.CELLS]b;
        for (var c = 0; c < Board.CELLS; c++) {
            s.rocks[c] = (rows[c / 20] >> (c % 20)) & 1;
        }
        s.body = a[0] as Array<Number>;
        s.boxes = a[2] as Array<Number>;
        s.apples = a[3] as Array<Number>;
        s.mouse = a[4] as Number;
        s.mouseLooks = a[5] as Number;
        s.stone = a[6] as Number;
        s.hole = a[7] as Number;
        s.exit = a[8] as Number;
        s.snake = a[9] as Number;
        s.power = (a[10] as Number) == 1;
        s.moves = a[11] as Number;
        return s;
    }
}
