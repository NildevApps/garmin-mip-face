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

    function draw(dc, x, top, label) {
        for (var i = 0; i < label.length(); i++) {
            var offset = 3 * CHARACTERS.find(label.substring(i, i + 1));
            for (var row = 0; row < 9; row++) {
                var bits = (ROWS[offset + row / 4] >> (8 * (row % 4))) & 255;
                var end = x + 8;
                while (bits != 0) {
                    while ((bits & 1) == 0) { bits >>= 1; end--; }
                    var start = end;
                    while ((bits & 1) != 0) { bits >>= 1; start--; }
                    dc.fillRectangle(start, top + row * 2, end - start, 2);
                    end = start;
                }
            }
            x += 9;
        }
    }
}
