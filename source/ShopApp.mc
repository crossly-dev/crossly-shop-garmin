// Crossly Shop for Garmin: a read-only glance app for shoppers on Crossly Shop.
// The same class starts in three modes: the app (getInitialView), the glance (getGlanceView) and the background
// refresh (getServiceDelegate). Only code marked (:glance) or (:background) is loaded in the last two.
import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

(:background, :glance)
class ShopApp extends Application.AppBase {

    private var _model as Model or Null = null;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
    }

    function onStop(state as Dictionary?) as Void {
    }

    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    function getInitialView() as [Views] or [Views, InputDelegates] {
        scheduleRefresh();
        var model = new Model();
        _model = model;
        return [new MainView(model), new MainDelegate(model)];
    }

    (:typecheck(disableBackgroundCheck))
    function getGlanceView() as [GlanceView] or [GlanceView, GlanceViewDelegate] or Null {
        return [new ShopGlanceView()];
    }

    (:typecheck(disableGlanceCheck))
    function getServiceDelegate() as [System.ServiceDelegate] {
        return [new RefreshService()];
    }

    //! The background refresh finished (or finished while the app was closed, and it is starting now).
    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    function onBackgroundData(data as Application.PersistableType) as Void {
        if (data instanceof Dictionary) {
            Cache.persist(data as Dictionary);
        }
        var model = _model;
        if (model != null && model.state != State.LOADING) {
            model.loadCached();
        }
        WatchUi.requestUpdate();
    }

    //! The settings were saved on the phone while the app is open.
    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    function onSettingsChanged() as Void {
        var model = _model;
        if (model != null) {
            model.onSettingsChanged();
        }
        scheduleRefresh();
        WatchUi.requestUpdate();
    }

    //! Keeps the background refresh registered while there is a usable token, and removes it otherwise. It waits as
    //! long as the last answer asked for (refreshAfterSeconds, 15 minutes today), never less than 5 minutes.
    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    function scheduleRefresh() as Void {
        try {
            var token = Prefs.token();
            if (token.length() > 0 && !Cache.isRejected(token)) {
                Background.registerForTemporalEvent(new Time.Duration(Cache.refreshSeconds(token)));
            } else {
                Background.deleteTemporalEvent();
            }
        } catch (e) {
            // No background support, or the system refused: the glance then shows the last numbers the app loaded.
        }
    }
}
