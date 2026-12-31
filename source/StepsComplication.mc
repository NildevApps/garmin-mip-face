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
        var count = (info != null && info has :steps) ? info.steps : null;
        var goal = (info != null && info has :stepGoal) ? info.stepGoal : null;
        drawValues(dc, x, y, count, goal);
    }

    function countText(count) {
        if (count == null || count < 0) { return "--"; }
        return count > 999999 ? "999k+" : count.format("%d");
    }

    function drawValues(dc, x, y, count, goal) {
        GoalBadge.draw(dc, x + BADGE_X, y, GoalBadge.fillHeight(count, goal), FOOTPRINTS);
        var label = countText(count);
        var left = x + ActivityCell.ROW_WIDTH - RIGHT_INSET - BoldDigits.width(label, 1);
        // Keep a two-pixel gutter even for a six-digit day.
        var minLeft = x + BADGE_X + GoalBadge.SIZE + 2;
        BoldDigits.draw(dc, left < minLeft ? minLeft : left, y + ActivityCell.LABEL_Y, label, 1);
    }
}
