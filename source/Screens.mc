// The lists: the four sections, Orders, Offers, Price drops, and one entry's facts. All are system menus (Menu2):
// they scroll with the buttons, the touch screen or the crown, and already fit every screen shape. While the answer
// loads, or when it failed and there is nothing to show, a plain view with a message stands in.
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

module Screens {

    //! What a failed load says: the reason, and the missing permission when the api named it.
    function failureBody(model as Model) as String {
        var body = Ui.failureText(model.failure);
        var scope = model.missingScope;
        if (model.failure == Api.FORBIDDEN && scope != null) {
            body += " " + Lang.format(Ui.text(Rez.Strings.MissingScope), [scope]);
        }
        return body;
    }

    //! Opens the sections: the menu when an answer is loaded, else the loading view that turns into the menu.
    function openSections(model as Model) as Void {
        if (model.glance == null) {
            model.refresh();
        }
        if (model.glance != null) {
            WatchUi.pushView(sectionsMenu(model), new SectionsDelegate(model), WatchUi.SLIDE_UP);
        } else {
            WatchUi.pushView(new LoadingView(model), new LoadingDelegate(model), WatchUi.SLIDE_UP);
        }
    }

    //! The Refresh row: loads again, in place.
    function reload(model as Model) as Void {
        model.refresh();
        if (model.state == State.LOADING) {
            WatchUi.switchToView(new LoadingView(model), new LoadingDelegate(model), WatchUi.SLIDE_IMMEDIATE);
        } else {
            showSections(model);
        }
    }

    function showSections(model as Model) as Void {
        WatchUi.switchToView(sectionsMenu(model), new SectionsDelegate(model), WatchUi.SLIDE_IMMEDIATE);
    }

    function countLabel(readable as Boolean, count as Number) as String {
        return readable ? Fmt.count(count, "") : Ui.text(Rez.Strings.ValueUnknown);
    }

    function addRow(menu as WatchUi.Menu2, label as String, sub as String or Null, id as Symbol or Number) as Void {
        menu.addItem(new WatchUi.MenuItem(label, sub, id, null));
    }

    //! "Showing 3 of 4" / "More on your phone", when the api listed fewer than it counted.
    function addMore(menu as WatchUi.Menu2, shown as Number, count as Number) as Void {
        if (shown > 0 && count > shown) {
            addRow(menu, Lang.format(Ui.text(Rez.Strings.ListMore), [shown, count]), Ui.text(Rez.Strings.ListMoreSub), :none);
        }
    }

    //! A section the token may not read (null in the answer): the row names the permission it lacks.
    function addUnreadable(menu as WatchUi.Menu2, scope as String) as Void {
        addRow(menu, Ui.text(Rez.Strings.SectionUnreadable), scope, :none);
    }

    //! An empty list, or one the api counted but did not list (asked with fewer rows after a "too large" answer).
    function addEmpty(menu as WatchUi.Menu2, count as Number, empty as ResourceId, emptySub as ResourceId) as Void {
        if (count > 0) {
            addRow(menu, Ui.text(Rez.Strings.ListOnPhone), Ui.text(Rez.Strings.ListOnPhoneSub), :none);
        } else {
            addRow(menu, Ui.text(empty), Ui.text(emptySub), :none);
        }
    }

    function sectionsMenu(model as Model) as WatchUi.Menu2 {
        var menu = new WatchUi.Menu2({ :title => Ui.text(Rez.Strings.AppName) });
        var glance = model.glance;
        var unknown = Ui.text(Rez.Strings.ValueUnknown);
        if (glance != null) {
            // The number is the large line; what it counts goes underneath.
            addRow(menu, countLabel(glance.ordersReadable, glance.ordersCount), Ui.text(Rez.Strings.OrdersLabel), :orders);
            addRow(menu, countLabel(glance.offersReadable, glance.offersCount), Ui.text(Rez.Strings.OffersLabel), :offers);
            addRow(menu, countLabel(glance.dropsReadable, glance.dropsCount), Ui.text(Rez.Strings.DropsLabel), :drops);
        }
        var summary = model.summary;
        var unread = summary == null ? null : summary.get(Key.UNREAD);
        addRow(menu, Fmt.count(unread instanceof Number ? unread : null, unknown), Ui.text(Rez.Strings.UnreadLabel), :none);
        if (model.state == State.FAILED) {
            // The last answer stays, with how old it is. Picking the row says why the refresh failed.
            addRow(menu, Ui.text(Rez.Strings.StaleRow), Ui.staleSince(model.loadedAt), :why);
        }
        addRow(menu, Ui.text(Rez.Strings.Refresh), null, :refresh);
        return menu;
    }

    function orderLabel(order as OrderItem) as String {
        var title = order.title;
        return title != null ? title : Ui.text(Rez.Strings.OrderUntitled);
    }

    function openOrders(model as Model) as Void {
        var glance = model.glance;
        if (glance == null) {
            return;
        }
        var menu = new WatchUi.Menu2({ :title => Ui.text(Rez.Strings.OrdersTitle) });
        var orders = glance.orders;
        for (var i = 0; i < orders.size(); i++) {
            addRow(menu, orderLabel(orders[i]), Ui.orderStatus(orders[i]), i);
        }
        if (!glance.ordersReadable) {
            addUnreadable(menu, "buyer:orders:read");
        } else if (orders.size() == 0) {
            addEmpty(menu, glance.ordersCount, Rez.Strings.OrdersEmpty, Rez.Strings.OrdersEmptySub);
        }
        addMore(menu, orders.size(), glance.ordersCount);
        WatchUi.pushView(menu, new OrdersDelegate(model), WatchUi.SLIDE_LEFT);
    }

    function addFact(menu as WatchUi.Menu2, value as String or Null, label as ResourceId) as Void {
        if (value != null && value.length() > 0) {
            // The value is the large line (it scrolls when long); what it is goes underneath.
            menu.addItem(new WatchUi.MenuItem(value, Ui.text(label), :none, null));
        }
    }

    //! One order's facts, all from the loaded answer: opening it costs no request. No address, no name, no
    //! tracking number: the api does not send them to a watch.
    function openOrder(order as OrderItem) as Void {
        var menu = new WatchUi.Menu2({ :title => Ui.text(Rez.Strings.OrderTitle) });
        addFact(menu, order.title, Rez.Strings.DetailItem);
        addFact(menu, Ui.stageText(order.stage), Rez.Strings.DetailStatus);
        addFact(menu, Ui.dayText(order.eta), Rez.Strings.DetailArrives);
        addFact(menu, order.carrier, Rez.Strings.DetailCarrier);
        addFact(menu, order.lastEvent, Rez.Strings.DetailLatest);
        addFact(menu, Ui.whenText(order.shippedAt), Rez.Strings.DetailShipped);
        addFact(menu, Ui.whenText(order.deliveredAt), Rez.Strings.DetailDelivered);
        addFact(menu, order.reference, Rez.Strings.DetailOrderNumber);
        WatchUi.pushView(menu, new FactsDelegate(), WatchUi.SLIDE_LEFT);
    }

    function offerLabel(offer as Offer) as String {
        var title = offer.title;
        return title != null ? title : Ui.text(Rez.Strings.OfferUntitled);
    }

    //! "$52.00, Pay by 3:15 PM" or "$52.00, Pay by Dec 31". Without a trustworthy currency there is no amount, only
    //! the deadline.
    function offerSummary(offer as Offer) as String or Null {
        return Txt.joinParts([Fmt.money(offer.amount, offer.currency), Ui.offerDeadline(offer)] as Array<String or Null>, ", ");
    }

    function openOffers(model as Model) as Void {
        var glance = model.glance;
        if (glance == null) {
            return;
        }
        var menu = new WatchUi.Menu2({ :title => Ui.text(Rez.Strings.OffersTitle) });
        var offers = glance.offers;
        for (var i = 0; i < offers.size(); i++) {
            addRow(menu, offerLabel(offers[i]), offerSummary(offers[i]), i);
        }
        if (!glance.offersReadable) {
            addUnreadable(menu, "buyer:offers:read");
        } else if (offers.size() == 0) {
            addEmpty(menu, glance.offersCount, Rez.Strings.OffersEmpty, Rez.Strings.OffersEmptySub);
        } else {
            addMore(menu, offers.size(), glance.offersCount);
            // Read only: an offer is answered and paid in Crossly Shop on the phone.
            addRow(menu, Ui.text(Rez.Strings.OffersWhere), Ui.text(Rez.Strings.OffersWhereSub), :none);
        }
        WatchUi.pushView(menu, new OffersDelegate(model), WatchUi.SLIDE_LEFT);
    }

    function openOffer(offer as Offer) as Void {
        var menu = new WatchUi.Menu2({ :title => Ui.text(Rez.Strings.OfferTitle) });
        addFact(menu, offer.title, Rez.Strings.DetailItem);
        addFact(menu, Fmt.money(offer.amount, offer.currency), Rez.Strings.DetailOffer);
        addFact(menu, Ui.text(offer.toPay ? Rez.Strings.OfferToPay : Rez.Strings.OfferAwaitingYou), Rez.Strings.DetailStatus);
        addFact(menu, Ui.whenText(offer.expiresAt), offer.toPay ? Rez.Strings.DetailPayBy : Rez.Strings.DetailAnswerBy);
        addFact(menu, Fmt.money(offer.listed, offer.currency), Rez.Strings.DetailListedAt);
        if (offer.itemCount > 1) {
            addFact(menu, offer.itemCount.toString(), Rez.Strings.DetailItems);
        }
        addFact(menu, Ui.text(Rez.Strings.OffersWhereValue), Rez.Strings.DetailNext);
        WatchUi.pushView(menu, new FactsDelegate(), WatchUi.SLIDE_LEFT);
    }

    function dropLabel(drop as PriceDrop) as String {
        var title = drop.title;
        return title != null ? title : Ui.text(Rez.Strings.DropUntitled);
    }

    //! Where the item was saved: the wishlist's name, "Wishlist" when it has none, or "Watchlist".
    function dropSource(drop as PriceDrop) as String {
        if (!drop.wishlist) {
            return Ui.text(Rez.Strings.DropWatchlist);
        }
        var name = drop.listName;
        return name != null ? name : Ui.text(Rez.Strings.DropWishlist);
    }

    //! "$465.00, Was $540.00". Each amount in the row's own currency; no amount without one.
    function dropSummary(drop as PriceDrop) as String or Null {
        var was = Fmt.money(drop.was, drop.currency);
        return Txt.joinParts([
            Fmt.money(drop.now, drop.currency),
            was == null ? null : Lang.format(Ui.text(Rez.Strings.DropWas), [was])
        ] as Array<String or Null>, ", ");
    }

    function openDrops(model as Model) as Void {
        var glance = model.glance;
        if (glance == null) {
            return;
        }
        var menu = new WatchUi.Menu2({ :title => Ui.text(Rez.Strings.DropsTitle) });
        var drops = glance.drops;
        for (var i = 0; i < drops.size(); i++) {
            addRow(menu, dropLabel(drops[i]), dropSummary(drops[i]), i);
        }
        if (!glance.dropsReadable) {
            addUnreadable(menu, "buyer:wishlist:read");
        } else if (drops.size() == 0) {
            addEmpty(menu, glance.dropsCount, Rez.Strings.DropsEmpty, Rez.Strings.DropsEmptySub);
        }
        addMore(menu, drops.size(), glance.dropsCount);
        WatchUi.pushView(menu, new DropsDelegate(model), WatchUi.SLIDE_LEFT);
    }

    function openDrop(drop as PriceDrop) as Void {
        var menu = new WatchUi.Menu2({ :title => Ui.text(Rez.Strings.DropTitle) });
        addFact(menu, drop.title, Rez.Strings.DetailItem);
        addFact(menu, Fmt.money(drop.now, drop.currency), Rez.Strings.DetailNow);
        addFact(menu, Fmt.money(drop.was, drop.currency), Rez.Strings.DetailWas);
        addFact(menu, dropSource(drop), Rez.Strings.DetailSavedIn);
        WatchUi.pushView(menu, new FactsDelegate(), WatchUi.SLIDE_LEFT);
    }
}

class SectionsDelegate extends WatchUi.Menu2InputDelegate {
    private var _model as Model;

    function initialize(model as Model) {
        Menu2InputDelegate.initialize();
        _model = model;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id instanceof Symbol) {
            if (id == :orders) {
                Screens.openOrders(_model);
            } else if (id == :offers) {
                Screens.openOffers(_model);
            } else if (id == :drops) {
                Screens.openDrops(_model);
            } else if (id == :refresh) {
                Screens.reload(_model);
            } else if (id == :why) {
                WatchUi.pushView(new NoteView(Ui.text(Rez.Strings.AppName), Ui.staleText(_model.loadedAt) + ". " + Screens.failureBody(_model)), new WatchUi.BehaviorDelegate(), WatchUi.SLIDE_LEFT);
            }
        }
    }
}

class OrdersDelegate extends WatchUi.Menu2InputDelegate {
    private var _model as Model;

    function initialize(model as Model) {
        Menu2InputDelegate.initialize();
        _model = model;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        var glance = _model.glance;
        if (id instanceof Number && glance != null && id >= 0 && id < glance.orders.size()) {
            Screens.openOrder(glance.orders[id]);
        }
    }
}

class OffersDelegate extends WatchUi.Menu2InputDelegate {
    private var _model as Model;

    function initialize(model as Model) {
        Menu2InputDelegate.initialize();
        _model = model;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        var glance = _model.glance;
        if (id instanceof Number && glance != null && id >= 0 && id < glance.offers.size()) {
            Screens.openOffer(glance.offers[id]);
        }
    }
}

class DropsDelegate extends WatchUi.Menu2InputDelegate {
    private var _model as Model;

    function initialize(model as Model) {
        Menu2InputDelegate.initialize();
        _model = model;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        var glance = _model.glance;
        if (id instanceof Number && glance != null && id >= 0 && id < glance.drops.size()) {
            Screens.openDrop(glance.drops[id]);
        }
    }
}

//! Read only: selecting a fact does nothing, Back returns to the list.
class FactsDelegate extends WatchUi.Menu2InputDelegate {

    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
    }
}

//! A title and a paragraph to read; Back leaves it. Used for why the last refresh failed.
class NoteView extends WatchUi.View {
    private var _title as String;
    private var _body as String;
    private var _panel as MessagePanel;

    function initialize(title as String, body as String) {
        View.initialize();
        _title = title;
        _body = body;
        _panel = new MessagePanel();
    }

    function onUpdate(dc as Dc) as Void {
        _panel.draw(dc, _title, _body);
    }
}

class LoadingView extends WatchUi.View {
    private var _model as Model;
    private var _panel as MessagePanel;
    private var _visible as Boolean = false;

    function initialize(model as Model) {
        View.initialize();
        _model = model;
        _panel = new MessagePanel();
    }

    function onShow() as Void {
        _visible = true;
        _model.setListener(method(:onChanged));
    }

    function onHide() as Void {
        _visible = false;
        _model.setListener(null);
    }

    //! The load finished. When the person already went back, the answer simply waits in the model.
    function onChanged() as Void {
        if (!_visible) {
            return;
        }
        if (_model.glance != null && _model.state != State.LOADING) {
            Screens.showSections(_model);
        } else {
            WatchUi.requestUpdate();
        }
    }

    function onUpdate(dc as Dc) as Void {
        var title = Ui.text(Rez.Strings.AppName);
        if (_model.connection() != State.CONNECTED) {
            _panel.draw(dc, Ui.text(Rez.Strings.NotConnectedTitle), Ui.text(Rez.Strings.RejectedBody));
        } else if (_model.state == State.FAILED) {
            _panel.draw(dc, title, Screens.failureBody(_model) + "\n" + Ui.text(Rez.Strings.RetryHint));
        } else {
            _panel.draw(dc, title, Ui.text(Rez.Strings.Loading));
        }
    }
}

class LoadingDelegate extends WatchUi.BehaviorDelegate {
    private var _model as Model;

    function initialize(model as Model) {
        BehaviorDelegate.initialize();
        _model = model;
    }

    //! Select or a tap after a failure: try again.
    function onSelect() as Boolean {
        if (_model.state == State.FAILED) {
            _model.refresh();
            WatchUi.requestUpdate();
        }
        return true;
    }
}
