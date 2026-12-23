import Toybox.Lang;

// The board: a 7 x 7 square with cut corners, 37 cells numbered row by row.
// Directions: 0 up, 1 right, 2 down, 3 left. The rules follow prototype/src/engine.js.
module Board {

    const CELLS = 37;
    const DX = [0, 1, 0, -1] as Array<Number>;
    const DY = [-1, 0, 1, 0] as Array<Number>;
    const ROW_LENGTH = [3, 5, 7, 7, 7, 5, 3] as Array<Number>;
    const ROW_START = [0, 3, 8, 15, 22, 29, 34] as Array<Number>;

    // Column and row of each cell, and its four neighbours (-1: off the board).
    var X as Array<Number> = [] as Array<Number>;
    var Y as Array<Number> = [] as Array<Number>;
    var NEXT as Array<Number> = [] as Array<Number>;

    function setUp() as Void {
        if (X.size() > 0) {
            return;
        }
        for (var y = 0; y < 7; y++) {
            var margin = (7 - ROW_LENGTH[y]) / 2;
            for (var x = margin; x < 7 - margin; x++) {
                X.add(x);
                Y.add(y);
            }
        }
        for (var c = 0; c < CELLS; c++) {
            for (var d = 0; d < 4; d++) {
                NEXT.add(at(X[c] + DX[d], Y[c] + DY[d]));
            }
        }
    }

    function at(x as Number, y as Number) as Number {
        if (y < 0 || y > 6) {
            return -1;
        }
        var margin = (7 - ROW_LENGTH[y]) / 2;
        return x < margin || x >= 7 - margin ? -1 : ROW_START[y] + x - margin;
    }

    function next(cell as Number, direction as Number) as Number {
        return NEXT[cell * 4 + direction];
    }

    // The direction from a cell to its neighbour.
    function towards(from as Number, to as Number) as Number {
        for (var d = 0; d < 4; d++) {
            if (next(from, d) == to) {
                return d;
            }
        }
        return 0;
    }

    // Rooms are stored once and shown in eight ways: quarter turns (turn & 3) and mirrored (turn & 4).
    function turnCell(cell as Number, turn as Number) as Number {
        var x = X[cell] - 3;
        var y = Y[cell] - 3;
        if ((turn & 4) != 0) {
            x = -x;
        }
        for (var i = 0; i < (turn & 3); i++) {
            var t = x;
            x = -y;
            y = t;
        }
        return at(x + 3, y + 3);
    }

    function turnDirection(direction as Number, turn as Number) as Number {
        var d = (turn & 4) != 0 && direction % 2 == 1 ? 4 - direction : direction;
        return (d + (turn & 3)) % 4;
    }
}
