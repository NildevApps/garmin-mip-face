// Compact 5x12 numerals for the inset sky display. Bit zero is at the top.
module BoldDigits {
    const WIDTH = 5;
    const HEIGHT = 12;
    const DASH = 10;
    const SYMBOLS = "0123456789-hmdk+.:°%<i";
    const COLUMNS = "7fcfffc07c077fcc08c0cffffffc00f04f87cc3c7fc3cc07c47c47fff7bc3f03f838cffffffc7fc7fc47fc77877fcfff847847783c07f873f707f00f78cfff87387378c83cc43c43fff7fc0c00c00c00c00c0ffffff030ff0fe0ff0010ff0010ff07e0ff0810ffffffffffff180360c300c00c03f00c00c0c00c0000000000031831800000000000e01101100e000c0f30f0c0f0cf030c01e0330618c0c000000ffbffb000";

    function advance(c) {
        return c.equals(":") || c.equals(".") ? 3 : 6;
    }

    function width(label) {
        var w = 0;
        for (var i = 0; i < label.length(); i++) { w += advance(label.substring(i, i + 1)); }
        return w > 0 ? w - 1 : 0;
    }

    function draw(dc, x, top, label) {
        drawSized(dc, x, top, label, HEIGHT);
    }

    function drawSized(dc, x, top, label, height) {
        for (var i = 0; i < label.length(); i++) {
            var c = label.substring(i, i + 1);
            var index = SYMBOLS.find(c);
            if (height == HEIGHT) {
                drawDigit(dc, x, top, index == null ? DASH : index);
            } else {
                drawDigitSized(dc, x, top, index == null ? DASH : index, height);
            }
            x += advance(c);
        }
    }

    function drawDigitSized(dc, x, top, digit, height) {
        for (var col = 0; col < WIDTH; col++) {
            var pos = 3 * (digit * WIDTH + col);
            var bits = COLUMNS.substring(pos, pos + 3).toNumberWithBase(16);
            for (var row = 0; row < height; row++) {
                if ((bits & (1 << (row * HEIGHT / height))) != 0) { dc.drawPoint(x + col, top + row); }
            }
        }
    }

    function drawDigit(dc, x, top, digit) {
        for (var col = 0; col < WIDTH; col++) {
            var pos = 3 * (digit * WIDTH + col);
            var bits = COLUMNS.substring(pos, pos + 3).toNumberWithBase(16);
            for (var row = 0; row < HEIGHT; row++) {
                if ((bits & (1 << row)) != 0) { dc.drawPoint(x + col, top + row); }
            }
        }
    }
}
