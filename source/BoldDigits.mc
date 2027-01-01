// Compact 5x12 numerals for the inset sky display. Bit zero is at the top.
module BoldDigits {
    const WIDTH = 5;
    const HEIGHT = 12;
    const DASH = 10;
    const COLUMNS = [
        2044, 4095, 3079, 3079, 2044, // 0
        3080, 3084, 4095, 4095, 3072, // 1
        3844, 3975, 3267, 3199, 3132, // 2
        3079, 3143, 3143, 4095, 1980, // 3
        1008, 1016, 908, 4095, 4095, // 4
        3199, 3199, 3143, 4039, 1927, // 5
        2044, 4095, 2119, 2119, 1923, // 6
        3079, 3975, 1015, 127, 15, // 7
        1932, 4095, 2163, 2163, 1932, // 8
        2108, 3139, 3139, 4095, 2044, // 9
        192, 192, 192, 192, 192 // -
    ];

    function drawDigit(dc, x, top, digit) {
        for (var col = 0; col < WIDTH; col++) {
            var bits = COLUMNS[digit * WIDTH + col];
            for (var row = 0; row < HEIGHT; row++) {
                if ((bits & (1 << row)) != 0) { dc.drawPoint(x + col, top + row); }
            }
        }
    }
}
