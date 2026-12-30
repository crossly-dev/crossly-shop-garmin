// Demo build only (monkey.demo.jungle): the "busy account" example of the api's contract instead of the network, so
// the screens can be looked at and photographed in the simulator without a Crossly account. The example's dates are
// moved so that its "today" (2026-12-30) is the day the demo runs; nothing else is changed. The data itself is in
// DemoFixture.mc, generated from fixtures/busy.json. Never ship a demo build.
import Toybox.Lang;

(:demo, :glance)
module Demo {

    function enabled() as Boolean {
        return true;
    }

    function summary() as Dictionary {
        return DemoSummary.get();
    }
}

(:demo)
module DemoBody {

    //! The day the example was written for.
    const FIXTURE_DAY = "2026-12-30";

    //! "YYYY-MM-DD" for a day number (the inverse of IsoTime.daysFromCivil), for days after 1970.
    function civil(days as Number) as String {
        var z = days + 719468;
        var era = z / 146097;
        var dayOfEra = z - era * 146097;
        var yearOfEra = (dayOfEra - dayOfEra / 1460 + dayOfEra / 36524 - dayOfEra / 146096) / 365;
        var year = yearOfEra + era * 400;
        var dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100);
        var shifted = (5 * dayOfYear + 2) / 153;
        var day = dayOfYear - (153 * shifted + 2) / 5 + 1;
        var month = shifted < 10 ? shifted + 3 : shifted - 9;
        if (month <= 2) {
            year++;
        }
        return year.format("%04d") + "-" + month.format("%02d") + "-" + day.format("%02d");
    }

    //! A date or an instant moved by `offset` days; anything else as it is.
    function shift(value as Object or Null, offset as Number) as Object or Null {
        if (value instanceof String) {
            var day = IsoTime.dayNumber(value);
            if (day != null) {
                return civil(day + offset) + Txt.slice(value, 10, value.length());
            }
        }
        return value;
    }

    function shiftRows(section as Dictionary or Null, keys as Array<String>, offset as Number) as Void {
        if (section == null) {
            return;
        }
        var rows = Json.arr(section, "items");
        for (var i = 0; i < rows.size(); i++) {
            var row = rows[i];
            if (row instanceof Dictionary) {
                for (var k = 0; k < keys.size(); k++) {
                    row.put(keys[k], shift(row.get(keys[k]) as Object or Null, offset));
                }
            }
        }
    }

    function body() as Dictionary {
        var answer = DemoFixture.busy();
        var start = IsoTime.dayNumber(FIXTURE_DAY);
        var offset = start == null ? 0 : Ui.today() - start;
        answer.put("generatedAt", shift(answer.get("generatedAt") as Object or Null, offset));
        shiftRows(Json.obj(answer, "orders"), ["eta", "shippedAt", "deliveredAt"] as Array<String>, offset);
        shiftRows(Json.obj(answer, "offers"), ["expiresAt"] as Array<String>, offset);
        return answer;
    }
}
