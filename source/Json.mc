// Lenient reading of a parsed JSON response. The public api is additive, so a field that is missing, null or of
// another type becomes null here instead of failing a whole screen.
import Toybox.Lang;

(:background, :glance)
module Json {

    const LIMIT = 9000000000000000.0d;
    const COUNT_CEILING = 99999;

    //! A JSON number, or a numeric string, as a Double.
    function num(dict as Dictionary, key as String) as Double or Null {
        var value = dict.get(key);
        var result = null;
        if (value instanceof Double) {
            result = value;
        } else if (value instanceof Float) {
            result = value.toDouble();
        } else if (value instanceof Number) {
            result = value.toDouble();
        } else if (value instanceof Long) {
            result = value.toDouble();
        } else if (value instanceof String) {
            result = value.toDouble();
        }
        // NaN is the only value that differs from itself.
        if (result == null || result != result) {
            return null;
        }
        return result;
    }

    //! A number that is not NaN, not infinite and small enough to be an amount or a count (below 9e15).
    function finite(dict as Dictionary, key as String) as Double or Null {
        var value = num(dict, key);
        if (value == null || value > LIMIT || value < -LIMIT) {
            return null;
        }
        return value;
    }

    //! A count: a whole number, 0 or more. Anything else reads as missing; a number beyond any real account is
    //! held at COUNT_CEILING, so a wrong answer can never break a screen.
    function count(dict as Dictionary, key as String) as Number or Null {
        var value = finite(dict, key);
        if (value == null || value < 0.0d) {
            return null;
        }
        if (value > COUNT_CEILING) {
            return COUNT_CEILING;
        }
        return value.toNumber();
    }

    //! An amount in minor units, as a Long. Null when missing, not a number, or beyond any price.
    function long(dict as Dictionary, key as String) as Long or Null {
        var value = finite(dict, key);
        if (value == null) {
            return null;
        }
        return value.toLong();
    }

    function int(dict as Dictionary, key as String) as Number or Null {
        var value = num(dict, key);
        if (value == null) {
            return null;
        }
        return value.toNumber();
    }

    //! A non-empty, trimmed string.
    function str(dict as Dictionary, key as String) as String or Null {
        var value = dict.get(key);
        if (value instanceof String) {
            var text = Txt.trim(value);
            if (text.length() > 0) {
                return text;
            }
        }
        return null;
    }

    function bool(dict as Dictionary, key as String) as Boolean or Null {
        var value = dict.get(key);
        if (value instanceof Boolean) {
            return value;
        }
        return null;
    }

    function obj(dict as Dictionary, key as String) as Dictionary or Null {
        var value = dict.get(key);
        if (value instanceof Dictionary) {
            return value;
        }
        return null;
    }

    function arr(dict as Dictionary, key as String) as Array {
        var value = dict.get(key);
        if (value instanceof Array) {
            return value;
        }
        return [] as Array;
    }
}
