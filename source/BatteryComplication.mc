import Toybox.Application;
import Toybox.Graphics;
import Toybox.Math;
import Toybox.System;

module BatteryData {
    const SOLAR_THRESHOLD = 10; // Ignore weak solar input.
    const SOLAR_BAR_COUNT = 4;

    function percentage(value) {
        if (value == null || value < 0) { return null; }
        if (value == 0) { return 0; }
        if (value >= 100) { return 100; }
        var rounded = Math.round(value).toNumber();
        return rounded < 1 ? 1 : (rounded > 99 ? 99 : rounded);
    }

    function percentText(value) {
        return value == null ? "--" : value.format("%d") + "%";
    }

    function daysText(value) {
        if (value == null || value < 0) { return "--"; }
        if (value < 1) { return "<1d"; }
        if (value >= 1000) { return "999+"; }
        return value.toNumber().format("%d") + "d";
    }

    function fillHeight(value, height) {
        // Preserve a visibly empty/full state exclusively for 0/100%.
        if (value == null || value == 0) { return 0; }
        if (value == 100) { return height; }
        var rows = (value * height + 50) / 100;
        return rows < 1 ? 1 : (rows >= height ? height - 1 : rows);
    }

    function solarBars(value) {
        if (value == null || value < SOLAR_THRESHOLD) { return 0; }
        var intensity = value > 100 ? 100 : value;
        return (intensity * SOLAR_BAR_COUNT + 99) / 100;
    }

    function labelFilled(fillTop, centerY) {
        return centerY >= fillTop;
    }

    function labelTransition(fillTop, boxTop, boxBottom) {
        // Bottom is exclusive: touching either edge is a seamless state.
        return fillTop > boxTop && fillTop < boxBottom;
    }
}

module BatterySettings {
    const PROPERTY_KEY = "batteryFill";

    function enabled() {
        // Default to the original behaviour, including for older installs.
        return Application.Properties.getValue(PROPERTY_KEY) != false;
    }
}

class BatteryComplication {
    const REFERENCE_BODY_WIDTH = 29;
    // Bold 5x9 bitmap glyphs: hand-tuned two-pixel stems and bars, with
    // open counters and the original one-pixel character spacing.
    // Column bit 0 is the top pixel. Extra glyphs: %, d, -, <, +.
    const GLYPH_WIDTH = 5;
    const GLYPH_HEIGHT = 9;
    const GLYPH_STEP = 6;
    const GLYPH_CHARS = "0123456789%d-<+";
    private var showFill;
    private var glyphs = [
        254, 511, 387, 387, 254, // 0
        388, 390, 511, 511, 384, // 1
        450, 483, 433, 415, 398, // 2
        387, 403, 403, 511, 238, // 3
        120, 124, 102, 511, 511, // 4
        415, 415, 403, 499, 227, // 5
        254, 511, 275, 275, 225, // 6
        387, 483, 123, 31, 7,    // 7
        230, 511, 281, 281, 230, // 8
        270, 401, 401, 511, 254, // 9
        451, 99, 56, 396, 391,   // %
        240, 264, 264, 511, 511, // d
        48, 48, 48, 48, 48,     // -
        56, 124, 198, 387, 257,  // <
        48, 48, 252, 252, 48     // +
    ];

    function initialize() { reload(); }

    function reload() { showFill = BatterySettings.enabled(); }

    // The caller supplies the layout bounds. No screen-specific absolute
    // pixel coordinates, timers, network, or active sensor sampling.
    function draw(dc, x, y, width, height) {
        var stats = System.getSystemStats();
        var days = (stats has :batteryInDays) ? stats.batteryInDays : null;
        var charging = (stats has :charging) && stats.charging;
        var solar = (stats has :solarIntensity) ? stats.solarIntensity : null;
        drawValues(dc, x, y, width, height, stats.battery, days, charging, solar, showFill);
    }

    function drawValues(dc, x, y, width, height, rawPercent, days, charging, solar, backgroundEnabled) {
        var percent = BatteryData.percentage(rawPercent);
        var edge = width / REFERENCE_BODY_WIDTH;
        if (edge < 1) { edge = 1; }
        var capWidth = width / 3;
        var capHeight = height / 20;
        if (capHeight < 1) { capHeight = 1; }
        var centerX = x + width / 2;
        var bodyY = y + capHeight;
        var bodyHeight = height - capHeight;
        var bottom = y + height - edge;
        var interior = bodyHeight - edge * 2;
        var fill = backgroundEnabled ? BatteryData.fillHeight(percent, interior) : 0;
        var fillTop = bottom - fill;

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.fillRectangle(centerX - capWidth / 2, y, capWidth, capHeight);
        dc.drawRectangle(x, bodyY, width, bodyHeight);
        // Fill the entire interior between the outline strokes. The outer
        // columns of this fill are reserved for the uninterrupted level;
        // even the widest padded text cutout cannot overwrite them.
        if (fill > 0) {
            dc.fillRectangle(x + edge, fillTop, width - edge * 2, fill);
        }

        // Firmware owns its native charging screen. This bolt is rendered
        // only if it continues to call our watch face while cable-connected.
        if (charging) {
            drawBolt(dc, centerX, bodyY + bodyHeight / 2, width, fillTop);
        } else {
            drawLabel(dc, centerX, bodyY + bodyHeight / 3, width,
                BatteryData.percentText(percent), fillTop);
            drawLabel(dc, centerX, bodyY + bodyHeight * 3 / 4, width,
                BatteryData.daysText(days), fillTop);
            // Short separator, distinct from the full-width level boundary.
            var dividerY = bodyY + bodyHeight * 13 / 24;
            var dividerHalf = width / 3;
            dc.setColor(BatteryData.labelFilled(fillTop, dividerY)
                ? Graphics.COLOR_BLACK : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(centerX - dividerHalf, dividerY, centerX + dividerHalf, dividerY);
            drawSolar(dc, x, y + height + edge * 3, width, BatteryData.solarBars(solar));
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
    }

    function drawLabel(dc, centerX, centerY, bodyWidth, label, fillTop) {
        // The 4-character worst case (100%) must fit without shrinking
        // individual values. Scale every glyph uniformly from the same grid.
        var unit = bodyWidth.toFloat() / REFERENCE_BODY_WIDTH;
        var glyphHeight = Math.round(GLYPH_HEIGHT * unit).toNumber();
        var labelWidth = Math.round((label.length() * GLYPH_STEP - 1) * unit).toNumber();
        var left = centerX - labelWidth / 2;
        var top = centerY - glyphHeight / 2;
        var filled = BatteryData.labelFilled(fillTop, centerY);
        var foreground = filled ? Graphics.COLOR_BLACK : Graphics.COLOR_WHITE;
        var background = filled ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK;
        // Only mask the actual text and its one-pixel clear margin. A
        // full-width framed envelope used to hide changes in the level.
        // Keep left/right fill rails intact and never move the text itself.
        var padding = Math.round(unit).toNumber();
        if (padding < 1) { padding = 1; }
        var boxWidth = labelWidth + padding * 2;
        var boxLeft = left - padding;
        var boxTop = top - padding;
        var boxHeight = glyphHeight + padding * 2;
        if (BatteryData.labelTransition(fillTop, boxTop, boxTop + boxHeight)) {
            // A borderless contrast cutout merges with the surrounding
            // fill at either edge. Both side rails continue moving.
            dc.setColor(background, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(boxLeft, boxTop, boxWidth, boxHeight);
        }
        dc.setColor(foreground, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < label.length(); i++) {
            var index = GLYPH_CHARS.find(label.substring(i, i + 1));
            if (index == null) { continue; }
            var begin = (i * GLYPH_STEP * unit).toNumber();
            var end = Math.ceil((i * GLYPH_STEP + GLYPH_WIDTH) * unit).toNumber();
            if (end > labelWidth) { end = labelWidth; }
            for (var px = begin; px < end; px++) {
                var sourceX = (px / unit).toNumber() - i * GLYPH_STEP;
                if (sourceX < 0 || sourceX >= GLYPH_WIDTH) { continue; }
                var bits = glyphs[index * GLYPH_WIDTH + sourceX];
                for (var py = 0; py < glyphHeight; py++) {
                    var sourceY = (py / unit).toNumber();
                    if ((bits & (1 << sourceY)) != 0) {
                        dc.drawPoint(left + px, top + py);
                    }
                }
            }
        }
    }

    function drawBolt(dc, cx, cy, width, fillTop) {
        var r = width / 4;
        var q = r / 3;
        var filled = BatteryData.labelFilled(fillTop, cy);
        var background = filled ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK;
        var foreground = filled ? Graphics.COLOR_BLACK : Graphics.COLOR_WHITE;
        dc.setColor(background, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(cx - r, cy - r, r * 2 + 1, r * 2 + 1);
        dc.setColor(foreground, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([
            [cx + q, cy - r], [cx - r, cy + q],
            [cx - q, cy + q], [cx - q, cy + r],
            [cx + r, cy - q], [cx + q, cy - q]
        ]);
    }

    function drawSolar(dc, x, y, width, bars) {
        if (bars == 0) { return; }
        // Original eight-ray sun, using a ring and separated radial strokes.
        // At native size: 13px icon, with room for all four intensity bars.
        var radius = width / 9;
        var ray = width * 6 / 29;
        var inner = width * 5 / 29;
        var diagonalInner = width * 3 / 29;
        var diagonalOuter = width * 4 / 29;
        var cx = x + ray;
        var cy = y + ray;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(cx, cy, radius);
        dc.drawLine(cx, cy - inner, cx, cy - ray);
        dc.drawLine(cx, cy + inner, cx, cy + ray);
        dc.drawLine(cx - inner, cy, cx - ray, cy);
        dc.drawLine(cx + inner, cy, cx + ray, cy);
        for (var sx = -1; sx <= 1; sx += 2) {
            for (var sy = -1; sy <= 1; sy += 2) {
                dc.drawLine(cx + sx * diagonalInner, cy + sy * diagonalInner,
                    cx + sx * diagonalOuter, cy + sy * diagonalOuter);
            }
        }
        var start = cx + ray + width * 3 / 29;
        var step = (x + width - start) / BatteryData.SOLAR_BAR_COUNT;
        var barWidth = step > 1 ? step - 1 : 1;
        for (var i = 0; i < bars; i++) {
            var barHeight = (i + 1) * (ray * 2 + 1) / BatteryData.SOLAR_BAR_COUNT;
            dc.fillRectangle(start + i * step, cy + ray + 1 - barHeight, barWidth, barHeight);
        }
    }
}
