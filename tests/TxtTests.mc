import Toybox.Lang;
import Toybox.Test;

(:test)
function txtTrimRemovesOuterWhiteSpace(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "spaces", Txt.trim("  abc  "), "abc");
    ok = Check.eq(logger, "line breaks", Txt.trim("\n\tabc\r\n"), "abc") && ok;
    ok = Check.eq(logger, "inner space kept", Txt.trim(" a b "), "a b") && ok;
    ok = Check.eq(logger, "only spaces", Txt.trim("   "), "") && ok;
    ok = Check.eq(logger, "empty", Txt.trim(""), "") && ok;
    return ok;
}

(:test)
function txtStartsWith(logger as Logger) as Boolean {
    var ok = Check.yes(logger, "prefix", Txt.startsWith("https://crossly.net", "https://"));
    ok = Check.yes(logger, "not a prefix", !Txt.startsWith("xhttps://", "https://")) && ok;
    ok = Check.yes(logger, "longer prefix", !Txt.startsWith("ht", "https://")) && ok;
    return ok;
}

(:test)
function txtCleanTokenKeepsOnlyTheToken(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "plain", Txt.cleanToken("crossly_pat_abc123"), "crossly_pat_abc123");
    ok = Check.eq(logger, "spaces around", Txt.cleanToken("  crossly_pat_abc123 \n"), "crossly_pat_abc123") && ok;
    ok = Check.eq(logger, "Bearer prefix", Txt.cleanToken("Bearer crossly_pat_abc123"), "crossly_pat_abc123") && ok;
    ok = Check.eq(logger, "bearer lower case", Txt.cleanToken("bearer  crossly_pat_abc123"), "crossly_pat_abc123") && ok;
    ok = Check.eq(logger, "line break inside", Txt.cleanToken("crossly_pat_abc\n123"), "crossly_pat_abc123") && ok;
    ok = Check.eq(logger, "empty", Txt.cleanToken("   "), "") && ok;
    return ok;
}

(:test)
function txtCleanApiBase(logger as Logger) as Boolean {
    var fallback = "https://crossly.net/api";
    var ok = Check.eq(logger, "empty uses the default", Txt.cleanApiBase("", fallback), fallback);
    ok = Check.eq(logger, "spaces use the default", Txt.cleanApiBase("  ", fallback), fallback) && ok;
    ok = Check.eq(logger, "trailing slashes", Txt.cleanApiBase("https://staging.crossly.net/api//", fallback), "https://staging.crossly.net/api") && ok;
    ok = Check.eq(logger, "no scheme gets https", Txt.cleanApiBase("staging.crossly.net/api", fallback), "https://staging.crossly.net/api") && ok;
    ok = Check.eq(logger, "http is kept for the api to refuse", Txt.cleanApiBase("http://localhost:3001/api", fallback), "http://localhost:3001/api") && ok;
    return ok;
}

(:test)
function txtCapitalizeAndReplace(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "capitalize", Txt.capitalize("watchlist"), "Watchlist");
    ok = Check.eq(logger, "capitalize empty", Txt.capitalize(""), "") && ok;
    ok = Check.eq(logger, "replace", Txt.replaceChar("in_transit", '_', ' '), "in transit") && ok;
    return ok;
}

(:test)
function txtJoinPartsSkipsEmptyParts(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "both", Txt.joinParts(["$52.00", "Pay by 3:15 PM"] as Array<String or Null>, ", "), "$52.00, Pay by 3:15 PM");
    ok = Check.eq(logger, "one null", Txt.joinParts([null, "Pay by 3:15 PM"] as Array<String or Null>, ", "), "Pay by 3:15 PM") && ok;
    ok = Check.eq(logger, "one empty", Txt.joinParts(["$52.00", ""] as Array<String or Null>, ", "), "$52.00") && ok;
    ok = Check.eq(logger, "none", Txt.joinParts([null, null] as Array<String or Null>, ", "), null) && ok;
    return ok;
}

(:test)
function txtCurrencyIsThreeCapitalLetters(logger as Logger) as Boolean {
    var ok = Check.yes(logger, "USD", Txt.isCurrency("USD"));
    ok = Check.yes(logger, "JPY", Txt.isCurrency("JPY")) && ok;
    ok = Check.yes(logger, "lower case is not a code", !Txt.isCurrency("usd")) && ok;
    ok = Check.yes(logger, "a symbol is not a code", !Txt.isCurrency("$")) && ok;
    ok = Check.yes(logger, "two letters", !Txt.isCurrency("US")) && ok;
    ok = Check.yes(logger, "four letters", !Txt.isCurrency("USDT")) && ok;
    ok = Check.yes(logger, "digits", !Txt.isCurrency("U5D")) && ok;
    ok = Check.yes(logger, "empty", !Txt.isCurrency("")) && ok;
    ok = Check.yes(logger, "null", !Txt.isCurrency(null)) && ok;
    return ok;
}

//! The api ends a clipped text with U+2026; the watch draws three full stops (not every font has the glyph).
(:test)
function txtPlainSpellsOutTheEllipsis(logger as Logger) as Boolean {
    var clipped = "Vintage Pyrex mixing bowl" + (0x2026).toChar().toString();
    var ok = Check.eq(logger, "clipped", Txt.plain(clipped), "Vintage Pyrex mixing bowl...");
    ok = Check.eq(logger, "untouched", Txt.plain("Nike Dunk Low Panda, men's 10.5"), "Nike Dunk Low Panda, men's 10.5") && ok;
    ok = Check.eq(logger, "empty", Txt.plain(""), "") && ok;
    return ok;
}
