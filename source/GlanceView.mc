// The glance: the headline and the counts of the last loaded answer, in the watch's glance list. It reads the stored
// summary only (the app and the background refresh fill it), so it costs no request and fits the small glance
// memory.
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

(:glance)
class ShopGlanceView extends WatchUi.GlanceView {

    function initialize() {
        GlanceView.initialize();
    }

    private function countText(summary as Dictionary, key as String, unknown as String) as String {
        var value = summary.get(key);
        return Fmt.count(value instanceof Number ? value : null, unknown);
    }

    //! The text, cut with "..." when it is wider than the glance.
    private function clip(dc as Dc, text as String, font as FontDefinition, width as Number) as String {
        if (dc.getTextWidthInPixels(text, font) <= width) {
            return text;
        }
        var length = text.length();
        while (length > 1) {
            length--;
            var shorter = Txt.slice(text, 0, length) + "...";
            if (dc.getTextWidthInPixels(shorter, font) <= width) {
                return shorter;
            }
        }
        return text;
    }

    function onUpdate(dc as Dc) as Void {
        // On a round watch the bezel cuts the right end of the glance, so text is fitted to a little less than its width.
        var width = dc.getWidth() * 75 / 100;
        var height = dc.getHeight();
        var font = Graphics.FONT_TINY;
        if (dc.getFontHeight(font) * 2 > height) {
            font = Graphics.FONT_XTINY;
        }

        var lineFont = font;
        var title = WatchUi.loadResource(Rez.Strings.GlanceTitle) as String;
        var line = WatchUi.loadResource(Rez.Strings.GlanceOpen) as String;
        var token = Prefs.token();
        if (!Demo.enabled() && (token.length() == 0 || Cache.isRejected(token))) {
            line = WatchUi.loadResource(Rez.Strings.GlanceNotConnected) as String;
        } else {
            var summary = Demo.enabled() ? Demo.summary() : Cache.summary(token);
            if (summary != null) {
                var unknown = WatchUi.loadResource(Rez.Strings.GlanceUnknown) as String;
                // The first line is the one thing that matters most; the app's name when there is nothing new.
                var headline = summary.get(Key.HEADLINE);
                if (headline instanceof String && headline.length() > 0) {
                    title = headline;
                }
                var orders = countText(summary, Key.ORDERS, unknown);
                var offers = countText(summary, Key.OFFERS, unknown);
                line = Lang.format(WatchUi.loadResource(Rez.Strings.GlanceCounts) as String, [
                    orders, offers, countText(summary, Key.DROPS, unknown), countText(summary, Key.UNREAD, unknown)
                ]);
                if (dc.getTextWidthInPixels(line, font) > width) {
                    if (dc.getTextWidthInPixels(line, Graphics.FONT_XTINY) <= width) {
                        lineFont = Graphics.FONT_XTINY;
                    } else {
                        // Too narrow for four: the two that ask something of the buyer.
                        line = Lang.format(WatchUi.loadResource(Rez.Strings.GlanceCountsShort) as String, [orders, offers]);
                    }
                }
            }
        }

        var lineHeight = dc.getFontHeight(font);
        var top = (height - 2 * lineHeight) / 2;
        dc.setColor(0x10B981, Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, top, font, clip(dc, title, font, width), Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, top + lineHeight, lineFont, clip(dc, line, lineFont, width), Graphics.TEXT_JUSTIFY_LEFT);
    }
}
