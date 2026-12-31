import Toybox.ActivityMonitor;
import Toybox.Graphics;

class FloorsComplication {
    const BADGE_SIZE = 12;
    const INTERIOR = BADGE_SIZE - 2;
    // Original three-step silhouette inside the 12px badge. Each pair
    // gives the horizontal offset and width of a stroke, from top to bottom.
    const STAIRS = [[7, 3], [7, 3], [7, 2], [4, 5], [4, 5], [4, 2], [2, 4], [2, 4]];

    function initialize() {}

    function draw(dc, x, y) {
        var info = (Toybox has :ActivityMonitor && ActivityMonitor has :getInfo)
            ? ActivityMonitor.getInfo() : null;
        var count = (info != null && info has :floorsClimbed) ? info.floorsClimbed : null;
        var goal = (info != null && info has :floorsClimbedGoal) ? info.floorsClimbedGoal : null;
        drawValues(dc, x, y, count, goal);
    }

    function countText(count) {
        if (count == null || count < 0) { return "--"; }
        if (count < 1000) { return count.format("%d"); }
        if (count >= 10000) { return "9k+"; }
        return (count / 1000).format("%d") + (count % 1000 == 0 ? "k" : "k+");
    }

    function fillHeight(count, goal) {
        if (count == null || count <= 0 || goal == null || goal <= 0) { return 0; }
        if (count >= goal) { return INTERIOR; }
        // Reserve empty and full for zero and goal, even with large goals.
        var rows = (count * INTERIOR + goal / 2) / goal;
        return rows < 1 ? 1 : (rows >= INTERIOR ? INTERIOR - 1 : rows);
    }

    function drawValues(dc, x, y, count, goal) {
        var label = countText(count);
        var left = x + ActivityCell.WIDTH - BoldDigits.width(label, 1);
        // Center the badge in the space before the right-aligned count.
        drawBadge(dc, x + (left - x - BADGE_SIZE) / 2, y, fillHeight(count, goal));
        BoldDigits.draw(dc, left, y + ActivityCell.LABEL_Y, label, 1);
    }

    function drawBadge(dc, x, y, fill) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.fillRectangle(x + 1, y, INTERIOR, 1);
        dc.fillRectangle(x + 1, y + BADGE_SIZE - 1, INTERIOR, 1);
        dc.fillRectangle(x, y + 1, 1, INTERIOR);
        dc.fillRectangle(x + BADGE_SIZE - 1, y + 1, 1, INTERIOR);
        var fillTop = y + 1 + INTERIOR - fill;
        if (fill > 0) { dc.fillRectangle(x + 1, fillTop, INTERIOR, fill); }
        // Switch ink once, at the first stroke within the filled region.
        var firstDark = fillTop < y + 2 ? y + 2 : fillTop;
        for (var i = 0; i < STAIRS.size(); i++) {
            var row = y + 2 + i;
            if (row == firstDark) {
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            }
            dc.fillRectangle(x + STAIRS[i][0], row, STAIRS[i][1], 1);
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
    }
}
