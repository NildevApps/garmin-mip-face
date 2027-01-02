import Toybox.Graphics;

class StepsComplication {
    // Original split-heel footprints, drawn on an 8 x 8 grid inside the badge.
    const FOOTPRINTS = [
        [3, 2],       // .##.....
        [2, 3],       // ###.....
        [2, 3, 7, 2], // ###..##.
        [3, 2, 7, 3], // .##..###
        [7, 3],       // .....###
        [3, 2, 7, 2], // .##..##.
        [],           // ........
        [7, 2]        // .....##.
    ];
    const BADGE_X = 7;
    const RIGHT_INSET = 9;

    function initialize() {}

    function draw(dc, x, y, info) {
        drawSized(dc, x, y, info, ActivityCell.HEIGHT);
    }

    function drawSized(dc, x, y, info, height) {
        var count = (info != null && info has :steps) ? info.steps : null;
        var goal = (info != null && info has :stepGoal) ? info.stepGoal : null;
        drawValuesSized(dc, x, y, count, goal, height);
    }

    function countText(count) {
        if (count == null || count < 0) { return "--"; }
        return count > 999999 ? "999k+" : count.format("%d");
    }

    function drawValues(dc, x, y, count, goal) {
        drawValuesSized(dc, x, y, count, goal, ActivityCell.HEIGHT);
    }

    function drawValuesSized(dc, x, y, count, goal, height) {
        var size = height - 2;
        GoalBadge.drawSized(dc, x + BADGE_X, y + 1, GoalBadge.fillHeight(count, goal), FOOTPRINTS, size);
        var label = countText(count);
        // Keep a two-pixel gutter even for a six-digit day.
        var minLeft = x + BADGE_X + size + 2;
        var right = x + ActivityCell.ROW_WIDTH - RIGHT_INSET;
        var digitWidth = ActivityText.digitWidth(label, right - minLeft, height);
        var left = right - (label.length() * (digitWidth + 1) - 1);
        dc.setColor(FaceTheme.foreground, Graphics.COLOR_TRANSPARENT);
        ActivityText.drawSized(dc, left < minLeft ? minLeft : left, y + 1, label, digitWidth, height - 2, 1);
    }
}
