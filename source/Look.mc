import Toybox.Graphics;
import Toybox.Lang;

// The colours, in three sets: AMOLED screens (360 pixels and up) show dark tones; the MIP screens of other round watches
// have 64 colours, where dark tones would turn black; the Forerunner 55 (208 pixels) has only 8.
class Look {

    var amoled as Boolean;
    var few as Boolean; // 8 colours: the ground is drawn as outlines
    var text as Number;
    var soft as Number;
    var dim as Number;
    var gold as Number;
    var red as Number;
    var green as Number;
    var row as Number; // behind the chosen row
    var button as Number;
    var pit as Number;

    // Ground (two tones) and rock (top, side); they change every five rooms.
    private const AMOLED_GROUNDS = [[0x241A13, 0x2C2119, 0x7A7069, 0x4B443F], [0x2C1713, 0x371E18, 0x8D6A5E, 0x573D35],
        [0x13202B, 0x1A2A37, 0x6D8397, 0x40515F], [0x14241B, 0x1B3024, 0x6C8A70, 0x405846],
        [0x221634, 0x2B1D42, 0x8C76B8, 0x544480]] as Array<Array<Number> >;
    private const MIP_GROUNDS = [[0x555500, 0x555500, 0xAAAAAA, 0x555555], [0x550000, 0x550000, 0xAAAAAA, 0x555555],
        [0x000055, 0x000055, 0x55AAAA, 0x005555], [0x005500, 0x005500, 0xAAAAAA, 0x555555],
        [0x550055, 0x550055, 0xAAAAFF, 0x5555AA]] as Array<Array<Number> >;

    function initialize(width as Number) {
        amoled = width >= 360;
        few = width == 208;
        text = pick(0xFBF1E4, 0xFFFFFF, 0xFFFFFF);
        soft = pick(0xB9A793, 0xAAAAAA, 0xFFFFFF);
        dim = pick(0x4D4137, 0x555555, 0x0000FF);
        gold = pick(0xF6BD48, 0xFFAA00, 0xFFFF00);
        red = pick(0xEF4F38, 0xFF5555, 0xFF0000);
        green = pick(0x8FDC5C, 0x55FF55, 0x00FF00);
        row = pick(0x3D291B, 0x555555, 0x0000FF);
        button = pick(0x3F7A34, 0x00AA00, 0x0000FF);
        pit = pick(0x0B0705, 0x000000, 0x000000);
    }

    // The colour for this watch: AMOLED, 64 colours or 8.
    function pick(rich as Number, mip as Number, eight as Number) as Number {
        return amoled ? rich : (few ? eight : mip);
    }

    function ground(room as Number) as Array<Number> {
        if (few) {
            return [0x0000FF, 0x0000FF, 0xFFFFFF, 0xFFFFFF] as Array<Number>;
        }
        return (amoled ? AMOLED_GROUNDS : MIP_GROUNDS)[((room - 1) / 5) % 5];
    }

    // A snake's colours: near the head, near the tail, edge.
    function snake(kind as Number, open as Boolean) as Array<Number> {
        if (!open) {
            return [dim, dim, 0x000000] as Array<Number>;
        }
        if (kind == TWO_HEAD) {
            return [pick(0x70CEE8, 0x55FFFF, 0x00FFFF), pick(0x266896, 0x0055AA, 0x00FFFF), pick(0x0C2638, 0x000055, 0x000000)] as Array<Number>;
        }
        if (kind == ROCK_PYTHON) {
            return [pick(0xF0BE70, 0xFFAA55, 0xFF00FF), pick(0x96582C, 0xAA5500, 0xFF00FF), pick(0x351C0C, 0x550000, 0x000000)] as Array<Number>;
        }
        return [pick(0x9CE262, 0x55FF55, 0x00FF00), pick(0x36803C, 0x00AA00, 0x00FF00), pick(0x15300F, 0x000000, 0x000000)] as Array<Number>;
    }

    // From one colour to another, t from 0 to 1. MIP screens have too few colours for steps in between.
    function mix(a as Number, b as Number, t as Float) as Number {
        if (!amoled) {
            return t < 0.5 ? a : b;
        }
        var c = 0;
        for (var shift = 16; shift >= 0; shift -= 8) {
            var u = (a >> shift) & 0xFF;
            var v = (b >> shift) & 0xFF;
            c |= (u + ((v - u) * t).toNumber()) << shift;
        }
        return c;
    }
}
