import Toybox.Lang;
import Toybox.StringUtil;
import Toybox.WatchUi;

// The rooms, packed by tools/pack-rooms.js: 35 bytes each, in eight parts by kind (0 plain, 1 boxes, 2 mouse, 3 both, plus
// 4 with a blue stone). Only one part is in memory at a time. A room's number counts through all parts.
module Rooms {

    const BYTES = 35;

    enum Cell {
        FLOOR,
        ROCK,
        BOX,
        APPLE,
        MOUSE,
        HOLE,
        EXIT,
        STONE
    }

    var _part as Number = -1;
    var _first as Number = 0;
    var _data as ByteArray = []b;

    function load(part as Number) as Void {
        if (part == _part) {
            return;
        }
        _data = []b;
        var ids = [Rez.JsonData.Rooms0, Rez.JsonData.Rooms1, Rez.JsonData.Rooms2, Rez.JsonData.Rooms3,
            Rez.JsonData.Rooms4, Rez.JsonData.Rooms5, Rez.JsonData.Rooms6, Rez.JsonData.Rooms7];
        var json = WatchUi.loadResource(ids[part]) as Array;
        _first = json[0] as Number;
        _data = StringUtil.convertEncodedString(json[1] as String, {
            :fromRepresentation => StringUtil.REPRESENTATION_STRING_BASE64,
            :toRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY
        }) as ByteArray;
        _part = part;
    }

    function unload() as Void {
        _data = []b;
        _part = -1;
    }

    function first() as Number {
        return _first;
    }

    function count() as Number {
        return _data.size() / BYTES;
    }

    // `size` bits from bit `at` of a room in the loaded part.
    function bits(room as Number, at as Number, size as Number) as Number {
        var i = (room - _first) * BYTES + (at >> 3);
        var v = _data[i];
        if ((at & 7) + size > 8) {
            v |= _data[i + 1] << 8;
        }
        return (v >> (at & 7)) & ((1 << size) - 1);
    }

    function food(room as Number) as Number {
        return bits(room, 116, 4);
    }

    // The fewest moves for a snake that comes in with this length.
    function fewestMoves(room as Number, length as Number) as Number {
        return bits(room, 120 + (length - State.BASE) * 6, 6);
    }

    // 0 to 9: how often a careful computer player gets stuck here.
    function difficulty(room as Number, length as Number) as Number {
        return bits(room, 216 + (length - State.BASE) * 4, 4);
    }

    // The snake has just put its head out of the hole.
    function enter(room as Number, turn as Number, length as Number, snake as Number) as State {
        var s = new State();
        s.rocks = new [Board.CELLS]b;
        for (var i = 0; i < Board.CELLS; i++) {
            var c = Board.turnCell(i, turn);
            switch (bits(room, i * 3, 3)) {
                case ROCK:
                    s.rocks[c] = 1;
                    break;
                case BOX:
                    s.boxes.add(c);
                    break;
                case APPLE:
                    s.apples.add(c);
                    break;
                case MOUSE:
                    s.mouse = c;
                    s.mouseLooks = Board.turnDirection(bits(room, 114, 2), turn);
                    break;
                case HOLE:
                    s.hole = c;
                    break;
                case EXIT:
                    s.exit = c;
                    break;
                case STONE:
                    s.stone = c;
                    break;
            }
        }
        s.body.add(Board.next(s.hole, Board.turnDirection(bits(room, 112, 2), turn)));
        while (s.body.size() < length) {
            s.body.add(s.hole);
        }
        s.snake = snake;
        s.power = snake != GRASS_SNAKE;
        return s;
    }
}
