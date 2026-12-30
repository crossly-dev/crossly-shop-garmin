// The lists of a glance answer, as small objects: orders on the way, offers waiting on the buyer and price drops.
// The api's contract is additive, so reading is lenient: a field this app does not know is ignored, an entry
// without its id is dropped, and a value outside a known set falls back as the contract says:
//   an unknown order stage is drawn as "in_transit", an offer of an unknown kind is left out (the counts stay),
//   an unknown price drop source is treated as "watchlist".
// The response is reduced to these objects at once and then released.
import Toybox.Lang;

class OrderItem {
    var id as String;
    var title as String or Null = null;
    //! One of ShopData's STAGE_* values, never anything else.
    var stage as String = "in_transit";
    var carrier as String or Null = null;
    //! The day it should arrive, "YYYY-MM-DD": a calendar day with no zone.
    var eta as String or Null = null;
    //! The carrier's own latest line.
    var lastEvent as String or Null = null;
    //! The order number to show.
    var reference as String or Null = null;
    //! Unix seconds, 0 when unknown.
    var shippedAt as Number = 0;
    var deliveredAt as Number = 0;

    function initialize(orderId as String) {
        id = orderId;
    }
}

class Offer {
    var id as String;
    //! True for an accepted offer waiting to be paid, false for a seller's offer waiting for an answer.
    var toPay as Boolean = false;
    var title as String or Null = null;
    var itemCount as Number = 1;
    //! Minor units of `currency`. Null when missing or unreadable.
    var amount as Long or Null = null;
    var listed as Long or Null = null;
    //! The row's own currency (ISO 4217), or null when the row has none that can be trusted.
    var currency as String or Null = null;
    //! Unix seconds, 0 when unknown.
    var expiresAt as Number = 0;

    function initialize(offerId as String) {
        id = offerId;
    }
}

class PriceDrop {
    var slug as String;
    var title as String or Null = null;
    //! True when it was saved on one of the buyer's wishlists, false for the watchlist.
    var wishlist as Boolean = false;
    var listName as String or Null = null;
    var was as Long or Null = null;
    var now as Long or Null = null;
    var currency as String or Null = null;

    function initialize(productSlug as String) {
        slug = productSlug;
    }
}

//! One whole answer. A section the token may not read (null in the answer) has `...Readable` false.
class ShopGlance {
    var ordersReadable as Boolean = false;
    var ordersCount as Number = 0;
    var orders as Array<OrderItem>;

    var offersReadable as Boolean = false;
    var offersCount as Number = 0;
    var offers as Array<Offer>;

    var dropsReadable as Boolean = false;
    var dropsCount as Number = 0;
    var drops as Array<PriceDrop>;

    function initialize() {
        orders = [] as Array<OrderItem>;
        offers = [] as Array<Offer>;
        drops = [] as Array<PriceDrop>;
    }
}

module ShopData {

    const STAGE_PROCESSING = "processing";
    const STAGE_SHIPPED = "shipped";
    const STAGE_IN_TRANSIT = "in_transit";
    const STAGE_OUT_FOR_DELIVERY = "out_for_delivery";
    const STAGE_DELIVERED = "delivered";
    const STAGE_PROBLEM = "problem";

    //! The stage as the app knows it. A value this version has never heard of is drawn as "in_transit".
    function stage(value as String or Null) as String {
        if (value != null) {
            if (value.equals(STAGE_PROCESSING) || value.equals(STAGE_SHIPPED) || value.equals(STAGE_OUT_FOR_DELIVERY)
                    || value.equals(STAGE_DELIVERED) || value.equals(STAGE_PROBLEM)) {
                return value;
            }
        }
        return STAGE_IN_TRANSIT;
    }

    function text(row as Dictionary, key as String) as String or Null {
        var value = Json.str(row, key);
        return value == null ? null : Txt.plain(value);
    }

    //! The row's currency when it is a three letter code, else null: an amount is then not shown at all.
    function currency(row as Dictionary) as String or Null {
        var code = Json.str(row, "currency");
        return Txt.isCurrency(code) ? code : null;
    }

    function order(row as Dictionary) as OrderItem or Null {
        var id = Json.str(row, "id");
        if (id == null) {
            return null;
        }
        var item = new OrderItem(id);
        item.title = text(row, "title");
        item.stage = stage(Json.str(row, "stage"));
        item.carrier = text(row, "carrier");
        item.eta = IsoTime.ymd(Json.str(row, "eta")) == null ? null : Json.str(row, "eta");
        item.lastEvent = text(row, "lastEvent");
        item.reference = Json.str(row, "reference");
        item.shippedAt = IsoTime.toEpoch(Json.str(row, "shippedAt"));
        item.deliveredAt = IsoTime.toEpoch(Json.str(row, "deliveredAt"));
        return item;
    }

    function offer(row as Dictionary) as Offer or Null {
        var id = Json.str(row, "id");
        var kind = Json.str(row, "kind");
        if (id == null || kind == null) {
            return null;
        }
        var toPay = kind.equals("to_pay");
        if (!toPay && !kind.equals("awaiting_you")) {
            return null;
        }
        var item = new Offer(id);
        item.toPay = toPay;
        item.title = text(row, "title");
        var itemCount = Json.count(row, "itemCount");
        item.itemCount = (itemCount == null || itemCount < 1) ? 1 : itemCount;
        item.amount = Json.long(row, "amountCents");
        item.listed = Json.long(row, "listedCents");
        item.currency = currency(row);
        item.expiresAt = IsoTime.toEpoch(Json.str(row, "expiresAt"));
        return item;
    }

    function drop(row as Dictionary) as PriceDrop or Null {
        var slug = Json.str(row, "slug");
        if (slug == null) {
            return null;
        }
        var item = new PriceDrop(slug);
        item.title = text(row, "title");
        var source = Json.str(row, "source");
        item.wishlist = source != null && source.equals("wishlist");
        item.listName = text(row, "listName");
        item.was = Json.long(row, "wasCents");
        item.now = Json.long(row, "nowCents");
        item.currency = currency(row);
        return item;
    }

    //! A count that is never less than the rows actually listed.
    function atLeast(count as Number or Null, listed as Number) as Number {
        return (count == null || count < listed) ? listed : count;
    }

    //! The whole answer, or null when the body has none of the glance's fields.
    function parse(body as Dictionary) as ShopGlance or Null {
        if (!Summary.recognized(body)) {
            return null;
        }
        var glance = new ShopGlance();

        var section = Json.obj(body, "orders");
        if (section != null) {
            var rows = Json.arr(section, "items");
            for (var i = 0; i < rows.size(); i++) {
                var row = rows[i];
                if (row instanceof Dictionary) {
                    var item = order(row);
                    if (item != null) {
                        glance.orders.add(item);
                    }
                }
            }
            glance.ordersReadable = true;
            glance.ordersCount = atLeast(Json.count(section, "count"), glance.orders.size());
        }

        section = Json.obj(body, "offers");
        if (section != null) {
            var offerRows = Json.arr(section, "items");
            for (var j = 0; j < offerRows.size(); j++) {
                var offerRow = offerRows[j];
                if (offerRow instanceof Dictionary) {
                    var offerItem = offer(offerRow);
                    if (offerItem != null) {
                        glance.offers.add(offerItem);
                    }
                }
            }
            glance.offersReadable = true;
            glance.offersCount = atLeast(Summary.offersCount(body), glance.offers.size());
        }

        section = Json.obj(body, "priceDrops");
        if (section != null) {
            var dropRows = Json.arr(section, "items");
            for (var k = 0; k < dropRows.size(); k++) {
                var dropRow = dropRows[k];
                if (dropRow instanceof Dictionary) {
                    var dropItem = drop(dropRow);
                    if (dropItem != null) {
                        glance.drops.add(dropItem);
                    }
                }
            }
            glance.dropsReadable = true;
            glance.dropsCount = atLeast(Json.count(section, "count"), glance.drops.size());
        }
        return glance;
    }
}

//! Which request to make: a full one first, and a smaller one after a "response too large" answer.
//! Pure state (no requests), so the rule is unit tested.
module GlancePlan {

    //! Per attempt: how many orders to list, and how many offers and price drops (each).
    //! About 3.3 KB, about 2 KB, then the counts only (about 0.5 KB).
    function orders() as Array<Number> {
        return [5, 3, 0] as Array<Number>;
    }

    function limits() as Array<Number> {
        return [3, 2, 0] as Array<Number>;
    }

    //! The next attempt after `step` answered with `kind`, or -1 when the load is over.
    function next(step as Number, kind as Number) as Number {
        if (kind == Api.TOO_LARGE && step + 1 < orders().size()) {
            return step + 1;
        }
        return -1;
    }
}

//! Makes the one request (again with less in it when the watch could not hold the answer).
class GlanceLoader {
    private var _done as Method(code as Number, data as ResponseData) as Void;
    private var _step as Number = 0;

    function initialize(done as Method(code as Number, data as ResponseData) as Void) {
        _done = done;
    }

    function start() as Void {
        _step = 0;
        request();
    }

    private function request() as Void {
        Api.glance(GlancePlan.orders()[_step], GlancePlan.limits()[_step], method(:onReceive));
    }

    function onReceive(responseCode as Number, data as ResponseData) as Void {
        var next = GlancePlan.next(_step, Api.classify(responseCode));
        if (next >= 0) {
            _step = next;
            request();
        } else {
            _done.invoke(responseCode, data);
        }
    }
}
