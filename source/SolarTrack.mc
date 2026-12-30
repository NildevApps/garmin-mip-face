// Clockwise from midnight at the bottom. Mirror one octant to avoid
// storing 1,440 positions or rounding two coordinates independently.
module SolarTrack {
    const RADIUS = 26;
    const QUARTER = 37;
    const COUNT = QUARTER * 4;
    const QUARTER_MINUTES = SkyTime.MINUTES_PER_DAY / 4;

    // For x = 0..18, y = round(sqrt(RADIUS^2 - x^2)).
    const heights = [26,26,26,26,26,26,25,25,25,24,24,24,23,23,22,21,20,20,19];
    // Keep shallow runs exactly three pixels wide. At steeper angles
    // use four pixels in succession instead of isolated wider columns.
    // At x=18 the reflected octant completes the diagonal.
    const inner = [25,25,25,25,25,25,24,24,24,23,23,23,22,21,20,20,19,18,18];
    const outer = [27,27,27,27,27,27,26,26,26,25,25,25,24,24,23,23,22,21,20];
    // Last minute before the midpoint between adjacent pixel angles.
    // Each angle in minutes is atan2(x, y) * 720 / pi.
    const ends = [4,13,21,30,39,48,58,66,76,86,94,104,114,123,136,148,158,167,180];

    function indexAt(minute) {
        var quadrant = minute / QUARTER_MINUTES;
        var local = minute % QUARTER_MINUTES;
        var mirror = local >= QUARTER_MINUTES / 2;
        if (mirror) { local = QUARTER_MINUTES - local; }
        var lo = 0;
        var hi = ends.size() - 1;
        while (lo < hi) {
            var mid = (lo + hi) / 2;
            if (local > ends[mid]) { lo = mid + 1; }
            else { hi = mid; }
        }
        return (quadrant * QUARTER + (mirror ? QUARTER - lo : lo)) % COUNT;
    }

    function dx(index) {
        var quadrant = index / QUARTER;
        var step = index % QUARTER;
        if (quadrant % 2 == 1) { step = QUARTER - step; }
        var distance = step < heights.size() ? step : heights[QUARTER - step];
        return quadrant < 2 ? -distance : distance;
    }

    function dy(index) {
        return dx((index + COUNT - QUARTER) % COUNT);
    }

    // Reflect the same octant as the marker. Spans widen at diagonals
    // to keep the radial thickness constant, without overlapping stamps.
    function drawSlice(dc, cx, cy, index) {
        var x = dx(index);
        var y = dy(index);
        var ax = x.abs();
        var ay = y.abs();
        var sx = x < 0 ? -1 : 1;
        var sy = y < 0 ? -1 : 1;
        if (ax < ay) {
            dc.drawLine(cx + x, cy + sy * inner[ax], cx + x, cy + sy * outer[ax]);
        } else {
            dc.drawLine(cx + sx * inner[ay], cy + y, cx + sx * outer[ay], cy + y);
        }
        if (ax == heights.size() - 1 && ay == heights.size()) {
            dc.drawPoint(cx + sx * ay, cy + y);
        }
    }
}
