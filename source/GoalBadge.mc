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
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.fillRectangle(x + 1, y, INTERIOR, 1);
        dc.fillRectangle(x + 1, y + SIZE - 1, INTERIOR, 1);
        dc.fillRectangle(x, y + 1, 1, INTERIOR);
        dc.fillRectangle(x + SIZE - 1, y + 1, 1, INTERIOR);
        var fillTop = y + 1 + INTERIOR - fill;
        if (fill > 0) { dc.fillRectangle(x + 1, fillTop, INTERIOR, fill); }
        // Switch ink once, even if the level crosses a gap between strokes.
        var firstDark = fillTop < y + 2 ? y + 2 : fillTop;
        for (var i = 0; i < glyph.size(); i++) {
            var row = y + 2 + i;
            if (row == firstDark) {
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            }
            var runs = glyph[i];
            for (var j = 0; j < runs.size(); j += 2) {
                dc.fillRectangle(x + runs[j], row, runs[j + 1], 1);
            }
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
    }
}
