import Toybox.Test;

(:test)
function solarTrackDay(logger) {
    var last = SolarTrack.indexAt(SkyTime.MINUTES_PER_DAY - 1);
    var steps = 0;
    var minDistance = SolarTrack.RADIUS - 0.5;
    var maxDistance = SolarTrack.RADIUS + 0.5;
    for (var minute = 0; minute < SkyTime.MINUTES_PER_DAY; minute++) {
        var index = SolarTrack.indexAt(minute);
        var x = SolarTrack.dx(index);
        var y = SolarTrack.dy(index);
        var squared = x*x + y*y;
        Test.assert(squared >= minDistance*minDistance && squared <= maxDistance*maxDistance);
        if (index != last) {
            Test.assert(index == (last + 1) % SolarTrack.COUNT);
            Test.assert((x - SolarTrack.dx(last)).abs() <= 1 && (y - SolarTrack.dy(last)).abs() <= 1);
            Test.assert(SolarTrack.dx(last)*y - SolarTrack.dy(last)*x > 0);
            steps++;
        }
        last = index;
    }
    Test.assertEqual(SolarTrack.COUNT, steps);
    Test.assertEqual(SolarTrack.RADIUS, SolarTrack.dy(SolarTrack.indexAt(0)));
    Test.assertEqual(-SolarTrack.RADIUS, SolarTrack.dx(SolarTrack.indexAt(360)));
    Test.assertEqual(-SolarTrack.RADIUS, SolarTrack.dy(SolarTrack.indexAt(720)));
    Test.assertEqual(SolarTrack.RADIUS, SolarTrack.dx(SolarTrack.indexAt(1080)));
    return true;
}

// Capture the renderer's actual spans, independent of the simulator skin.
(:test)
class TrackPixels {
    const SIDE = 57;
    var pixels;
    function initialize() {
        pixels = new [SIDE * SIDE];
    }
    function drawPoint(x, y) {
        pixels[y * SIDE + x] = true;
    }
    function drawLine(x, y, endX, endY) {
        drawPoint(x, y);
        while (x != endX || y != endY) {
            if (x != endX) { x += x < endX ? 1 : -1; }
            if (y != endY) { y += y < endY ? 1 : -1; }
            drawPoint(x, y);
        }
    }
}

(:test)
function daylightThickness(logger) {
    var grid = new TrackPixels();
    var side = grid.SIDE;
    var center = side / 2;
    for (var i = 0; i < SolarTrack.COUNT; i++) {
        SolarTrack.drawSlice(grid, center, center, i);
    }
    // Allow edge rounding only. Require a solid core and symmetric edges.
    var inner = SolarTrack.RADIUS - 1.25;
    var outer = SolarTrack.RADIUS + 1.25;
    for (var y = -center; y <= center; y++) {
        for (var x = -center; x <= center; x++) {
            var squared = x*x + y*y;
            var lit = grid.pixels[(center+y)*side + center+x] != null;
            if (squared >= inner*inner && squared <= outer*outer) {
                Test.assert(lit);
            }
            if (lit) {
                Test.assert(squared >= 24.4*24.4 && squared <= 27.6*27.6);
                Test.assert(grid.pixels[(center+x)*side + center+y] != null);
                Test.assert(grid.pixels[(center+y)*side + center-x] != null);
            }
        }
    }
    // Check the top octant for isolated bulges and gaps.
    for (var col = 0; col <= 17; col++) {
        var width = 0;
        var last = -1;
        for (var row = col; row <= center; row++) {
            if (grid.pixels[(center+row)*side + center+col] != null) {
                Test.assert(last == -1 || row == last + 1);
                last = row;
                width++;
            }
        }
        Test.assertEqual(col < 13 ? 3 : 4, width);
    }
    return true;
}
