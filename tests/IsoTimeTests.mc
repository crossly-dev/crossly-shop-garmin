import Toybox.Lang;
import Toybox.Test;

(:test)
function isoInstantsToUnixSeconds(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "epoch", IsoTime.toEpoch("1970-01-01T00:00:00Z"), 0);
    ok = Check.eq(logger, "generatedAt of the example", IsoTime.toEpoch("2026-12-30T18:04:11.482Z"), 1798653851) && ok;
    ok = Check.eq(logger, "expiresAt of the example", IsoTime.toEpoch("2026-12-31T03:15:00.000Z"), 1798686900) && ok;
    ok = Check.eq(logger, "an offset", IsoTime.toEpoch("2026-12-30T20:04:11+02:00"), 1798653851) && ok;
    return ok;
}

(:test)
function isoUnreadableInstantsAreZero(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "null", IsoTime.toEpoch(null), 0);
    ok = Check.eq(logger, "empty", IsoTime.toEpoch(""), 0) && ok;
    ok = Check.eq(logger, "a day alone", IsoTime.toEpoch("2026-12-30"), 0) && ok;
    ok = Check.eq(logger, "words", IsoTime.toEpoch("tomorrow at three o'clock"), 0) && ok;
    ok = Check.eq(logger, "month 13", IsoTime.toEpoch("2026-13-30T18:04:11Z"), 0) && ok;
    return ok;
}

(:test)
function isoCalendarDays(logger as Logger) as Boolean {
    var parts = IsoTime.ymd("2027-01-02");
    var ok = Check.yes(logger, "read", parts != null);
    if (parts != null) {
        ok = Check.eq(logger, "year", parts[0], 2027) && ok;
        ok = Check.eq(logger, "month", parts[1], 1) && ok;
        ok = Check.eq(logger, "day", parts[2], 2) && ok;
    }
    ok = Check.eq(logger, "day number of the epoch", IsoTime.dayNumber("1970-01-01"), 0) && ok;
    ok = Check.eq(logger, "day number", IsoTime.dayNumber("2026-12-30"), 20817) && ok;
    ok = Check.eq(logger, "the day of an instant", IsoTime.dayNumber("2026-12-30T18:04:11.482Z"), 20817) && ok;
    var first = IsoTime.dayNumber("2026-12-31");
    var second = IsoTime.dayNumber("2027-01-01");
    if (first != null && second != null) {
        ok = Check.eq(logger, "the new year is one day on", second - first, 1) && ok;
    } else {
        ok = Check.yes(logger, "both days read", false) && ok;
    }
    return ok;
}

(:test)
function isoUnreadableDaysAreNull(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "null", IsoTime.ymd(null), null);
    ok = Check.eq(logger, "empty", IsoTime.dayNumber(""), null) && ok;
    ok = Check.eq(logger, "slashes", IsoTime.dayNumber("2026/12/30"), null) && ok;
    ok = Check.eq(logger, "words", IsoTime.dayNumber("next Monday"), null) && ok;
    ok = Check.eq(logger, "month 13", IsoTime.dayNumber("2026-13-01"), null) && ok;
    ok = Check.eq(logger, "day 0", IsoTime.dayNumber("2026-12-00"), null) && ok;
    ok = Check.eq(logger, "too short", IsoTime.dayNumber("2026-12-3"), null) && ok;
    return ok;
}
