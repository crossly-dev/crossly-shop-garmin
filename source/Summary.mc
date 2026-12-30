// The small part of a glance answer that the first screen and the watch's glance show: the headline and four
// counts. The background refresh keeps nothing else, and this is all that is stored between launches.
//   GET /v1/buyer/glance   { generatedAt, refreshAfterSeconds, headline, orders, offers, priceDrops, unreadMessages }
// A section the token may not read is null in the answer: its count is left out here and shows as "--".
import Toybox.Lang;

(:background, :glance)
module Key {

    // Keys of a summary (also the keys of the stored record and of the background refresh's result).
    const HEADLINE = "h";       // String: the headline's text, "" when there is nothing new
    const ORDERS = "o";         // Number: orders on the way
    const OFFERS = "f";         // Number: offers waiting on the buyer (to answer plus to pay)
    const DROPS = "p";          // Number: price drops
    const UNREAD = "u";         // Number: unread messages
    const REFRESH = "ra";       // Number: seconds to wait before a background refresh
    const FAILURE = "e";        // Number: why the load failed (Api.*); absent after a good load
    const UNAUTHORIZED = "a";   // true when the api answered 401
}

(:background)
module Summary {

    const REFRESH_DEFAULT = 900;
    const REFRESH_MIN = 300;    // the system runs a background event at most once per 5 minutes
    const REFRESH_MAX = 86400;

    //! True when the body has at least one of the glance's fields. An object with none of them is not an empty
    //! account: it is an answer this app cannot read.
    function recognized(body as Dictionary) as Boolean {
        return body.hasKey("headline") || body.hasKey("orders") || body.hasKey("offers") || body.hasKey("priceDrops")
            || body.hasKey("unreadMessages") || body.hasKey("generatedAt");
    }

    //! The line to show, ready made by the api in English. "" when there is nothing new or no headline.
    //! A kind this app has never heard of is shown the same way: by its text.
    function headline(body as Dictionary) as String {
        var section = Json.obj(body, "headline");
        if (section == null) {
            return "";
        }
        var kind = Json.str(section, "kind");
        if (kind != null && kind.equals("none")) {
            return "";
        }
        var text = Json.str(section, "text");
        if (text == null) {
            text = Json.str(section, "title");
        }
        return text == null ? "" : Txt.plain(text);
    }

    function ordersCount(body as Dictionary) as Number or Null {
        var section = Json.obj(body, "orders");
        return section == null ? null : Json.count(section, "count");
    }

    //! Offers where the next move is the buyer's: to answer plus to pay.
    function offersCount(body as Dictionary) as Number or Null {
        var section = Json.obj(body, "offers");
        if (section == null) {
            return null;
        }
        var awaiting = Json.count(section, "awaitingYou");
        var toPay = Json.count(section, "toPay");
        if (awaiting == null && toPay == null) {
            return null;
        }
        var total = (awaiting == null ? 0 : awaiting) + (toPay == null ? 0 : toPay);
        return total > Json.COUNT_CEILING ? Json.COUNT_CEILING : total;
    }

    function dropsCount(body as Dictionary) as Number or Null {
        var section = Json.obj(body, "priceDrops");
        return section == null ? null : Json.count(section, "count");
    }

    function unreadCount(body as Dictionary) as Number or Null {
        return Json.count(body, "unreadMessages");
    }

    //! How long a background refresh waits, from the answer, held between 5 minutes and a day.
    function refreshAfter(body as Dictionary) as Number {
        return clampRefresh(Json.count(body, "refreshAfterSeconds"));
    }

    function clampRefresh(seconds as Number or Null) as Number {
        if (seconds == null || seconds <= 0) {
            return REFRESH_DEFAULT;
        }
        if (seconds < REFRESH_MIN) {
            return REFRESH_MIN;
        }
        return seconds > REFRESH_MAX ? REFRESH_MAX : seconds;
    }

    function fromBody(body as Dictionary) as Dictionary {
        var result = { Key.HEADLINE => headline(body), Key.REFRESH => refreshAfter(body) } as Dictionary;
        var orders = ordersCount(body);
        if (orders != null) {
            result.put(Key.ORDERS, orders);
        }
        var offers = offersCount(body);
        if (offers != null) {
            result.put(Key.OFFERS, offers);
        }
        var drops = dropsCount(body);
        if (drops != null) {
            result.put(Key.DROPS, drops);
        }
        var unread = unreadCount(body);
        if (unread != null) {
            result.put(Key.UNREAD, unread);
        }
        return result;
    }

    //! What one response means: a summary after a 200 with a glance in it, else the failure kind.
    function outcome(code as Number, data as ResponseData) as Dictionary {
        var kind = Api.classify(code);
        if (kind == Api.OK) {
            if (data instanceof Dictionary && recognized(data)) {
                return fromBody(data);
            }
            kind = Api.UNREADABLE;
        }
        var result = { Key.FAILURE => kind } as Dictionary;
        if (kind == Api.UNAUTHORIZED) {
            result.put(Key.UNAUTHORIZED, true);
        }
        return result;
    }

    function succeeded(result as Dictionary) as Boolean {
        return !result.hasKey(Key.FAILURE) && result.hasKey(Key.HEADLINE);
    }

    function isUnauthorized(result as Dictionary) as Boolean {
        var value = result.get(Key.UNAUTHORIZED);
        if (value instanceof Boolean) {
            return value;
        }
        return false;
    }

    function failure(result as Dictionary) as Number {
        var kind = result.get(Key.FAILURE);
        return kind instanceof Number ? kind : Api.SERVER;
    }

    //! The scope a 403 says is missing ({ error: { code: "insufficient_scope", required } }), when the watch was
    //! given the body. On a 429 `error` is a string, not an object: that reads as "no scope named".
    function requiredScope(data as ResponseData) as String or Null {
        if (data instanceof Dictionary) {
            var error = Json.obj(data, "error");
            if (error != null) {
                return Json.str(error, "required");
            }
        }
        return null;
    }

    //! Seconds to wait after a 429. The watch never sees the Retry-After header; the rate limiter's body carries
    //! the same number as `retryAfter`. One minute when it is not there.
    function retryAfter(data as ResponseData) as Number {
        if (data instanceof Dictionary) {
            var seconds = Json.count(data, "retryAfter");
            if (seconds != null && seconds > 0) {
                return seconds > 3600 ? 3600 : seconds;
            }
        }
        return 60;
    }
}
