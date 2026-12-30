// The lists of an answer: orders, offers and price drops, read from the contract's examples and from answers that
// bend the contract the way it says they may (unknown values, missing ids, fields added later).
import Toybox.Lang;
import Toybox.Test;

(:test)
function shopBusyAccountOrders(logger as Logger) as Boolean {
    var glance = ShopData.parse(Fixtures.busy());
    if (glance == null) {
        logger.error("the busy example was not read");
        return false;
    }
    var ok = Check.yes(logger, "readable", glance.ordersReadable);
    ok = Check.eq(logger, "count", glance.ordersCount, 4) && ok;
    ok = Check.eq(logger, "listed", glance.orders.size(), 3) && ok;
    var first = glance.orders[0];
    ok = Check.eq(logger, "id", first.id, "5b0c7a52-3d1e-4c58-9a44-0f6f2f7f1a10") && ok;
    ok = Check.eq(logger, "title", first.title, "Nike Dunk Low Panda, men's 10.5") && ok;
    ok = Check.eq(logger, "stage", first.stage, "out_for_delivery") && ok;
    ok = Check.eq(logger, "carrier", first.carrier, "UPS") && ok;
    ok = Check.eq(logger, "eta", first.eta, "2026-12-30") && ok;
    ok = Check.eq(logger, "latest", first.lastEvent, "Out for delivery") && ok;
    ok = Check.eq(logger, "order number", first.reference, "112-4567890-1234567") && ok;
    ok = Check.eq(logger, "shipped", first.shippedAt, 1798384320) && ok;
    ok = Check.eq(logger, "not delivered", first.deliveredAt, 0) && ok;
    var third = glance.orders[2];
    ok = Check.eq(logger, "third: stage", third.stage, "delivered") && ok;
    ok = Check.eq(logger, "third: delivered", third.deliveredAt, 1798565460) && ok;
    return ok;
}

(:test)
function shopBusyAccountOffers(logger as Logger) as Boolean {
    var glance = ShopData.parse(Fixtures.busy());
    if (glance == null) {
        logger.error("the busy example was not read");
        return false;
    }
    var ok = Check.yes(logger, "readable", glance.offersReadable);
    ok = Check.eq(logger, "count: to answer plus to pay", glance.offersCount, 2) && ok;
    ok = Check.eq(logger, "listed", glance.offers.size(), 2) && ok;
    var toPay = glance.offers[0];
    ok = Check.yes(logger, "first is to pay", toPay.toPay) && ok;
    ok = Check.eq(logger, "title", toPay.title, "Patagonia Better Sweater, medium") && ok;
    ok = Check.eq(logger, "amount", toPay.amount, 5200l) && ok;
    ok = Check.eq(logger, "listed at", toPay.listed, 6800l) && ok;
    ok = Check.eq(logger, "currency", toPay.currency, "USD") && ok;
    ok = Check.eq(logger, "items", toPay.itemCount, 1) && ok;
    ok = Check.eq(logger, "expires", toPay.expiresAt, 1798686900) && ok;
    ok = Check.eq(logger, "shown as", Fmt.money(toPay.amount, toPay.currency), "$52.00") && ok;
    var toAnswer = glance.offers[1];
    ok = Check.yes(logger, "second is to answer", !toAnswer.toPay) && ok;
    ok = Check.eq(logger, "a bundle of two", toAnswer.itemCount, 2) && ok;
    ok = Check.eq(logger, "second amount", Fmt.money(toAnswer.amount, toAnswer.currency), "$64.00") && ok;
    return ok;
}

(:test)
function shopBusyAccountPriceDrops(logger as Logger) as Boolean {
    var glance = ShopData.parse(Fixtures.busy());
    if (glance == null) {
        logger.error("the busy example was not read");
        return false;
    }
    var ok = Check.yes(logger, "readable", glance.dropsReadable);
    ok = Check.eq(logger, "count", glance.dropsCount, 3) && ok;
    ok = Check.eq(logger, "listed", glance.drops.size(), 2) && ok;
    var watched = glance.drops[0];
    ok = Check.eq(logger, "slug", watched.slug, "herman-miller-aeron-size-b-8842") && ok;
    ok = Check.eq(logger, "title", watched.title, "Herman Miller Aeron, size B") && ok;
    ok = Check.yes(logger, "from the watchlist", !watched.wishlist) && ok;
    ok = Check.eq(logger, "no list name", watched.listName, null) && ok;
    ok = Check.eq(logger, "was", Fmt.money(watched.was, watched.currency), "$540.00") && ok;
    ok = Check.eq(logger, "now", Fmt.money(watched.now, watched.currency), "$465.00") && ok;
    var wished = glance.drops[1];
    ok = Check.yes(logger, "from a wishlist", wished.wishlist) && ok;
    ok = Check.eq(logger, "list name", wished.listName, "New kitchen") && ok;
    return ok;
}

(:test)
function shopEmptyAccount(logger as Logger) as Boolean {
    var glance = ShopData.parse(Fixtures.empty());
    if (glance == null) {
        logger.error("the empty example was not read");
        return false;
    }
    var ok = Check.yes(logger, "orders readable", glance.ordersReadable);
    ok = Check.yes(logger, "offers readable", glance.offersReadable) && ok;
    ok = Check.yes(logger, "price drops readable", glance.dropsReadable) && ok;
    ok = Check.eq(logger, "orders", glance.ordersCount + glance.orders.size(), 0) && ok;
    ok = Check.eq(logger, "offers", glance.offersCount + glance.offers.size(), 0) && ok;
    ok = Check.eq(logger, "price drops", glance.dropsCount + glance.drops.size(), 0) && ok;
    return ok;
}

//! A null section is "may not read", not "empty": the list says so instead of "No orders on the way".
(:test)
function shopTokenThatReadsOrdersOnly(logger as Logger) as Boolean {
    var glance = ShopData.parse(Fixtures.ordersOnly());
    if (glance == null) {
        logger.error("the orders-only example was not read");
        return false;
    }
    var ok = Check.yes(logger, "orders readable", glance.ordersReadable);
    ok = Check.eq(logger, "the count without rows (orders=0)", glance.ordersCount, 2) && ok;
    ok = Check.eq(logger, "no rows", glance.orders.size(), 0) && ok;
    ok = Check.yes(logger, "offers not readable", !glance.offersReadable) && ok;
    ok = Check.yes(logger, "price drops not readable", !glance.dropsReadable) && ok;
    return ok;
}

(:test)
function shopAnswerThatIsNotAGlance(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "another api's envelope", ShopData.parse({ "data" => [], "pagination" => {} } as Dictionary), null);
    ok = Check.eq(logger, "an empty object", ShopData.parse({} as Dictionary), null) && ok;
    ok = Check.eq(logger, "an error body", ShopData.parse(Fixtures.invalidToken()), null) && ok;
    return ok;
}

//! "Treat a value you do not know as in_transit."
(:test)
function shopUnknownStageIsOnItsWay(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "a stage added later", ShopData.stage("at_pickup_point"), "in_transit");
    ok = Check.eq(logger, "missing", ShopData.stage(null), "in_transit") && ok;
    ok = Check.eq(logger, "wrong case", ShopData.stage("Delivered"), "in_transit") && ok;
    var known = ["processing", "shipped", "in_transit", "out_for_delivery", "delivered", "problem"] as Array<String>;
    for (var i = 0; i < known.size(); i++) {
        ok = Check.eq(logger, known[i], ShopData.stage(known[i]), known[i]) && ok;
    }
    var order = ShopData.order({ "id" => "o1", "stage" => "customs_hold", "title" => "Boots" } as Dictionary);
    ok = Check.eq(logger, "in a row", order == null ? null : order.stage, "in_transit") && ok;
    return ok;
}

//! An entry without its id is dropped; the rest of the list is kept.
(:test)
function shopEntriesWithoutAnIdAreDropped(logger as Logger) as Boolean {
    var body = {
        "orders" => { "count" => 3, "items" => [{ "title" => "No id" }, { "id" => "o2", "title" => "Kept" }, "not a row", null, { "id" => "  " }] },
        "offers" => { "awaitingYou" => 2, "toPay" => 0, "items" => [{ "kind" => "awaiting_you", "title" => "No id" }, { "id" => "f2", "kind" => "awaiting_you" }] },
        "priceDrops" => { "count" => 2, "items" => [{ "title" => "No slug", "wasCents" => 2, "nowCents" => 1 }, { "slug" => "kept-1" }] }
    } as Dictionary;
    var glance = ShopData.parse(body);
    if (glance == null) {
        logger.error("not read");
        return false;
    }
    var ok = Check.eq(logger, "orders kept", glance.orders.size(), 1);
    ok = Check.eq(logger, "the kept order", glance.orders[0].id, "o2") && ok;
    ok = Check.eq(logger, "the order count stays", glance.ordersCount, 3) && ok;
    ok = Check.eq(logger, "offers kept", glance.offers.size(), 1) && ok;
    ok = Check.eq(logger, "price drops kept", glance.drops.size(), 1) && ok;
    ok = Check.eq(logger, "the kept drop", glance.drops[0].slug, "kept-1") && ok;
    return ok;
}

//! "Ignore an entry whose kind you do not know": the entry goes, the counts stay.
(:test)
function shopOffersOfAnUnknownKindAreLeftOut(logger as Logger) as Boolean {
    var body = Fixtures.busy();
    var offers = Json.obj(body, "offers");
    if (offers == null) {
        return false;
    }
    Json.arr(offers, "items").add({ "id" => "x9", "kind" => "seller_reminder", "title" => "Later", "amountCents" => 100, "currency" => "USD" });
    offers.put("awaitingYou", 2);
    var glance = ShopData.parse(body);
    if (glance == null) {
        return false;
    }
    var ok = Check.eq(logger, "listed", glance.offers.size(), 2);
    ok = Check.eq(logger, "counted", glance.offersCount, 3) && ok;
    ok = Check.eq(logger, "no kind at all", ShopData.offer({ "id" => "x1", "title" => "?" } as Dictionary), null) && ok;
    return ok;
}

//! An unknown price drop source is treated as the watchlist.
(:test)
function shopUnknownSourceIsTheWatchlist(logger as Logger) as Boolean {
    var drop = ShopData.drop({ "slug" => "s1", "source" => "collection", "listName" => "Later", "wasCents" => 200, "nowCents" => 100, "currency" => "USD" } as Dictionary);
    var ok = Check.yes(logger, "read", drop != null);
    ok = Check.yes(logger, "watchlist", drop != null && !drop.wishlist) && ok;
    var wished = ShopData.drop({ "slug" => "s2", "source" => "wishlist", "listName" => null } as Dictionary);
    ok = Check.yes(logger, "a wishlist without a name is still a wishlist", wished != null && wished.wishlist && wished.listName == null) && ok;
    return ok;
}

//! Every amount carries its own currency. A row without one, or with something that is not a code, shows no amount.
(:test)
function shopAmountsNeedTheirOwnCurrency(logger as Logger) as Boolean {
    var none = ShopData.offer({ "id" => "a", "kind" => "to_pay", "amountCents" => 5200, "listedCents" => 6800 } as Dictionary);
    var ok = Check.yes(logger, "read", none != null);
    if (none != null) {
        ok = Check.eq(logger, "no currency: no code kept", none.currency, null) && ok;
        ok = Check.eq(logger, "no currency: no amount shown", Fmt.money(none.amount, none.currency), null) && ok;
        ok = Check.eq(logger, "no currency: no listed price shown", Fmt.money(none.listed, none.currency), null) && ok;
    }
    var symbol = ShopData.drop({ "slug" => "b", "wasCents" => 200, "nowCents" => 100, "currency" => "$" } as Dictionary);
    if (symbol != null) {
        ok = Check.eq(logger, "a symbol is not a currency", Fmt.money(symbol.now, symbol.currency), null) && ok;
    }
    var euro = ShopData.offer({ "id" => "c", "kind" => "awaiting_you", "amountCents" => 5200, "listedCents" => null, "currency" => "EUR" } as Dictionary);
    if (euro != null) {
        ok = Check.eq(logger, "the row's own currency", Fmt.money(euro.amount, euro.currency), "EUR 52.00") && ok;
        ok = Check.eq(logger, "no listed price recorded", Fmt.money(euro.listed, euro.currency), null) && ok;
    }
    var yen = ShopData.drop({ "slug" => "d", "wasCents" => 5400, "nowCents" => 4650, "currency" => "JPY" } as Dictionary);
    if (yen != null) {
        ok = Check.eq(logger, "two rows need not share a currency", Fmt.money(yen.now, yen.currency), "JPY 4,650") && ok;
    }
    return ok;
}

(:test)
function shopRowsWithOddValues(logger as Logger) as Boolean {
    var order = ShopData.order({ "id" => "o1", "title" => 5, "carrier" => null, "eta" => "soon", "lastEvent" => "  ", "shippedAt" => "yesterday", "deliveredAt" => 12, "trackingNumber" => "1Z999" } as Dictionary);
    var ok = Check.yes(logger, "read", order != null);
    if (order != null) {
        ok = Check.eq(logger, "a title that is not text", order.title, null) && ok;
        ok = Check.eq(logger, "no carrier", order.carrier, null) && ok;
        ok = Check.eq(logger, "an eta that is not a day", order.eta, null) && ok;
        ok = Check.eq(logger, "a blank line", order.lastEvent, null) && ok;
        ok = Check.eq(logger, "an unreadable time", order.shippedAt, 0) && ok;
        ok = Check.eq(logger, "a time that is not text", order.deliveredAt, 0) && ok;
    }
    var offer = ShopData.offer({ "id" => "f1", "kind" => "to_pay", "itemCount" => 0, "amountCents" => "many", "currency" => "USD", "expiresAt" => null } as Dictionary);
    if (offer != null) {
        ok = Check.eq(logger, "at least one item", offer.itemCount, 1) && ok;
        ok = Check.eq(logger, "an amount that is not a number", offer.amount, null) && ok;
        ok = Check.eq(logger, "no deadline", offer.expiresAt, 0) && ok;
    }
    return ok;
}

//! A count is never less than the rows on screen, and a missing count falls back to them.
(:test)
function shopCountsCoverTheRowsListed(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "the api's count", ShopData.atLeast(4, 3), 4);
    ok = Check.eq(logger, "a count below the rows", ShopData.atLeast(1, 3), 3) && ok;
    ok = Check.eq(logger, "no count", ShopData.atLeast(null, 2), 2) && ok;
    return ok;
}

//! A clipped title ends in U+2026 on the wire and in three full stops on the watch.
(:test)
function shopClippedTitles(logger as Logger) as Boolean {
    var title = "Le Creuset Dutch oven 5.5 qt, flame, enamelled cast iron, with a" + (0x2026).toChar().toString();
    var order = ShopData.order({ "id" => "o1", "title" => title } as Dictionary);
    return Check.eq(logger, "title", order == null ? null : order.title, "Le Creuset Dutch oven 5.5 qt, flame, enamelled cast iron, with a...");
}
