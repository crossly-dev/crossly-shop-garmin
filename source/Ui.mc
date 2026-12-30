// Drawing and text helpers shared by the screens. Everything is sized from the screen (dc) and the device's own
// fonts, so one set of screens fits round and rectangular watches from 218 to 480 pixels.
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

module Ui {

    const ACCENT = 0x10B981;     // the green of the Crossly Shop mark
    const MUTED = 0xAAAAAA;

    function text(id as ResourceId) as String {
        return WatchUi.loadResource(id) as String;
    }

    function isRound() as Boolean {
        return System.getDeviceSettings().screenShape != System.SCREEN_SHAPE_RECTANGLE;
    }

    //! The sentence shown for a failed load.
    function failureText(kind as Number) as String {
        switch (kind) {
            case Api.PHONE:
                return text(Rez.Strings.ErrorPhone);
            case Api.NETWORK:
                return text(Rez.Strings.ErrorNetwork);
            case Api.FORBIDDEN:
                return text(Rez.Strings.ErrorForbidden);
            case Api.TOO_LARGE:
                return text(Rez.Strings.ErrorTooLarge);
            case Api.BUSY:
                return text(Rez.Strings.ErrorBusy);
            case Api.INSECURE:
                return text(Rez.Strings.ErrorInsecure);
            case Api.UNREADABLE:
                return text(Rez.Strings.ErrorUnreadable);
            default:
                return text(Rez.Strings.ErrorServer);
        }
    }

    //! Where a parcel is, in words. `stage` is one of ShopData's STAGE_* values.
    function stageText(stage as String) as String {
        if (stage.equals(ShopData.STAGE_PROCESSING)) {
            return text(Rez.Strings.StageProcessing);
        }
        if (stage.equals(ShopData.STAGE_SHIPPED)) {
            return text(Rez.Strings.StageShipped);
        }
        if (stage.equals(ShopData.STAGE_OUT_FOR_DELIVERY)) {
            return text(Rez.Strings.StageOutForDelivery);
        }
        if (stage.equals(ShopData.STAGE_DELIVERED)) {
            return text(Rez.Strings.StageDelivered);
        }
        if (stage.equals(ShopData.STAGE_PROBLEM)) {
            return text(Rez.Strings.StageProblem);
        }
        return text(Rez.Strings.StageInTransit);
    }

    //! The watch's own date as a day number (IsoTime.daysFromCivil).
    function today() as Number {
        var now = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        return IsoTime.daysFromCivil(now.year as Number, now.month as Number, now.day as Number);
    }

    //! "today", "tomorrow", "yesterday" or "Jan 2" for a "YYYY-MM-DD" calendar day. Null when it is not one.
    //! The day has no time zone: it is shown as that day, against the watch's own date.
    function dayText(date as String or Null) as String or Null {
        var parts = IsoTime.ymd(date);
        if (parts == null) {
            return null;
        }
        var words = [text(Rez.Strings.DayToday), text(Rez.Strings.DayTomorrow), text(Rez.Strings.DayYesterday)] as Array<String>;
        return Fmt.dayText(IsoTime.daysFromCivil(parts[0], parts[1], parts[2]), today(), parts[1], parts[2], words);
    }

    //! "3:15 PM" for an instant on the watch's own today, else "Dec 31, 3:15 PM". In the watch's time zone and
    //! clock style. Null when the time is unknown (0).
    function whenText(epoch as Number) as String or Null {
        if (epoch <= 0) {
            return null;
        }
        var then = Gregorian.info(new Time.Moment(epoch), Time.FORMAT_SHORT);
        var month = then.month as Number;
        var day = then.day as Number;
        var sameDay = IsoTime.daysFromCivil(then.year as Number, month, day) == today();
        var clock = Fmt.clock(then.hour as Number, then.min as Number, System.getDeviceSettings().is24Hour);
        return Fmt.whenText(sameDay, month, day, clock);
    }

    //! "Not updated since 2:05 PM": how old the answer on screen is, after a refresh failed.
    function staleText(loadedAt as Number) as String {
        var when = whenText(loadedAt);
        if (when == null) {
            return text(Rez.Strings.NotUpdated);
        }
        return Lang.format(text(Rez.Strings.NotUpdatedSince), [when]);
    }

    //! Where an order is, with its arrival day: "On its way, tomorrow". Just the stage without a day, and for a
    //! delivered order. A list row's second line does not scroll and holds about 22 characters on a small round
    //! watch, so there is no "arrives" in it; the order's own screen has Status and Arrives as two facts.
    function orderStatus(order as OrderItem) as String {
        var stage = stageText(order.stage);
        var day = dayText(order.eta);
        if (day == null || order.stage.equals(ShopData.STAGE_DELIVERED)) {
            return stage;
        }
        return Lang.format(text(Rez.Strings.OrderStatusShort), [stage, day]);
    }

    //! For a list row: the clock time of an instant on the watch's own today, else its date alone ("Dec 31").
    function shortWhenText(epoch as Number) as String or Null {
        if (epoch <= 0) {
            return null;
        }
        var then = Gregorian.info(new Time.Moment(epoch), Time.FORMAT_SHORT);
        var month = then.month as Number;
        var day = then.day as Number;
        if (IsoTime.daysFromCivil(then.year as Number, month, day) == today()) {
            return Fmt.clock(then.hour as Number, then.min as Number, System.getDeviceSettings().is24Hour);
        }
        return Fmt.monthName(month) + " " + day.toString();
    }

    //! "Pay by 3:15 PM" for an accepted offer, "Answer by Dec 31" for one to answer. Null without a time.
    //! The offer's own screen has the full date and time.
    function offerDeadline(offer as Offer) as String or Null {
        var when = shortWhenText(offer.expiresAt);
        if (when == null) {
            return null;
        }
        return Lang.format(text(offer.toPay ? Rez.Strings.OfferPayBy : Rez.Strings.OfferAnswerBy), [when]);
    }

    //! The second line of the "Not updated" row: "since 2:05 PM". Null when the time of the last load is unknown.
    function staleSince(loadedAt as Number) as String or Null {
        var when = whenText(loadedAt);
        return when == null ? null : Lang.format(text(Rez.Strings.StaleRowSub), [when]);
    }

    //! The first font of the list in which the text is at most maxWidth wide (the last one when none fits).
    function fit(dc as Dc, value as String, fonts as Array<FontDefinition>, maxWidth as Number) as FontDefinition {
        for (var i = 0; i < fonts.size(); i++) {
            if (dc.getTextWidthInPixels(value, fonts[i]) <= maxWidth) {
                return fonts[i];
            }
        }
        return fonts[fonts.size() - 1];
    }

    function clear(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
    }
}

//! A wrapped paragraph that is built once per text and reused between redraws.
class Paragraph {
    private var _area as WatchUi.TextArea or Null = null;
    private var _body as String = "";
    private var _top as Number = -1;

    function initialize() {
    }

    //! Draws `body` centered in a band that starts at `top` percent of the height and is `band` percent high.
    function draw(dc as Dc, body as String, top as Number, band as Number, fonts as Array<FontDefinition>) as Void {
        var width = dc.getWidth();
        var height = dc.getHeight();
        var area = _area;
        if (area == null || !_body.equals(body) || _top != top) {
            // A round screen is narrow at the top and bottom: the paragraph gets the middle band.
            area = new WatchUi.TextArea({
                :text => body,
                :color => Graphics.COLOR_WHITE,
                :font => fonts,
                :justification => Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER,
                :locX => WatchUi.LAYOUT_HALIGN_CENTER,
                :locY => height * top / 100,
                :width => width * (Ui.isRound() ? 74 : 90) / 100,
                :height => height * band / 100
            });
            _area = area;
            _body = body;
            _top = top;
        }
        area.draw(dc);
    }
}

//! A title and a wrapped paragraph in the middle of the screen: Not connected, loading and error states.
class MessagePanel {
    private var _paragraph as Paragraph;

    function initialize() {
        _paragraph = new Paragraph();
    }

    function draw(dc as Dc, title as String, body as String) as Void {
        Ui.clear(dc);
        dc.setColor(Ui.ACCENT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth() / 2, dc.getHeight() * 13 / 100, Graphics.FONT_SMALL, title, Graphics.TEXT_JUSTIFY_CENTER);
        // A rectangular screen keeps its width to the bottom, so the paragraph may run further down there.
        var round = Ui.isRound();
        _paragraph.draw(dc, body, round ? 29 : 27, round ? 54 : 66, [Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY] as Array<FontDefinition>);
    }
}
