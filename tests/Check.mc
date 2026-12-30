// Assertions for the unit tests: they log what differed and return false, so a test reports every mismatch.
import Toybox.Lang;
import Toybox.Test;

module Check {

    function eq(logger as Logger, what as String, actual as Object or Null, expected as Object or Null) as Boolean {
        var same = false;
        if (actual == null || expected == null) {
            same = actual == null && expected == null;
        } else {
            same = actual.equals(expected);
        }
        if (!same) {
            logger.error(what + ": expected <" + expected + "> but got <" + actual + ">");
        }
        return same;
    }

    //! eq() on one value of a dictionary.
    function at(logger as Logger, what as String, dict as Dictionary, key as String, expected as Object or Null) as Boolean {
        return eq(logger, what, dict.get(key) as Object or Null, expected);
    }

    function near(logger as Logger, what as String, actual as Double or Null, expected as Double) as Boolean {
        var same = false;
        if (actual != null) {
            var difference = actual - expected;
            same = difference < 0.0001d && difference > -0.0001d;
        }
        if (!same) {
            logger.error(what + ": expected <" + expected + "> but got <" + actual + ">");
        }
        return same;
    }

    function yes(logger as Logger, what as String, condition as Boolean) as Boolean {
        if (!condition) {
            logger.error(what + ": expected true");
        }
        return condition;
    }
}
