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
    const MASKS = "03fff00ffffc1ffffe3fffff3f807f3f003f007e00007f00007f80007fc0007fe0007ff0007ff8007ffc007efc007e7c007e1c007e0c007e041ffffc3f00003f80001fc0000fe00007f00003fc0000fe00003f80001fc0000ff00003f80001fc0000fe00007f3fffe01fffe000fc00003f00001f80000fc00007e00fc3f00fc1f80fc0fc0fc07e0fc03f0fc00000003f03ffff0fffff1fffff1f800007e00003f00003f80001f80001fc00000fe00007f008000004000002000001fe000000000010000008000004000002000001000000c000002000001000000807fff803fe0000ffc0002000";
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
        var pos = 6 * ((words[index / 4] >> (8 * (index % 4))) & 0xff);
        return MASKS.substring(pos, pos + 6).toNumberWithBase(16);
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
