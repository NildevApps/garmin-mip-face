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
    const REFERENCE_BODY_WIDTH = 19;
    private var showFill;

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

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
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
            drawLabel(dc, centerX, bodyY + bodyHeight / 2, BatteryData.daysText(days), fillTop);
            drawSolar(dc, x, y + height + edge * 3, width, BatteryData.solarBars(solar));
        }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
    }

    // The Instinct cannot rotate drawText. These 7x13 bitmap columns
    // run bottom to top, with the low bit at the left of each screen row.
    const CHARS = "0123456789d-<+";


    function drawLabel(dc, cx, cy, label, fillTop) {
        var columns = Toybox.WatchUi.loadResource(Rez.Strings.BatteryFont);
        var length = label.length() * 9 - 2;
        var top = cy - length / 2;
        var filled = BatteryData.labelFilled(fillTop, cy);
        if (BatteryData.labelTransition(fillTop, top - 1, top + length + 1)) {
            dc.setColor(filled ? Graphics.COLOR_BLACK : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(cx - 7, top - 1, 15, length + 2);
        }
        dc.setColor(filled ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < label.length(); i++) {
            var offset = 7 * CHARS.find(label.substring(i, i + 1));
            var bottom = top + length - 1 - i * 9;
            for (var col = 0; col < 7; col++) {
                var pos = 4 * (offset + col);
                var bits = columns.substring(pos, pos + 4).toNumberWithBase(16);
                for (var row = 0; row < 13; row++) {
                    if ((bits & (1 << row)) != 0) { dc.drawPoint(cx - 6 + row, bottom - col); }
                }
            }
        }
    }

    function drawBolt(dc, cx, cy, width, fillTop) {
        var r = width / 4;
        var q = r / 3;
        var filled = BatteryData.labelFilled(fillTop, cy);
        var background = filled ? Graphics.COLOR_BLACK : Graphics.COLOR_WHITE;
        var foreground = filled ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK;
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
        var ray = width / 4;
        var radius = ray / 2;
        var inner = ray - 1;
        var diagonalInner = radius;
        var diagonalOuter = ray - 1;
        var cx = x + ray;
        var cy = y + ray;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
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
        var start = cx + ray + 3;
        var step = (x + width - start) / BatteryData.SOLAR_BAR_COUNT;
        var barWidth = step > 1 ? step - 1 : 1;
        for (var i = 0; i < bars; i++) {
            var barHeight = (i + 1) * (ray * 2 + 1) / BatteryData.SOLAR_BAR_COUNT;
            dc.fillRectangle(start + i * step, cy + ray + 1 - barHeight, barWidth, barHeight);
        }
    }
}
