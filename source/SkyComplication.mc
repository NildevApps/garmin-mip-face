import Toybox.Graphics;
import Toybox.Math;

class SkyComplication {
    const LAYER_X = 112;
    const LAYER_SIZE = 64;
    const CENTER_X = 144 - LAYER_X;
    const RING_Y = 31;
    const DOT_COUNT = 40;
    const MARKER_RADIUS = 2;
    const MARKER_INTERVAL_MINUTES = 1;

    const MOON_Y = 24;
    const MOON_RADIUS = 11;
    // Sample pixel centres inside a radius of 11.5, discarding the fractional square.
    const MOON_RADIUS_SQUARED = MOON_RADIUS * (MOON_RADIUS + 1);
    const FULL_PHASE = 0.5;
    const NEW_MOON_COSINE = 0.995;

    const DIGIT_STEP = BoldDigits.WIDTH + 1;
    // Centre the 31-pixel row higher in the circle to clear the moving marker.
    const TIME_TOP = 36;
    const TIME_BOTTOM = TIME_TOP + BoldDigits.HEIGHT - 1;
    const ARROW_X = CENTER_X - 13;
    const ARROW_SIZE = 2;
    const TIME_X = ARROW_X + ARROW_SIZE + 2;
    const COLON_OFFSET = 2 * DIGIT_STEP;
    const MINUTE_OFFSET = COLON_OFFSET + 2;

    private var layer;
    private var layerBackground;
    private var markerMinute;
    private var markerX;
    private var markerY;
    private var data;
    function initialize() {
        data = new SkyData();
    }

    // One reusable monochrome buffer for the slow-changing graphics.
    function draw(dc, stamp, clock) {
        var dirty = data.update(stamp, clock);
        if (layer == null) {
            if (Graphics has :createBufferedBitmap) {
                layer = Graphics.createBufferedBitmap({:width => LAYER_SIZE, :height => LAYER_SIZE}).get();
            } else {
                layer = new Graphics.BufferedBitmap({:width => LAYER_SIZE, :height => LAYER_SIZE});
            }
            dirty = true;
        }
        if (dirty || layerBackground != FaceTheme.solarBackground) {
            layerBackground = FaceTheme.solarBackground;
            var canvas = layer.getDc();
            canvas.setColor(FaceTheme.solarForeground, FaceTheme.solarBackground);
            canvas.clear();
            drawRing(canvas);
            drawMoon(canvas, data.phase);
            drawTime(canvas, data.eventMinute, data.isSunset);
        }
        dc.drawBitmap(LAYER_X, 0, layer);
        if (data.rise != null && data.setting != null) { drawMarker(dc); }
    }

    function drawRing(dc) {
        for (var i = 0; i < DOT_COUNT; i++) {
            var dot = SolarTrack.indexAt(i * SkyTime.MINUTES_PER_DAY / DOT_COUNT);
            dc.drawPoint(CENTER_X + SolarTrack.dx(dot), RING_Y + SolarTrack.dy(dot));
        }
        if (data.rise == null || data.setting == null) { return; }
        var start = SolarTrack.indexAt(data.riseMinute);
        var stop = SolarTrack.indexAt(data.setMinute);
        // A very short day and a nearly full day can share one endpoint.
        var count = (stop - start + SolarTrack.COUNT) % SolarTrack.COUNT;
        if (count == 0 && data.rise.value() < data.setting.value() &&
            data.setting.value() - data.rise.value() > SkyTime.SECONDS_PER_DAY / 2) {
            count = SolarTrack.COUNT - 1;
        }
        for (var j = 0; j <= count; j++) {
            var point = (start + j) % SolarTrack.COUNT;
            SolarTrack.drawSlice(dc, CENTER_X, RING_Y, point);
        }
    }

    function drawMarker(dc) {
        var sample = data.minute - (data.minute % MARKER_INTERVAL_MINUTES);
        if (markerMinute != sample) {
            markerMinute = sample;
            var point = SolarTrack.indexAt(sample);
            markerX = LAYER_X + CENTER_X + SolarTrack.dx(point);
            markerY = RING_Y + SolarTrack.dy(point);
        }
        dc.setColor(FaceTheme.solarBackground, FaceTheme.solarBackground);
        dc.fillCircle(markerX, markerY, MARKER_RADIUS + 1);
        dc.setColor(FaceTheme.solarForeground, FaceTheme.solarBackground);
        dc.fillCircle(markerX, markerY, MARKER_RADIUS);
    }

    function drawMoon(dc, phase) {
        // Terminator position as a fraction of each row half-width.
        // +1 at new moon, 0 at quarters, -1 at full moon.
        var terminatorRatio = Math.cos(phase * 2 * Math.PI);
        if (terminatorRatio > NEW_MOON_COSINE) {
            dc.drawCircle(CENTER_X, MOON_Y, MOON_RADIUS);
            return;
        }
        for (var row = -MOON_RADIUS; row <= MOON_RADIUS; row++) {
            var edge = Math.sqrt(MOON_RADIUS_SQUARED - row * row);
            var span = edge.toNumber();
            var cut = Math.round(edge * terminatorRatio).toNumber();
            if (cut > span) { continue; }
            var left = phase < FULL_PHASE ? cut : -span;
            var right = phase < FULL_PHASE ? span : -cut;
            dc.drawLine(CENTER_X + left, MOON_Y + row, CENTER_X + right, MOON_Y + row);
        }
    }

    function drawTime(dc, value, down) {
        var x = value == null ? CENTER_X - COLON_OFFSET : TIME_X;
        if (value != null) {
            var tip = down ? TIME_BOTTOM : TIME_TOP;
            var wing = tip + (down ? -ARROW_SIZE : ARROW_SIZE);
            dc.drawLine(ARROW_X, TIME_TOP, ARROW_X, TIME_BOTTOM);
            dc.drawLine(ARROW_X - ARROW_SIZE, wing, ARROW_X, tip);
            dc.drawLine(ARROW_X + ARROW_SIZE, wing, ARROW_X, tip);
        }
        var hour = value == null ? null : value / SkyTime.MINUTES_PER_HOUR;
        var minute = value == null ? null : value % SkyTime.MINUTES_PER_HOUR;
        drawPair(dc, x, hour);
        dc.fillRectangle(x + COLON_OFFSET, TIME_TOP + 3, 1, 2);
        dc.fillRectangle(x + COLON_OFFSET, TIME_BOTTOM - 3, 1, 2);
        drawPair(dc, x + MINUTE_OFFSET, minute);
    }

    function drawPair(dc, x, value) {
        BoldDigits.drawDigit(dc, x, TIME_TOP, value == null ? BoldDigits.DASH : value / 10);
        BoldDigits.drawDigit(dc, x + DIGIT_STEP, TIME_TOP, value == null ? BoldDigits.DASH : value % 10);
    }
}
