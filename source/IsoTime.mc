// ISO 8601 timestamps ("2026-12-28T17:05:09.123Z") to Unix seconds, without device APIs so it can be unit tested.
import Toybox.Lang;

module IsoTime {

    function part(text as String, from as Number, to as Number) as Number or Null {
        var digits = Txt.slice(text, from, to);
        var chars = digits.toCharArray();
        if (chars.size() != to - from) {
            return null;
        }
        for (var i = 0; i < chars.size(); i++) {
            var code = chars[i].toNumber();
            if (code < 48 || code > 57) {
                return null;
            }
        }
        return digits.toNumber();
    }

    //! Days from 1970-01-01 to the given civil date (proleptic Gregorian calendar).
    function daysFromCivil(year as Number, month as Number, day as Number) as Number {
        var y = month <= 2 ? year - 1 : year;
        var era = (y >= 0 ? y : y - 399) / 400;
        var yearOfEra = y - era * 400;
        var dayOfYear = (153 * (month + (month > 2 ? -3 : 9)) + 2) / 5 + day - 1;
        var dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear;
        return era * 146097 + dayOfEra - 719468;
    }

    //! [year, month, day] of a calendar day written "YYYY-MM-DD" (anything after the day is ignored), or null.
    function ymd(date as String or Null) as Array<Number> or Null {
        if (date == null || date.length() < 10) {
            return null;
        }
        var year = part(date, 0, 4);
        var month = part(date, 5, 7);
        var day = part(date, 8, 10);
        if (year == null || month == null || day == null) {
            return null;
        }
        if (!Txt.slice(date, 4, 5).equals("-") || !Txt.slice(date, 7, 8).equals("-")) {
            return null;
        }
        if (year < 1970 || year > 2100 || month < 1 || month > 12 || day < 1 || day > 31) {
            return null;
        }
        return [year, month, day] as Array<Number>;
    }

    //! Days from 1970-01-01 to a "YYYY-MM-DD" day, or null when it is not one.
    function dayNumber(date as String or Null) as Number or Null {
        var parts = ymd(date);
        if (parts == null) {
            return null;
        }
        return daysFromCivil(parts[0], parts[1], parts[2]);
    }

    //! Unix seconds of an ISO 8601 instant (with "Z" or a "+hh:mm" offset), or 0 when missing or unreadable.
    function toEpoch(iso as String or Null) as Number {
        if (iso == null || iso.length() < 19) {
            return 0;
        }
        var year = part(iso, 0, 4);
        var month = part(iso, 5, 7);
        var day = part(iso, 8, 10);
        var hour = part(iso, 11, 13);
        var minute = part(iso, 14, 16);
        var second = part(iso, 17, 19);
        if (year == null || month == null || day == null || hour == null || minute == null || second == null) {
            return 0;
        }
        if (year < 1970 || year > 2037 || month < 1 || month > 12 || day < 1 || day > 31 || hour > 23 || minute > 59 || second > 60) {
            return 0;
        }
        var epoch = daysFromCivil(year, month, day) * 86400 + hour * 3600 + minute * 60 + second;
        // "+hh:mm" or "-hh:mm" at the end: local time ahead of (or behind) UTC.
        var length = iso.length();
        if (length >= 25) {
            var sign = Txt.slice(iso, length - 6, length - 5);
            var offsetHours = part(iso, length - 5, length - 3);
            var offsetMinutes = part(iso, length - 2, length);
            if (offsetHours != null && offsetMinutes != null && (sign.equals("+") || sign.equals("-"))) {
                var offset = offsetHours * 3600 + offsetMinutes * 60;
                epoch = sign.equals("+") ? epoch - offset : epoch + offset;
            }
        }
        return epoch;
    }
}
