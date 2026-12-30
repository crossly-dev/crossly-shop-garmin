// The first screen: Today (the one line that matters most, and the four counts under it), or Not connected, or a
// loading or error message.
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class MainView extends WatchUi.View {
    private var _model as Model;
    private var _panel as MessagePanel;
    private var _headline as Paragraph;

    function initialize(model as Model) {
        View.initialize();
        _model = model;
        _panel = new MessagePanel();
        _headline = new Paragraph();
    }

    function onShow() as Void {
        _model.refreshIfStale();
    }

    function onUpdate(dc as Dc) as Void {
        var connection = _model.connection();
        var summary = _model.summary;
        if (connection == State.NO_TOKEN) {
            _panel.draw(dc, Ui.text(Rez.Strings.NotConnectedTitle), Ui.text(Rez.Strings.NotConnectedBody));
        } else if (connection == State.REJECTED) {
            _panel.draw(dc, Ui.text(Rez.Strings.NotConnectedTitle), Ui.text(Rez.Strings.RejectedBody));
        } else if (summary != null) {
            drawToday(dc, summary);
        } else if (_model.state == State.FAILED) {
            _panel.draw(dc, Ui.text(Rez.Strings.AppName), Screens.failureBody(_model) + "\n" + Ui.text(Rez.Strings.RetryHint));
        } else {
            _panel.draw(dc, Ui.text(Rez.Strings.AppName), Ui.text(Rez.Strings.Loading));
        }
    }

    private function countText(summary as Dictionary, key as String) as String {
        var value = summary.get(key);
        return Fmt.count(value instanceof Number ? value : null, Ui.text(Rez.Strings.ValueUnknown));
    }

    private function drawToday(dc as Dc, summary as Dictionary) as Void {
        var width = dc.getWidth();
        var height = dc.getHeight();
        var centerX = width / 2;
        Ui.clear(dc);

        // The top line doubles as the status line: a failed or running refresh never hides what is already shown.
        var header = Ui.text(Rez.Strings.AppName);
        var since = null;
        if (_model.state == State.LOADING) {
            header = Ui.text(Rez.Strings.Updating);
        } else if (_model.state == State.FAILED) {
            // "Not updated" / "since 2:05 PM": the screen is narrow up here, so it takes two short lines.
            header = Ui.text(Rez.Strings.StaleRow);
            since = Ui.staleSince(_model.loadedAt);
        }
        var small = [Graphics.FONT_TINY, Graphics.FONT_XTINY] as Array<FontDefinition>;
        dc.setColor(Ui.ACCENT, Graphics.COLOR_TRANSPARENT);
        var round = Ui.isRound();
        var headerY = height * (round ? 11 : 6) / 100;
        var headerFont = Ui.fit(dc, header, small, width * (round ? 62 : 90) / 100);
        dc.drawText(centerX, headerY, headerFont, header, Graphics.TEXT_JUSTIFY_CENTER);
        // The headline's band: from under the header to just above the counts. A rectangular screen keeps its width
        // at the top and bottom, so everything spreads out more there.
        var countsTop = round ? 61 : 66;
        var top = round ? 24 : 18;
        if (since != null) {
            dc.setColor(Ui.MUTED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(centerX, headerY + dc.getFontHeight(headerFont), Graphics.FONT_XTINY, since, Graphics.TEXT_JUSTIFY_CENTER);
            top = round ? 29 : 30;
        }
        var band = countsTop - 1 - top;

        var headline = summary.get(Key.HEADLINE);
        var line = (headline instanceof String && headline.length() > 0) ? headline : Ui.text(Rez.Strings.NothingNew);
        _headline.draw(dc, line, top, band, [Graphics.FONT_MEDIUM, Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY] as Array<FontDefinition>);

        // The four counts, two to a line. The full names are one step down, in the list.
        var first = Lang.format(Ui.text(Rez.Strings.TodayCountsOne), [countText(summary, Key.ORDERS), countText(summary, Key.OFFERS)]);
        var second = Lang.format(Ui.text(Rez.Strings.TodayCountsTwo), [countText(summary, Key.DROPS), countText(summary, Key.UNREAD)]);
        var limit = width * (round ? 70 : 90) / 100;
        var font = Ui.fit(dc, second, small, limit);
        if (dc.getTextWidthInPixels(first, font) > limit) {
            font = Graphics.FONT_XTINY;
        }
        var lineHeight = dc.getFontHeight(font);
        var y = height * countsTop / 100;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(centerX, y, font, first, Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(centerX, y + lineHeight, font, second, Graphics.TEXT_JUSTIFY_CENTER);

        // A small chevron at the bottom: the lists are one step down (Select, tap or swipe up).
        var size = width / 28;
        var chevronY = height - height / 16 - size;
        dc.setPenWidth(width >= 320 ? 3 : 2);
        dc.setColor(Ui.ACCENT, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(centerX - size, chevronY, centerX, chevronY + size);
        dc.drawLine(centerX, chevronY + size, centerX + size, chevronY);
        dc.setPenWidth(1);
    }
}

class MainDelegate extends WatchUi.BehaviorDelegate {
    private var _model as Model;

    function initialize(model as Model) {
        BehaviorDelegate.initialize();
        _model = model;
    }

    //! Select or a tap: the lists when connected, another try after a failure.
    function onSelect() as Boolean {
        forward();
        return true;
    }

    //! Swipe up or the Down button.
    function onNextPage() as Boolean {
        forward();
        return true;
    }

    //! Swipe down (pull to refresh) or the Up button.
    function onPreviousPage() as Boolean {
        _model.refresh();
        return true;
    }

    function onMenu() as Boolean {
        _model.refresh();
        return true;
    }

    private function forward() as Void {
        if (_model.connection() != State.CONNECTED) {
            // Nothing to open yet. Redraw in case the token was just pasted on the phone.
            WatchUi.requestUpdate();
        } else if (_model.summary == null && _model.state == State.FAILED) {
            _model.refresh();
        } else {
            Screens.openSections(_model);
        }
    }
}
