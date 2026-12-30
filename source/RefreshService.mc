// The background refresh: asks for the glance with no lists in it (orders=0&limit=0, about half a kilobyte) and hands
// the headline and the four counts to the app (AppBase.onBackgroundData), which stores them for the watch's glance.
// The system gives a background run little memory and 30 seconds: the lists are never loaded here.
import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;

(:background)
class RefreshService extends System.ServiceDelegate {
    function initialize() {
        ServiceDelegate.initialize();
    }

    function onTemporalEvent() as Void {
        var token = Prefs.token();
        if (token.length() == 0 || Cache.isRejected(token)) {
            Background.exit(null);
            return;
        }
        Api.glance(0, 0, method(:onReceive));
    }

    function onReceive(responseCode as Number, data as ResponseData) as Void {
        try {
            Background.exit(Summary.outcome(responseCode, data) as Application.PersistableType);
        } catch (e) {
            Background.exit(null);
        }
    }
}
