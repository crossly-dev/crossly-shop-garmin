import Toybox.Lang;
import Toybox.Math;
import Toybox.Test;

(:test)
function jsonNumReadsEveryNumberType(logger as Logger) as Boolean {
    var body = { "n" => 12, "l" => 5000000000l, "f" => 1.5f, "d" => 2.25d, "s" => "19.99", "bad" => "abc", "null" => null, "b" => true } as Dictionary;
    var ok = Check.near(logger, "Number", Json.num(body, "n"), 12.0d);
    ok = Check.near(logger, "Long", Json.num(body, "l"), 5000000000.0d) && ok;
    ok = Check.near(logger, "Float", Json.num(body, "f"), 1.5d) && ok;
    ok = Check.near(logger, "Double", Json.num(body, "d"), 2.25d) && ok;
    ok = Check.near(logger, "numeric string", Json.num(body, "s"), 19.99d) && ok;
    ok = Check.eq(logger, "text", Json.num(body, "bad"), null) && ok;
    ok = Check.eq(logger, "null", Json.num(body, "null"), null) && ok;
    ok = Check.eq(logger, "boolean", Json.num(body, "b"), null) && ok;
    ok = Check.eq(logger, "missing", Json.num(body, "nope"), null) && ok;
    return ok;
}

(:test)
function jsonIntTruncates(logger as Logger) as Boolean {
    var body = { "a" => 7, "b" => 7.9d, "c" => "3" } as Dictionary;
    var ok = Check.eq(logger, "Number", Json.int(body, "a"), 7);
    ok = Check.eq(logger, "Double", Json.int(body, "b"), 7) && ok;
    ok = Check.eq(logger, "string", Json.int(body, "c"), 3) && ok;
    ok = Check.eq(logger, "missing", Json.int(body, "d"), null) && ok;
    return ok;
}

(:test)
function jsonStrTrimsAndDropsEmpty(logger as Logger) as Boolean {
    var body = { "a" => " UPS ", "b" => "   ", "c" => 5, "d" => null } as Dictionary;
    var ok = Check.eq(logger, "trimmed", Json.str(body, "a"), "UPS");
    ok = Check.eq(logger, "blank", Json.str(body, "b"), null) && ok;
    ok = Check.eq(logger, "number", Json.str(body, "c"), null) && ok;
    ok = Check.eq(logger, "null", Json.str(body, "d"), null) && ok;
    return ok;
}

(:test)
function jsonBoolObjArr(logger as Logger) as Boolean {
    var body = { "t" => true, "o" => { "name" => "x" }, "a" => [1, 2], "s" => "true" } as Dictionary;
    var ok = Check.eq(logger, "bool", Json.bool(body, "t"), true);
    ok = Check.eq(logger, "string is not a bool", Json.bool(body, "s"), null) && ok;
    ok = Check.yes(logger, "obj", Json.obj(body, "o") != null) && ok;
    ok = Check.eq(logger, "array is not an obj", Json.obj(body, "a"), null) && ok;
    ok = Check.eq(logger, "arr size", Json.arr(body, "a").size(), 2) && ok;
    ok = Check.eq(logger, "missing arr is empty", Json.arr(body, "nope").size(), 0) && ok;
    ok = Check.eq(logger, "obj is not an arr", Json.arr(body, "o").size(), 0) && ok;
    return ok;
}

(:test)
function jsonCountIsAWholeNumberFromZeroUp(logger as Logger) as Boolean {
    var body = { "a" => 4, "zero" => 0, "d" => 3.0d, "neg" => -1, "s" => "abc", "n" => null, "o" => { "count" => 2 }, "huge" => 5000000000l } as Dictionary;
    var ok = Check.eq(logger, "Number", Json.count(body, "a"), 4);
    ok = Check.eq(logger, "zero", Json.count(body, "zero"), 0) && ok;
    ok = Check.eq(logger, "Double", Json.count(body, "d"), 3) && ok;
    ok = Check.eq(logger, "negative reads as missing", Json.count(body, "neg"), null) && ok;
    ok = Check.eq(logger, "text", Json.count(body, "s"), null) && ok;
    ok = Check.eq(logger, "null", Json.count(body, "n"), null) && ok;
    ok = Check.eq(logger, "an object is not a count", Json.count(body, "o"), null) && ok;
    ok = Check.eq(logger, "missing", Json.count(body, "nope"), null) && ok;
    ok = Check.eq(logger, "beyond any account: held at the ceiling", Json.count(body, "huge"), Json.COUNT_CEILING) && ok;
    return ok;
}

//! NaN and infinity never reach a screen and never trap: they read as missing.
(:test)
function jsonNotANumberAndInfinityReadAsMissing(logger as Logger) as Boolean {
    var nan = Math.sqrt(-1.0d);
    var big = 1000000000000000000.0d;
    var infinite = big;
    for (var i = 0; i < 20; i++) {
        infinite = infinite * big;
    }
    var body = { "nan" => nan, "inf" => infinite, "minus" => -infinite, "big" => big } as Dictionary;
    var ok = Check.eq(logger, "NaN as a number", Json.num(body, "nan"), null);
    ok = Check.eq(logger, "NaN as a count", Json.count(body, "nan"), null) && ok;
    ok = Check.eq(logger, "NaN as an amount", Json.long(body, "nan"), null) && ok;
    ok = Check.eq(logger, "infinity as a count", Json.count(body, "inf"), null) && ok;
    ok = Check.eq(logger, "infinity as an amount", Json.long(body, "inf"), null) && ok;
    ok = Check.eq(logger, "minus infinity as a count", Json.count(body, "minus"), null) && ok;
    ok = Check.eq(logger, "minus infinity as an amount", Json.long(body, "minus"), null) && ok;
    ok = Check.eq(logger, "1e18 as an amount", Json.long(body, "big"), null) && ok;
    ok = Check.eq(logger, "1e18 as a count", Json.count(body, "big"), null) && ok;
    return ok;
}

(:test)
function jsonLongReadsAmountsInMinorUnits(logger as Logger) as Boolean {
    var body = { "a" => 5200, "l" => 5000000000l, "d" => 6800.0d, "s" => "cheap", "n" => null } as Dictionary;
    var ok = Check.eq(logger, "Number", Json.long(body, "a"), 5200l);
    ok = Check.eq(logger, "Long", Json.long(body, "l"), 5000000000l) && ok;
    ok = Check.eq(logger, "Double", Json.long(body, "d"), 6800l) && ok;
    ok = Check.eq(logger, "text", Json.long(body, "s"), null) && ok;
    ok = Check.eq(logger, "null", Json.long(body, "n"), null) && ok;
    return ok;
}
