module Footer {
    const CENTER = 88;
    const DAYS = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];

    function dateText(clock) {
        return DAYS[clock.day_of_week - 1] + " " + clock.day.format("%02d") + "/" + clock.month.format("%02d");
    }

    function drawDate(dc, clock) {
        var text = dateText(clock);
        FaceText.draw(dc, CENTER - FaceText.width(dc, text) / 2, 160, text);
    }
}
