import Toybox.Graphics;
import Toybox.Test;

(:test)
function primaryClockMachinedGlyphs(logger) {
    var width = PrimaryClockGlyphs.WIDTH;
    var height = PrimaryClockGlyphs.HEIGHT;
    for (var digit = 0; digit < 10; digit++) {
        var removed = 0;
        for (var row = 0; row < height; row++) {
            var mask = PrimaryClockGlyphs.rowMask(digit, row);
            var interior = PrimaryClockGlyphs.interiorMask(digit, row);
            var groove = PrimaryClockGlyphs.grooveMask(digit, row);
            var machined = PrimaryClockGlyphs.machinedRowMask(digit, row);
            Test.assert(mask > 0 && mask < (1 << width));
            Test.assertEqual(interior, interior & mask);
            Test.assertEqual(groove, groove & interior);
            Test.assertEqual(mask, machined | groove);
            Test.assertEqual(0, machined & groove);
            if (row < PrimaryClockGlyphs.GROOVE_START) {
                Test.assertEqual(mask, machined);
            }
            for (var col = 0; col < width; col++) {
                var bit = 1 << col;
                if ((mask & bit) == 0) { continue; }
                var white = (machined & bit) != 0;
                if ((interior & bit) == 0) {
                    Test.assert(white);
                }
                if (!white) { removed++; }
            }
        }
        Test.assert(removed > 0 && removed <= PrimaryClockGlyphs.GROOVE_HEIGHT + width);
    }
    return true;
}

(:test)
class PrimaryClockCanvas {
    const BITS_PER_WORD = 30;
    private var pixels;
    private var width;
    private var height;

    function initialize(w, h) {
        width = w;
        height = h;
        var words = (width + BITS_PER_WORD - 1) / BITS_PER_WORD;
        pixels = new [height];
        for (var row = 0; row < height; row++) {
            pixels[row] = new [words];
            for (var word = 0; word < words; word++) { pixels[row][word] = 0; }
        }
    }

    function lit(x, y) {
        return (pixels[y][x / BITS_PER_WORD] & (1 << (x % BITS_PER_WORD))) != 0;
    }

    function setColor(fg, bg) { Test.assertEqual(Graphics.COLOR_WHITE, fg); }
    function drawLine(x, y, endX, endY) {
        Test.assertEqual(y, endY);
        Test.assert(x >= 0 && endX >= x && endX < width && y >= 0 && y < height);
        for (var col = x; col <= endX; col++) {
            Test.assert(!lit(col, y));
            var word = col / BITS_PER_WORD;
            pixels[y][word] = pixels[y][word] | (1 << (col % BITS_PER_WORD));
        }
    }
}

(:test)
function primaryClockDrawing(logger) {
    var clock = new PrimaryClock();
    var times = [[0, 0], [9, 59], [12, 34], [23, 59], [6, 7], [18, 28]];
    for (var scale = 1; scale <= 2; scale++) {
        var width = PrimaryClockGlyphs.CLOCK_WIDTH * scale;
        var height = PrimaryClockGlyphs.CLOCK_HEIGHT * scale;
        for (var t = 0; t < times.size(); t++) {
            var canvas = new PrimaryClockCanvas(width, height);
            clock.drawValues(canvas, 0, 0, width, height, times[t][0], times[t][1]);
            var lit = 0;
            var lowerRow = (PrimaryClockGlyphs.HEIGHT + PrimaryClockGlyphs.ROW_GAP) * scale;
            var rightDigit = (PrimaryClockGlyphs.WIDTH + PrimaryClockGlyphs.DIGIT_GAP) * scale;
            for (var y = 0; y < height; y++) {
                for (var x = 0; x < width; x++) {
                    var inGap = (y >= PrimaryClockGlyphs.HEIGHT * scale && y < lowerRow)
                        || (x >= PrimaryClockGlyphs.WIDTH * scale && x < rightDigit);
                    if (inGap) {
                        Test.assert(!canvas.lit(x, y));
                        continue;
                    }
                    var value = y < lowerRow ? times[t][0] : times[t][1];
                    var digit = x < rightDigit ? value / 10 : value % 10;
                    var py = y < lowerRow ? y : y - lowerRow;
                    var px = x < rightDigit ? x : x - rightDigit;
                    var row = py / scale;
                    var bit = 1 << (px / scale);
                    var expected = (PrimaryClockGlyphs.machinedRowMask(digit, row) & bit) != 0;
                    Test.assertEqual(expected, canvas.lit(x, y));
                    if (expected) { lit++; }
                }
            }
            Test.assert(lit > 0);
        }
    }
    return true;
}

(:test)
function primaryClockNarrowGrooves(logger) {
    var clock = new PrimaryClock();
    var width = 20;
    for (var digit = 0; digit < 10; digit++) {
        var canvas = new PrimaryClockCanvas(width, PrimaryClockGlyphs.HEIGHT);
        clock.drawDigit(canvas, 0, 0, width, PrimaryClockGlyphs.HEIGHT, digit);
        var groovePixels = 0;
        for (var row = 0; row < PrimaryClockGlyphs.HEIGHT; row++) {
            var solid = PrimaryClockGlyphs.rowMask(digit, row);
            for (var col = 0; col < width; col++) {
                var bit = 1 << (col * PrimaryClockGlyphs.WIDTH / width);
                var lit = canvas.lit(col, row);
                if (lit) { Test.assert((solid & bit) != 0); }
                else if ((solid & bit) != 0) {
                    Test.assert(row >= PrimaryClockGlyphs.GROOVE_START);
                    Test.assert(row < PrimaryClockGlyphs.GROOVE_START + PrimaryClockGlyphs.GROOVE_HEIGHT);
                    groovePixels++;
                }
            }
        }
        Test.assert(groovePixels > 0);
    }
    return true;
}
