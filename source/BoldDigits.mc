import Toybox.Math;

module BoldDigits {
    // Bold 5x9 bitmap glyphs: hand-tuned two-pixel stems and bars, with
    // open counters and the original one-pixel character spacing.
    // Column bit 0 is the top pixel.
    const GLYPH_WIDTH = 5;
    const GLYPH_HEIGHT = 9;
    const GLYPH_STEP = 6;
    const GLYPH_CHARS = "0123456789%d-<+khmGPSEDITWAV°: /MNOFRUH";
    const GLYPHS = [
        254, 511, 387, 387, 254, // 0
        388, 390, 511, 511, 384, // 1
        450, 483, 433, 415, 398, // 2
        387, 403, 403, 511, 238, // 3
        120, 124, 102, 511, 511, // 4
        415, 415, 403, 499, 227, // 5
        254, 511, 275, 275, 225, // 6
        387, 483, 123, 31, 7,    // 7
        230, 511, 281, 281, 230, // 8
        270, 401, 401, 511, 254, // 9
        451, 99, 56, 396, 391,   // %
        240, 264, 264, 511, 511, // d
        48, 48, 48, 48, 48,     // -
        56, 124, 198, 387, 257,  // <
        48, 48, 252, 252, 48,    // +
        511, 511, 112, 216, 396, // k
        511, 511, 24, 504, 496, // h
        504, 24, 248, 24, 496,  // m
        // Compact GPS action hints in the on-watch editor.
        254, 511, 387, 435, 246, // G
        511, 511, 51, 51, 30,    // P
        398, 415, 403, 499, 227, // S
        511, 511, 403, 403, 387, // E
        511, 511, 387, 387, 254, // D
        387, 387, 511, 387, 387, // I
        3, 3, 511, 3, 3,         // T
        255, 384, 240, 384, 255, // W
        510, 511, 99, 99, 510,   // A
        63, 240, 448, 240, 63,   // V
        2, 5, 2, 0, 0,           // degree
        0, 108, 108, 0, 0,      // :
        0, 0, 0, 0, 0,          // space
        384, 96, 24, 6, 1,      // /
        511, 6, 24, 6, 511,     // M
        511, 12, 48, 192, 511,  // N
        254, 511, 257, 511, 254,// O
        511, 511, 19, 19, 3,    // F
        511, 511, 51, 115, 414, // R
        255, 511, 384, 511, 255,// U
        511, 511, 48, 511, 511  // H
    ];

    function width(label, unit) {
        return Math.round((label.length() * GLYPH_STEP - 1) * unit).toNumber();
    }

    function height(unit) {
        return Math.round(GLYPH_HEIGHT * unit).toNumber();
    }

    function draw(dc, left, top, label, unit) {
        var labelWidth = width(label, unit);
        var glyphHeight = height(unit);
        for (var i = 0; i < label.length(); i++) {
            var index = GLYPH_CHARS.find(label.substring(i, i + 1));
            if (index == null) { continue; }
            var begin = (i * GLYPH_STEP * unit).toNumber();
            var end = Math.ceil((i * GLYPH_STEP + GLYPH_WIDTH) * unit).toNumber();
            if (end > labelWidth) { end = labelWidth; }
            for (var px = begin; px < end; px++) {
                var sourceX = (px / unit).toNumber() - i * GLYPH_STEP;
                if (sourceX < 0 || sourceX >= GLYPH_WIDTH) { continue; }
                var bits = GLYPHS[index * GLYPH_WIDTH + sourceX];
                for (var py = 0; py < glyphHeight; py++) {
                    var sourceY = (py / unit).toNumber();
                    if ((bits & (1 << sourceY)) != 0) {
                        dc.drawPoint(left + px, top + py);
                    }
                }
            }
        }
    }
}
