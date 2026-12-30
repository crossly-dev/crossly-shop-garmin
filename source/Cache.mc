// What survives between launches (Application.Storage): the last summary (headline and four counts), for the glance
// and for an instant first screen, and a mark for a token the api rejected. The token itself is never copied here:
// only its hash code, to tell "the same token as before" from a new one. Orders, offers and price drops are kept
// in memory only, while the app is open.
import Toybox.Application;
import Toybox.Lang;
import Toybox.Time;

(:background, :glance)
module Cache {

    const KEY_SUMMARY = "summary";
    const KEY_REJECTED = "rejected";
    const OWNER = "k";       // Number: the hash code of the token the record belongs to
    const LOADED_AT = "t";   // Number: Unix seconds of the load

    function read(key as String) as Object or Null {
        try {
            return Application.Storage.getValue(key) as Object or Null;
        } catch (e) {
            return null;
        }
    }

    function write(key as String, value as Application.Storage.ValueType) as Void {
        try {
            Application.Storage.setValue(key, value);
        } catch (e) {
            // Storage full or not writable from this process: the cache is only a convenience.
        }
    }

    function remove(key as String) as Void {
        try {
            Application.Storage.deleteValue(key);
        } catch (e) {
        }
    }

    //! True when the api answered 401 to exactly this token.
    function isRejected(token as String) as Boolean {
        var mark = read(KEY_REJECTED);
        if (mark instanceof Number) {
            return mark == token.hashCode();
        }
        return false;
    }

    //! A 401: the token is dead. Everything loaded with it is dropped.
    function markRejected(token as String) as Void {
        write(KEY_REJECTED, token.hashCode());
        remove(KEY_SUMMARY);
    }

    function clearRejected() as Void {
        remove(KEY_REJECTED);
    }

    //! The stored summary of this token (Key.* plus LOADED_AT), or null.
    function summary(token as String) as Dictionary or Null {
        var record = read(KEY_SUMMARY);
        if (record instanceof Dictionary) {
            var owner = record.get(OWNER);
            if (owner instanceof Number && owner == token.hashCode()) {
                return record;
            }
        }
        return null;
    }

    function saveSummary(token as String, result as Dictionary, now as Number) as Void {
        var record = { OWNER => token.hashCode(), LOADED_AT => now } as Dictionary<String, Number or String>;
        var headline = result.get(Key.HEADLINE);
        record.put(Key.HEADLINE, headline instanceof String ? headline : "");
        var counts = [Key.ORDERS, Key.OFFERS, Key.DROPS, Key.UNREAD, Key.REFRESH] as Array<String>;
        for (var i = 0; i < counts.size(); i++) {
            var value = result.get(counts[i]);
            if (value instanceof Number) {
                record.put(counts[i], value);
            }
        }
        write(KEY_SUMMARY, record as Application.Storage.ValueType);
    }

    //! Stores the outcome of a load (Summary.outcome). A failed load stores nothing: the last good summary stays.
    function persist(result as Dictionary) as Void {
        var token = Prefs.token();
        if (token.length() == 0) {
            return;
        }
        var unauthorized = result.get(Key.UNAUTHORIZED);
        if (unauthorized instanceof Boolean && unauthorized) {
            markRejected(token);
        } else if (!result.hasKey(Key.FAILURE) && result.hasKey(Key.HEADLINE)) {
            saveSummary(token, result, Time.now().value());
        }
    }

    //! How long the background refresh waits between runs: what the last answer asked for, else 15 minutes.
    function refreshSeconds(token as String) as Number {
        var record = summary(token);
        if (record != null) {
            var seconds = record.get(Key.REFRESH);
            if (seconds instanceof Number && seconds >= 300) {
                return seconds;
            }
        }
        return 900;
    }
}
