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
    // Share identical scanlines to leave heap for settings and forecasts.
    // Each packed row below holds one digit, four indices per word, low byte first.
    const MASKS = [
        0x03fff0, 0x0ffffc, 0x1ffffe, 0x3fffff, 0x3f807f, 0x3f003f, 0x007e00,
        0x007f00, 0x007f80, 0x007fc0, 0x007fe0, 0x007ff0, 0x007ff8, 0x007ffc,
        0x007efc, 0x007e7c, 0x007e1c, 0x007e0c, 0x007e04, 0x1ffffc, 0x3f0000,
        0x3f8000, 0x1fc000, 0x0fe000, 0x07f000, 0x03fc00, 0x00fe00, 0x003f80,
        0x001fc0, 0x000ff0, 0x0003f8, 0x0001fc, 0x0000fe, 0x00007f, 0x3fffe0,
        0x1fffe0, 0x00fc00, 0x003f00, 0x001f80, 0x000fc0, 0x0007e0, 0x0fc3f0,
        0x0fc1f8, 0x0fc0fc, 0x0fc07e, 0x0fc03f, 0x0fc000, 0x00003f, 0x03ffff,
        0x0fffff, 0x1fffff, 0x1f8000, 0x07e000, 0x03f000, 0x03f800, 0x01f800,
        0x01fc00, 0x000fe0, 0x0007f0, 0x080000, 0x040000, 0x020000, 0x01fe00,
        0x000000, 0x001000, 0x000800, 0x000400, 0x000200, 0x000100, 0x0000c0,
        0x000020, 0x000010, 0x000008, 0x07fff8, 0x03fe00, 0x00ffc0, 0x002000
    ];
    const ROWS = [
        0x02020100, 0x05040303, 0x05050505, 0x05050505, 0x05050505, 0x05050505, 0x05050505, 0x03030405, 0x00010202,
        0x09080706, 0x0d0c0b0a, 0x11100f0e, 0x06060612, 0x06060606, 0x06060606, 0x06060606, 0x13130606, 0x13131313,
        0x02020100, 0x14140303, 0x14141414, 0x14141414, 0x18171615, 0x1b071a19, 0x1f1e1d1c, 0x03032120, 0x03030303,
        0x02020100, 0x14140303, 0x14141414, 0x22141414, 0x22232322, 0x14141422, 0x14141414, 0x03031414, 0x00010202,
        0x25060624, 0x27262625, 0x29282827, 0x2b2a2a29, 0x2d2c2c2b, 0x03030303, 0x2e2e0303, 0x2e2e2e2e, 0x2e2e2e2e,
        0x03030303, 0x2f2f0303, 0x2f2f2f2f, 0x302f2f2f, 0x03323231, 0x14141403, 0x14141414, 0x03031414, 0x00010202,
        0x02020100, 0x2f2f0303, 0x2f2f2f2f, 0x032f2f2f, 0x03030303, 0x05050403, 0x05050505, 0x03030405, 0x00010202,
        0x03030303, 0x33140303, 0x2e2e1633, 0x35183434, 0x38373736, 0x07061a24, 0x261b2507, 0x39391c1c, 0x1e3a3a28,
        0x02020100, 0x05040303, 0x05050505, 0x03040505, 0x03020203, 0x05050403, 0x05050505, 0x03030405, 0x00010202,
        0x02020100, 0x05040303, 0x05050505, 0x03040505, 0x03030303, 0x14141403, 0x14141414, 0x03031414, 0x00010202
    ];

    // Original one-pixel recessed grooves, individually shaped to follow
    // the lower strokes of each numeral. No stipple or external decoration.
    const GROOVE_START = 22;
    const GROOVE_HEIGHT = 12;
    const GROOVES = [
        0x3b3b3b3b, 0x3c3b3b3b, 0x3f3e3d3d,
        0x40404040, 0x40404040, 0x3f184040,
        0x44434241, 0x48474645, 0x3f494848,
        0x3b3b3b3b, 0x3b3b3b3b, 0x3f383d3c,
        0x3d3d4a3f, 0x3d3d3d3d, 0x3f3d3d3d,
        0x3b3b3b3b, 0x3b3b3b3b, 0x3f383d3c,
        0x48484848, 0x48484848, 0x3f4b4647,
        0x40404c4c, 0x42424141, 0x44444343,
        0x3b3b3b3b, 0x3c3b3b3b, 0x3f3e3d3d,
        0x3b3b3b3b, 0x3b3b3b3b, 0x3f383d3c
    ];

    function unpack(words, index) {
        return MASKS[(words[index / 4] >> (8 * (index % 4))) & 0xff];
    }

    function rowMask(digit, row) {
        return row < 0 || row >= HEIGHT ? 0 : unpack(ROWS, digit * HEIGHT + row);
    }

    function interiorMask(digit, row) {
        var mask = rowMask(digit, row);
        // Preserve a continuous solid one-pixel contour, including counters.
        return mask & (mask << 1) & (mask >> 1)
            & rowMask(digit, row - 1) & rowMask(digit, row + 1);
    }

    function grooveMask(digit, row) {
        return row < GROOVE_START || row >= GROOVE_START + GROOVE_HEIGHT
            ? 0 : unpack(GROOVES, digit * GROOVE_HEIGHT + row - GROOVE_START);
    }

    function machinedRowMask(digit, row) {
        // The glyph tests verify that every groove lies inside the contour.
        return rowMask(digit, row) & ~grooveMask(digit, row);
    }
}

class PrimaryClock {
    function initialize() {}

    // Draw directly into the cleared face to preserve heap for sensor data.
    function drawValues(dc, x, y, width, height, hour, minute) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        drawPair(dc, x, y, width, height, 0, hour);
        drawPair(dc, x, y, width, height,
            PrimaryClockGlyphs.HEIGHT + PrimaryClockGlyphs.ROW_GAP, minute);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
    }

    function drawPair(dc, x, y, width, height, row, value) {
        var gap = (PrimaryClockGlyphs.DIGIT_GAP * width + PrimaryClockGlyphs.CLOCK_WIDTH / 2)
            / PrimaryClockGlyphs.CLOCK_WIDTH;
        var leftWidth = (width - gap) / 2;
        var secondX = width - leftWidth;
        var top = row * height / PrimaryClockGlyphs.CLOCK_HEIGHT;
        var bottom = (row + PrimaryClockGlyphs.HEIGHT) * height / PrimaryClockGlyphs.CLOCK_HEIGHT;
        drawDigit(dc, x, y + top, leftWidth, bottom - top, value / 10);
        drawDigit(dc, x + secondX, y + top, width - secondX, bottom - top, value % 10);
    }

    function drawDigit(dc, x, y, width, height, digit) {
        for (var py = 0; py < height; py++) {
            var row = py * PrimaryClockGlyphs.HEIGHT / height;
            var mask = PrimaryClockGlyphs.machinedRowMask(digit, row);
            // Scan runs on the original glyph grid before mapping them to
            // display pixels. Native-size digits retain every groove pixel.
            var start = 0;
            while (mask != 0) {
                while ((mask & 1) == 0) {
                    mask >>= 1;
                    start++;
                }
                var end = start;
                while ((mask & 1) != 0) {
                    mask >>= 1;
                    end++;
                }
                var left = (start * width + PrimaryClockGlyphs.WIDTH - 1) / PrimaryClockGlyphs.WIDTH;
                var right = (end * width + PrimaryClockGlyphs.WIDTH - 1) / PrimaryClockGlyphs.WIDTH;
                // A narrow digit can otherwise lose a one-pixel internal
                // groove when both sides map to the same display column.
                if (width < PrimaryClockGlyphs.WIDTH && mask != 0 && right > left + 1) {
                    var next = end;
                    var remaining = mask;
                    while ((remaining & 1) == 0) { remaining >>= 1; next++; }
                    var nextLeft = (next * width + PrimaryClockGlyphs.WIDTH - 1) / PrimaryClockGlyphs.WIDTH;
                    if (nextLeft == right) { right--; }
                }
                if (right > left) { dc.drawLine(x + left, y + py, x + right - 1, y + py); }
                start = end;
            }
        }
    }
}
