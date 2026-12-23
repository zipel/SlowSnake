import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

// Draws the game. All sizes come from a 454 pixel screen (u) and are scaled to the watch.
class GameView extends WatchUi.View {

    private const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const MIDDLE_LEFT = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
    private const SNAKE_NAMES = [Rez.Strings.GrassSnake, Rez.Strings.TwoHead, Rez.Strings.RockPython] as Array<ResourceId>;
    private const SNAKE_TRICKS = [Rez.Strings.NoTricks, Rez.Strings.TurnsRound, Rez.Strings.BreaksRock] as Array<ResourceId>;

    private var _game as Game;
    private var _look as Look;
    private var _middle as Number = 0;
    private var _cell as Number = 0;
    private var _scale as Float = 1.0;
    private var _hints as Array<WatchUi.Drawable> = [];
    private var _hasUp as Boolean = false;
    private var _hasDown as Boolean = false;
    private var _small as Graphics.FontDefinition = Graphics.FONT_XTINY;
    private var _row as Graphics.FontDefinition = Graphics.FONT_TINY;
    private var _title as Graphics.FontDefinition = Graphics.FONT_MEDIUM;
    // First row and distance of the list on the screen, for taps.
    private var _listTop as Number = 0;
    private var _listStep as Number = 1;

    function initialize(game as Game) {
        View.initialize();
        _game = game;
        var settings = System.getDeviceSettings();
        _look = new Look(settings.screenWidth);
        _hasUp = (settings.inputButtons & System.BUTTON_INPUT_UP) != 0;
        _hasDown = (settings.inputButtons & System.BUTTON_INPUT_DOWN) != 0;
    }

    function onLayout(dc as Graphics.Dc) as Void {
        var width = dc.getWidth();
        _middle = width / 2;
        _scale = width / 454.0;
        _cell = u(48);
        _hints = Rez.Layouts.Hints(dc);
        _small = fontUnder(u(38));
        _row = fontUnder(u(46));
        _title = fontUnder(u(66));
    }

    function onHide() as Void {
        _game.keepRun();
        _game.stopTimer();
    }

    private function u(value as Numeric) as Number {
        return Math.round(value * _scale).toNumber();
    }

    // The largest text font that isn't higher than this.
    private function fontUnder(height as Number) as Graphics.FontDefinition {
        var fonts = [Graphics.FONT_LARGE, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL, Graphics.FONT_TINY] as Array<Graphics.FontDefinition>;
        for (var i = 0; i < fonts.size(); i++) {
            if (Graphics.getFontHeight(fonts[i]) <= height) {
                return fonts[i];
            }
        }
        return Graphics.FONT_XTINY;
    }

    private function x(cell as Number) as Number {
        return _middle + (Board.X[cell] - 3) * _cell;
    }

    private function y(cell as Number) as Number {
        return _middle + (Board.Y[cell] - 3) * _cell;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var started = System.getTimer();
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        switch (_game.mode) {
            case MODE_MENU:
                drawMenu(dc);
                break;
            case MODE_PAUSE:
                drawPause(dc);
                break;
            case MODE_OVER:
                drawOver(dc);
                break;
            case MODE_SNAKES:
                drawSnakes(dc);
                break;
            case MODE_HELP:
                drawHelp(dc);
                break;
            default:
                if (_game.movement == MOVE_TITLE) {
                    drawRoomTitle(dc);
                } else {
                    drawRoom(dc);
                    _game.slow = System.getTimer() - started > 70;
                }
        }
    }

    // ---- simple shapes ----------------------------------------------------------------------------------------------

    private function disc(dc as Graphics.Dc, cx as Number, cy as Number, r as Number, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, r);
    }

    private function slab(dc as Graphics.Dc, left as Number, top as Number, w as Number, h as Number, r as Number, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(left, top, w, h, r);
    }

    private function text(dc as Graphics.Dc, words as String or ResourceId, cx as Number, cy as Number, font as Graphics.FontDefinition, color as Number, align as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy, font, words instanceof Lang.String ? words : WatchUi.loadResource(words) as String, align as Graphics.TextJustification);
    }

    private function fill(id as ResourceId, values as Array) as String {
        return Lang.format(WatchUi.loadResource(id) as String, values);
    }

    // A line in the middle, in the largest of the three text sizes that the round screen has room for.
    private function line(dc as Graphics.Dc, words as String or ResourceId, cy as Number, font as Graphics.FontDefinition, color as Number) as Void {
        var s = words instanceof Lang.String ? words : WatchUi.loadResource(words) as String;
        var fonts = [font, _row, _small, Graphics.FONT_XTINY] as Array<Graphics.FontDefinition>;
        var f = font;
        for (var i = 0; i < fonts.size(); i++) {
            f = fonts[i];
            var edge = (cy - _middle).abs() + dc.getFontHeight(f) / 3;
            var half = edge >= _middle ? 0 : Math.sqrt(_middle * _middle - edge * edge);
            if (dc.getTextWidthInPixels(s, f) <= 2 * half - u(10)) {
                break;
            }
        }
        text(dc, s, _middle, cy, f, color, CENTER);
    }

    // A triangle that points up, right, down or left.
    private function arrow(dc as Graphics.Dc, cx as Number, cy as Number, way as Number, r as Number, color as Number) as Void {
        var side = (r * 0.95).toNumber();
        var foot = (r * 0.75).toNumber();
        var points = [[0, -r], [side, foot], [-side, foot]] as Array<Array<Number> >;
        var turned = [] as Array<Array<Number> >;
        for (var i = 0; i < 3; i++) {
            var px = points[i][0];
            var py = points[i][1];
            for (var q = 0; q < way; q++) {
                var t = px;
                px = -py;
                py = t;
            }
            turned.add([cx + px, cy + py] as Array<Number>);
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(turned as Array<Graphics.Point2D>);
    }

    // The sign for a step back, next to the Back button.
    private function backSign(dc as Graphics.Dc, cx as Number, cy as Number, color as Number) as Void {
        var r = u(10);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(4) < 2 ? 2 : u(4));
        dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, 150, 250);
        dc.setPenWidth(1);
        dc.fillPolygon([[cx - r - u(6), cy - u(2)], [cx - r + u(7), cy], [cx - r + u(1), cy - u(13)]] as Array<Graphics.Point2D>);
    }

    // Garmin's sign for the Start button, or an arc like it on watches without one.
    private function startHint(dc as Graphics.Dc) as Void {
        for (var i = 0; i < _hints.size(); i++) {
            _hints[i].draw(dc);
        }
        if (_hints.size() == 0) {
            dc.setColor(_look.text, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(u(8));
            dc.drawArc(_middle, _middle, _middle - u(6), Graphics.ARC_COUNTER_CLOCKWISE, 23, 37);
            dc.setPenWidth(1);
        }
    }

    // ---- the room ---------------------------------------------------------------------------------------------------

    private function drawRoom(dc as Graphics.Dc) as Void {
        var s = _game.state as State;
        var run = _game.run as Run;
        var moving = _game.movement;
        var t = moving == MOVE_NONE ? 1.0 : _game.progress();
        var slides = (moving == MOVE_STEP || moving == MOVE_BACK) && _game.from != null;
        var before = slides ? _game.from as State : s;
        var ground = _look.ground(run.number);
        var gap = _cell / 16 < 1 ? 1 : _cell / 16;
        var half = _cell / 2 - (gap + 1) / 2;
        for (var c = 0; c < Board.CELLS; c++) {
            if (s.rocks[c] != 0) {
                slab(dc, x(c) - half, y(c) - half + u(3), 2 * half, 2 * half, u(12), ground[3]);
                slab(dc, x(c) - half, y(c) - half, 2 * half, 2 * half - u(3), u(12), ground[2]);
            } else if (_look.few) {
                dc.setColor(ground[0], Graphics.COLOR_TRANSPARENT);
                dc.drawRoundedRectangle(x(c) - half, y(c) - half, 2 * half, 2 * half, u(9));
            } else {
                slab(dc, x(c) - half, y(c) - half, 2 * half, 2 * half, u(9), ground[(Board.X[c] + Board.Y[c]) % 2]);
            }
        }
        if (s.body.indexOf(s.hole) >= 0) {
            disc(dc, x(s.hole), y(s.hole), u(21), _look.pit);
        }
        drawExit(dc, s);
        if (s.stone >= 0 || (slides && before.stone >= 0)) {
            drawStone(dc, x(s.stone >= 0 ? s.stone : before.stone), y(s.stone >= 0 ? s.stone : before.stone));
        }
        if (_game.oldSkin != null) {
            drawOldSkin(dc, _game.oldSkin as Array<Number>);
        }
        for (var i = 0; i < s.apples.size(); i++) {
            drawApple(dc, x(s.apples[i]), y(s.apples[i]));
        }
        for (var i = 0; i < s.boxes.size(); i++) {
            drawBox(dc, between(x(before.boxes[i]), x(s.boxes[i]), t), between(y(before.boxes[i]), y(s.boxes[i]), t));
        }
        if (s.mouse >= 0) {
            var next = s.mouseNext();
            if (next >= 0 && !slides) {
                disc(dc, x(next), y(next), u(5), _look.pick(0xE8A9A0, 0xFFAAAA, 0xFF00FF));
            }
            var old = before.mouse >= 0 ? before.mouse : s.mouse;
            drawMouse(dc, between(x(old), x(s.mouse), t), between(y(old), y(s.mouse), t), s.mouseLooks);
        }
        drawSnakeInRoom(dc, s, before, moving, t);
        text(dc, fill(Rez.Strings.Room, [run.number]), _middle, u(33), _small, _look.text, CENTER);
        if (moving != MOVE_SINK) {
            drawWays(dc, s, run);
        }
    }

    private function between(a as Number, b as Number, t as Float) as Number {
        return a + ((b - a) * t).toNumber();
    }

    // The way out: how much is left to eat, then a bright ring.
    private function drawExit(dc as Graphics.Dc, s as State) as Void {
        var left = s.left();
        var cx = x(s.exit);
        var cy = y(s.exit);
        if (left > 0) {
            disc(dc, cx, cy, u(21), _look.pick(0x5B4A3C, 0xAAAAAA, 0xFFFFFF));
            disc(dc, cx, cy, u(17), _look.pick(0x17100B, 0x000000, 0x000000));
            text(dc, left.toString(), cx, cy, _small, _look.pick(0xD9C4AB, 0xFFFFFF, 0xFFFFFF), CENTER);
        } else {
            disc(dc, cx, cy, u(22), _look.pick(0xFFE59A, 0xFFFF55, 0xFFFF00));
            disc(dc, cx, cy, u(16), _look.pit);
        }
    }

    // Two arrows pushing together: shorter.
    private function drawStone(dc as Graphics.Dc, cx as Number, cy as Number) as Void {
        disc(dc, cx, cy, u(21), _look.pick(0x2B9DBD, 0x0055AA, 0x00FFFF));
        disc(dc, cx, cy, u(17), _look.pick(0x5FD0EA, 0x55FFFF, 0x00FFFF));
        arrow(dc, cx - u(7), cy, 1, u(7), 0x000055);
        arrow(dc, cx + u(7), cy, 3, u(7), 0x000055);
    }

    private function drawOldSkin(dc as Graphics.Dc, cells as Array<Number>) as Void {
        for (var i = 0; i < cells.size(); i++) {
            disc(dc, x(cells[i]), y(cells[i]), u(12), _look.pick(0x5E564B, 0xAAAAAA, 0xFFFFFF));
            disc(dc, x(cells[i]), y(cells[i]), u(8), _look.pick(0x3B352D, 0x555555, 0x000000));
        }
    }

    private function drawApple(dc as Graphics.Dc, cx as Number, cy as Number) as Void {
        disc(dc, cx, cy + u(2), u(14), _look.pick(0xA52C1D, 0xAA0000, 0xFF0000));
        disc(dc, cx - u(1), cy, u(13), _look.pick(0xEF4F38, 0xFF0000, 0xFF0000));
        disc(dc, cx - u(5), cy - u(5), u(4), _look.pick(0xFF9D86, 0xFFAAAA, 0xFFFFFF));
        dc.setColor(_look.green, Graphics.COLOR_TRANSPARENT);
        dc.fillEllipse(cx + u(7), cy - u(15), u(7), u(4));
    }

    private function drawBox(dc as Graphics.Dc, cx as Number, cy as Number) as Void {
        var h = u(19);
        slab(dc, cx - h, cy - h + u(3), 2 * h, 2 * h, u(6), _look.pick(0x5F3817, 0x550000, 0x000000));
        slab(dc, cx - h, cy - h, 2 * h, 2 * h - u(1), u(6), _look.pick(0x8B5522, 0xAA5500, 0x000000));
        slab(dc, cx - h + u(5), cy - h + u(5), 2 * h - u(10), 2 * h - u(11), u(2), _look.pick(0xC98A45, 0xFFAA55, 0xFFFF00));
        dc.setColor(_look.pick(0x8B5522, 0xAA5500, 0x000000), Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(6) < 2 ? 2 : u(6));
        dc.drawLine(cx - u(12), cy - u(12), cx + u(11), cy + u(10));
        dc.setPenWidth(1);
    }

    // Drawn looking right (a along, b across) and turned.
    private function drawMouse(dc as Graphics.Dc, cx as Number, cy as Number, way as Number) as Void {
        var fur = _look.pick(0xCBBDB0, 0xAAAAAA, 0xFFFFFF);
        var pink = _look.pick(0xE8A9A0, 0xFFAAAA, 0xFF00FF);
        var ax = Board.DX[way];
        var ay = Board.DY[way];
        var bx = way == 3 ? 0 : -ay;
        var by = way == 3 ? 1 : ax;
        dc.setColor(pink, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(u(3) < 2 ? 2 : u(3));
        dc.drawLine(cx - u(12) * ax + u(2) * bx, cy - u(12) * ay + u(2) * by, cx - u(20) * ax + u(5) * bx, cy - u(20) * ay + u(5) * by);
        dc.setPenWidth(1);
        dc.setColor(fur, Graphics.COLOR_TRANSPARENT);
        dc.fillEllipse(cx - u(1) * ax + u(1) * bx, cy - u(1) * ay + u(1) * by, way % 2 == 1 ? u(14) : u(10), way % 2 == 1 ? u(10) : u(14));
        dc.fillPolygon([[cx + u(6) * ax - u(8) * bx, cy + u(6) * ay - u(8) * by], [cx + u(18) * ax + u(2) * bx, cy + u(18) * ay + u(2) * by],
            [cx + u(6) * ax + u(10) * bx, cy + u(6) * ay + u(10) * by]] as Array<Graphics.Point2D>);
        disc(dc, cx + u(2) * ax - u(8) * bx, cy + u(2) * ay - u(8) * by, u(6), pink);
        disc(dc, cx + u(9) * ax - u(1) * bx, cy + u(9) * ay - u(1) * by, u(2) < 1 ? 1 : u(2), 0x000000);
    }

    // ---- the snake --------------------------------------------------------------------------------------------------

    private function drawSnakeInRoom(dc as Graphics.Dc, s as State, before as State, moving as Movement, t as Float) as Void {
        var px = [] as Array<Number>;
        var py = [] as Array<Number>;
        var cells = s.body;
        var way = s.out ? 0 : s.heading();
        if (moving == MOVE_SINK && _game.from != null) {
            // What is left outside the hole: the tail comes last.
            cells = (_game.from as State).body;
            var gone = (t * (cells.size() + 1)).toNumber();
            for (var i = 0; i < cells.size() - gone; i++) {
                px.add(x(cells[i]));
                py.add(y(cells[i]));
            }
            if (px.size() > 0) {
                px = ([x(s.exit)] as Array<Number>).addAll(px) as Array<Number>;
                py = ([y(s.exit)] as Array<Number>).addAll(py) as Array<Number>;
                drawBody(dc, px, py, _look.snake(s.snake, true));
            }
            disc(dc, x(s.exit), y(s.exit), u(14), _look.pit);
            return;
        }
        for (var i = 0; i < cells.size(); i++) {
            if (i > 0 && cells[i] == cells[i - 1]) {
                continue; // still in the hole
            }
            px.add(x(cells[i]));
            py.add(y(cells[i]));
        }
        if (t < 1.0 && moving == MOVE_STEP) {
            px[0] = between(x(before.body[0]), px[0], t);
            py[0] = between(y(before.body[0]), py[0], t);
            var tail = before.body[before.body.size() - 1];
            if (before.body.size() == cells.size() && tail != cells[cells.size() - 1]) {
                px.add(between(x(tail), px[px.size() - 1], t));
                py.add(between(y(tail), py[py.size() - 1], t));
            }
        } else if (t < 1.0 && moving == MOVE_BACK && before.body.size() > 0) {
            px = ([between(x(before.body[0]), px[0], t)] as Array<Number>).addAll(px) as Array<Number>;
            py = ([between(y(before.body[0]), py[0], t)] as Array<Number>).addAll(py) as Array<Number>;
        } else if (t < 1.0 && moving == MOVE_BUMP) {
            var push = (Math.sin(t * Math.PI) * u(8)).toNumber();
            px[0] += Board.DX[_game.direction] * push;
            py[0] += Board.DY[_game.direction] * push;
        }
        var colors = _look.snake(s.snake, true);
        drawBody(dc, px, py, colors);
        if (s.canTurn() && px.size() > 1) { // Two-head: the tail looks too
            var n = px.size() - 1;
            drawHead(dc, px[n], py[n], Board.towards(cells[n - 1 < cells.size() ? cells.size() - 2 : 0], cells[cells.size() - 1]), u(15), colors);
        }
        drawHead(dc, px[0], py[0], way, u(18), colors);
    }

    // Straight pieces and round corners, first the dark edge, then the colour from tail to head.
    private function drawBody(dc as Graphics.Dc, px as Array<Number>, py as Array<Number>, colors as Array<Number>) as Void {
        var n = px.size() - 1;
        for (var pass = 0; pass < 2; pass++) {
            for (var i = n; i > 0; i--) {
                var h = pass == 0 ? u(16) : (i == n ? u(11) : u(13));
                dc.setColor(pass == 0 ? colors[2] : _look.mix(colors[0], colors[1], i.toFloat() / (n < 6 ? 6 : n)), Graphics.COLOR_TRANSPARENT);
                var dx = px[i] - px[i - 1];
                var dy = py[i] - py[i - 1];
                var left = dx < 0 ? px[i] : px[i - 1];
                var top = dy < 0 ? py[i] : py[i - 1];
                if (dx.abs() > dy.abs()) {
                    dc.fillRectangle(left, top - h, dx.abs(), 2 * h);
                } else {
                    dc.fillRectangle(left - h, top, 2 * h, dy.abs());
                }
                dc.fillCircle(px[i], py[i], h);
                dc.fillCircle(px[i - 1], py[i - 1], h);
            }
        }
        for (var i = n - 1; i > 0; i--) {
            disc(dc, px[i], py[i], u(4), _look.amoled ? colors[1] : colors[2]);
        }
    }

    private function drawHead(dc as Graphics.Dc, cx as Number, cy as Number, way as Number, r as Number, colors as Array<Number>) as Void {
        disc(dc, cx, cy, r, colors[2]);
        disc(dc, cx, cy, r - (u(4) < 1 ? 1 : u(4)), colors[0]);
        var fx = Board.DX[way];
        var fy = Board.DY[way];
        for (var k = -1; k <= 1; k += 2) {
            var ex = cx + u(4) * fx - u(7) * fy * k;
            var ey = cy + u(4) * fy + u(7) * fx * k;
            disc(dc, ex, ey, u(5), 0xFFFFFF);
            disc(dc, ex + u(2) * fx, ey + u(2) * fy, u(3) < 1 ? 1 : u(3), 0x000000);
        }
    }

    // At the edge, next to each button: where it takes the snake. At Back: steps back left.
    private function drawWays(dc as Graphics.Dc, s as State, run as Run) as Void {
        var stuck = !s.canMove();
        if (_hasUp) {
            drawWay(dc, s, :up, 26, 227);
        }
        if (_hasDown) {
            drawWay(dc, s, :down, 50, 329);
        }
        if (stuck && s.canTurn()) {
            arrow(dc, u(404), u(125), (s.heading() + 2) % 4, u(12), _look.gold);
        } else {
            drawWay(dc, s, :start, 404, 125);
        }
        var can = run.backs > 0 && _game.history.size() > 0;
        backSign(dc, u(378), u(329), can ? (stuck ? _look.gold : _look.text) : _look.dim);
        text(dc, run.backs.toString(), u(406), u(330), _small, run.backs > 0 ? _look.text : _look.red, CENTER);
        if (stuck) {
            text(dc, Rez.Strings.Stuck, _middle, u(422), _small, _look.gold, CENTER);
        }
    }

    private function drawWay(dc as Graphics.Dc, s as State, button as Symbol, cx as Number, cy as Number) as Void {
        var way = _game.wayOf(button);
        var what = s.look(way);
        arrow(dc, u(cx), u(cy), way, u(12), what == STEP_NO ? _look.dim : (what == STEP_BREAK ? _look.gold : _look.text));
    }

    // ---- between the rooms ------------------------------------------------------------------------------------------

    // Down the hole into the next room, with a word on anything new.
    private function drawRoomTitle(dc as Graphics.Dc) as Void {
        var run = _game.run as Run;
        var ground = _look.ground(run.number);
        var t = _game.progress();
        t = 1 - (1 - t) * (1 - t);
        for (var i = 5; i >= 0; i--) {
            disc(dc, _middle, _middle, u((i + t) * 46 - 8) < 1 ? 1 : u((i + t) * 46 - 8), i % 2 == 0 ? (_look.few ? 0x000000 : ground[1]) : (_look.amoled ? ground[0] : 0x000000));
        }
        var tip = _game.tip;
        disc(dc, _middle, _middle, u(tip == null ? 104 : 190), _look.pit);
        if (tip == null) {
            line(dc, fill(Rez.Strings.Room, [run.number]), _middle, _title, _look.text);
            if (run.number > _game.deepest && _game.deepest > 1) {
                line(dc, Rez.Strings.DeepestYet, u(362), _row, _look.green);
            }
            if (run.fewest) {
                line(dc, Rez.Strings.FewestMoves, u(92), _row, _look.text);
            }
            return;
        }
        line(dc, fill(Rez.Strings.Room, [run.number]), u(88), _row, _look.soft);
        // Without an Up button the snake is led by touch.
        var words = (_hasUp ? [Rez.Strings.TipFirst1, Rez.Strings.TipFirst2] : [Rez.Strings.TipTap1, Rez.Strings.TipTap2]) as Array<ResourceId>;
        if (tip == :stone) {
            words = [Rez.Strings.TipStone1, Rez.Strings.TipStone2] as Array<ResourceId>;
            drawStone(dc, _middle, u(168));
        } else if (tip == :box) {
            words = [Rez.Strings.TipBox1, Rez.Strings.TipBox2] as Array<ResourceId>;
            drawBox(dc, _middle, u(168));
        } else if (tip == :mouse) {
            words = [Rez.Strings.TipMouse1, Rez.Strings.TipMouse2] as Array<ResourceId>;
            drawMouse(dc, _middle, u(168), 1);
        } else {
            drawHead(dc, _middle, u(168), 1, u(18), _look.snake(run.snake, true));
        }
        line(dc, words[0], u(248), _row, _look.text);
        line(dc, words[1], u(248) + dc.getFontHeight(_row), _row, _look.text);
        startHint(dc);
    }

    // ---- lists ------------------------------------------------------------------------------------------------------

    private function rows(dc as Graphics.Dc, items as Array<ResourceId>, top as Number, step as Number) as Void {
        _listTop = top;
        _listStep = step;
        for (var i = 0; i < items.size(); i++) {
            var cy = top + i * step;
            if (i == _game.selected) {
                slab(dc, u(76), cy - step / 2 + u(2), u(302), step - u(4), u(16), _look.row);
            }
            text(dc, items[i], _middle, cy, _row, i == _game.selected ? _look.text : _look.soft, CENTER);
        }
        startHint(dc);
    }

    private function rowStep(dc as Graphics.Dc) as Number {
        var step = dc.getFontHeight(_row) + u(4);
        return step < u(48) ? u(48) : step;
    }

    private function drawMenu(dc as Graphics.Dc) as Void {
        drawCoil(dc, _middle + u(4), u(60), 1.0, _look.snake(_game.snake, true));
        line(dc, Rez.Strings.AppName, u(130), _title, _look.text);
        rows(dc, Game.MENU, u(196), rowStep(dc));
        var note = null as String?;
        if (_game.selected == 1) {
            note = _game.day == Game.today() ? fill(Rez.Strings.Today, [_game.dayDeepest]) : WatchUi.loadResource(Rez.Strings.NotPlayed) as String;
        } else if (_game.selected == 2) {
            note = WatchUi.loadResource(SNAKE_NAMES[_game.snake]) as String;
        } else if (_game.deepest > 0) {
            note = fill(Rez.Strings.Deepest, [_game.deepest]);
        }
        if (note != null) {
            line(dc, note, u(408), _small, _look.gold);
        }
    }

    private function drawPause(dc as Graphics.Dc) as Void {
        line(dc, fill(Rez.Strings.Room, [(_game.run as Run).number]), u(80), _title, _look.gold);
        var items = _game.pauseItems();
        rows(dc, items, items.size() > 3 ? u(158) : u(178), rowStep(dc));
    }

    private function drawSnakes(dc as Graphics.Dc) as Void {
        line(dc, Rez.Strings.Snakes, u(50), _row, _look.text);
        _listTop = u(134);
        _listStep = u(88);
        for (var i = 0; i < 3; i++) {
            var cy = _listTop + i * _listStep;
            var open = _game.isOpen(i);
            if (i == _game.selected) {
                slab(dc, u(38), cy - u(41), u(378), u(82), u(20), _look.row);
            }
            drawCoil(dc, u(100), cy + u(4), 0.75, _look.snake(i, open));
            text(dc, SNAKE_NAMES[i], u(158), cy - u(17), _small, i == _game.selected ? _look.text : _look.soft, MIDDLE_LEFT);
            if (open) {
                text(dc, SNAKE_TRICKS[i], u(158), cy + u(18), Graphics.FONT_XTINY, _look.soft, MIDDLE_LEFT);
            } else {
                text(dc, fill(Rez.Strings.AtRooms, [Game.SNAKE_AT[i]]), u(158), cy + u(18), Graphics.FONT_XTINY, _look.gold, MIDDLE_LEFT);
            }
        }
        line(dc, fill(Rez.Strings.RoomsCleared, [_game.cleared]), u(402), _small, _look.gold);
        startHint(dc);
    }

    private function drawHelp(dc as Graphics.Dc) as Void {
        line(dc, Rez.Strings.HowToPlay, u(66), _row, _look.gold);
        var words = [Rez.Strings.Help1, Rez.Strings.Help2, Rez.Strings.Help3, Rez.Strings.Help4, Rez.Strings.Help5, Rez.Strings.Help6] as Array<ResourceId>;
        for (var i = 0; i < words.size(); i++) {
            line(dc, words[i], u(122) + i * u(46), _small, i == 0 || i == 3 || i == 5 ? _look.text : _look.soft);
        }
    }

    private function drawOver(dc as Graphics.Dc) as Void {
        var run = _game.run as Run;
        line(dc, _game.gaveUp ? Rez.Strings.GaveUpIn : Rez.Strings.StuckIn, u(62), _small, _look.soft);
        line(dc, fill(Rez.Strings.Room, [run.number]), u(122), _title, _look.text);
        line(dc, _game.record ? WatchUi.loadResource(Rez.Strings.DeepestYet) as String : fill(Rez.Strings.Deepest, [_game.deepest]), u(184), _small, _game.record ? _look.green : _look.soft);
        for (var i = 1; i < 3; i++) {
            var at = Game.SNAKE_AT[i];
            var name = WatchUi.loadResource(SNAKE_NAMES[i]) as String;
            if (_game.clearedBefore < at && _game.cleared >= at) {
                line(dc, fill(Rez.Strings.NewSnake, [name]), u(244), _row, _look.gold);
                break;
            }
            if (_game.cleared < at) {
                var from = Game.SNAKE_AT[i - 1];
                line(dc, fill(Rez.Strings.ToSnake, [at - _game.cleared, name]), u(240), _small, _look.text);
                slab(dc, u(127), u(272), u(200), u(10), u(5), _look.dim);
                slab(dc, u(127), u(272), u(10) + (u(190) * (_game.cleared - from)) / (at - from), u(10), u(5), _look.green);
                break;
            }
        }
        slab(dc, u(117), u(316), u(220), u(62), u(31), _look.button);
        text(dc, Rez.Strings.Again, _middle, u(347), _row, _look.text, CENTER);
        startHint(dc);
    }

    // The snake in the menu, curled up.
    private function drawCoil(dc as Graphics.Dc, cx as Number, cy as Number, size as Float, colors as Array<Number>) as Void {
        for (var pass = 0; pass < 2; pass++) {
            for (var i = 36; i >= 0; i--) {
                var g = i / 36.0;
                var a = 4.7 - g * 9.6;
                var r = (15 + 22 * (1 - g)) * size;
                disc(dc, cx + u(Math.cos(a) * r * 1.35), cy + u(Math.sin(a) * r * 0.8), u((pass == 0 ? 10 : 7) * size), pass == 0 ? colors[2] : _look.mix(colors[0], colors[1], g));
            }
        }
        drawHead(dc, cx + u(Math.cos(4.7) * 50 * size), cy + u(Math.sin(4.7) * 30 * size), 3, u(14 * size), colors);
    }

    // ---- taps -------------------------------------------------------------------------------------------------------

    function tap(tx as Number, ty as Number) as Void {
        var mode = _game.mode;
        if (mode == MODE_MENU || mode == MODE_PAUSE || mode == MODE_SNAKES) {
            var size = mode == MODE_MENU ? Game.MENU.size() : (mode == MODE_PAUSE ? _game.pauseItems().size() : 3);
            var item = ty - _listTop + _listStep / 2;
            if (item >= 0 && item < size * _listStep) {
                _game.choose(item / _listStep);
            }
        } else if (mode == MODE_OVER) {
            if (ty > u(300)) {
                _game.press(:start);
            }
        } else if (mode == MODE_HELP) {
            _game.press(:back);
        } else {
            tapRoom(tx, ty);
        }
    }

    // The snake goes to the side of its head that was tapped.
    private function tapRoom(tx as Number, ty as Number) as Void {
        if (_game.skip()) {
            return;
        }
        if ((tx - u(392)).abs() < u(42) && (ty - u(329)).abs() < u(36)) {
            _game.press(:back);
            return;
        }
        var s = _game.state as State;
        if (_game.isStuck()) {
            _game.press(:start);
            return;
        }
        var dx = tx - x(s.body[0]);
        var dy = ty - y(s.body[0]);
        if (dx.abs() < u(14) && dy.abs() < u(14)) {
            return;
        }
        _game.step(dx.abs() > dy.abs() ? (dx > 0 ? 1 : 3) : (dy > 0 ? 2 : 0));
    }
}
