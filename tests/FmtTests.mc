import Toybox.Lang;
import Toybox.Test;

(:test)
function fmtGroupsThousands(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "1 digit", Fmt.group("7"), "7");
    ok = Check.eq(logger, "3 digits", Fmt.group("999"), "999") && ok;
    ok = Check.eq(logger, "4 digits", Fmt.group("1000"), "1,000") && ok;
    ok = Check.eq(logger, "7 digits", Fmt.group("1234567"), "1,234,567") && ok;
    return ok;
}

(:test)
function fmtMoneyInDollars(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "the offer of the example", Fmt.money(5200l, "USD"), "$52.00");
    ok = Check.eq(logger, "thousands", Fmt.money(123450l, "USD"), "$1,234.50") && ok;
    ok = Check.eq(logger, "cents are always shown", Fmt.money(54000l, "USD"), "$540.00") && ok;
    ok = Check.eq(logger, "one cent", Fmt.money(1l, "USD"), "$0.01") && ok;
    ok = Check.eq(logger, "zero", Fmt.money(0l, "USD"), "$0.00") && ok;
    ok = Check.eq(logger, "beyond 32 bits", Fmt.money(5000000000l, "USD"), "$50,000,000.00") && ok;
    return ok;
}

//! A row shows its own currency: any code but USD is written out in front of the amount.
(:test)
function fmtMoneyInTheRowsOwnCurrency(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "EUR", Fmt.money(5200l, "EUR"), "EUR 52.00");
    ok = Check.eq(logger, "GBP", Fmt.money(123456l, "GBP"), "GBP 1,234.56") && ok;
    ok = Check.eq(logger, "CAD is not dollars-with-a-sign", Fmt.money(5200l, "CAD"), "CAD 52.00") && ok;
    return ok;
}

(:test)
function fmtMoneyWithoutDecimals(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "JPY", Fmt.money(5200l, "JPY"), "JPY 5,200");
    ok = Check.eq(logger, "KRW", Fmt.money(1250000l, "KRW"), "KRW 1,250,000") && ok;
    ok = Check.eq(logger, "ISK zero", Fmt.money(0l, "ISK"), "ISK 0") && ok;
    ok = Check.eq(logger, "digits of JPY", Fmt.minorDigits("JPY"), 0) && ok;
    ok = Check.eq(logger, "digits of VND", Fmt.minorDigits("VND"), 0) && ok;
    return ok;
}

(:test)
function fmtMoneyWithThreeDecimals(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "KWD", Fmt.money(5200l, "KWD"), "KWD 5.200");
    ok = Check.eq(logger, "BHD", Fmt.money(1234005l, "BHD"), "BHD 1,234.005") && ok;
    ok = Check.eq(logger, "digits of TND", Fmt.minorDigits("TND"), 3) && ok;
    ok = Check.eq(logger, "digits of USD", Fmt.minorDigits("USD"), 2) && ok;
    ok = Check.eq(logger, "digits of a code not listed", Fmt.minorDigits("CHF"), 2) && ok;
    return ok;
}

//! Nothing assumes dollars: without a trustworthy currency there is no amount at all.
(:test)
function fmtMoneyShowsNothingWithoutACurrency(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "no currency", Fmt.money(5200l, null), null);
    ok = Check.eq(logger, "empty currency", Fmt.money(5200l, ""), null) && ok;
    ok = Check.eq(logger, "a symbol", Fmt.money(5200l, "$"), null) && ok;
    ok = Check.eq(logger, "lower case", Fmt.money(5200l, "usd"), null) && ok;
    ok = Check.eq(logger, "four letters", Fmt.money(5200l, "USDT"), null) && ok;
    ok = Check.eq(logger, "no amount", Fmt.money(null, "USD"), null) && ok;
    ok = Check.eq(logger, "a negative amount", Fmt.money(-5200l, "USD"), null) && ok;
    return ok;
}

//! The glance shows a headline on two short lines: what happened, and the item.
(:test)
function fmtHeadlineHalves(logger as Logger) as Boolean {
    var headline = "Out for delivery: Nike Dunk Low Panda, men's 10.5";
    var ok = Check.eq(logger, "status", Fmt.headlineStatus(headline), "Out for delivery");
    ok = Check.eq(logger, "subject", Fmt.headlineSubject(headline), "Nike Dunk Low Panda, men's 10.5") && ok;
    ok = Check.eq(logger, "no item: the whole line", Fmt.headlineStatus("2 unread messages"), "2 unread messages") && ok;
    ok = Check.eq(logger, "no item: no subject", Fmt.headlineSubject("2 unread messages"), "") && ok;
    ok = Check.eq(logger, "a colon inside the title splits once", Fmt.headlineSubject("Price drop: Lens 24-70: f/2.8"), "Lens 24-70: f/2.8") && ok;
    ok = Check.eq(logger, "a time is not a split", Fmt.headlineStatus("Pay by 3:15 PM"), "Pay by 3:15 PM") && ok;
    ok = Check.eq(logger, "empty", Fmt.headlineStatus(""), "") && ok;
    ok = Check.eq(logger, "nothing before the colon", Fmt.headlineStatus(": odd"), ": odd") && ok;
    return ok;
}

(:test)
function fmtCountShowsUnknownForNull(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "null", Fmt.count(null, "--"), "--");
    ok = Check.eq(logger, "zero", Fmt.count(0, "--"), "0") && ok;
    ok = Check.eq(logger, "grouped", Fmt.count(1200, "--"), "1,200") && ok;
    return ok;
}

(:test)
function fmtMonthNames(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "1", Fmt.monthName(1), "Jan");
    ok = Check.eq(logger, "12", Fmt.monthName(12), "Dec") && ok;
    ok = Check.eq(logger, "0", Fmt.monthName(0), "") && ok;
    ok = Check.eq(logger, "13", Fmt.monthName(13), "") && ok;
    return ok;
}

//! An arrival day is a calendar day: it is worded against the watch's own date, with no time zone involved.
(:test)
function fmtDayAgainstToday(logger as Logger) as Boolean {
    var words = ["today", "tomorrow", "yesterday"] as Array<String>;
    var today = IsoTime.daysFromCivil(2026, 12, 30);
    var ok = Check.eq(logger, "today", Fmt.dayText(IsoTime.daysFromCivil(2026, 12, 30), today, 12, 30, words), "today");
    ok = Check.eq(logger, "tomorrow", Fmt.dayText(IsoTime.daysFromCivil(2026, 12, 31), today, 12, 31, words), "tomorrow") && ok;
    ok = Check.eq(logger, "yesterday", Fmt.dayText(IsoTime.daysFromCivil(2026, 12, 29), today, 12, 29, words), "yesterday") && ok;
    ok = Check.eq(logger, "in three days, across the new year", Fmt.dayText(IsoTime.daysFromCivil(2027, 1, 2), today, 1, 2, words), "Jan 2") && ok;
    ok = Check.eq(logger, "two days ago", Fmt.dayText(IsoTime.daysFromCivil(2026, 12, 28), today, 12, 28, words), "Dec 28") && ok;
    var newYearsEve = IsoTime.daysFromCivil(2026, 12, 31);
    ok = Check.eq(logger, "tomorrow across the new year", Fmt.dayText(IsoTime.daysFromCivil(2027, 1, 1), newYearsEve, 1, 1, words), "tomorrow") && ok;
    return ok;
}

(:test)
function fmtClock(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "afternoon", Fmt.clock(15, 15, false), "3:15 PM");
    ok = Check.eq(logger, "midnight", Fmt.clock(0, 5, false), "12:05 AM") && ok;
    ok = Check.eq(logger, "noon", Fmt.clock(12, 0, false), "12:00 PM") && ok;
    ok = Check.eq(logger, "morning", Fmt.clock(3, 15, false), "3:15 AM") && ok;
    ok = Check.eq(logger, "24 hour", Fmt.clock(15, 15, true), "15:15") && ok;
    ok = Check.eq(logger, "24 hour, padded", Fmt.clock(3, 5, true), "03:05") && ok;
    return ok;
}

//! A deadline today is a time; on any other day it carries its date.
(:test)
function fmtWhen(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "today", Fmt.whenText(true, 12, 30, "3:15 PM"), "3:15 PM");
    ok = Check.eq(logger, "another day", Fmt.whenText(false, 12, 31, "3:15 AM"), "Dec 31, 3:15 AM") && ok;
    ok = Check.eq(logger, "24 hour", Fmt.whenText(false, 1, 2, "16:00"), "Jan 2, 16:00") && ok;
    return ok;
}
