import Toybox.Graphics;

class FloorsComplication {
    // Original three-step silhouette inside the 12px badge. Each pair
    // gives the horizontal offset and width of a stroke, from top to bottom.
    const STAIRS = [[7, 3], [7, 3], [7, 2], [4, 5], [4, 5], [4, 2], [2, 4], [2, 4]];

    function initialize() {}

    function draw(dc, x, y, info) {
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

    function drawValues(dc, x, y, count, goal) {
        var label = countText(count);
        var left = x + ActivityCell.WIDTH - ActivityText.width(label);
        // Center the badge in the space before the right-aligned count.
        var size = label.length() == 3 ? 18 : ActivityCell.ICON_SIZE;
        GoalBadge.drawSized(dc, x + (left - x - size) / 2, y + (ActivityCell.HEIGHT - size) / 2,
            GoalBadge.fillHeight(count, goal), STAIRS, size);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        ActivityText.draw(dc, left, y + 1, label);
    }
}
