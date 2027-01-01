import Toybox.Graphics;
import Toybox.WatchUi;

class TrainingEditor extends WatchUi.View {
    private var face;
    private var saved;
    var preview;
    var slot = 0;
    var editing = false;

    function initialize(watchFace) {
        View.initialize();
        face = watchFace;
        saved = TrainingMetrics.loadPair();
        preview = saved;
    }

    function move(direction) {
        if (!editing) {
            slot = 1 - slot;
            return;
        }
        var count = TrainingMetrics.ITEMS.size();
        var id = (preview[slot] + direction + count) % count;
        // Always start from the saved pair. Scrolling past the other metric
        // previews a swap without changing the other slot permanently.
        preview = [saved[0], saved[1]];
        preview[slot] = id;
        if (id == saved[1 - slot]) { preview[1 - slot] = saved[slot]; }
    }

    function select() {
        if (editing) {
            TrainingMetrics.savePair(preview);
            saved = preview;
            face.reloadSettings();
        }
        editing = !editing;
    }

    function cancel() {
        preview = saved;
        editing = false;
    }

    function onUpdate(dc) {
        face.drawFace(dc, preview, slot);
        var name = TrainingMetrics.ITEMS[preview[slot]][TrainingMetrics.TITLE];
        var action = !editing ? "GPS EDIT" : (preview[slot] == saved[1 - slot] ? "GPS SWAP" : "GPS SAVE");
        dc.drawText(69, 0, Graphics.FONT_XTINY, editing ? "METRIC" : "SLOT", Graphics.TEXT_JUSTIFY_CENTER);
        // Up/down chevrons flank the control that the buttons currently change.
        var arrowsY = editing ? 138 : 24;
        var arrowsX = editing ? 23 : 42;
        for (var i = 0; i < 4; i++) {
            dc.fillRectangle(arrowsX - i, arrowsY + i, i * 2 + 1, 1);
            dc.fillRectangle((editing ? 153 : 96) - i, arrowsY + 6 - i, i * 2 + 1, 1);
        }
        dc.drawText(69, 18, Graphics.FONT_TINY, slot == 0 ? "Left" : "Right", Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(88, 132, Graphics.FONT_TINY, name, Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(88, 151, FaceText.FONT, action, Graphics.TEXT_JUSTIFY_CENTER);
    }
}

class TrainingEditorDelegate extends WatchUi.BehaviorDelegate {
    private var editor;
    function initialize(view) {
        BehaviorDelegate.initialize();
        editor = view;
    }
    function onNextPage() { editor.move(1); WatchUi.requestUpdate(); return true; }
    function onPreviousPage() { editor.move(-1); WatchUi.requestUpdate(); return true; }
    function onSelect() { editor.select(); WatchUi.requestUpdate(); return true; }
    function onBack() {
        if (editor.editing) {
            editor.cancel();
            WatchUi.requestUpdate();
        } else {
            WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        }
        return true;
    }
}
