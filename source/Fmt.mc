// Display helpers shared by the screens and the glance: money, counts, days, clock times. Pure functions.
import Toybox.Lang;

(:glance)
module Fmt {

    //! Currencies whose minor unit is the whole unit (no decimals), and those with three decimals. Every other
    //! currency has two.
    const ZERO_DECIMALS = "BIF CLP DJF GNF ISK JPY KMF KRW PYG RWF UGX VND VUV XAF XOF XPF";
    const THREE_DECIMALS = "BHD IQD JOD KWD LYD OMR TND";

    //! "1234567" -> "1,234,567".
    function group(digits as String) as String {
        var length = digits.length();
        var out = "";
        for (var i = 0; i < length; i++) {
            out += Txt.slice(digits, i, i + 1);
            var left = length - i - 1;
            if (left > 0 && left % 3 == 0) {
                out += ",";
            }
        }
        return out;
    }

    //! How many digits follow the decimal point in this currency: 0, 2 or 3.
    function minorDigits(currency as String) as Number {
        if (ZERO_DECIMALS.find(currency) != null) {
            return 0;
        }
        if (THREE_DECIMALS.find(currency) != null) {
            return 3;
        }
        return 2;
    }

    //! An amount in minor units with its own currency: "$52.00" for USD, "EUR 52.00" for any other code.
    //! Null (show no amount) when the amount is missing or negative, or the currency is not three letters A to Z:
    //! nothing here assumes dollars.
    function money(minor as Long or Null, currency as String or Null) as String or Null {
        if (minor == null || currency == null || minor < 0l || !Txt.isCurrency(currency)) {
            return null;
        }
        var digits = minorDigits(currency);
        var divisor = 1l;
        if (digits == 2) {
            divisor = 100l;
        } else if (digits == 3) {
            divisor = 1000l;
        }
        var whole = minor / divisor;
        var text = group(whole.toString());
        if (digits > 0) {
            var fraction = (minor % divisor).toNumber();
            text += "." + fraction.format(digits == 2 ? "%02d" : "%03d");
        }
        if (currency.equals("USD")) {
            return "$" + text;
        }
        return currency + " " + text;
    }

    //! The api writes a headline as "<what happened>: <the item>" ("Out for delivery: Nike Dunk Low Panda").
    //! A glance line holds about 14 characters, so the glance shows the two halves on its two lines.
    //! The first half; the whole text when it has no ": " in it ("2 unread messages", or a kind added later).
    function headlineStatus(text as String) as String {
        var at = text.find(": ");
        if (at == null || at == 0) {
            return text;
        }
        return Txt.slice(text, 0, at);
    }

    //! The second half: the item. "" when the headline has none.
    function headlineSubject(text as String) as String {
        var at = text.find(": ");
        if (at == null || at == 0) {
            return "";
        }
        return Txt.trim(Txt.slice(text, at + 2, text.length()));
    }

    function count(value as Number or Null, unknown as String) as String {
        return value == null ? unknown : group(value.toString());
    }

    //! "Jan" to "Dec" for 1 to 12.
    function monthName(month as Number) as String {
        var names = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"] as Array<String>;
        if (month < 1 || month > 12) {
            return "";
        }
        return names[month - 1];
    }

    //! A calendar day against the watch's own today: the word for today, tomorrow or yesterday, else "Jan 2".
    //! `day` and `today` are day numbers (IsoTime.daysFromCivil); `words` is [today, tomorrow, yesterday].
    function dayText(day as Number, today as Number, month as Number, dayOfMonth as Number, words as Array<String>) as String {
        var difference = day - today;
        if (difference == 0) {
            return words[0];
        }
        if (difference == 1) {
            return words[1];
        }
        if (difference == -1) {
            return words[2];
        }
        return monthName(month) + " " + dayOfMonth.toString();
    }

    //! "5:07 PM" or "17:07".
    function clock(hour as Number, minute as Number, is24Hour as Boolean) as String {
        if (is24Hour) {
            return hour.format("%02d") + ":" + minute.format("%02d");
        }
        var displayHour = hour % 12;
        if (displayHour == 0) {
            displayHour = 12;
        }
        return displayHour.format("%d") + ":" + minute.format("%02d") + (hour < 12 ? " AM" : " PM");
    }

    //! A clock time alone when it falls on the watch's own today, else "Dec 31, 3:15 PM".
    function whenText(sameDay as Boolean, month as Number, dayOfMonth as Number, clockText as String) as String {
        if (sameDay) {
            return clockText;
        }
        return monthName(month) + " " + dayOfMonth.toString() + ", " + clockText;
    }
}
