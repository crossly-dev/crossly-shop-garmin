// Small string helpers. Pure: no device APIs besides StringUtil, so every function is unit tested.
import Toybox.Lang;
import Toybox.StringUtil;

(:background, :glance)
module Txt {

    function isSpace(c as Char) as Boolean {
        return c == ' ' || c == '\n' || c == '\r' || c == '\t';
    }

    //! The text without leading and trailing white space.
    function trim(text as String) as String {
        var chars = text.toCharArray();
        var start = 0;
        var end = chars.size();
        while (start < end && isSpace(chars[start])) {
            start++;
        }
        while (end > start && isSpace(chars[end - 1])) {
            end--;
        }
        if (start == 0 && end == chars.size()) {
            return text;
        }
        return slice(text, start, end);
    }

    //! substring() that never returns null.
    function slice(text as String, from as Number, to as Number) as String {
        if (from >= to) {
            return "";
        }
        var part = text.substring(from, to);
        return part == null ? "" : part;
    }

    function startsWith(text as String, prefix as String) as Boolean {
        if (prefix.length() > text.length()) {
            return false;
        }
        return slice(text, 0, prefix.length()).equals(prefix);
    }

    //! The text with every white space character removed (a pasted token can pick up line breaks).
    function removeSpaces(text as String) as String {
        var chars = text.toCharArray();
        var kept = [] as Array<Char>;
        for (var i = 0; i < chars.size(); i++) {
            if (!isSpace(chars[i])) {
                kept.add(chars[i]);
            }
        }
        if (kept.size() == chars.size()) {
            return text;
        }
        return StringUtil.charArrayToString(kept);
    }

    //! What was pasted in the settings, reduced to the bare token: no spaces, no "Bearer " in front.
    function cleanToken(raw as String) as String {
        var token = trim(raw);
        if (startsWith(token.toLower(), "bearer ")) {
            token = slice(token, 7, token.length());
        }
        return removeSpaces(token);
    }

    //! The api base to call: the fallback when empty, no trailing slash, https when no scheme was typed.
    function cleanApiBase(raw as String, fallback as String) as String {
        var base = removeSpaces(raw);
        while (base.length() > 0 && slice(base, base.length() - 1, base.length()).equals("/")) {
            base = slice(base, 0, base.length() - 1);
        }
        if (base.length() == 0) {
            return fallback;
        }
        var lower = base.toLower();
        if (!startsWith(lower, "https://") && !startsWith(lower, "http://")) {
            base = "https://" + base;
        }
        return base;
    }

    function replaceChar(text as String, from as Char, to as Char) as String {
        var chars = text.toCharArray();
        for (var i = 0; i < chars.size(); i++) {
            if (chars[i] == from) {
                chars[i] = to;
            }
        }
        return StringUtil.charArrayToString(chars);
    }

    function capitalize(text as String) as String {
        if (text.length() == 0) {
            return text;
        }
        return slice(text, 0, 1).toUpper() + slice(text, 1, text.length());
    }

    //! True for a currency code as the api writes one: exactly three letters A to Z (ISO 4217, upper case).
    function isCurrency(code as String or Null) as Boolean {
        if (code == null || code.length() != 3) {
            return false;
        }
        var chars = code.toCharArray();
        if (chars.size() != 3) {
            return false;
        }
        for (var i = 0; i < 3; i++) {
            var c = chars[i].toNumber();
            if (c < 65 || c > 90) {
                return false;
            }
        }
        return true;
    }

    //! The api ends a clipped text with one ellipsis character (U+2026). Not every watch font has that glyph, so
    //! it is drawn as three full stops.
    function plain(text as String) as String {
        var chars = text.toCharArray();
        var found = false;
        for (var i = 0; i < chars.size(); i++) {
            if (chars[i].toNumber() == 0x2026) {
                found = true;
                break;
            }
        }
        if (!found) {
            return text;
        }
        var out = "";
        for (var j = 0; j < chars.size(); j++) {
            if (chars[j].toNumber() == 0x2026) {
                out += "...";
            } else {
                out += chars[j].toString();
            }
        }
        return out;
    }

    //! The parts that are not null or empty, joined. Null when nothing is left.
    function joinParts(parts as Array<String or Null>, separator as String) as String or Null {
        var out = "";
        var count = 0;
        for (var i = 0; i < parts.size(); i++) {
            var part = parts[i];
            if (part != null && part.length() > 0) {
                out = count == 0 ? part : out + separator + part;
                count++;
            }
        }
        return count == 0 ? null : out;
    }
}
