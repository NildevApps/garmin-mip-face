import Toybox.Graphics;

module GoalBadge {
    const SIZE = 12;
    const INTERIOR = SIZE - 2;

    function fillHeight(count, goal) {
        if (count == null || count <= 0 || goal == null || goal <= 0) { return 0; }
        if (count >= goal) { return INTERIOR; }
        // Reserve empty and full for zero and goal, even with large goals.
        var rows = (count * INTERIOR + goal / 2) / goal;
        return rows < 1 ? 1 : (rows >= INTERIOR ? INTERIOR - 1 : rows);
    }

    // Each of the eight glyph rows holds (x offset, width) pairs.
    function draw(dc, x, y, fill, glyph) {
        drawSized(dc, x, y, fill, glyph, SIZE);
    }

    function scaledRun(dc, x, y, left, top, width, height, size) {
        var x1 = left * size / SIZE;
        var y1 = top * size / SIZE;
        dc.fillRectangle(x + x1, y + y1, (left + width) * size / SIZE - x1,
            (top + height) * size / SIZE - y1);
    }

    function drawSized(dc, x, y, fill, glyph, size) {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
        scaledRun(dc, x, y, 1, 0, INTERIOR, 1, size);
        scaledRun(dc, x, y, 1, SIZE - 1, INTERIOR, 1, size);
        scaledRun(dc, x, y, 0, 1, 1, INTERIOR, size);
        scaledRun(dc, x, y, SIZE - 1, 1, 1, INTERIOR, size);
        var fillTop = y + 1 + INTERIOR - fill;
        if (fill > 0) { scaledRun(dc, x, y, 1, fillTop - y, INTERIOR, fill, size); }
        // Switch ink once, even if the level crosses a gap between strokes.
        var firstLight = fillTop < y + 2 ? y + 2 : fillTop;
        for (var i = 0; i < glyph.size(); i++) {
            var row = y + 2 + i;
            if (row == firstLight) {
                dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            }
            var runs = glyph[i];
            for (var j = 0; j < runs.size(); j += 2) {
                scaledRun(dc, x, y, runs[j], row - y, runs[j + 1], 1, size);
            }
        }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
    }
}
