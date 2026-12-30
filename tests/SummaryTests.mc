// The headline and the four counts, read from the contract's example answers (tests/Fixtures.mc, generated from
// fixtures/*.json) and from answers that bend the contract the way it says they may.
import Toybox.Lang;
import Toybox.Test;

(:test)
function summaryOfAnEmptyAccount(logger as Logger) as Boolean {
    var result = Summary.outcome(200, Fixtures.empty());
    var ok = Check.yes(logger, "a good load", Summary.succeeded(result));
    ok = Check.eq(logger, "nothing new: no headline text", result.get(Key.HEADLINE), "") && ok;
    ok = Check.eq(logger, "orders", result.get(Key.ORDERS), 0) && ok;
    ok = Check.eq(logger, "offers", result.get(Key.OFFERS), 0) && ok;
    ok = Check.eq(logger, "price drops", result.get(Key.DROPS), 0) && ok;
    ok = Check.eq(logger, "unread", result.get(Key.UNREAD), 0) && ok;
    ok = Check.eq(logger, "refresh", result.get(Key.REFRESH), 900) && ok;
    ok = Check.yes(logger, "no failure", !result.hasKey(Key.FAILURE)) && ok;
    return ok;
}

(:test)
function summaryOfABusyAccount(logger as Logger) as Boolean {
    var result = Summary.outcome(200, Fixtures.busy());
    var ok = Check.yes(logger, "a good load", Summary.succeeded(result));
    ok = Check.eq(logger, "headline", result.get(Key.HEADLINE), "Out for delivery: Nike Dunk Low Panda, men's 10.5") && ok;
    ok = Check.eq(logger, "orders: the count, not the rows listed", result.get(Key.ORDERS), 4) && ok;
    ok = Check.eq(logger, "offers: to answer plus to pay", result.get(Key.OFFERS), 2) && ok;
    ok = Check.eq(logger, "price drops", result.get(Key.DROPS), 3) && ok;
    ok = Check.eq(logger, "unread", result.get(Key.UNREAD), 2) && ok;
    return ok;
}

//! A section whose scope the token does not hold is null in the answer: its count is left out, and shows as "--".
(:test)
function summaryOfATokenThatReadsOrdersOnly(logger as Logger) as Boolean {
    var result = Summary.outcome(200, Fixtures.ordersOnly());
    var ok = Check.yes(logger, "a good load", Summary.succeeded(result));
    ok = Check.eq(logger, "headline", result.get(Key.HEADLINE), "On its way: Le Creuset Dutch oven 5.5 qt, flame") && ok;
    ok = Check.eq(logger, "orders", result.get(Key.ORDERS), 2) && ok;
    ok = Check.yes(logger, "offers unknown", !result.hasKey(Key.OFFERS)) && ok;
    ok = Check.yes(logger, "price drops unknown", !result.hasKey(Key.DROPS)) && ok;
    ok = Check.yes(logger, "unread unknown", !result.hasKey(Key.UNREAD)) && ok;
    return ok;
}

//! The stored record, the background refresh's result and the demo glance (scripts/generate.mjs) share these keys.
(:test)
function summaryKeysAreTheStoredOnes(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "headline", Key.HEADLINE, "h");
    ok = Check.eq(logger, "orders", Key.ORDERS, "o") && ok;
    ok = Check.eq(logger, "offers", Key.OFFERS, "f") && ok;
    ok = Check.eq(logger, "price drops", Key.DROPS, "p") && ok;
    ok = Check.eq(logger, "unread", Key.UNREAD, "u") && ok;
    ok = Check.eq(logger, "refresh", Key.REFRESH, "ra") && ok;
    return ok;
}

(:test)
function summaryHeadlineOfAnUnknownKindShowsItsText(logger as Logger) as Boolean {
    var body = Fixtures.busy();
    body.put("headline", { "kind" => "wishlist_back_in_stock", "text" => "Back in stock: Aeron, size B", "title" => "Aeron, size B", "count" => 1, "ref" => "x" });
    var ok = Check.eq(logger, "a kind added later", Summary.headline(body), "Back in stock: Aeron, size B");
    body.put("headline", { "kind" => "price_drop", "text" => null, "title" => "Aeron, size B" });
    ok = Check.eq(logger, "no text: the title", Summary.headline(body), "Aeron, size B") && ok;
    body.put("headline", { "kind" => "none", "text" => "Nothing new" });
    ok = Check.eq(logger, "none", Summary.headline(body), "") && ok;
    body.put("headline", "Out for delivery");
    ok = Check.eq(logger, "not an object", Summary.headline(body), "") && ok;
    body.remove("headline");
    ok = Check.eq(logger, "missing", Summary.headline(body), "") && ok;
    return ok;
}

(:test)
function summaryHeadlineSpellsOutAClippedTitle(logger as Logger) as Boolean {
    var body = Fixtures.empty();
    body.put("headline", { "kind" => "price_drop", "text" => "Price drop: Herman Miller Aeron, size B, fully loaded, graph" + (0x2026).toChar().toString() });
    return Check.eq(logger, "ellipsis", Summary.headline(body), "Price drop: Herman Miller Aeron, size B, fully loaded, graph...");
}

//! A section of the wrong type is unknown, not zero and not a crash.
(:test)
function summarySectionsOfTheWrongType(logger as Logger) as Boolean {
    var body = Fixtures.busy();
    body.put("orders", 4);
    body.put("offers", "two");
    body.put("priceDrops", [1, 2, 3]);
    body.put("unreadMessages", { "count" => 2 });
    var result = Summary.outcome(200, body);
    var ok = Check.yes(logger, "still a good load", Summary.succeeded(result));
    ok = Check.yes(logger, "orders unknown", !result.hasKey(Key.ORDERS)) && ok;
    ok = Check.yes(logger, "offers unknown", !result.hasKey(Key.OFFERS)) && ok;
    ok = Check.yes(logger, "price drops unknown", !result.hasKey(Key.DROPS)) && ok;
    ok = Check.yes(logger, "unread unknown", !result.hasKey(Key.UNREAD)) && ok;
    return ok;
}

(:test)
function summaryCountsThatAreNotCounts(logger as Logger) as Boolean {
    var body = Fixtures.busy();
    body.put("orders", { "count" => -3, "items" => [] });
    body.put("offers", { "awaitingYou" => 2, "toPay" => "soon" });
    body.put("priceDrops", { "count" => 5000000000l });
    body.put("unreadMessages", "2");
    var result = Summary.fromBody(body);
    var ok = Check.yes(logger, "a negative count is unknown", !result.hasKey(Key.ORDERS));
    ok = Check.eq(logger, "one readable half of offers still counts", result.get(Key.OFFERS), 2) && ok;
    ok = Check.eq(logger, "a count beyond any account is held", result.get(Key.DROPS), Json.COUNT_CEILING) && ok;
    ok = Check.eq(logger, "a numeric string is read", result.get(Key.UNREAD), 2) && ok;
    return ok;
}

//! An object with none of the glance's fields is not an empty account: the read failed.
(:test)
function summaryOfAnAnswerThatIsNotAGlance(logger as Logger) as Boolean {
    var result = Summary.outcome(200, { "data" => [], "pagination" => { "page" => 1 } } as Dictionary);
    var ok = Check.yes(logger, "not a good load", !Summary.succeeded(result));
    ok = Check.eq(logger, "unreadable", Summary.failure(result), Api.UNREADABLE) && ok;
    ok = Check.eq(logger, "an empty object", Summary.failure(Summary.outcome(200, {} as Dictionary)), Api.UNREADABLE) && ok;
    ok = Check.eq(logger, "no body", Summary.failure(Summary.outcome(200, null)), Api.UNREADABLE) && ok;
    ok = Check.eq(logger, "text", Summary.failure(Summary.outcome(200, "<html>")), Api.UNREADABLE) && ok;
    ok = Check.yes(logger, "the token is not blamed", !Summary.isUnauthorized(result)) && ok;
    return ok;
}

(:test)
function summaryFieldsAddedLaterAreIgnored(logger as Logger) as Boolean {
    var body = Fixtures.busy();
    body.put("deals", { "count" => 9 });
    body.put("apiVersion", 2);
    var result = Summary.outcome(200, body);
    var ok = Check.yes(logger, "a good load", Summary.succeeded(result));
    ok = Check.eq(logger, "orders", result.get(Key.ORDERS), 4) && ok;
    ok = Check.eq(logger, "nothing extra is kept", result.size(), 6) && ok;
    return ok;
}

//! 401: signed out. Both 401 bodies of the contract, and no body at all, mean the same.
(:test)
function summaryOfARejectedToken(logger as Logger) as Boolean {
    var result = Summary.outcome(401, Fixtures.invalidToken());
    var ok = Check.yes(logger, "invalid_token", Summary.isUnauthorized(result));
    ok = Check.eq(logger, "kind", Summary.failure(result), Api.UNAUTHORIZED) && ok;
    ok = Check.yes(logger, "not a good load", !Summary.succeeded(result)) && ok;
    ok = Check.yes(logger, "missing_authorization", Summary.isUnauthorized(Summary.outcome(401, Fixtures.missingAuthorization()))) && ok;
    ok = Check.yes(logger, "the phone door's body", Summary.isUnauthorized(Summary.outcome(401, Fixtures.phoneDoorUnauthorized()))) && ok;
    ok = Check.yes(logger, "no body", Summary.isUnauthorized(Summary.outcome(401, null))) && ok;
    return ok;
}

//! 403: the token holds none of the four scopes. It is kept, and the screen names the missing permission.
(:test)
function summaryOfATokenWithoutAnyScope(logger as Logger) as Boolean {
    var body = Fixtures.insufficientScope();
    var result = Summary.outcome(403, body);
    var ok = Check.eq(logger, "kind", Summary.failure(result), Api.FORBIDDEN);
    ok = Check.yes(logger, "the token is not rejected", !Summary.isUnauthorized(result)) && ok;
    ok = Check.eq(logger, "the scope the api named", Summary.requiredScope(body), "buyer:orders:read") && ok;
    ok = Check.eq(logger, "no body: no scope named", Summary.requiredScope(null), null) && ok;
    ok = Check.eq(logger, "error as a string: no scope named", Summary.requiredScope(Fixtures.rateLimited()), null) && ok;
    return ok;
}

//! 429: on the rate limiter's body `error` is a string. The wait is read from `retryAfter` (the watch never sees
//! the Retry-After header).
(:test)
function summaryOfTooManyRequests(logger as Logger) as Boolean {
    var body = Fixtures.rateLimited();
    var result = Summary.outcome(429, body);
    var ok = Check.eq(logger, "kind", Summary.failure(result), Api.BUSY);
    ok = Check.yes(logger, "the token is not rejected", !Summary.isUnauthorized(result)) && ok;
    ok = Check.eq(logger, "seconds to wait", Summary.retryAfter(body), 12) && ok;
    ok = Check.eq(logger, "no body: a minute", Summary.retryAfter(null), 60) && ok;
    ok = Check.eq(logger, "the api's envelope without the number: a minute", Summary.retryAfter(Fixtures.invalidToken()), 60) && ok;
    ok = Check.eq(logger, "never longer than an hour", Summary.retryAfter({ "retryAfter" => 86400 } as Dictionary), 3600) && ok;
    return ok;
}

//! The route is not deployed yet: production answers 404 today. That is a server-side failure, never a reason to
//! drop the token, so the app works unchanged the day the route goes live.
(:test)
function summaryOfARouteThatIsNotThereYet(logger as Logger) as Boolean {
    var notFound = { "message" => "Route GET:/api/v1/buyer/glance not found", "error" => "Not Found", "statusCode" => 404 } as Dictionary;
    var result = Summary.outcome(404, notFound);
    var ok = Check.eq(logger, "kind", Summary.failure(result), Api.SERVER);
    ok = Check.yes(logger, "the token is not rejected", !Summary.isUnauthorized(result)) && ok;
    ok = Check.eq(logger, "500", Summary.failure(Summary.outcome(500, null)), Api.SERVER) && ok;
    ok = Check.eq(logger, "400", Summary.failure(Summary.outcome(400, null)), Api.SERVER) && ok;
    ok = Check.eq(logger, "no phone", Summary.failure(Summary.outcome(-104, null)), Api.PHONE) && ok;
    ok = Check.eq(logger, "no network", Summary.failure(Summary.outcome(-300, null)), Api.NETWORK) && ok;
    ok = Check.eq(logger, "too large", Summary.failure(Summary.outcome(-402, null)), Api.TOO_LARGE) && ok;
    return ok;
}

(:test)
function summaryRefreshIntervalIsHeldInRange(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "the contract's value", Summary.clampRefresh(900), 900);
    ok = Check.eq(logger, "missing", Summary.clampRefresh(null), 900) && ok;
    ok = Check.eq(logger, "zero", Summary.clampRefresh(0), 900) && ok;
    ok = Check.eq(logger, "shorter than the system allows", Summary.clampRefresh(60), 300) && ok;
    ok = Check.eq(logger, "longer than a day", Summary.clampRefresh(99999), 86400) && ok;
    var body = Fixtures.empty();
    body.put("refreshAfterSeconds", "soon");
    ok = Check.eq(logger, "unreadable", Summary.refreshAfter(body), 900) && ok;
    return ok;
}
