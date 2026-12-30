// The glance: the headline of the last loaded answer, in the watch's glance list, on two short lines: what happened
// and the item it is about ("Out for delivery" / "Nike Dunk Low Panda..."). When the headline names no item, the
// second line is the counts, as many of the four as fit. It reads the stored summary only (the app and the
// background refresh fill it), so it costs no request and fits the small glance memory.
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
        var titleFont = font;
        var title = WatchUi.loadResource(Rez.Strings.GlanceTitle) as String;
        var line = WatchUi.loadResource(Rez.Strings.GlanceOpen) as String;
        var token = Prefs.token();
        if (!Demo.enabled() && (token.length() == 0 || Cache.isRejected(token))) {
            line = WatchUi.loadResource(Rez.Strings.GlanceNotConnected) as String;
            if (dc.getTextWidthInPixels(line, font) > width) {
                lineFont = Graphics.FONT_XTINY;
            }
        } else {
            var summary = Demo.enabled() ? Demo.summary() : Cache.summary(token);
            if (summary != null) {
                var unknown = WatchUi.loadResource(Rez.Strings.GlanceUnknown) as String;
                // The first line is the one thing that matters most; the app's name when there is nothing new.
                var headline = summary.get(Key.HEADLINE);
                var subject = "";
                if (headline instanceof String && headline.length() > 0) {
                    title = Fmt.headlineStatus(headline);
                    subject = Fmt.headlineSubject(headline);
                    if (dc.getTextWidthInPixels(title, font) > width) {
                        titleFont = Graphics.FONT_XTINY;
                    }
                }
                if (subject.length() > 0) {
                    line = subject;
                    if (dc.getTextWidthInPixels(line, font) > width) {
                        lineFont = Graphics.FONT_XTINY;
                    }
                } else {
                    // As many of the four counts as the line holds, the most pressing first.
                    var parts = [
                        Lang.format(WatchUi.loadResource(Rez.Strings.GlanceOrders) as String, [countText(summary, Key.ORDERS, unknown)]),
                        Lang.format(WatchUi.loadResource(Rez.Strings.GlanceOffers) as String, [countText(summary, Key.OFFERS, unknown)]),
                        Lang.format(WatchUi.loadResource(Rez.Strings.GlanceDrops) as String, [countText(summary, Key.DROPS, unknown)]),
                        Lang.format(WatchUi.loadResource(Rez.Strings.GlanceUnread) as String, [countText(summary, Key.UNREAD, unknown)])
                    ] as Array<String>;
                    line = parts[0];
                    for (var shown = parts.size(); shown > 1; shown--) {
                        var joined = parts[0];
                        for (var i = 1; i < shown; i++) {
                            joined += "  " + parts[i];
                        }
                        if (dc.getTextWidthInPixels(joined, font) <= width) {
                            line = joined;
                            break;
                        }
                        if (dc.getTextWidthInPixels(joined, Graphics.FONT_XTINY) <= width) {
                            line = joined;
                            lineFont = Graphics.FONT_XTINY;
                            break;
                        }
                    }
                }
            }
        }

        var lineHeight = dc.getFontHeight(font);
        var top = (height - 2 * lineHeight) / 2;
        dc.setColor(0x10B981, Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, top, titleFont, clip(dc, title, titleFont, width), Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, top + lineHeight, lineFont, clip(dc, line, lineFont, width), Graphics.TEXT_JUSTIFY_LEFT);
    }
}
