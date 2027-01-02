import Toybox.Graphics;

class FloorsComplication {
    // Original three-step silhouette inside the 12px badge. Each pair
    // gives the horizontal offset and width of a stroke, from top to bottom.
    const STAIRS = [[7, 3], [7, 3], [7, 2], [4, 5], [4, 5], [4, 2], [2, 4], [2, 4]];

    function initialize() {}

    function draw(dc, x, y, info) {
        drawSized(dc, x, y, info, ActivityCell.HEIGHT);
    }

    function drawSized(dc, x, y, info, height) {
        var count = (info != null && info has :floorsClimbed) ? info.floorsClimbed : null;
        var goal = (info != null && info has :floorsClimbedGoal) ? info.floorsClimbedGoal : null;
        drawValuesSized(dc, x, y, count, goal, height);
    }

    function countText(count) {
        if (count == null || count < 0) { return "--"; }
        if (count < 1000) { return count.format("%d"); }
        if (count >= 10000) { return "9k+"; }
        return (count / 1000).format("%d") + (count % 1000 == 0 ? "k" : "k+");
    }

    function drawValues(dc, x, y, count, goal) {
        drawValuesSized(dc, x, y, count, goal, ActivityCell.HEIGHT);
    }

    function drawValuesSized(dc, x, y, count, goal, height) {
        var label = countText(count);
        var digitWidth = ActivityText.digitWidth(label, ActivityCell.WIDTH - 20, height);
        var left = x + ActivityCell.WIDTH - (label.length() * (digitWidth + 1) - 1);
        // Center the badge in the space before the right-aligned count.
        var size = label.length() == 3 ? 18 : height - 2;
        if (size > left - x - 2) { size = left - x - 2; }
        GoalBadge.drawSized(dc, x + (left - x - size) / 2, y + (height - size) / 2,
            GoalBadge.fillHeight(count, goal), STAIRS, size);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        ActivityText.drawSized(dc, left, y + 1, label, digitWidth, height - 2, 1);
    }
}
