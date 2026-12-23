import Toybox.Lang;
import Toybox.Timer;
import Toybox.WatchUi;

// ./build.sh demo: shows the screens and plays stored solutions by itself, to see every kind of room in the simulator
// without anyone playing. Not in real builds.
(:demo)
class Demo {

    private var _game as Game;
    private var _rooms as Array<Array>; // from tools/pack-rooms.js: number to show, room, turn, length, snake, steps
    private var _next as Number = 0;
    private var _way as Array<Char> = [] as Array<Char>;
    private var _at as Number = 0;
    private var _turn as Number = 0;
    private var _wait as Number = 0;
    private var _timer as Timer.Timer = new Timer.Timer();

    function initialize(game as Game) {
        _game = game;
        _rooms = WatchUi.loadResource(Rez.JsonData.Demo) as Array<Array>;
        _timer.start(method(:onTick), 450, true);
    }

    private function open() as Void {
        var r = _rooms[_next % _rooms.size()];
        Run.loadPart(r[1] as Number);
        _turn = r[2] as Number;
        _way = (r[5] as String).toCharArray();
        _at = 0;
        _wait = 7;
        _game.showDemo(Rooms.enter(r[1] as Number, _turn, r[3] as Number, r[4] as Number), r[0] as Number);
        _next++;
    }

    function onTick() as Void {
        if (_wait > 0) {
            _wait--;
            if (_wait == 0) {
                _game.skip();
            }
            return;
        }
        if (_at >= _way.size() - 1) { // stop just before the hole, then the next room
            open();
            return;
        }
        _game.step(Board.turnDirection(_way[_at].toNumber() - 48, _turn));
        _at++;
    }
}
