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
    const MASKS = "00ffc003fff00ffffc1ffffe3fe1ff3f807f3f003f3fffff007e00007f00007f80007fc0007fe0007ff0007ff8007ffc007efc007e7c007e3c007e1c1ffffc3f00001f80000fc00007e00003f00001f80000fc00003f00001f80000fc00007e00003f00001f80000fc00007e00003f3fffc01fffc00fffc00fc3f00fc1f80fc0fc0fc07e0fc03f03ffff0fffff1fffff1fc00007f00003f80001fc0000fe00003f80001fc0000fe00007f00003f8";
    const ROWS = [
        0x03020100, 0x06050403, 0x06060606, 0x06060606, 0x06060606, 0x06060606, 0x06060606, 0x03040506, 0x00010203,
        0x0b0a0908, 0x0f0e0d0c, 0x13121110, 0x08080808, 0x08080808, 0x08080808, 0x08080808, 0x14080808, 0x14141414,
        0x03020100, 0x06050403, 0x15150606, 0x17161515, 0x1b1a1918, 0x1d1c1c08, 0x21201f1e, 0x07242322, 0x07070707,
        0x03020100, 0x15151503, 0x15151515, 0x25151515, 0x26272726, 0x15151525, 0x15151515, 0x03151515, 0x00010203,
        0x1c08081b, 0x1e1d1d1c, 0x281f1f1e, 0x2a292928, 0x2c2b2b2a, 0x07070707, 0x17170707, 0x17171717, 0x17171717,
        0x07070707, 0x24240707, 0x24242424, 0x2d242424, 0x072f2f2e, 0x15151507, 0x15151515, 0x03071515, 0x00010203,
        0x03020100, 0x06050403, 0x24240606, 0x07242424, 0x07070707, 0x06060507, 0x06060606, 0x03070506, 0x00010203,
        0x07070707, 0x16150707, 0x17173016, 0x19311818, 0x331a1a32, 0x0908341b, 0x1d351c09, 0x37373636, 0x3938381f,
        0x03020100, 0x06050403, 0x06060606, 0x07050606, 0x07030307, 0x06060507, 0x06060606, 0x03070506, 0x00010203,
        0x03020100, 0x06050403, 0x06060606, 0x07050606, 0x07070707, 0x15151507, 0x15151515, 0x03071515, 0x00010203
    ];

    function unpack(words, index) {
        var pos = 6 * ((words[index / 4] >> (8 * (index % 4))) & 0xff);
        return MASKS.substring(pos, pos + 6).toNumberWithBase(16);
    }

    function rowMask(digit, row) {
        return row < 0 || row >= HEIGHT ? 0 : unpack(ROWS, digit * HEIGHT + row);
    }
}

class PrimaryClock {
    function initialize() {}

    // Draw directly into the cleared face to preserve heap for sensor data.
    function drawValues(dc, x, y, width, height, hour, minute) {
        dc.setColor(FaceTheme.background, Graphics.COLOR_TRANSPARENT);
        drawPair(dc, x, y, width, height, 0, hour);
        drawPair(dc, x, y, width, height,
            PrimaryClockGlyphs.HEIGHT + PrimaryClockGlyphs.ROW_GAP, minute);
        dc.setColor(FaceTheme.background, FaceTheme.foreground);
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
            var mask = PrimaryClockGlyphs.rowMask(digit, row);
            // Scan runs on the original glyph grid before mapping them to
            // display pixels.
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
                if (right > left) { dc.drawLine(x + left, y + py, x + right - 1, y + py); }
                start = end;
            }
        }
    }
}
