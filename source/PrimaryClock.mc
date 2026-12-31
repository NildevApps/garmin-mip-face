import Toybox.Graphics;

// Original, fixed-width numerals designed for the 176px monochrome layout.
// Each row is a 22-bit mask; bit zero is the leftmost pixel.
module PrimaryClockGlyphs {
    const WIDTH = 22;
    const HEIGHT = 36;
    const DIGIT_GAP = 3;
    const ROW_GAP = 5;
    const CLOCK_WIDTH = WIDTH * 2 + DIGIT_GAP;
    const CLOCK_HEIGHT = HEIGHT * 2 + ROW_GAP;
    const ROWS = [
        // 0
        [
            0x03fff0, 0x0ffffc, 0x1ffffe, 0x1ffffe, 0x3fffff, 0x3fffff,
            0x3f807f, 0x3f003f, 0x3f003f, 0x3f003f, 0x3f003f, 0x3f003f,
            0x3f003f, 0x3f003f, 0x3f003f, 0x3f003f, 0x3f003f, 0x3f003f,
            0x3f003f, 0x3f003f, 0x3f003f, 0x3f003f, 0x3f003f, 0x3f003f,
            0x3f003f, 0x3f003f, 0x3f003f, 0x3f003f, 0x3f003f, 0x3f807f,
            0x3fffff, 0x3fffff, 0x1ffffe, 0x1ffffe, 0x0ffffc, 0x03fff0
        ],
        // 1
        [
            0x007e00, 0x007f00, 0x007f80, 0x007fc0, 0x007fe0, 0x007ff0,
            0x007ff8, 0x007ffc, 0x007efc, 0x007e7c, 0x007e1c, 0x007e0c,
            0x007e04, 0x007e00, 0x007e00, 0x007e00, 0x007e00, 0x007e00,
            0x007e00, 0x007e00, 0x007e00, 0x007e00, 0x007e00, 0x007e00,
            0x007e00, 0x007e00, 0x007e00, 0x007e00, 0x007e00, 0x007e00,
            0x1ffffc, 0x1ffffc, 0x1ffffc, 0x1ffffc, 0x1ffffc, 0x1ffffc
        ],
        // 2
        [
            0x03fff0, 0x0ffffc, 0x1ffffe, 0x1ffffe, 0x3fffff, 0x3fffff,
            0x3f0000, 0x3f0000, 0x3f0000, 0x3f0000, 0x3f0000, 0x3f0000,
            0x3f0000, 0x3f0000, 0x3f0000, 0x3f0000, 0x3f8000, 0x1fc000,
            0x0fe000, 0x07f000, 0x03fc00, 0x00fe00, 0x007f00, 0x003f80,
            0x001fc0, 0x000ff0, 0x0003f8, 0x0001fc, 0x0000fe, 0x00007f,
            0x3fffff, 0x3fffff, 0x3fffff, 0x3fffff, 0x3fffff, 0x3fffff
        ],
        // 3
        [
            0x03fff0, 0x0ffffc, 0x1ffffe, 0x1ffffe, 0x3fffff, 0x3fffff,
            0x3f0000, 0x3f0000, 0x3f0000, 0x3f0000, 0x3f0000, 0x3f0000,
            0x3f0000, 0x3f0000, 0x3f0000, 0x3fffe0, 0x3fffe0, 0x1fffe0,
            0x1fffe0, 0x3fffe0, 0x3fffe0, 0x3f0000, 0x3f0000, 0x3f0000,
            0x3f0000, 0x3f0000, 0x3f0000, 0x3f0000, 0x3f0000, 0x3f0000,
            0x3fffff, 0x3fffff, 0x1ffffe, 0x1ffffe, 0x0ffffc, 0x03fff0
        ],
        // 4
        [
            0x00fc00, 0x007e00, 0x007e00, 0x003f00, 0x003f00, 0x001f80,
            0x001f80, 0x000fc0, 0x000fc0, 0x0007e0, 0x0007e0, 0x0fc3f0,
            0x0fc3f0, 0x0fc1f8, 0x0fc1f8, 0x0fc0fc, 0x0fc0fc, 0x0fc07e,
            0x0fc07e, 0x0fc03f, 0x3fffff, 0x3fffff, 0x3fffff, 0x3fffff,
            0x3fffff, 0x3fffff, 0x0fc000, 0x0fc000, 0x0fc000, 0x0fc000,
            0x0fc000, 0x0fc000, 0x0fc000, 0x0fc000, 0x0fc000, 0x0fc000
        ],
        // 5
        [
            0x3fffff, 0x3fffff, 0x3fffff, 0x3fffff, 0x3fffff, 0x3fffff,
            0x00003f, 0x00003f, 0x00003f, 0x00003f, 0x00003f, 0x00003f,
            0x00003f, 0x00003f, 0x00003f, 0x03ffff, 0x0fffff, 0x1fffff,
            0x1fffff, 0x3fffff, 0x3fffff, 0x3f0000, 0x3f0000, 0x3f0000,
            0x3f0000, 0x3f0000, 0x3f0000, 0x3f0000, 0x3f0000, 0x3f0000,
            0x3fffff, 0x3fffff, 0x1ffffe, 0x1ffffe, 0x0ffffc, 0x03fff0
        ],
        // 6
        [
            0x03fff0, 0x0ffffc, 0x1ffffe, 0x1ffffe, 0x3fffff, 0x3fffff,
            0x00003f, 0x00003f, 0x00003f, 0x00003f, 0x00003f, 0x00003f,
            0x00003f, 0x00003f, 0x00003f, 0x3fffff, 0x3fffff, 0x3fffff,
            0x3fffff, 0x3fffff, 0x3fffff, 0x3f807f, 0x3f003f, 0x3f003f,
            0x3f003f, 0x3f003f, 0x3f003f, 0x3f003f, 0x3f003f, 0x3f807f,
            0x3fffff, 0x3fffff, 0x1ffffe, 0x1ffffe, 0x0ffffc, 0x03fff0
        ],
        // 7
        [
            0x3fffff, 0x3fffff, 0x3fffff, 0x3fffff, 0x3fffff, 0x3fffff,
            0x3f0000, 0x1f8000, 0x1f8000, 0x1fc000, 0x0fc000, 0x0fc000,
            0x07e000, 0x07e000, 0x07f000, 0x03f000, 0x03f800, 0x01f800,
            0x01f800, 0x01fc00, 0x00fc00, 0x00fe00, 0x007e00, 0x007f00,
            0x007f00, 0x003f00, 0x003f80, 0x001f80, 0x001fc0, 0x001fc0,
            0x000fe0, 0x000fe0, 0x0007e0, 0x0007f0, 0x0007f0, 0x0003f8
        ],
        // 8
        [
            0x03fff0, 0x0ffffc, 0x1ffffe, 0x1ffffe, 0x3fffff, 0x3fffff,
            0x3f807f, 0x3f003f, 0x3f003f, 0x3f003f, 0x3f003f, 0x3f003f,
            0x3f003f, 0x3f003f, 0x3f807f, 0x3fffff, 0x3fffff, 0x1ffffe,
            0x1ffffe, 0x3fffff, 0x3fffff, 0x3f807f, 0x3f003f, 0x3f003f,
            0x3f003f, 0x3f003f, 0x3f003f, 0x3f003f, 0x3f003f, 0x3f807f,
            0x3fffff, 0x3fffff, 0x1ffffe, 0x1ffffe, 0x0ffffc, 0x03fff0
        ],
        // 9
        [
            0x03fff0, 0x0ffffc, 0x1ffffe, 0x1ffffe, 0x3fffff, 0x3fffff,
            0x3f807f, 0x3f003f, 0x3f003f, 0x3f003f, 0x3f003f, 0x3f003f,
            0x3f003f, 0x3f003f, 0x3f807f, 0x3fffff, 0x3fffff, 0x3fffff,
            0x3fffff, 0x3fffff, 0x3fffff, 0x3f0000, 0x3f0000, 0x3f0000,
            0x3f0000, 0x3f0000, 0x3f0000, 0x3f0000, 0x3f0000, 0x3f0000,
            0x3fffff, 0x3fffff, 0x1ffffe, 0x1ffffe, 0x0ffffc, 0x03fff0
        ]
    ];

    // Original one-pixel recessed grooves, individually shaped to follow
    // the lower strokes of each numeral. No stipple or external decoration.
    const GROOVE_START = 22;
    const GROOVE_HEIGHT = 12;
    const GROOVES = [
        // 0
        [0x080000, 0x080000, 0x080000, 0x080000, 0x080000, 0x080000,
         0x080000, 0x040000, 0x020000, 0x020000, 0x01fe00, 0x000000],
        // 1
        [0x001000, 0x001000, 0x001000, 0x001000, 0x001000, 0x001000,
         0x001000, 0x001000, 0x001000, 0x001000, 0x07f000, 0x000000],
        // 2
        [0x000800, 0x000400, 0x000200, 0x000100, 0x0000c0, 0x000020,
         0x000010, 0x000008, 0x000008, 0x000008, 0x07fff8, 0x000000],
        // 3
        [0x080000, 0x080000, 0x080000, 0x080000, 0x080000, 0x080000,
         0x080000, 0x080000, 0x040000, 0x020000, 0x01fc00, 0x000000],
        // 4
        [0x000000, 0x03fe00, 0x020000, 0x020000, 0x020000, 0x020000,
         0x020000, 0x020000, 0x020000, 0x020000, 0x020000, 0x000000],
        // 5
        [0x080000, 0x080000, 0x080000, 0x080000, 0x080000, 0x080000,
         0x080000, 0x080000, 0x040000, 0x020000, 0x01fc00, 0x000000],
        // 6
        [0x000008, 0x000008, 0x000008, 0x000008, 0x000008, 0x000008,
         0x000008, 0x000008, 0x000010, 0x000020, 0x00ffc0, 0x000000],
        // 7
        [0x002000, 0x002000, 0x001000, 0x001000, 0x000800, 0x000800,
         0x000400, 0x000400, 0x000200, 0x000200, 0x000100, 0x000100],
        // 8
        [0x080000, 0x080000, 0x080000, 0x080000, 0x080000, 0x080000,
         0x080000, 0x040000, 0x020000, 0x020000, 0x01fe00, 0x000000],
        // 9
        [0x080000, 0x080000, 0x080000, 0x080000, 0x080000, 0x080000,
         0x080000, 0x080000, 0x040000, 0x020000, 0x01fc00, 0x000000]
    ];

    function rowMask(digit, row) {
        return row < 0 || row >= HEIGHT ? 0 : ROWS[digit][row];
    }

    function interiorMask(digit, row) {
        var mask = rowMask(digit, row);
        // Preserve a continuous solid one-pixel contour, including counters.
        return mask & (mask << 1) & (mask >> 1)
            & rowMask(digit, row - 1) & rowMask(digit, row + 1);
    }

    function grooveMask(digit, row) {
        return row < GROOVE_START || row >= GROOVE_START + GROOVE_HEIGHT
            ? 0 : GROOVES[digit][row - GROOVE_START];
    }

    function machinedRowMask(digit, row) {
        // Limit every recess to the interior, preserving the silhouette.
        return rowMask(digit, row) & ~(grooveMask(digit, row) & interiorMask(digit, row));
    }
}

class PrimaryClock {
    private var layer;
    private var lastWidth;
    private var lastHeight;
    private var lastHour;
    private var lastMinute;

    function initialize() {}

    function draw(dc, x, y, width, height, hour, minute) {
        var resized = layer == null || width != lastWidth || height != lastHeight;
        if (resized) {
            if (Graphics has :createBufferedBitmap) {
                layer = Graphics.createBufferedBitmap({:width => width, :height => height}).get();
            } else {
                layer = new Graphics.BufferedBitmap({:width => width, :height => height});
            }
        }
        if (resized || hour != lastHour || minute != lastMinute) {
            lastWidth = width;
            lastHeight = height;
            lastHour = hour;
            lastMinute = minute;
            var canvas = layer.getDc();
            canvas.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
            canvas.clear();
            drawValues(canvas, 0, 0, width, height, hour, minute);
        }
        dc.drawBitmap(x, y, layer);
    }

    function drawValues(dc, x, y, width, height, hour, minute) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        drawPair(dc, x, y, width, height, 0, hour);
        drawPair(dc, x, y, width, height,
            PrimaryClockGlyphs.HEIGHT + PrimaryClockGlyphs.ROW_GAP, minute);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
    }

    function drawPair(dc, x, y, width, height, row, value) {
        var leftWidth = PrimaryClockGlyphs.WIDTH * width / PrimaryClockGlyphs.CLOCK_WIDTH;
        var secondX = (PrimaryClockGlyphs.WIDTH + PrimaryClockGlyphs.DIGIT_GAP)
            * width / PrimaryClockGlyphs.CLOCK_WIDTH;
        var top = row * height / PrimaryClockGlyphs.CLOCK_HEIGHT;
        var bottom = (row + PrimaryClockGlyphs.HEIGHT) * height / PrimaryClockGlyphs.CLOCK_HEIGHT;
        drawDigit(dc, x, y + top, leftWidth, bottom - top, value / 10);
        drawDigit(dc, x + secondX, y + top, width - secondX, bottom - top, value % 10);
    }

    function drawDigit(dc, x, y, width, height, digit) {
        for (var py = 0; py < height; py++) {
            var row = py * PrimaryClockGlyphs.HEIGHT / height;
            var mask = PrimaryClockGlyphs.machinedRowMask(digit, row);
            var run = -1;
            for (var px = 0; px < width; px++) {
                var bit = 1 << (px * PrimaryClockGlyphs.WIDTH / width);
                var white = (mask & bit) != 0;
                if (white && run < 0) { run = px; }
                if (!white && run >= 0) {
                    dc.drawLine(x + run, y + py, x + px - 1, y + py);
                    run = -1;
                }
            }
            if (run >= 0) { dc.drawLine(x + run, y + py, x + width - 1, y + py); }
        }
    }
}

