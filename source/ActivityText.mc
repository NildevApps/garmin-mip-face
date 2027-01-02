// Eight-pixel glyphs leave a gutter beside the badge even at three digits.
// Each byte describes two scanlines, high bit on the left.
module ActivityText {
    const CHARACTERS = "0123456789-hmdk+";
    const ROWS = [
        0xc3c3e77e, 0xe7c3c3c3, 0x7e, // 0
        0x18783818, 0x18181818, 0xff,
        0x0703e77e, 0xe070380e, 0xff,
        0x070307fe, 0x0703073e, 0xfe,
        0x66361e0e, 0x06ffc6c6, 0x06,
        0xfec0c0ff, 0x07030307, 0xfe,
        0xfec0703e, 0xe7c3c3e7, 0x7e,
        0x0e0703ff, 0x3030381c, 0x30,
        0xe7c3e77e, 0xe7c3e77e, 0x7e,
        0xc3c3e77e, 0x0e037fe7, 0x7c,
        0x00000000, 0x000000ff, 0x00, // -
        0xfec0c0c0, 0xc3c3c3e7, 0xc3, // h
        0xfe000000, 0xdbdbdbdb, 0xdb, // m
        0x7f030303, 0xe7c3c3e7, 0x7f, // d
        0xc6c0c0c0, 0xcefcf8cc, 0xc3, // k
        0x18180000, 0x001818ff, 0x00 // +
    ];

    function width(label) { return label.length() * 9 - 1; }

    function digitWidth(label, available, height) {
        if (height <= ActivityCell.HEIGHT) { return 8; }
        var fitted = (available + 1) / label.length() - 1;
        return fitted > 11 ? 11 : (fitted < 8 ? 8 : fitted);
    }

    function draw(dc, x, top, label) {
        drawSized(dc, x, top, label, 8, ActivityCell.HEIGHT - 2, 1);
    }

    function drawSeconds(dc, x, y, label, hour) {
        drawSecondsSized(dc, x, y, label, hour, hour ? 35 : ActivityCell.WIDTH,
            hour ? 16 : ActivityCell.HEIGHT);
    }

    function drawSecondsSized(dc, x, y, label, hour, width, height) {
        var w = hour ? 12 : 16;
        var h = hour ? height : height - 2;
        drawSized(dc, x + (width - 2 * w - 3) / 2,
            hour ? y : y + 1, label, w, h, 3);
    }

    // Reserve the full unit and a pixel beside the clock before sizing the digits.
    function drawHourDistance(dc, x, y, label) {
        var split = label.length() - 2;
        var value = label.substring(0, split);
        var unit = label.substring(split, label.length());
        var dot = value.find(".");
        var count = split - (dot == null ? 0 : 1);
        var space = 35 - 1 - BoldDigits.width(unit) - (dot == null ? 0 : 2);
        var advance = space / count;
        if (advance > 9) { advance = 9; }
        if (advance < 7 || value.equals("--")) {
            BoldDigits.draw(dc, x + (35 - BoldDigits.width(label)) / 2, y + 2, label);
            return;
        }
        x += 1 + (space - count * advance) / 2;
        for (var i = 0; i < split; i++) {
            if (i == dot) {
                dc.fillRectangle(x, y + 13, 1, 3);
                x += 2;
            } else {
                drawSized(dc, x, y, value.substring(i, i + 1), advance - 1, 16, 1);
                x += advance;
            }
        }
        BoldDigits.draw(dc, x, y + 4, unit);
    }

    function drawSized(dc, x, top, label, w, h, gap) {
        for (var i = 0; i < label.length(); i++) {
            var offset = 3 * CHARACTERS.find(label.substring(i, i + 1));
            for (var row = 0; row < 9; row++) {
                var bits = (ROWS[offset + row / 4] >> (8 * (row % 4))) & 255;
                var end = x + 8;
                while (bits != 0) {
                    while ((bits & 1) == 0) { bits >>= 1; end--; }
                    var start = end;
                    while ((bits & 1) != 0) { bits >>= 1; start--; }
                    var left = (start - x) * w / 8;
                    var y = (row * h + 4) / 9;
                    dc.fillRectangle(x + left, top + y, (end - x) * w / 8 - left,
                        ((row + 1) * h + 4) / 9 - y);
                    end = start;
                }
            }
            x += w + gap;
        }
    }
}
